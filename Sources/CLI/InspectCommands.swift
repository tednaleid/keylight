// ABOUTME: The subcommands that report on the rig or its setup: status,
// ABOUTME: power-on-default, and config path and check.

import ArgumentParser
import Foundation

struct Status: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Show the desired state and what each light stores. Changes nothing."
    )
    @Flag(help: "Print JSON.") var json = false

    func run() async throws {
        let status = try await LiveRig.load().status()
        if json {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            print(String(bytes: try encoder.encode(StatusJSON(status)), encoding: .utf8) ?? "")
        } else {
            status.lines.forEach { print($0) }
        }
        guard status.allAnswered else { throw ExitCode(Exit.lightUnreachable.rawValue) }
    }
}

private struct StatusJSON: Encodable {
    struct Light: Encodable {
        let name: String
        let reachable: Bool
        let on: Bool?
        let brightness: Int?
        let kelvin: Int?
        let wifiSignal: Int?
        let drifted: Bool?
    }

    let desired: DesiredState
    let lights: [Light]

    init(_ status: RigStatus) {
        desired = status.desired
        lights = status.lights.map { light in
            Light(
                name: light.name,
                reachable: light.setting != nil,
                on: light.setting?.on,
                brightness: light.setting?.brightness,
                kelvin: light.setting?.kelvin,
                wifiSignal: light.wifiSignal,
                drifted: light.setting.map { $0 != status.desired.lightSetting }
            )
        }
    }
}

struct PowerOnDefault: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "power-on-default",
        abstract: "Make the default each light's setting after it loses power."
    )

    func run() async throws {
        let report = await (try LiveRig.load()).writePowerOnDefault()
        print("power-on set to \(report.desired.summary)")
        guard report.allAnswered else {
            printError("keylight: no answer from \(report.unreachable.joined(separator: ", "))")
            throw ExitCode(Exit.lightUnreachable.rawValue)
        }
    }
}

struct Config: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Show or check the config file.",
        subcommands: [Path.self, Check.self]
    )

    struct Path: ParsableCommand {
        static let configuration = CommandConfiguration(abstract: "Print the path of the config file.")

        func run() {
            print(KeylightPaths().config.path)
        }
    }

    struct Check: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            abstract: "Validate the config file and ask each light whether it answers."
        )

        func run() async throws {
            let status = try await LiveRig.load().status()
            print("config ok: \(KeylightPaths().config.path)")
            status.lines.dropFirst().forEach { print($0) }
            guard status.allAnswered else { throw ExitCode(Exit.lightUnreachable.rawValue) }
        }
    }
}
