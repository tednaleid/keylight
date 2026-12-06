// ABOUTME: Plain text for people: a one-line summary of a state and the
// ABOUTME: lines of a status listing. Temperatures are always in Kelvin.

extension DesiredState {
    var summary: String {
        "\(on ? "on" : "off"), \(brightness)%, \(kelvin)K"
    }
}

extension LightSetting {
    var summary: String {
        "\(on ? "on" : "off"), \(brightness)%, \(kelvin)K"
    }
}

extension RigStatus {
    var lines: [String] {
        ["desired: \(desired.summary)"] + lights.map { light in
            guard let setting = light.setting else { return "\(light.name): unreachable" }
            let signal = light.wifiSignal.map { ", signal \($0) dBm" } ?? ""
            let drift = setting == desired.lightSetting ? "" : ", drifted"
            return "\(light.name): \(setting.summary)\(signal)\(drift)"
        }
    }
}

extension RigReport {
    /// The names of the lights that did not answer.
    var unreachable: [String] {
        lights.filter { $0.outcome == .unreachable }.map(\.name)
    }
}
