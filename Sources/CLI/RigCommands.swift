// ABOUTME: The subcommands that change the rig: on, off, toggle, brightness,
// ABOUTME: temperature, stepping through levels, and reset to the default.

import ArgumentParser

protocol RigCommand: AsyncParsableCommand {
    var command: Command { get }
}

extension RigCommand {
    func run() async throws {
        try finish(try await LiveRig.load().perform(command))
    }
}

struct On: RigCommand {
    static let configuration = CommandConfiguration(abstract: "Turn the rig on.")
    var command: Command { .on }
}

struct Off: RigCommand {
    static let configuration = CommandConfiguration(abstract: "Turn the rig off.")
    var command: Command { .off }
}

struct Toggle: RigCommand {
    static let configuration = CommandConfiguration(abstract: "Turn the rig on if it is off, off if it is on.")
    var command: Command { .toggle }
}

struct Brightness: RigCommand {
    static let configuration = CommandConfiguration(abstract: "Set the brightness, 0 to 100. Turns the rig on.")
    @Argument(help: "Brightness in percent.") var percent: Int
    var command: Command { .brightness(percent) }
}

struct Brighter: RigCommand {
    static let configuration = CommandConfiguration(abstract: "Step up to the next brightness level.")
    var command: Command { .brighter }
}

struct Dimmer: RigCommand {
    static let configuration = CommandConfiguration(abstract: "Step down to the next brightness level.")
    var command: Command { .dimmer }
}

struct Temperature: RigCommand {
    static let configuration = CommandConfiguration(
        abstract: "Set the color temperature, 2900 to 7000 Kelvin. Turns the rig on."
    )
    @Argument(help: "Color temperature in Kelvin.") var kelvin: Int
    var command: Command { .temperature(kelvin) }
}

struct Warmer: RigCommand {
    static let configuration = CommandConfiguration(abstract: "Step to the next warmer temperature level.")
    var command: Command { .warmer }
}

struct Cooler: RigCommand {
    static let configuration = CommandConfiguration(abstract: "Step to the next cooler temperature level.")
    var command: Command { .cooler }
}

struct Default: RigCommand {
    static let configuration = CommandConfiguration(
        abstract: "Turn the rig on at the default brightness and temperature."
    )
    var command: Command { .reset }
}
