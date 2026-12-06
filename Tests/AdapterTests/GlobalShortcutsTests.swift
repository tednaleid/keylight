// ABOUTME: Tests for turning a shortcut into the key code and modifier
// ABOUTME: flags the system registers. Nothing is registered with the system here.

import Carbon.HIToolbox
import Testing

@Suite("GlobalShortcuts")
struct GlobalShortcutsTests {
    @Test("every key a shortcut may name has a key code")
    func everyKeyHasACode() {
        #expect(Shortcut.keys.filter { GlobalShortcuts.keyCode(for: $0) == nil } == [])
    }

    @Test("keys map to the codes of a US keyboard")
    func keyCodes() {
        #expect(GlobalShortcuts.keyCode(for: "l") == UInt32(kVK_ANSI_L))
        #expect(GlobalShortcuts.keyCode(for: "0") == UInt32(kVK_ANSI_0))
        #expect(GlobalShortcuts.keyCode(for: "f5") == UInt32(kVK_F5))
        #expect(GlobalShortcuts.keyCode(for: "space") == UInt32(kVK_Space))
    }

    @Test("modifiers combine into the system's flags")
    func modifierFlags() throws {
        #expect(GlobalShortcuts.modifierFlags(for: try Shortcut("ctrl+opt+cmd+l"))
            == UInt32(controlKey | optionKey | cmdKey))
        #expect(GlobalShortcuts.modifierFlags(for: try Shortcut("shift+cmd+l")) == UInt32(shiftKey | cmdKey))
    }
}
