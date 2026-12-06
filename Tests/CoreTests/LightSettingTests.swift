// ABOUTME: Tests for converting a desired state into the values a light
// ABOUTME: stores: on/off, brightness percent, and temperature in mireds.

import Testing

@Suite("LightSetting")
struct LightSettingTests {
    @Test("Kelvin converts to rounded mireds")
    func mireds() {
        #expect(DesiredState(on: true, brightness: 23, kelvin: 3000).lightSetting
            == LightSetting(on: true, brightness: 23, mireds: 333))
        #expect(DesiredState(on: true, brightness: 23, kelvin: 4000).lightSetting.mireds == 250)
    }

    @Test("mireds stay inside the range a light supports")
    func miredsClamped() {
        #expect(DesiredState(on: true, brightness: 23, kelvin: 2900).lightSetting.mireds == 344)
        #expect(DesiredState(on: true, brightness: 23, kelvin: 7000).lightSetting.mireds == 143)
    }

    @Test("mireds convert back to Kelvin rounded to the nearest 50")
    func kelvin() {
        #expect(LightSetting(on: true, brightness: 23, mireds: 333).kelvin == 3000)
        #expect(LightSetting(on: true, brightness: 23, mireds: 213).kelvin == 4700)
    }
}
