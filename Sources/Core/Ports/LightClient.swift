// ABOUTME: Port for talking to one light: read what it stores, or write a
// ABOUTME: complete setting. Every call throws when the light does not answer.

protocol LightClient: Sendable {
    func read(_ light: LightConfig) async throws -> LightSetting

    /// Writes the complete setting and returns what the light now stores.
    func write(_ setting: LightSetting, to light: LightConfig) async throws -> LightSetting

    /// The light's Wi-Fi signal strength in dBm. Closer to zero is stronger.
    func wifiSignal(_ light: LightConfig) async throws -> Int

    /// Makes `setting`'s brightness and temperature the values the light starts with after losing power.
    func writePowerOn(_ setting: LightSetting, to light: LightConfig) async throws
}
