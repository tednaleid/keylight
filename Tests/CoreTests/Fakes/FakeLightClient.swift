// ABOUTME: An in-memory stand-in for real lights. Each light holds a setting,
// ABOUTME: can be made unreachable, and records every write it receives.

import Foundation

final class FakeLightClient: LightClient, @unchecked Sendable {
    struct Unreachable: Error {}
    struct Write: Equatable {
        let light: String
        let setting: LightSetting
    }

    private let lock = NSLock()
    private var settings: [String: LightSetting] = [:]
    private var unreachable: Set<String> = []
    private var recorded: [Write] = []
    private var powerOn: [String: LightSetting] = [:]
    private var afterFirstWrite: (@Sendable () -> Void)?

    var writes: [Write] { lock.withLock { recorded } }

    func set(_ light: String, to setting: LightSetting) {
        lock.withLock { settings[light] = setting }
    }

    func setting(of light: String) -> LightSetting? {
        lock.withLock { settings[light] }
    }

    func powerOnSetting(of light: String) -> LightSetting? {
        lock.withLock { powerOn[light] }
    }

    func makeUnreachable(_ light: String) {
        lock.withLock { _ = unreachable.insert(light) }
    }

    /// Runs `action` once, right after the next write lands.
    func afterNextWrite(_ action: @escaping @Sendable () -> Void) {
        lock.withLock { afterFirstWrite = action }
    }

    func read(_ light: LightConfig) async throws -> LightSetting {
        try lock.withLock {
            guard !unreachable.contains(light.name), let setting = settings[light.name] else { throw Unreachable() }
            return setting
        }
    }

    func write(_ setting: LightSetting, to light: LightConfig) async throws -> LightSetting {
        let action: (@Sendable () -> Void)? = try lock.withLock {
            guard !unreachable.contains(light.name) else { throw Unreachable() }
            settings[light.name] = setting
            recorded.append(Write(light: light.name, setting: setting))
            defer { afterFirstWrite = nil }
            return afterFirstWrite
        }
        action?()
        return setting
    }

    func wifiSignal(_ light: LightConfig) async throws -> Int {
        try lock.withLock {
            guard !unreachable.contains(light.name) else { throw Unreachable() }
            return -30
        }
    }

    func writePowerOn(_ setting: LightSetting, to light: LightConfig) async throws {
        try lock.withLock {
            guard !unreachable.contains(light.name) else { throw Unreachable() }
            powerOn[light.name] = setting
        }
    }
}
