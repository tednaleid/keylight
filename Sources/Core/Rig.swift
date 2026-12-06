// ABOUTME: All configured lights, controlled as one. Applies commands by
// ABOUTME: changing the desired state, and corrects lights that drift from it.

enum LightOutcome: Equatable, Sendable {
    /// The light already stored the desired setting.
    case matched
    /// The desired setting was written to the light.
    case applied
    /// The light did not answer.
    case unreachable
}

struct LightReport: Equatable, Sendable {
    let name: String
    let outcome: LightOutcome
}

struct RigReport: Equatable, Sendable {
    let desired: DesiredState
    let lights: [LightReport]

    var allAnswered: Bool {
        lights.allSatisfy { $0.outcome != .unreachable }
    }
}

struct LightStatus: Equatable, Sendable {
    let name: String
    /// What the light stores, or nil when it did not answer.
    let setting: LightSetting?
    /// Wi-Fi signal strength in dBm, or nil when the light did not answer.
    let wifiSignal: Int?
}

struct RigStatus: Equatable, Sendable {
    let desired: DesiredState
    let lights: [LightStatus]

    var allAnswered: Bool {
        lights.allSatisfy { $0.setting != nil }
    }

    /// Whether a light that answered stores something other than the desired state.
    var hasDrift: Bool {
        lights.contains { $0.setting != nil && $0.setting != desired.lightSetting }
    }
}

struct Rig: Sendable {
    /// How many times a command re-applies when the stored state keeps changing under it.
    private static let maxApplyRounds = 5

    let config: RigConfig
    let lights: any LightClient
    let store: any DesiredStateStore

    /// Changes the desired state and writes it to every light. If another
    /// writer changes the stored state meanwhile, the newer state is written too.
    func perform(_ command: Command) async throws -> RigReport {
        var desired = try store.update { ($0 ?? .initial(config)).applying(command, config) }
        var report = await writeToAll(desired)
        for _ in 1..<Self.maxApplyRounds {
            guard let stored = try store.load(), stored != desired else { break }
            desired = stored
            report = await writeToAll(desired)
        }
        return report
    }

    /// Reads every light and rewrites those that differ from the desired state.
    /// The lights' own state is never adopted.
    func correctDrift() async throws -> RigReport {
        let desired = try store.load() ?? .initial(config)
        let setting = desired.lightSetting
        return await report(desired) { light in
            guard try await lights.read(light) != setting else { return .matched }
            _ = try await lights.write(setting, to: light)
            return .applied
        }
    }

    /// The desired state beside what each light stores now. Changes nothing.
    func status() async throws -> RigStatus {
        let desired = try store.load() ?? .initial(config)
        let answers = await eachLight { light in
            async let setting = lights.read(light)
            async let signal = lights.wifiSignal(light)
            return (try await setting, try await signal)
        }
        let statuses = zip(config.lights, answers).map {
            LightStatus(name: $0.name, setting: $1?.0, wifiSignal: $1?.1)
        }
        return RigStatus(desired: desired, lights: statuses)
    }

    /// Makes the default every light's setting after losing power.
    func writePowerOnDefault() async -> RigReport {
        let initial = DesiredState.initial(config)
        return await report(initial) { light in
            try await lights.writePowerOn(initial.lightSetting, to: light)
            return .applied
        }
    }

    private func writeToAll(_ desired: DesiredState) async -> RigReport {
        let setting = desired.lightSetting
        return await report(desired) { light in
            _ = try await lights.write(setting, to: light)
            return .applied
        }
    }

    /// A light whose action throws is reported as unreachable.
    private func report(
        _ desired: DesiredState,
        _ action: @escaping @Sendable (LightConfig) async throws -> LightOutcome
    ) async -> RigReport {
        let outcomes = await eachLight(action)
        let reports = zip(config.lights, outcomes).map { LightReport(name: $0.name, outcome: $1 ?? .unreachable) }
        return RigReport(desired: desired, lights: reports)
    }

    /// Runs `action` against every light at once. The results are in config order, nil where the action threw.
    private func eachLight<T: Sendable>(
        _ action: @escaping @Sendable (LightConfig) async throws -> T
    ) async -> [T?] {
        await withTaskGroup(of: (Int, T?).self) { group in
            for (index, light) in config.lights.enumerated() {
                group.addTask {
                    (index, try? await action(light))
                }
            }
            var results = [T?](repeating: nil, count: config.lights.count)
            for await (index, result) in group {
                results[index] = result
            }
            return results
        }
    }
}
