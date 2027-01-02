# On the Mac

Where the timer lives: a floating window, full screen, the menu bar.

Part of the [user stories](README.md); persona, format and the Status vocabulary are described there.

---

### User Story 008:

- **Summary:** A small timer window that floats above my work
- **Status:** implemented in 4de308b, 2359155 (translucent panel), 4b95f31 (pinned by default, pin button); builds and launches on the Mac; the panel over content verified in `just snapshots`; pinned over full-screen iTerm2 verified on the Mac from the window list (layer 3, on screen); the pin button is Igor's check pending

#### Use Case:
- **As a** person working in other apps while the timer runs
- **I want to** keep the timer visible on top of everything, without a title bar in the way
- **so that** it is a small clock on my screen rather than a window I manage

#### Acceptance Criteria:
- **Scenario:** Working with the timer pinned
- **Given:** the timer window is pinned on top
- **When:** I switch to another app and bring its window over the timer
- **Then:** the timer stays in front, is only the black LED panel, can be dragged from anywhere on it, and follows me to other Spaces

- **Scenario:** The timer sits over something
- **Given:** the timer window is over a document or a video
- **When:** I look at it
- **Then:** the black panel is slightly translucent, so what is underneath still shows faintly, while the digits stay as readable as on solid black; in full screen the panel is solid black

- **Scenario:** Opening it over a full-screen app
- **Given:** I work in a full-screen app, such as iTerm2 in its own Space, and have never unpinned the timer
- **When:** I launch the timer or ⌘Tab to it
- **Then:** it shows over the full-screen app, pinned; a small pin in the window's top-right corner unpins it (and pins it again), the same as ⌘P

- **Notes:** ⌘P toggles the pin; unpinned, it is an ordinary window, which macOS keeps off a full-screen app's
  Space (measured: the window lived on a desktop Space while ⌘Tab made the app active with nothing on screen),
  so a first launch is pinned. The pin and the window's frame are
  remembered. The panel is black at 75% opacity (`TimerWindow.windowedOpacity`); `just snapshots` writes
  `running-over-content.png` to judge it.
- **Issues:** none yet

---

### User Story 009:

- **Summary:** Full screen turns the Mac into a wall clock
- **Status:** implemented in 4de308b; builds and launches on the Mac; ⌃⌘F and the three-metre read are Igor's check pending

#### Use Case:
- **As a** person using a Mac or an external display as the gym clock
- **I want to** put the timer full screen with nothing but the digits
- **so that** I can read it from across the room

#### Acceptance Criteria:
- **Scenario:** Going full screen during a set
- **Given:** a countdown is running in the window
- **When:** I press ⌃⌘F
- **Then:** the display fills the screen on black, the digits span its width, the pointer hides until moved, and the countdown carries on unaffected; from three metres the minutes and seconds are readable and the colour is obvious

- **Issues:** none yet

---

### User Story 010:

- **Summary:** The time left is in the menu bar
- **Status:** implemented in 4de308b; the pill verified in `just snapshots`; the live menu bar item is Igor's check pending

#### Use Case:
- **As a** person who has hidden or closed the timer window
- **I want to** see the time left in the menu bar and control the timer from there
- **so that** the timer never costs me screen space when I don't want it

#### Acceptance Criteria:
- **Scenario:** Closing the window mid-countdown
- **Given:** a countdown is running
- **When:** I close the timer window
- **Then:** the menu bar shows the time left, updating each second and in the state's colour, and its menu offers Pause/Resume, Reset and Show Timer

- **Notes:** Closing the window never stops a running countdown. Idle and with no window open, the menu bar
  item is a small LED `8` only.
- **Issues:** none yet

---

### User Story 011:

- **Summary:** The timer has its own icon, so I can find it in ⌘Tab and the Dock
- **Status:** implemented in 85ea3fe; the rendered iconset checked by eye; ⌘Tab is Igor's check pending
- **Why:** "you need an icon so it shows up in alt tab"

#### Use Case:
- **As a** person switching between apps with ⌘Tab
- **I want to** see the timer as an LED clock among the app icons
- **so that** I can jump back to it without hunting for a blank generic icon

