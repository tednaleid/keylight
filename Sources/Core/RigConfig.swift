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

        var description: String {
            switch self {
            case .noLights: "no lights are configured"
            case let .duplicateLightName(name): "more than one light is named \"\(name)\""
            case let .levelCount(section): "[\(section)] needs between 1 and \(RigConfig.maxLevels) levels"
            case let .defaultNotALevel(section): "the [\(section)] default must be one of its levels"
            case let .levelOutOfRange(section, value): "[\(section)] level \(value) is outside what a light supports"
            }
        }
    }

    let lights: [LightConfig]
    let brightness: Levels
    let temperature: Levels

    init(lights: [LightConfig], brightness: Levels, temperature: Levels) throws {
        guard !lights.isEmpty else { throw Problem.noLights }
        var names = Set<String>()
        for light in lights where !names.insert(light.name).inserted {
            throw Problem.duplicateLightName(light.name)
        }
        try Self.check(brightness, named: "brightness", in: LightSetting.brightnessRange)
        try Self.check(temperature, named: "temperature", in: LightSetting.kelvinRange)
        self.lights = lights
        self.brightness = brightness
        self.temperature = temperature
    }

    private static func check(_ levels: Levels, named name: String, in range: ClosedRange<Int>) throws {
        guard (1...maxLevels).contains(levels.values.count) else { throw Problem.levelCount(name) }
        if let bad = levels.values.first(where: { !range.contains($0) }) {
            throw Problem.levelOutOfRange(name, bad)
        }
        guard levels.values.contains(levels.defaultValue) else { throw Problem.defaultNotALevel(name) }
    }
}
