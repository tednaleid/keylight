// ABOUTME: Tests for the rig: applying commands to every light, coping with
// ABOUTME: unreachable lights and concurrent changes, and correcting drift.

import Testing

@Suite("Rig")
struct RigTests {
    let config = RigConfig.example
    let usual = DesiredState(on: true, brightness: 23, kelvin: 3000)
    let lights = FakeLightClient()

    init() {
        lights.set("left", to: usual.lightSetting)
        lights.set("right", to: usual.lightSetting)
    }

    private func rig(_ store: InMemoryDesiredStateStore) -> Rig {
        Rig(config: config, lights: lights, store: store)
    }

    @Test("a command stores the new desired state and writes it to every light")
    func commandReachesEveryLight() async throws {
        let store = InMemoryDesiredStateStore(usual)
        let report = try await rig(store).perform(.brightness(100))

        let bright = DesiredState(on: true, brightness: 100, kelvin: 3000)
        #expect(try store.load() == bright)
        #expect(lights.setting(of: "left") == bright.lightSetting)
        #expect(lights.setting(of: "right") == bright.lightSetting)
        #expect(report.desired == bright)
        #expect(report.lights == [
            LightReport(name: "left", outcome: .applied),
            LightReport(name: "right", outcome: .applied)
        ])
        #expect(report.allAnswered)
    }

    @Test("with nothing stored, a command starts from the defaults")
    func commandWithoutStoredState() async throws {
        let store = InMemoryDesiredStateStore()
        let report = try await rig(store).perform(.off)
        #expect(report.desired == DesiredState(on: false, brightness: 23, kelvin: 3000))
    }

    @Test("an unreachable light does not stop the others")
    func unreachableLight() async throws {
        lights.makeUnreachable("left")
        let store = InMemoryDesiredStateStore(usual)
        let report = try await rig(store).perform(.brightness(50))

        #expect(lights.setting(of: "right")?.brightness == 50)
        #expect(report.lights == [
            LightReport(name: "left", outcome: .unreachable),
            LightReport(name: "right", outcome: .applied)
        ])
        #expect(!report.allAnswered)
    }

    @Test("a change that lands in the store while applying is applied too")
    func concurrentChange() async throws {
        let store = InMemoryDesiredStateStore(usual)
        let config = config
        lights.afterNextWrite {
            _ = try? store.update { ($0 ?? .initial(config)).applying(.temperature(4000), config) }
        }
        let report = try await rig(store).perform(.brightness(100))

        let both = DesiredState(on: true, brightness: 100, kelvin: 4000)
        #expect(report.desired == both)
        #expect(lights.setting(of: "left") == both.lightSetting)
        #expect(lights.setting(of: "right") == both.lightSetting)
    }

    @Test("correcting drift leaves matching lights alone")
    func noDrift() async throws {
        let report = try await rig(InMemoryDesiredStateStore(usual)).correctDrift()
        #expect(lights.writes.isEmpty)
        #expect(report.lights.map(\.outcome) == [.matched, .matched])
    }

    @Test("correcting drift rewrites only the light that drifted")
    func drift() async throws {
        lights.set("right", to: LightSetting(on: true, brightness: 20, mireds: 213))
        let report = try await rig(InMemoryDesiredStateStore(usual)).correctDrift()

        #expect(lights.writes == [FakeLightClient.Write(light: "right", setting: usual.lightSetting)])
        #expect(report.lights.map(\.outcome) == [.matched, .applied])
    }

    @Test("lights that agree with each other are still corrected, never adopted")
    func neverAdopted() async throws {
        let powerOn = LightSetting(on: true, brightness: 20, mireds: 213)
        lights.set("left", to: powerOn)
        lights.set("right", to: powerOn)
        let store = InMemoryDesiredStateStore(usual)
        _ = try await rig(store).correctDrift()

        #expect(try store.load() == usual)
        #expect(lights.setting(of: "left") == usual.lightSetting)
        #expect(lights.setting(of: "right") == usual.lightSetting)
    }

    @Test("correcting drift with nothing stored uses the defaults and stores nothing")
    func driftWithoutStoredState() async throws {
        lights.set("left", to: LightSetting(on: false, brightness: 23, mireds: 333))
        let store = InMemoryDesiredStateStore()
        let report = try await rig(store).correctDrift()

        #expect(report.desired == usual)
        #expect(lights.setting(of: "left") == usual.lightSetting)
        #expect(try store.load() == nil)
    }

    @Test("correcting drift reports an unreachable light")
    func driftUnreachable() async throws {
        lights.makeUnreachable("right")
        let report = try await rig(InMemoryDesiredStateStore(usual)).correctDrift()
        #expect(report.lights.map(\.outcome) == [.matched, .unreachable])
    }

    @Test("status reports the desired state and what each light stores")
    func status() async throws {
        lights.set("right", to: LightSetting(on: true, brightness: 20, mireds: 213))
        let status = try await rig(InMemoryDesiredStateStore(usual)).status()

        #expect(status.desired == usual)
        #expect(status.lights == [
            LightStatus(name: "left", setting: usual.lightSetting, wifiSignal: -30),
            LightStatus(name: "right", setting: LightSetting(on: true, brightness: 20, mireds: 213), wifiSignal: -30)
        ])
        #expect(status.hasDrift)
        #expect(lights.writes.isEmpty)
    }

    @Test("status shows an unreachable light with nothing stored")
    func statusUnreachable() async throws {
        lights.makeUnreachable("left")
        let status = try await rig(InMemoryDesiredStateStore(usual)).status()
        #expect(status.lights[0] == LightStatus(name: "left", setting: nil, wifiSignal: nil))
        #expect(!status.allAnswered)
        #expect(!status.hasDrift)
    }

    @Test("the default becomes every light's power-on setting, whatever the desired state is")
    func powerOnDefault() async throws {
        lights.makeUnreachable("right")
        let store = InMemoryDesiredStateStore(DesiredState(on: false, brightness: 100, kelvin: 4000))
        let report = await rig(store).writePowerOnDefault()

        #expect(lights.powerOnSetting(of: "left") == usual.lightSetting)
        #expect(report.lights.map(\.outcome) == [.applied, .unreachable])
    }
}
