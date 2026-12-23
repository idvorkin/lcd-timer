import SwiftUI
import TimerCore

extension KeyInput {
    /// SwiftUI's key press as TimerCore reads keys. The only key logic left in the app: naming the keys.
    init(_ press: KeyPress) {
        let named: Named
        switch press.key {
        case .return: named = .return
        case .space: named = .space
        case .escape: named = .escape
        case .delete, .deleteForward: named = .delete
        default: named = .other
        }
        // SwiftUI also counts Caps Lock, and the keypad a key is on, as modifiers; neither is a key held down.
        let held = press.modifiers.subtracting([.capsLock, .numericPad])
        self.init(named, characters: press.characters, hasModifiers: !held.isEmpty)
    }
}
