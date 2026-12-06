// ABOUTME: The on/off, brightness and temperature the rig is meant to be at,
// ABOUTME: and how each command changes it.

struct DesiredState: Equatable, Sendable, Codable {
    var on: Bool
    var brightness: Int
    var kelvin: Int

    static func initial(_ config: RigConfig) -> DesiredState {
        DesiredState(on: true, brightness: config.brightness.defaultValue, kelvin: config.temperature.defaultValue)
    }

    /// What every light should store to match this state.
    var lightSetting: LightSetting {
        let mireds = Int((1_000_000.0 / Double(kelvin)).rounded())
        return LightSetting(on: on, brightness: brightness, mireds: mireds.clamped(to: LightSetting.miredsRange))
    }

    func applying(_ command: Command, _ config: RigConfig) -> DesiredState {
        switch command {
        case .on: with(on: true)
        case .off: with(on: false)
        case .toggle: with(on: !on)
        case let .brightness(percent): with(brightness: percent)
        case .brighter: with(brightness: config.brightness.above(brightness))
        case .dimmer: with(brightness: config.brightness.below(brightness))
        case let .temperature(kelvin): with(kelvin: kelvin)
        case .cooler: with(kelvin: config.temperature.above(kelvin))
        case .warmer: with(kelvin: config.temperature.below(kelvin))
        case .reset: .initial(config)
        }
    }

    private func with(on: Bool) -> DesiredState {
        DesiredState(on: on, brightness: brightness, kelvin: kelvin)
    }

    /// Choosing a brightness or temperature also turns the rig on.
    private func with(brightness: Int? = nil, kelvin: Int? = nil) -> DesiredState {
        DesiredState(
            on: true,
            brightness: (brightness ?? self.brightness).clamped(to: LightSetting.brightnessRange),
            kelvin: (kelvin ?? self.kelvin).clamped(to: LightSetting.kelvinRange)
        )
    }
}
