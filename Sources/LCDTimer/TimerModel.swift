import AppKit
import BugKit
import Observation
import SwiftUI
import TimerCore
import UserNotifications
import os

private let log = Logger(subsystem: "com.idvorkin.lcdtimer", category: "timer")

/// The one timer on the Mac: the rules live in `TimerSession` (TimerCore); this feeds it keys and the clock and acts
/// on what it reports (sound, notification, lock windows, log), and owns the window it shows in. The countdown derives
/// its time from the clock (story 007); the tick, which runs only while counting down, notices zero and moves `now`
/// when the shown time changes.
@MainActor @Observable
final class TimerModel {
    private(set) var session: TimerSession
    private(set) var now: Date
    /// Story 013: the list of keys over the face.
    var showingHelp = false

    /// Story 008: on top of every window and on every Space, only the LED panel.
    var pinned: Bool {
        didSet {
            UserDefaults.standard.set(pinned, forKey: Keys.pinned)
            applyPin()
        }
    }

    @ObservationIgnored private let clock: () -> Date
    @ObservationIgnored private weak var window: NSWindow?
    @ObservationIgnored private var ticker: Timer?
    @ObservationIgnored private let notifications = Notifications()
    @ObservationIgnored private let lockWindows = LockWindows()
    /// Story 015: while set, no update is put in place and the app never restarts.
    @ObservationIgnored private let busy = BugKitBusyMark()

    private enum Keys {
        static let duration = "lastDuration"
        static let pinned = "pinned"
    }

    /// `clock` is the only source of the time: every rule is asked with what it returns.
    init(clock: @escaping () -> Date = Date.init) {
        self.clock = clock
        now = clock()
        let saved = UserDefaults.standard.double(forKey: Keys.duration)
        session = TimerSession(duration: saved > 0 ? saved : 300)
        // Pinned until I unpin it: only a pinned window can show over a full-screen app's Space.
        pinned = UserDefaults.standard.object(forKey: Keys.pinned) as? Bool ?? true
        notifications.onOpen = { OpenWindowBox.shared.open() }
        notifications.requestPermission()
        observeWake()
        keepOtherWindowsAbovePin()
    }

    var countdown: Countdown { session.countdown }
    /// Story 012: set while the screen is locked for the countdown.
    var lockout: Lockout? { session.lockout }
    var face: Face { Face(countdown: countdown, entry: session.entry, at: now) }
    var phase: Countdown.Phase { countdown.phase(at: now) }

    // MARK: - keys (stories 004, 005, 013)

    /// Which key does what is `KeyCommand` (TimerCore, host-tested); this only carries it out.
    func handle(_ press: KeyPress) -> Bool {
        guard let command = KeyCommand(KeyInput(press), showingHelp: showingHelp) else { return false }
        switch command {
        case .dismissHelp: showingHelp = false
        case .showHelp: showingHelp = true
        case .type(let digit): type(digit)
        case .commit: commit()
        case .toggle: toggle()
        case .reset: reset()
        case .backspace: session.backspace()
        case .lockOut: lockOut()
        }
        return true
    }

    // The actions: each asks the session with a fresh `now`, then acts on what it reports.

    func type(_ digit: Int) { act { $0.type(digit, at: $1) } }

    func commit() { act { $0.commit(at: $1) } }
    func toggle() { act { $0.toggle(at: $1) } }
    func reset() { act { $0.reset(at: $1) } }
    func lockOut() { act { $0.lockOut(at: $1) } }

    func handleLocked(_ key: Lockout.Key) {
        if key == .command && lockout != nil { log.info("lock ⌘ key") }
        act { $0.pressLocked(key, at: $1) }
    }

    private func act(_ rule: (inout TimerSession, Date) -> [TimerSession.Report]) {
        let time = clock()
        var next = session
        let reports = rule(&next, time)
        // The observed state moves only when something shown changes, so an idle or paused timer, and 9 of 10
        // ticks while counting down, cost no redraw (lcd-umw).
        if next != session || next.display(at: time) != session.display(at: now) {
            session = next
            now = time
        }
        perform(reports, at: time)
        updateTicker(at: time)
        busy.set(next.holdsRestart(at: time) ? .timer : nil)
    }

    /// The Mac's side of each event (stories 006, 012).
    private func perform(_ reports: [TimerSession.Report], at time: Date) {
        for report in reports {
            // Story 014: the same events, in this launch's JSONL session log, each with the state it happened in.
            BugLog.session.event(
                "\(report.event)", ["phase": .string("\(report.phase)"), "remaining": .double(report.remaining)])
            switch report.event {
            case .started:
                UserDefaults.standard.set(countdown.duration, forKey: Keys.duration)
                log.info("start \(self.countdown.duration, privacy: .public)s")
                scheduleNotification(at: time)
            case .toggled:
                log.info("toggle -> \(String(describing: self.countdown.state), privacy: .public)")
                scheduleNotification(at: time)
            case .reset:
                log.info("reset")
                scheduleNotification(at: time)
            case .locked:
                log.info("lock \(self.countdown.remaining(at: time), privacy: .public)s")
                lockWindows.show(model: self)
            case .abandoned:
                log.info("lock abandoned")
            case .unlocked:
                lockWindows.hide()
                log.info("unlock")
            case .done:
                log.info("done")
                NSSound(named: "Glass")?.play()
            }
        }
    }

    // MARK: - the clock (stories 006, 007)

