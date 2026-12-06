// ABOUTME: Tests for the plain text shown to a person: a one-line summary
// ABOUTME: of a state and a line per light for status.

import Testing

@Suite("StatusText")
struct StatusTextTests {
    let usual = DesiredState(on: true, brightness: 23, kelvin: 3000)

    @Test("a desired state reads as on or off, percent, and Kelvin")
    func summary() {
        #expect(usual.summary == "on, 23%, 3000K")
        #expect(DesiredState(on: false, brightness: 100, kelvin: 4000).summary == "off, 100%, 4000K")
    }

    @Test("status has a line for the desired state and one per light")
    func statusLines() {
        let status = RigStatus(desired: usual, lights: [
            LightStatus(name: "left", setting: usual.lightSetting, wifiSignal: -20),
            LightStatus(name: "right", setting: LightSetting(on: true, brightness: 20, mireds: 213), wifiSignal: -30),
            LightStatus(name: "spare", setting: nil, wifiSignal: nil)
        ])
        #expect(status.lines == [
            "desired: on, 23%, 3000K",
            "left: on, 23%, 3000K, signal -20 dBm",
            "right: on, 20%, 4700K, signal -30 dBm, drifted",
            "spare: unreachable"
        ])
    }

    @Test("a report names the lights that did not answer")
    func unreachableNames() {
        let report = RigReport(desired: usual, lights: [
            LightReport(name: "left", outcome: .unreachable),
            LightReport(name: "right", outcome: .applied)
        ])
        #expect(report.unreachable == ["left"])
    }
}
