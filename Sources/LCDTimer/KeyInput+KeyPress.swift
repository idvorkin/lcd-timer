import SwiftUI
import TimerCore

extension KeyInput {
    /// SwiftUI's key press as TimerCore reads keys. The only key logic left in the app: naming the keys and the modifiers.
    init(_ press: KeyPress) {
        let named: Named
        switch press.key {
        case .return: named = .return
        case .space: named = .space
        case .escape: named = .escape
        case .delete, .deleteForward: named = .delete
        default: named = .other
        }
        self.init(named, characters: press.characters, modifiers: Modifiers(press.modifiers))
    }
}

extension KeyInput.Modifiers {
    init(_ modifiers: EventModifiers) {
        self = []
        if modifiers.contains(.command) { insert(.command) }
        if modifiers.contains(.control) { insert(.control) }
        if modifiers.contains(.option) { insert(.option) }
        if modifiers.contains(.shift) { insert(.shift) }
        if modifiers.contains(.capsLock) { insert(.capsLock) }
        if modifiers.contains(.numericPad) { insert(.numericPad) }
    }
}
