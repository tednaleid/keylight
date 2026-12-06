// ABOUTME: Tests for reading a shortcut such as "ctrl+opt+cmd+l" from text,
// ABOUTME: and for the command names a shortcut can be bound to.

import Testing

@Suite("Shortcut")
struct ShortcutTests {
    private func problem(_ text: String) -> Shortcut.Problem? {
        do {
            _ = try Shortcut(text)
            return nil
        } catch {
            return error as? Shortcut.Problem
        }
    }

    @Test("modifiers and a key are read from text joined by plus signs")
    func parse() throws {
        let shortcut = try Shortcut("ctrl+opt+cmd+l")
        #expect(shortcut.modifiers == [.control, .option, .command])
        #expect(shortcut.key == "l")
    }

    @Test("long modifier names, capitals and spaces are accepted")
    func aliases() throws {
        #expect(try Shortcut("Control + Alt + Shift + Command + F5") == Shortcut("ctrl+opt+shift+cmd+f5"))
        #expect(try Shortcut("option+space").key == "space")
    }

    @Test("a shortcut prints in one fixed order")
    func description() throws {
        #expect("\(try Shortcut("cmd+shift+ctrl+opt+7"))" == "ctrl+opt+shift+cmd+7")
    }

    @Test("a key the app cannot register is refused")
    func unknownKey() {
        #expect(problem("cmd+escape") == .unknownKey("escape"))
        #expect(problem("cmd+") == .unknownKey(""))
    }

    @Test("a modifier that does not exist is refused")
    func unknownModifier() {
        #expect(problem("hyper+l") == .unknownModifier("hyper"))
    }

    @Test("control, option or command is required, so plain typing is never captured")
    func needsModifier() {
        #expect(problem("l") == .needsModifier("l"))
        #expect(problem("shift+l") == .needsModifier("shift+l"))
    }

    @Test("commands that take no value can be named")
    func commandNames() {
        #expect(Command(named: "toggle") == .toggle)
        #expect(Command(named: "on") == .on)
        #expect(Command(named: "off") == .off)
        #expect(Command(named: "brighter") == .brighter)
        #expect(Command(named: "dimmer") == .dimmer)
        #expect(Command(named: "warmer") == .warmer)
        #expect(Command(named: "cooler") == .cooler)
        #expect(Command(named: "default") == .reset)
        #expect(Command(named: "brightness") == nil)
    }
}
