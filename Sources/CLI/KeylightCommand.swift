// ABOUTME: Entry point for the keylight command line tool.
// ABOUTME: Declares the subcommands, all of which act on the rig, and the exit codes.

import ArgumentParser
import Foundation

@main
struct KeylightCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "keylight",
        abstract: "Control a rig of Elgato Key Lights as one light.",
        subcommands: [
            On.self, Off.self, Toggle.self,
            Brightness.self, Brighter.self, Dimmer.self,
            Temperature.self, Warmer.self, Cooler.self,
            Default.self, Status.self, PowerOnDefault.self, Config.self
        ]
    )

    /// Exit codes: 0 every light answered, 1 at least one did not, 2 usage error, 3 config problem.
    static func main() async {
        do {
            var command = try parseAsRoot()
            if var asyncCommand = command as? AsyncParsableCommand {
                try await asyncCommand.run()
            } else {
                try command.run()
            }
        } catch let problem as ConfigFile.Problem {
            printError("keylight: \(problem)")
            Foundation.exit(Exit.configProblem.rawValue)
        } catch {
            if exitCode(for: error) == .validationFailure {
                printError(fullMessage(for: error))
                Foundation.exit(Exit.usage.rawValue)
            }
            exit(withError: error)
        }
    }
}

enum Exit: Int32 {
    case lightUnreachable = 1
    case usage = 2
    case configProblem = 3
}

func printError(_ message: String) {
    FileHandle.standardError.write(Data((message + "\n").utf8))
}

/// Prints the outcome of a change to the rig and fails if any light did not answer.
func finish(_ report: RigReport) throws {
    print(report.desired.summary)
    guard report.allAnswered else {
        printError("keylight: no answer from \(report.unreachable.joined(separator: ", "))")
        throw ExitCode(Exit.lightUnreachable.rawValue)
    }
}
