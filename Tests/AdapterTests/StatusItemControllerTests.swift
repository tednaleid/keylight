// ABOUTME: Tests for the menubar menu built from a menu model: its items,
// ABOUTME: which are marked, and that every icon symbol exists.

import AppKit
import Testing

@MainActor
@Suite("StatusItemController")
struct StatusItemControllerTests {
    let model = MenuModel(
        config: .example,
        desired: DesiredState(on: true, brightness: 40, kelvin: 3000),
        lights: [
            LightStatus(name: "left", setting: LightSetting(on: true, brightness: 40, mireds: 333), wifiSignal: -30),
            LightStatus(name: "right", setting: nil, wifiSignal: nil)
        ],
        applying: false,
        configError: "line 2: expected a value"
    )

    private func titles(_ items: [NSMenuItem]) -> [String] {
        items.map { $0.isSeparatorItem ? "---" : $0.title }
    }

    @Test("the menu lists on/off, both sets of choices, reset, the lights, and the app items")
    func items() {
        let items = StatusItemController.items(for: model, launchesAtLogin: true)
        #expect(titles(items) == [
            "On", "Off", "---",
            "7%", "23%", "40%", "50%", "100%", "---",
            "3000K", "4000K", "---",
            "Reset to Default", "---",
            "left: on, 40%, 3000K, signal -30 dBm", "right: unreachable",
            "Config problem: line 2: expected a value", "---",
            "Open Config File", "Launch at Login", "Quit Keylight"
        ])
    }

    @Test("the current choices and settings are checked")
    func checked() {
        let items = StatusItemController.items(for: model, launchesAtLogin: true)
        let checked = items.filter { $0.state == .on }.map(\.title)
        #expect(checked == ["On", "40%", "3000K", "Launch at Login"])
    }

    @Test("status lines cannot be clicked")
    func statusLinesDisabled() {
        let items = StatusItemController.items(for: model, launchesAtLogin: false)
        let line = items.first { $0.title == "right: unreachable" }
        #expect(line?.isEnabled == false)
    }

    @Test("without a usable config the menu shows the problem and the app items")
    func unconfigured() {
        let items = StatusItemController.items(forProblem: "no lights are configured", launchesAtLogin: false)
        #expect(titles(items) == [
            "Config problem: no lights are configured", "---",
            "Open Config File", "Launch at Login", "Quit Keylight"
        ])
    }

    @Test("every icon state has a symbol that exists")
    func symbols() {
        for icon in [MenuModel.Icon.on(brightness: 23, kelvin: 3000), .off, .applying, .unreachable] {
            #expect(StatusItemController.image(for: icon) != nil)
        }
    }

    @Test("the on icon keeps its own color and the others follow the menubar")
    func template() {
        #expect(StatusItemController.image(for: .on(brightness: 23, kelvin: 3000))?.isTemplate == false)
        for icon in [MenuModel.Icon.off, .applying, .unreachable] {
            #expect(StatusItemController.image(for: icon)?.isTemplate == true)
        }
    }
}
