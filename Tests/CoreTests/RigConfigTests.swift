// ABOUTME: Tests for the rules a rig configuration must satisfy:
// ABOUTME: at least one light, unique names, and sane levels.

import Testing

@Suite("RigConfig")
struct RigConfigTests {
    let lights = [LightConfig(name: "left", host: "192.0.2.1"), LightConfig(name: "right", host: "192.0.2.2")]
    let brightness = Levels(values: [7, 23, 50, 100], defaultValue: 23)
    let temperature = Levels(values: [3000, 4000], defaultValue: 3000)

    private func problem(_ make: @autoclosure () throws -> RigConfig) -> RigConfig.Problem? {
        do {
            _ = try make()
            return nil
        } catch {
            return error as? RigConfig.Problem
        }
    }

    @Test("a complete configuration is accepted")
    func valid() throws {
        let config = try RigConfig(lights: lights, brightness: brightness, temperature: temperature)
        #expect(config.lights.count == 2)
        #expect(config.lights[0].port == 9123)
    }

    @Test("a rig needs at least one light")
    func noLights() {
        #expect(problem(try RigConfig(lights: [], brightness: brightness, temperature: temperature)) == .noLights)
    }

    @Test("light names must be unique")
    func duplicateNames() {
        let twins = [LightConfig(name: "left", host: "192.0.2.1"), LightConfig(name: "left", host: "192.0.2.2")]
        #expect(problem(try RigConfig(lights: twins, brightness: brightness, temperature: temperature))
            == .duplicateLightName("left"))
    }

    @Test("a list of levels holds one to five entries")
    func levelCount() {
        let none = Levels(values: [], defaultValue: 23)
        let six = Levels(values: [1, 2, 3, 4, 5, 6], defaultValue: 3)
        #expect(problem(try RigConfig(lights: lights, brightness: none, temperature: temperature))
            == .levelCount("brightness"))
        #expect(problem(try RigConfig(lights: lights, brightness: six, temperature: temperature))
            == .levelCount("brightness"))
    }

    @Test("the default must be one of the levels")
    func defaultNotALevel() {
        let odd = Levels(values: [3000, 4000], defaultValue: 3500)
        #expect(problem(try RigConfig(lights: lights, brightness: brightness, temperature: odd))
            == .defaultNotALevel("temperature"))
    }

    @Test("a configuration has no shortcuts unless some are given")
    func shortcuts() throws {
        let toggle = ShortcutBinding(shortcut: try Shortcut("ctrl+opt+cmd+l"), command: .toggle)
        #expect(try RigConfig(lights: lights, brightness: brightness, temperature: temperature).shortcuts.isEmpty)
        #expect(try RigConfig(lights: lights, brightness: brightness, temperature: temperature, shortcuts: [toggle])
            .shortcuts == [toggle])
    }

    @Test("one shortcut cannot run two commands")
    func duplicateShortcut() throws {
        let shortcut = try Shortcut("ctrl+opt+cmd+l")
        let twice = [
            ShortcutBinding(shortcut: shortcut, command: .on), ShortcutBinding(shortcut: shortcut, command: .off)
        ]
        #expect(problem(
            try RigConfig(lights: lights, brightness: brightness, temperature: temperature, shortcuts: twice)
        ) == .duplicateShortcut("ctrl+opt+cmd+l"))
    }

    @Test("levels must be values a light supports")
    func outOfRange() {
        let bright = Levels(values: [23, 150], defaultValue: 23)
        let hot = Levels(values: [3000, 9000], defaultValue: 3000)
        #expect(problem(try RigConfig(lights: lights, brightness: bright, temperature: temperature))
            == .levelOutOfRange("brightness", 150))
        #expect(problem(try RigConfig(lights: lights, brightness: brightness, temperature: hot))
            == .levelOutOfRange("temperature", 9000))
    }
}
