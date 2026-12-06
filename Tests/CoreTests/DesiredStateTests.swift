// ABOUTME: Tests for how commands change the desired state:
// ABOUTME: on/off, exact values, stepping through levels, and reset.

import Testing

@Suite("DesiredState")
struct DesiredStateTests {
    let config = RigConfig.example
    let usual = DesiredState(on: true, brightness: 23, kelvin: 3000)

    @Test("the initial state is on at the defaults")
    func initial() {
        #expect(DesiredState.initial(config) == usual)
    }

    @Test("off keeps brightness and temperature")
    func off() {
        #expect(usual.applying(.off, config) == DesiredState(on: false, brightness: 23, kelvin: 3000))
    }

    @Test("toggle flips on and off")
    func toggle() {
        let off = usual.applying(.toggle, config)
        #expect(off.on == false)
        #expect(off.applying(.toggle, config) == usual)
    }

    @Test("setting brightness while off turns the rig on")
    func brightnessTurnsOn() {
        let off = usual.applying(.off, config)
        #expect(off.applying(.brightness(100), config) == DesiredState(on: true, brightness: 100, kelvin: 3000))
    }

    @Test("setting temperature while off turns the rig on")
    func temperatureTurnsOn() {
        let off = usual.applying(.off, config)
        #expect(off.applying(.temperature(4000), config) == DesiredState(on: true, brightness: 23, kelvin: 4000))
    }

    @Test("brightness accepts a value that is not a level")
    func offLevelBrightness() {
        #expect(usual.applying(.brightness(40), config).brightness == 40)
    }

    @Test("brightness is clamped to what a light supports")
    func brightnessClamped() {
        #expect(usual.applying(.brightness(150), config).brightness == 100)
        #expect(usual.applying(.brightness(-5), config).brightness == 0)
    }

    @Test("temperature is clamped to what a light supports")
    func temperatureClamped() {
        #expect(usual.applying(.temperature(1000), config).kelvin == 2900)
        #expect(usual.applying(.temperature(9000), config).kelvin == 7000)
    }

    @Test("brighter and dimmer step through the brightness levels")
    func brightnessSteps() {
        let forty = usual.applying(.brightness(40), config)
        #expect(forty.applying(.brighter, config).brightness == 50)
        #expect(forty.applying(.dimmer, config).brightness == 23)
    }

    @Test("warmer lowers the Kelvin and cooler raises it")
    func temperatureSteps() {
        #expect(usual.applying(.cooler, config).kelvin == 4000)
        #expect(usual.applying(.cooler, config).applying(.warmer, config).kelvin == 3000)
        #expect(usual.applying(.warmer, config).kelvin == 3000)
    }

    @Test("stepping while off turns the rig on")
    func steppingTurnsOn() {
        #expect(usual.applying(.off, config).applying(.brighter, config).on)
    }

    @Test("reset returns to on at the defaults")
    func reset() {
        let changed = DesiredState(on: false, brightness: 100, kelvin: 4000)
        #expect(changed.applying(.reset, config) == usual)
    }
}
