// ABOUTME: What the menubar shows, derived from the desired state and the
// ABOUTME: last answers from the lights: icon, level choices, and status lines.

struct MenuModel: Equatable, Sendable {
    enum Icon: Equatable, Sendable {
        case on(brightness: Int, kelvin: Int)
        case off
        /// A command or a drift correction is in flight.
        case applying
        /// At least one light is not answering.
        case unreachable
    }

    struct Choice: Equatable, Sendable {
        let value: Int
        let title: String
        let isCurrent: Bool
    }

    let icon: Icon
    let isOn: Bool
    let brightness: [Choice]
    let temperature: [Choice]
    let lights: [String]
    let configError: String?

    /// `lights` is empty until the lights have been asked for the first time.
    init(config: RigConfig, desired: DesiredState, lights: [LightStatus], applying: Bool, configError: String?) {
        if applying {
            icon = .applying
        } else if lights.contains(where: { $0.setting == nil }) {
            icon = .unreachable
        } else {
            icon = desired.on ? .on(brightness: desired.brightness, kelvin: desired.kelvin) : .off
        }
        isOn = desired.on
        brightness = Self.choices(config.brightness, current: desired.brightness, unit: "%")
        temperature = Self.choices(config.temperature, current: desired.kelvin, unit: "K")
        self.lights = Array(RigStatus(desired: desired, lights: lights).lines.dropFirst())
        self.configError = configError
    }

    /// The levels, plus the current value in position when it is not one of them.
    private static func choices(_ levels: Levels, current: Int, unit: String) -> [Choice] {
        Set(levels.values + [current]).sorted().map {
            Choice(value: $0, title: "\($0)\(unit)", isCurrent: $0 == current)
        }
    }
}