#### Acceptance Criteria:
- **Scenario:** Switching back to the timer
- **Given:** the timer is running and I am in another app
- **When:** I hold ⌘Tab
- **Then:** the timer shows as a black rounded square with a red LED `5:00`, drawn in the same segments as the face

- **Notes:** The icon is drawn, not a checked-in bitmap: `LCDTimer --icon <dir>.iconset` renders the LED view at
  every size and `just app` runs `iconutil` into `Contents/Resources/AppIcon.icns`.
- **Issues:** none yet

---

### User Story 012:

- **Summary:** Lock me out of the Mac for the length of the countdown
- **Status:** implemented in 7cea64e, 12479be (corner button), 114b143 (⌘ keys ask instead of quitting); verified on the host (lines, asking, timeout, ⌘ keys ask; since da605bf also lock → zero → lift, Y giving up, Space doing nothing while locked, L on a paused or running countdown, with an injected clock; since 1cd57dd the keys: L only unmodified, Escape then Y on the lock screen; since 7a2084b L with Caps Lock on); the look in `just snapshots`; covering every screen, the keys reaching the lock screen, ⌘Q not quitting and ⌘Tab blocked are Igor's check pending
- **Why:** "a button which I press locks me out for that time (though I can abort)… maybe a motivational thing like are you sure? With some eulogy lines"

#### Use Case:
- **As a** person starting a focus block who knows they will drift to other apps
- **I want to** grey out the whole Mac until the countdown ends, with leaving early one deliberate question away
- **so that** keeping the block is the easy path and quitting it is a choice I make on purpose

#### Acceptance Criteria:
- **Scenario:** Locking for a focus block
- **Given:** the timer window is focused and idle
- **When:** I type `2`, `5`, `0`, `0` and press L
- **Then:** a 25-minute countdown starts and every screen is covered by a dark grey veil with the red LED time under an amber *LOCd* and a line beneath that changes each minute; the Dock, menu bar and ⌘Tab are off; at zero the veil lifts by itself with the usual chime and *donE*

- **Scenario:** Wanting out
- **Given:** the screen is locked
- **When:** I press Escape
- **Then:** the time gives way to "Are you sure?" and a different line; Y resets the timer and lifts the veil, any other key (or 20 seconds of nothing) goes back to the lock

- **Scenario:** Finding the lock without knowing the key
- **Given:** the timer window shows the time
- **When:** I look for a way to lock
- **Then:** a small dim lock sits in the window's top-right corner; clicking it does what L does, and hovering names the key

- **Scenario:** Reaching for ⌘Q
- **Given:** the screen is locked
- **When:** I press ⌘Q, ⌘W or any other ⌘ key
- **Then:** the app does not quit and the lock stays; the key does what Escape does, so "Are you sure?" asks first

- **Notes:** The duration is the timer's own: L with nothing typed locks for the last time set, and L on a running
  or paused countdown locks the rest of it. L locks with Caps Lock on too; Shift-L does not. Space does nothing while locked, since a pause would hold the lock
  forever. The menu bar menu has *Lock Me Out*. ⌥⌘Esc still force-quits: a speed bump, not a jail. ⌘ keys reach
  the app's main menu before the lock screen, so a local key monitor catches them while locked; unlocked, ⌘Q
  quits as usual. The lines
  are eulogy virtues over résumé virtues (`Lockout.lines`); `just snapshots` writes `locked.png` and
  `lock-asking.png`.
- **Issues:** none yet

---

### User Story 014:

- **Summary:** A crash leaves evidence, and every session leaves a log
- **Status:** implemented in 950eba0, 4d3ab5c (bug-kit v0.3.1); builds with the Command Line Tools; verified on
  the Mac (`just run`, 2026-10-12): a session wrote `session_start`, `reset`, `started`, `done` to
  `logs/lcdtimer-<stamp>.jsonl`; after `kill -SEGV` the relaunch announced `crashes/signal-<epoch>.txt` once as
  `crash_report` (kind signal) and renamed it `.reported.txt`; nothing under `~/Documents`. Each line's
  `phase`/`remaining` is the state its event happened in since 35577a5 (host tests; on the Mac 2026-10-13 a 3 s
  countdown logged `started` running/3 and `done` done/0). On bug-kit v0.3.4 since 18c5630 (on the Mac
  2026-10-17: `just run` wrote `session_start` to the JSONL log, 0.0% CPU idle)

