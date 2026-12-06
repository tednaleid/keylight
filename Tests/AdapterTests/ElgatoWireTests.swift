// ABOUTME: Tests for the JSON a Key Light speaks: encoding a setting for a
// ABOUTME: write and decoding what the light answers.

import Foundation
import Testing

@Suite("ElgatoWire")
struct ElgatoWireTests {
    @Test("a setting encodes as one light with on, brightness and temperature")
    func encode() throws {
        let body = try ElgatoWire.body(for: LightSetting(on: true, brightness: 23, mireds: 333))
        let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        let lights = try #require(json["lights"] as? [[String: Int]])
        #expect(json["numberOfLights"] as? Int == 1)
        #expect(lights == [["on": 1, "brightness": 23, "temperature": 333]])
    }

    @Test("values are clamped to what a light supports before sending")
    func encodeClamps() throws {
        let body = try ElgatoWire.body(for: LightSetting(on: false, brightness: 150, mireds: 400))
        #expect(try ElgatoWire.setting(from: body) == LightSetting(on: false, brightness: 100, mireds: 344))
    }

    @Test("a light's answer decodes to a setting")
    func decode() throws {
        let answer = Data(#"{"numberOfLights":1,"lights":[{"on":0,"brightness":40,"temperature":250}]}"#.utf8)
        #expect(try ElgatoWire.setting(from: answer) == LightSetting(on: false, brightness: 40, mireds: 250))
    }

    @Test("an answer with no light in it is refused")
    func decodeEmpty() {
        let answer = Data(#"{"numberOfLights":0,"lights":[]}"#.utf8)
        #expect(throws: ElgatoWire.Malformed.self) { try ElgatoWire.setting(from: answer) }
    }

    @Test("the Wi-Fi signal is read from accessory info")
    func signal() throws {
        let info = Data(#"{"productName":"Elgato Key Light","wifi-info":{"ssid":"example","rssi":-32}}"#.utf8)
        #expect(try ElgatoWire.wifiSignal(from: info) == -32)
    }

    @Test("power-on values replace only their own fields in the settings")
    func powerOn() throws {
        let current = Data(
            #"{"powerOnBehavior":1,"powerOnBrightness":20,"powerOnTemperature":213,"switchOnDurationMs":100}"#.utf8
        )
        let usual = LightSetting(on: true, brightness: 23, mireds: 333)
        let body = try ElgatoWire.settingsBody(from: current, powerOn: usual)
        let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Int])
        #expect(json == [
            "powerOnBehavior": 1, "powerOnBrightness": 23, "powerOnTemperature": 333, "switchOnDurationMs": 100
        ])
    }
}
