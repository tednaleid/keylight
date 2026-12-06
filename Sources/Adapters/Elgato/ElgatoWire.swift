// ABOUTME: The JSON an Elgato Key Light speaks over HTTP: bodies for writes
// ABOUTME: and decoding of the light's answers.

import Foundation

enum ElgatoWire {
    struct Malformed: Error {}

    private struct Lights: Codable {
        struct Light: Codable {
            var on: Int
            var brightness: Int
            var temperature: Int
        }

        var numberOfLights: Int
        var lights: [Light]
    }

    private struct AccessoryInfo: Decodable {
        struct WiFi: Decodable {
            var rssi: Int
        }

        var wifi: WiFi

        enum CodingKeys: String, CodingKey {
            case wifi = "wifi-info"
        }
    }

    /// The body of a write. A light does not reject bad values, so they are clamped here.
    static func body(for setting: LightSetting) throws -> Data {
        let light = Lights.Light(
            on: setting.on ? 1 : 0,
            brightness: setting.brightness.clamped(to: LightSetting.brightnessRange),
            temperature: setting.mireds.clamped(to: LightSetting.miredsRange)
        )
        return try JSONEncoder().encode(Lights(numberOfLights: 1, lights: [light]))
    }

    static func setting(from data: Data) throws -> LightSetting {
        guard let light = try JSONDecoder().decode(Lights.self, from: data).lights.first else { throw Malformed() }
        return LightSetting(on: light.on != 0, brightness: light.brightness, mireds: light.temperature)
    }

    static func wifiSignal(from data: Data) throws -> Int {
        try JSONDecoder().decode(AccessoryInfo.self, from: data).wifi.rssi
    }

    /// The light's current settings with only the power-on brightness and temperature replaced.
    static func settingsBody(from current: Data, powerOn: LightSetting) throws -> Data {
        guard var settings = try JSONSerialization.jsonObject(with: current) as? [String: Any] else {
            throw Malformed()
        }
        settings["powerOnBrightness"] = powerOn.brightness.clamped(to: LightSetting.brightnessRange)
        settings["powerOnTemperature"] = powerOn.mireds.clamped(to: LightSetting.miredsRange)
        return try JSONSerialization.data(withJSONObject: settings)
    }
}