#### Use Case:
- **As a** person whose timer quit in the middle of a focus block
- **I want to** find what happened in a file on the Mac, without a crash service
- **so that** Claude can fix it from evidence instead of guessing

#### Acceptance Criteria:
- **Scenario:** A session leaves a log
- **Given:** the app is launched
- **When:** I start, pause, lock and reset the timer
- **Then:** `~/Library/Application Support/LCD Timer/logs/lcdtimer-<stamp>.jsonl` holds `session_start` and one
  line per event (started, toggled, locked, abandoned, unlocked, done, reset), each with the `phase` and
  `remaining` at that event, and nothing is written to `~/Documents`

- **Scenario:** A key after zero logs the chime at zero
- **Given:** a countdown reached zero a moment before the app's next tick
- **When:** I press Return, Space, L, Escape or a digit
- **Then:** the log's `done` line says phase `done`, remaining 0, and the key's own events follow with the state
  they left

- **Scenario:** A crash is announced on the next launch
- **Given:** the app crashed (a signal or an uncaught exception)
- **When:** I open it again
- **Then:** `~/Library/Application Support/LCD Timer/crashes/` holds the crash file, and the new session log
  announces it once as `crash_report`

- **Notes:** bug-kit's `SessionLog` and `CrashReports`, given the Application Support folder instead of their
  Documents default. `os.Logger` and `just logs` stay for live logs. The report dialog and MetricKit are iOS only.
- **Issues:** bug-kit#29 (fixed in v0.3.1), lcd-5qq

---

### User Story 015:

- **Summary:** The timer updates itself, and never during a countdown
- **Status:** implemented in 7f76749, a19350b (always stamp the commit count), 64ea567 (include untracked files in the dirty stamp) and bcd47a1 (⌘U opens the Build window, story 017); verified on the host (what counts as busy and the commit count stamp); the Mac trials with ad-hoc-signed copies preceded a19350b and showed that a press restarted into the build put in place, a 20 s countdown held the restart until zero, ⌘U reached the updater, and the banner was readable at five window sizes; after those commits, with copies and a helper signed by the Apple Development identity in a scratch folder, the helper refused an ad-hoc-signed build, swapped in a signed one under the running timer, the timer restarted into it, and the version before could be put back; the full ten minutes, a screen lock with an update ready and an update in Applications are to be verified
- **Why:** "all the apps should have auto-installers, and they should just say, hey, there's a new version"

#### Use Case:
- **As a** person who keeps the timer open for days
- **I want to** have it move to each new build by itself
- **so that** I run the newest one without installing anything, and no countdown is ever cut short

#### Acceptance Criteria:
- **Scenario:** A newer build is put in place while the timer is idle
- **Given:** the timer runs from Applications, and the Mac's update helper has put a newer build there
- **When:** I look at the timer window
- **Then:** a banner above the digits says *Build N is ready*, with *What's new*, *Restart to update* and a close button, and after ten untouched minutes the timer restarts by itself

- **Scenario:** A countdown is on
- **Given:** a countdown is running, paused or locking the screen
- **When:** a newer build is ready
- **Then:** the helper puts nothing in place, no banner covers the digits and the timer doesn't restart, until the countdown ends or I reset it

- **Scenario:** Telling two builds apart
- **Given:** I built the app with `just app`
- **When:** I read its Info.plist or the first line of its session log
- **Then:** the build number is the commit count, and `BugKitCommit` in the Info.plist names the commit, with `-dirty` when the checkout had changes of its own

- **Scenario:** An untracked file goes into the build
- **Given:** I added a Swift file under `Sources/LCDTimer` without tracking it in Git
- **When:** I build with `just app` even with `status.showUntrackedFiles=no`
- **Then:** `BugKitCommit` ends in `-dirty`

