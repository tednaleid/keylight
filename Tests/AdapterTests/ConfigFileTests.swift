// ABOUTME: Tests for reading the TOML config file into a rig configuration,
// ABOUTME: and for the starter file written when none exists.

import Foundation
import Testing

@Suite("ConfigFile")
struct ConfigFileTests {
    let complete = """
        [[lights]]
        name = "left"
        host = "192.0.2.1"

        [[lights]]
        name = "right"
        host = "192.0.2.2"
        port = 9000

        [brightness]
        levels = [7, 23, 50, 100]
        default = 23

        [temperature]
        levels = [3000, 4000]
        default = 3000
        """

    private func message(_ text: String) -> String? {
        do {
            _ = try ConfigFile.parse(text)
            return nil
        } catch {
            return "\(error)"
        }
    }

    @Test("a complete file reads into a rig configuration")
    func parse() throws {
        let config = try ConfigFile.parse(complete)
        #expect(config.lights == [
            LightConfig(name: "left", host: "192.0.2.1"),
            LightConfig(name: "right", host: "192.0.2.2", port: 9000)
        ])
        #expect(config.brightness == Levels(values: [7, 23, 50, 100], defaultValue: 23))
        #expect(config.temperature == Levels(values: [3000, 4000], defaultValue: 3000))
    }

    @Test("text that is not TOML reports the line")
    func notTOML() {
        #expect(message("[[lights]]\nname = ") == "line 2: expected a value")
    }

    @Test("a light without a host is named in the error")
    func missingHost() {
        let text = complete.replacingOccurrences(of: "host = \"192.0.2.1\"\n", with: "")
        #expect(message(text) == "light 1 needs a host")
    }

    @Test("a missing section is named in the error")
    func missingSection() {
        let text = complete.components(separatedBy: "[temperature]")[0]
        #expect(message(text) == "[temperature] needs levels and a default")
    }

    @Test("a file with no lights says so")
    func noLights() {
        let text = complete.components(separatedBy: "[brightness]")[1]
        #expect(message("[brightness]" + text) == "no lights are configured")
    }

    @Test("a file without a shortcuts section has no shortcuts")
    func noShortcuts() throws {
        #expect(try ConfigFile.parse(complete).shortcuts.isEmpty)
    }

    @Test("the shortcuts section binds command names to key combinations")
    func shortcuts() throws {
        let section = "\n[shortcuts]\ntoggle = \"ctrl+opt+cmd+l\"\nbrighter = \"ctrl+opt+cmd+b\"\n"
        let config = try ConfigFile.parse(complete + section)
        #expect(config.shortcuts == [
            ShortcutBinding(shortcut: try Shortcut("ctrl+opt+cmd+l"), command: .toggle),
            ShortcutBinding(shortcut: try Shortcut("ctrl+opt+cmd+b"), command: .brighter)
        ])
    }

    @Test("a shortcut for a command that does not exist is named in the error")
    func shortcutForUnknownCommand() {
        #expect(message(complete + "\n[shortcuts]\nblink = \"cmd+l\"\n")
            == "[shortcuts] has no command named \"blink\"")
    }

    @Test("a shortcut that cannot be read is named in the error")
    func unreadableShortcut() {
        #expect(message(complete + "\n[shortcuts]\ntoggle = \"cmd+escape\"\n")
            == "[shortcuts] toggle: \"escape\" is not a key that can be used")
        #expect(message(complete + "\n[shortcuts]\ntoggle = 5\n")
            == "[shortcuts] toggle must be text such as \"ctrl+opt+cmd+l\"")
    }

    @Test("the starter file's example shortcut works once uncommented")
    func starterShortcut() throws {
        let text = ConfigFile.starter.replacingOccurrences(of: "# [[lights]]", with: "[[lights]]")
            .replacingOccurrences(of: "# name =", with: "name =")
            .replacingOccurrences(of: "# host =", with: "host =")
            .replacingOccurrences(of: "# [shortcuts]", with: "[shortcuts]")
            .replacingOccurrences(of: "# toggle =", with: "toggle =")
        #expect(try ConfigFile.parse(text).shortcuts.map(\.command) == [.toggle])
    }

    @Test("the starter file is valid TOML that still needs its lights filled in")
    func starter() {
        #expect(message(ConfigFile.starter) == "no lights are configured")
    }

    @Test("the starter file works once its example lights are uncommented")
    func starterUncommented() throws {
        let text = ConfigFile.starter.replacingOccurrences(of: "# [[lights]]", with: "[[lights]]")
            .replacingOccurrences(of: "# name =", with: "name =")
            .replacingOccurrences(of: "# host =", with: "host =")
        let config = try ConfigFile.parse(text)
        #expect(config.lights.map(\.name) == ["left", "right"])
        #expect(config.brightness.defaultValue == 23)
        #expect(config.temperature.values == [3000, 4000])
    }

    @Test("loading a missing file writes the starter and reports where")
    func loadWritesStarter() throws {
        let file = FileManager.default.temporaryDirectory
            .appendingPathComponent("keylight-tests-\(UUID().uuidString)/keylight/config.toml")
        #expect(throws: ConfigFile.Problem.starterWritten(file)) { try ConfigFile(file: file).load() }
        #expect(try String(contentsOf: file, encoding: .utf8) == ConfigFile.starter)
    }

    @Test("loading never overwrites an existing file")
    func loadKeepsExisting() throws {
        let file = FileManager.default.temporaryDirectory
            .appendingPathComponent("keylight-tests-\(UUID().uuidString)/config.toml")
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try complete.write(to: file, atomically: true, encoding: .utf8)
        #expect(try ConfigFile(file: file).load().lights.count == 2)
    }
}