    /// A wake settles the clock at once: a countdown that ran out during sleep reads done (story 007).
    private func observeWake() {
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                log.info("wake")
                self?.tick()
            }
        }
    }

    private func tick() { act { $0.tick(at: $1) } }

    /// The 10 Hz tick runs only while the clock matters (a running countdown, or the lock over it), so an idle,
    /// paused or finished timer wakes nothing (lcd-umw). 0.1 s keeps zero and the lock's question on time.
    private func updateTicker(at time: Date) {
        if session.needsClock(at: time) {
            guard ticker == nil else { return }
            let timer = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.tick() }
            }
            timer.tolerance = 0.02
            RunLoop.main.add(timer, forMode: .common)
            ticker = timer
        } else {
            ticker?.invalidate()
            ticker = nil
        }
    }

    /// The notification is scheduled for the end when a countdown starts or resumes, so it fires on time even with
    /// the app asleep; pausing or resetting withdraws it.
    private func scheduleNotification(at time: Date) {
        if let end = countdown.end {
            notifications.schedule(in: end.timeIntervalSince(time))
        } else {
            notifications.cancel()
        }
    }

    // MARK: - the window (stories 008, 009)

    /// Observed so the panel turns solid black in full screen and translucent again as a window.
    private(set) var isFullScreen = false

    func attach(_ window: NSWindow) {
        guard window !== self.window else { return }
        self.window = window
        window.setFrameAutosaveName("LCDTimerWindow")
        window.isMovableByWindowBackground = true
        // Clear, so the view's translucent black panel is the only background (story 008).
        window.isOpaque = false
        window.backgroundColor = .clear
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        isFullScreen = window.styleMask.contains(.fullScreen)
        let center = NotificationCenter.default
        center.addObserver(forName: NSWindow.didEnterFullScreenNotification, object: window, queue: .main) {
            [weak self] _ in
            MainActor.assumeIsolated {
                self?.isFullScreen = true
                NSCursor.setHiddenUntilMouseMoves(true)
            }
        }
        center.addObserver(forName: NSWindow.didExitFullScreenNotification, object: window, queue: .main) {
            [weak self] _ in
            MainActor.assumeIsolated {
                self?.isFullScreen = false
                self?.applyPin()
            }
        }
        applyPin()
    }

    /// ⌃⌘F. A pinned window is on every Space, which full screen does not allow, so it becomes an ordinary
    /// full-screen window for the duration and is pinned again on the way out.
    func toggleFullScreen() {
        guard let window else { return }
        if !isFullScreen {
            window.level = .normal
            window.collectionBehavior = [.fullScreenPrimary]
        }
        window.toggleFullScreen(nil)
    }

    private func applyPin() {
        guard let window, !isFullScreen else { return }
        window.level = pinned ? .floating : .normal
        window.collectionBehavior = pinned ? [.canJoinAllSpaces, .fullScreenAuxiliary] : [.fullScreenPrimary]
        log.info(
            "window pinned=\(self.pinned, privacy: .public) onActiveSpace=\(window.isOnActiveSpace, privacy: .public) visible=\(window.isVisible, privacy: .public) level=\(window.level.rawValue, privacy: .public) frame=\(NSStringFromRect(window.frame), privacy: .public)"
        )
        for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
            window.standardWindowButton(button)?.isHidden = pinned
        }
    }

    /// The pinned timer floats, so it would cover the Build window (story 017) even while that one is in use.
    private func keepOtherWindowsAbovePin() {
        let center = NotificationCenter.default
        center.addObserver(forName: NSWindow.didBecomeKeyNotification, object: nil, queue: .main) {
            [weak self] note in
            nonisolated(unsafe) let other = note.object as? NSWindow
            MainActor.assumeIsolated {
                guard let self, self.pinned, let other, other !== self.window, other.level == .normal else { return }
                other.level = .floating
            }
        }
        center.addObserver(forName: NSWindow.didResignKeyNotification, object: nil, queue: .main) {
            [weak self] note in
            nonisolated(unsafe) let other = note.object as? NSWindow
            MainActor.assumeIsolated {
                guard let self, let other, other !== self.window, other.level == .floating else { return }
                other.level = .normal
            }
        }
    }
}

/// Story 006: the macOS notification at zero. Notifications need a bundle, so under `swift run` they are off.
private final class Notifications: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    private static let id = "countdown-done"
    var onOpen: @MainActor () -> Void = {}

    private var center: UNUserNotificationCenter? {
        Bundle.main.bundleIdentifier == nil ? nil : .current()
    }

    func requestPermission() {
        guard let center else { return }
        center.delegate = self
        center.requestAuthorization(options: [.alert]) { granted, error in
            log.info(
                "notifications granted=\(granted, privacy: .public) \(error?.localizedDescription ?? "", privacy: .public)"
            )
        }
    }

    func schedule(in seconds: TimeInterval) {
        guard let center else { return }
        let content = UNMutableNotificationContent()
        content.title = "Timer done"
        content.body = "Your countdown reached zero."
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, seconds), repeats: false)
        center.add(UNNotificationRequest(identifier: Self.id, content: content, trigger: trigger))
    }

    func cancel() {
        center?.removePendingNotificationRequests(withIdentifiers: [Self.id])
    }

    // Shown even while the app is in front; the chime is the app's own, so no sound here.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list]
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        await MainActor.run { onOpen() }
    }
}