- **Notes:** bug-kit's shared Mac update (its stories 105 to 107) owns the helper, the banner's words and the
  way back to the version before. Install the first signed copy by hand (see [build and signing](../../README.md#build)).
  At the smallest window sizes the banner takes the digits' place until it is
  closed or a countdown starts. In full screen, or with the window closed, the timer restarts only when asked.
- **Issues:** none yet

---

### User Story 016:

- **Summary:** Only a build of the timer that passed its tests is offered
- **Status:** implemented in 3b0dd89, 2598849 (a menu bar picture that can't be drawn fails the round) and 21adcbb (an earlier package stays until the watcher has sent it); verified on the host (the watcher takes the package, a new build leaves the earlier package alone, and what ends a round as passed, failed or undecided) and on the Mac with copies of BugKit's watcher and the Cockpit's intake code in a scratch folder, signed ad hoc: a build was held and not offered until its round passed, and a broken one was refused; a menu bar picture that can't be drawn was not provoked, and a build signed by the team on the real builds page is to be verified
- **Why:** a build that has not passed its app's full test round stays stored and is not offered

#### Use Case:
- **As a** person whose timer moves to each new build by itself
- **I want to** be offered only builds that passed their tests
- **so that** an update never leaves me with a timer that doesn't work

#### Acceptance Criteria:
- **Scenario:** A build waits for its tests
- **Given:** BugKit's build watcher has this app on its list
- **When:** a commit reaches main
- **Then:** the Cockpit stores the signed Mac app of that commit and doesn't offer it

- **Scenario:** Its tests pass
- **Given:** the Cockpit stores a build
- **When:** `just test-release` passes on the same commit
- **Then:** the Cockpit offers the build

- **Scenario:** Its tests fail
- **Given:** the Cockpit stores a build
- **When:** a part of `just test-release` fails twice
- **Then:** that build is never offered, not even after a newer one passes

- **Scenario:** Packaging by hand
- **Given:** a clean checkout
- **When:** I run `just ota`
- **Then:** `build/ota/lcd-timer-<sha8>.zip` holds the signed app (`…-branch.zip` off main), and nothing is sent

- **Notes:** The watcher sends, releases and refuses the builds ([bug-kit's rules](https://github.com/idvorkin/bug-kit/blob/main/docs/ops/deploying.md#tested-before-it-is-offered-test-release));
  this app supplies `just ota` and `just test-release`. The round is the host tests, then a copy signed ad hoc that
  must draw every picture of `just snapshots`. No test opens the timer's window, so the window, its keys, the chime and
  the notification stay a person's check, and the round says so.
- **Issues:** none yet

---

### User Story 017:

- **Summary:** One Build entry holds everything about the build
- **Status:** implemented in bcd47a1 and 3ae73d2 (the window in use comes in front of the pinned timer); verified on the Mac with a copy that opened its own menus: both, with and without a newer build in place, and ⌘U before any menu was opened; the window in front of the timer was verified with a simulated change of focus, as the screen was locked; a restart from the window is to be verified
- **Why:** "merge the About screen that shows the build with the new Build button on it so those don't take two separate menu items"

#### Use Case:
- **As a** person who wonders which build of the timer runs and what changed in it
- **I want to** find the build, a newer one, what's new and the details behind one menu item
- **so that** there is one place to look, and it is there whether or not an update waits

#### Acceptance Criteria:
- **Scenario:** The entry in both menus
- **Given:** the timer runs
- **When:** I open the app menu or the menu bar menu
- **Then:** each holds one item about the build, *Build 412*, or *Build 412 · 415 is ready* while a newer build waits in Applications, and there is no *About LCD Timer* and no *Restart to Update…*

- **Scenario:** Opening it
- **Given:** the timer runs and no menu was opened yet
- **When:** I press ⌘U
- **Then:** the Build window opens with this build's version, *Restart to update* when a newer build waits, what's new, and *Details*, closed, with the commit and the repository, each a link to GitHub

- **Scenario:** The timer is pinned
- **Given:** the timer is pinned on top, in the middle of the screen
- **When:** I open the Build window
- **Then:** the window is in front of the timer while I use it, and behind it again once I click the timer

- **Notes:** bug-kit's `BugKitBuildMenuItem` and its window (its story 105); `BugKitRepositoryURL` in `Support/Info.plist`
  makes the links. A restart from the window waits for a countdown as the banner does (story 015).
- **Issues:** none yet
