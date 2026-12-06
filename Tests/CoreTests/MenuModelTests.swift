// ABOUTME: Tests for what the menubar shows: the icon state, the level
// ABOUTME: choices with the current one marked, and a line per light.

import Testing

@Suite("MenuModel")
struct MenuModelTests {
    let config = RigConfig.example
    let usual = DesiredState(on: true, brightness: 23, kelvin: 3000)

    private func matching(_ desired: DesiredState) -> [LightStatus] {
        ["left", "right"].map { LightStatus(name: $0, setting: desired.lightSetting, wifiSignal: -30) }
    }

    private func model(
        _ desired: DesiredState, lights: [LightStatus]? = nil, applying: Bool = false, configError: String? = nil
    ) -> MenuModel {
        MenuModel(
            config: config, desired: desired, lights: lights ?? matching(desired),
            applying: applying, configError: configError
        )
    }

    @Test("the icon is on or off when every light matches the desired state")
    func iconOnOff() {
        #expect(model(usual).icon == .on(brightness: 23, kelvin: 3000))
        #expect(model(DesiredState(on: false, brightness: 23, kelvin: 3000)).icon == .off)
    }

    @Test("the icon shows applying while a change is in flight")
    func iconApplying() {
        #expect(model(usual, applying: true).icon == .applying)
    }

    @Test("the icon shows unreachable when a light does not answer")
    func iconUnreachable() {
        let lights = [matching(usual)[0], LightStatus(name: "right", setting: nil, wifiSignal: nil)]
        #expect(model(usual, lights: lights).icon == .unreachable)
        #expect(model(usual, lights: lights, applying: true).icon == .applying)
    }

    @Test("before the lights have been asked, the icon follows the desired state")
    func iconBeforeFirstPoll() {
        #expect(model(usual, lights: []).icon == .on(brightness: 23, kelvin: 3000))
    }

    @Test("the brightness choices are the levels with the current one marked")
    func brightnessChoices() {
        #expect(model(usual).brightness == [
            MenuModel.Choice(value: 7, title: "7%", isCurrent: false),
            MenuModel.Choice(value: 23, title: "23%", isCurrent: true),
            MenuModel.Choice(value: 50, title: "50%", isCurrent: false),
            MenuModel.Choice(value: 100, title: "100%", isCurrent: false)
        ])
    }

    @Test("a brightness that is not a level appears in position, marked")
    func offLevelBrightness() {
        let choices = model(DesiredState(on: true, brightness: 40, kelvin: 3000)).brightness
        #expect(choices.map(\.value) == [7, 23, 40, 50, 100])
        #expect(choices.filter(\.isCurrent).map(\.title) == ["40%"])
    }

    @Test("the temperature choices are in Kelvin, off-level values included")
    func temperatureChoices() {
        let choices = model(DesiredState(on: true, brightness: 23, kelvin: 3500)).temperature
        #expect(choices.map(\.title) == ["3000K", "3500K", "4000K"])
        #expect(choices.filter(\.isCurrent).map(\.value) == [3500])
    }

    @Test("there is a line per light, and the config error when there is one")
    func lightLines() {
        let lights = [matching(usual)[0], LightStatus(name: "right", setting: nil, wifiSignal: nil)]
        let menu = model(usual, lights: lights, configError: "line 2: expected a value")
        #expect(menu.lights == ["left: on, 23%, 3000K, signal -30 dBm", "right: unreachable"])
        #expect(menu.configError == "line 2: expected a value")
    }
}
