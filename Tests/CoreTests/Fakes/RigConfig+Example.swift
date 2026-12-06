// ABOUTME: A valid two-light rig configuration shared by tests.
// ABOUTME: Addresses are from the documentation range and reach nothing.

extension RigConfig {
    static var example: RigConfig {
        // swiftlint:disable:next force_try
        try! RigConfig(
            lights: [LightConfig(name: "left", host: "192.0.2.1"), LightConfig(name: "right", host: "192.0.2.2")],
            brightness: Levels(values: [7, 23, 50, 100], defaultValue: 23),
            temperature: Levels(values: [3000, 4000], defaultValue: 3000)
        )
    }
}
