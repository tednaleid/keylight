// ABOUTME: The configured lights and the brightness and temperature levels
// ABOUTME: offered for them, with the rules a configuration must satisfy.

struct LightConfig: Equatable, Sendable {
    static let defaultPort = 9123

    let name: String
    let host: String
    var port: Int = LightConfig.defaultPort
}

struct RigConfig: Equatable, Sendable {
    static let maxLevels = 5

    enum Problem: Error, Equatable, CustomStringConvertible {
        case noLights
        case duplicateLightName(String)
        case levelCount(String)
        case defaultNotALevel(String)
        case levelOutOfRange(String, Int)
        case duplicateShortcut(String)

        var description: String {
            switch self {
            case .noLights: "no lights are configured"
            case let .duplicateLightName(name): "more than one light is named \"\(name)\""
            case let .levelCount(section): "[\(section)] needs between 1 and \(RigConfig.maxLevels) levels"
            case let .defaultNotALevel(section): "the [\(section)] default must be one of its levels"
            case let .levelOutOfRange(section, value): "[\(section)] level \(value) is outside what a light supports"
            case let .duplicateShortcut(shortcut): "the shortcut \(shortcut) is used for more than one command"
            }
        }
    }

    let lights: [LightConfig]
    let brightness: Levels
    let temperature: Levels
    let shortcuts: [ShortcutBinding]

    init(
        lights: [LightConfig], brightness: Levels, temperature: Levels, shortcuts: [ShortcutBinding] = []
    ) throws {
        guard !lights.isEmpty else { throw Problem.noLights }
        var names = Set<String>()
        for light in lights where !names.insert(light.name).inserted {
            throw Problem.duplicateLightName(light.name)
        }
        try Self.check(brightness, named: "brightness", in: LightSetting.brightnessRange)
        try Self.check(temperature, named: "temperature", in: LightSetting.kelvinRange)
        var used = Set<Shortcut>()
        for binding in shortcuts where !used.insert(binding.shortcut).inserted {
            throw Problem.duplicateShortcut("\(binding.shortcut)")
        }
        self.lights = lights
        self.brightness = brightness
        self.temperature = temperature
        self.shortcuts = shortcuts
    }

    private static func check(_ levels: Levels, named name: String, in range: ClosedRange<Int>) throws {
        guard (1...maxLevels).contains(levels.values.count) else { throw Problem.levelCount(name) }
        if let bad = levels.values.first(where: { !range.contains($0) }) {
            throw Problem.levelOutOfRange(name, bad)
        }
        guard levels.values.contains(levels.defaultValue) else { throw Problem.defaultNotALevel(name) }
    }
}
