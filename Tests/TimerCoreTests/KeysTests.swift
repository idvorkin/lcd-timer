import Foundation
import Testing

@testable import TimerCore

private func command(_ key: KeyInput, showingHelp: Bool = false) -> KeyCommand? {
    KeyCommand(key, showingHelp: showingHelp)
}

private func typed(_ characters: String, modifiers: KeyInput.Modifiers = []) -> KeyInput {
    KeyInput(characters: characters, modifiers: modifiers)
}

// Story 004: digits type a time, Delete takes one back, Return starts it.

@Test func digitsTypeATime() {
    #expect(command(typed("5")) == .type(5))
    #expect(command(typed("0")) == .type(0))
    #expect(command(typed("9")) == .type(9))
}

@Test func returnStartsAndDeleteTakesADigitBack() {
    #expect(command(KeyInput(.return, characters: "\r")) == .commit)
    #expect(command(KeyInput(.delete)) == .backspace)
}

@Test func theKeypadsEnterStartsTheTime() {
    #expect(command(typed("\u{3}", modifiers: .numericPad)) == .commit)
    #expect(command(typed("\u{3}", modifiers: [.numericPad, .capsLock])) == .commit)
}

@Test func controlCGoesToTheSystem() {
    #expect(command(typed("\u{3}", modifiers: .control)) == nil)  // the same character as the keypad's Enter
}

@Test func theKeypadAndCapsLockAreNotHeldKeys() {
    #expect(command(typed("5", modifiers: .numericPad)) == .type(5))
    #expect(command(typed("5", modifiers: .capsLock)) == .type(5))
}

@Test func everyHeldKeyLeavesADigitAndTheKeypadsEnterToTheSystem() {
    for held: KeyInput.Modifiers in [.command, .control, .option, .shift] {
        #expect(command(typed("5", modifiers: [held, .numericPad, .capsLock])) == nil)
        #expect(command(typed("\u{3}", modifiers: [held, .numericPad])) == nil)
    }
}

// Story 005: Space starts, pauses and resumes; Escape resets.

@Test func spaceTogglesAndEscapeResets() {
    #expect(command(KeyInput(.space, characters: " ")) == .toggle)
    #expect(command(KeyInput(.escape)) == .reset)
}

@Test func theNamedKeysWorkWithAModifierHeld() {
    #expect(command(KeyInput(.space, characters: " ", modifiers: .command)) == .toggle)
    #expect(command(KeyInput(.return, characters: "\r", modifiers: .command)) == .commit)
    #expect(command(KeyInput(.escape, modifiers: .command)) == .reset)
    #expect(command(KeyInput(.delete, modifiers: .command)) == .backspace)
}

// Story 012: L locks.

@Test func lLocks() {
    #expect(command(typed("l")) == .lockOut)
}

@Test func lLocksWithCapsLockOn() {
    #expect(command(typed("L", modifiers: .capsLock)) == .lockOut)
    #expect(command(typed("L", modifiers: [.shift, .capsLock])) == nil)
}

@Test func aModifiedDigitOrLGoesToTheSystem() {
    #expect(command(typed("1", modifiers: .command)) == nil)  // ⌘1
    #expect(command(typed("L", modifiers: .shift)) == nil)  // Shift-L
    #expect(command(typed("l", modifiers: .control)) == nil)  // ⌃L
}

@Test func otherKeysGoToTheSystem() {
    #expect(command(typed("x")) == nil)
    #expect(command(typed("")) == nil)
}

// Story 013: ? shows the keys, and the next key only puts them away.

@Test func questionMarkShowsTheKeys() {
    #expect(command(typed("?", modifiers: .shift)) == .showHelp)  // Shift-/
    #expect(command(typed("?")) == .showHelp)
}

@Test func withTheKeysShowingAnyKeyOnlyPutsThemAway() {
    for key in [
        typed("5"), typed("l"), typed("x"), typed("?"), typed("1", modifiers: .command),
        KeyInput(.return), KeyInput(.space, characters: " "), KeyInput(.escape), KeyInput(.delete),
    ] {
        #expect(command(key, showingHelp: true) == .dismissHelp)
    }
}

// Story 012: on the lock screen Escape asks; Y gives up; anything else is what it typed.

@Test func lockScreenKeys() {
    #expect(Lockout.Key(KeyInput(.escape)) == .escape)
    #expect(Lockout.Key(typed("y")) == .other("y"))
    #expect(Lockout.Key(KeyInput(.space, characters: " ")) == .other(" "))
    #expect(Lockout.Key(KeyInput(.return, characters: "\r")) == .other("\r"))
}

@Test func escapeThenYOnTheLockScreenGivesUp() {
    let t0 = Date(timeIntervalSinceReferenceDate: 1_000_000)
    var session = TimerSession(duration: 60)
    session.lockOut(at: t0)
    #expect(session.pressLocked(Lockout.Key(KeyInput(.escape)), at: t0 + 1).isEmpty)
    #expect(session.pressLocked(Lockout.Key(typed("y")), at: t0 + 2).map(\.event) == [.abandoned, .reset, .unlocked])
    #expect(session.lockout == nil)
}
