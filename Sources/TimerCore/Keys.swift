/// A key as the timer reads it (stories 004, 005, 012, 013): which of the few keys it names this is, what it typed,
/// and which modifiers came with it. The app turns SwiftUI's `KeyPress` into one and asks `KeyCommand` what it does,
/// so every key decision is tested on the host and the window only delivers keys.
public struct KeyInput: Equatable, Sendable {
    public enum Named: Equatable, Sendable {
        case `return`, space, escape
        /// Delete or forward delete.
        case delete
        /// Any other key; what it typed is in `characters`.
        case other
    }

    /// What SwiftUI reports as modifiers. Caps Lock on, and the keypad a key is on, come with a key but are not held.
    public struct Modifiers: OptionSet, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }

        public static let command = Modifiers(rawValue: 1 << 0)
        public static let control = Modifiers(rawValue: 1 << 1)
        public static let option = Modifiers(rawValue: 1 << 2)
        public static let shift = Modifiers(rawValue: 1 << 3)
        public static let capsLock = Modifiers(rawValue: 1 << 4)
        public static let numericPad = Modifiers(rawValue: 1 << 5)

        static let held: Modifiers = [.command, .control, .option, .shift]
    }

    public var named: Named
    public var characters: String
    public var modifiers: Modifiers
    /// Command, Control, Option or Shift held down.
    public var hasModifiers: Bool { !modifiers.isDisjoint(with: .held) }

    public init(_ named: Named = .other, characters: String = "", modifiers: Modifiers = []) {
        self.named = named
        self.characters = characters
        self.modifiers = modifiers
        // The keypad's Enter has no name of its own, and Control-C types the same character.
        if characters == "\u{3}", !hasModifiers { self.named = .return }
    }
}

/// What a key does in the timer window.
public enum KeyCommand: Equatable, Sendable {
    case type(Int)
    case commit, toggle, reset, backspace, lockOut
    /// Story 013: ? shows the keys; with them showing, any key only puts them away.
    case showHelp, dismissHelp

    /// Nil when the key is not the timer's, so it goes on to the system: a digit or `l` with a modifier held (⌘1,
    /// Shift-L), or any other key. Return, Space, Escape and Delete are the timer's with or without a modifier; the
    /// keypad's Enter only without one, since Control-C types the same character.
    public init?(_ key: KeyInput, showingHelp: Bool) {
        if showingHelp {
            self = .dismissHelp
            return
        }
        if key.characters == "?" {
            self = .showHelp
            return
        }
        switch key.named {
        case .return: self = .commit
        case .space: self = .toggle
        case .escape: self = .reset
        case .delete: self = .backspace
        case .other:
            guard !key.hasModifiers else { return nil }
            if key.characters.lowercased() == "l" {  // "L" with Caps Lock on
                self = .lockOut
                return
            }
            guard let digit = key.characters.first?.wholeNumberValue else { return nil }
            self = .type(digit)
        }
    }
}

extension Lockout.Key {
    /// A key on the lock screen: Escape asks, anything else is what it typed. ⌘ keys never get here: the app's key
    /// monitor turns them into `.command` before the menu sees them.
    public init(_ key: KeyInput) {
        self = key.named == .escape ? .escape : .other(key.characters)
    }
}
