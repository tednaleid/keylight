// ABOUTME: Reads the TOML config file into a rig configuration, and writes
// ABOUTME: a commented starter file when there is none.

import Foundation

struct ConfigFile {
    enum Problem: Error, Equatable, CustomStringConvertible {
        case starterWritten(URL)
        case invalid(String)

        var description: String {
            switch self {
            case let .starterWritten(file): "wrote a starter config to \(file.path); add your lights to it"
            case let .invalid(message): message
            }
        }
    }

    static let starter = """
        # Keylight configuration. All lights listed here are controlled together as one rig.

        # One [[lights]] entry per light. Give each light a fixed address in your router.
        # [[lights]]
        # name = "left"
        # host = "192.168.1.50"

        # [[lights]]
        # name = "right"
        # host = "192.168.1.51"

        # The choices offered in the menu, up to 5 each. The default must be one of the levels.
        [brightness]
        levels = [7, 23, 50, 100]   # percent
        default = 23

        [temperature]
        levels = [3000, 4000]       # Kelvin, 2900 to 7000
        default = 3000

        # Key combinations that work from any app while Keylight is running.
        # Commands: toggle, on, off, brighter, dimmer, warmer, cooler, default.
        # Keys: ctrl, opt, shift and cmd, then a letter, a digit, f1 to f12, or space.
        # [shortcuts]
        # toggle = "ctrl+opt+cmd+l"

        """

    let file: URL

    /// The configuration in the file. A missing file is replaced by the starter, which is then reported.
    func load() throws -> RigConfig {
        guard FileManager.default.fileExists(atPath: file.path) else {
            try FileManager.default.createDirectory(
                at: file.deletingLastPathComponent(), withIntermediateDirectories: true
            )
            try Self.starter.write(to: file, atomically: true, encoding: .utf8)
            throw Problem.starterWritten(file)
        }
        return try Self.parse(try String(contentsOf: file, encoding: .utf8))
    }

    static func parse(_ text: String) throws -> RigConfig {
        let root: TOMLTable
        do {
            root = try parseTOML(text)
        } catch {
            throw Problem.invalid(error.description)
        }
        do {
            return try RigConfig(
                lights: try lights(in: root),
                brightness: try levels("brightness", in: root),
                temperature: try levels("temperature", in: root),
                shortcuts: try shortcuts(in: root)
            )
        } catch let problem as RigConfig.Problem {
            throw Problem.invalid(problem.description)
        }
    }

    private static func lights(in root: TOMLTable) throws -> [LightConfig] {
        guard case let .array(entries)? = root["lights"] else { return [] }
        return try entries.enumerated().map { index, entry in
            guard case let .string(name)? = entry.table?["name"] else {
                throw Problem.invalid("light \(index + 1) needs a name")
            }
            guard case let .string(host)? = entry.table?["host"] else {
                throw Problem.invalid("light \(index + 1) needs a host")
            }
            guard case let .integer(port)? = entry.table?["port"] else {
                return LightConfig(name: name, host: host)
            }
            return LightConfig(name: name, host: host, port: port)
        }
    }

    private static func levels(_ section: String, in root: TOMLTable) throws -> Levels {
        guard let table = root[section]?.table,
              case let .array(items)? = table["levels"],
              case let .integer(defaultValue)? = table["default"] else {
            throw Problem.invalid("[\(section)] needs levels and a default")
        }
        let values = try items.map { item in
            guard case let .integer(value) = item else {
                throw Problem.invalid("[\(section)] levels must be whole numbers")
            }
            return value
        }
        return Levels(values: values, defaultValue: defaultValue)
    }

    private static func shortcuts(in root: TOMLTable) throws -> [ShortcutBinding] {
        guard let table = root["shortcuts"]?.table else { return [] }
        return try table.keys.map { name in
            guard let command = Command(named: name) else {
                throw Problem.invalid("[shortcuts] has no command named \"\(name)\"")
            }
            guard case let .string(text)? = table[name] else {
                throw Problem.invalid("[shortcuts] \(name) must be text such as \"ctrl+opt+cmd+l\"")
            }
            do {
                return ShortcutBinding(shortcut: try Shortcut(text), command: command)
            } catch let problem as Shortcut.Problem {
                throw Problem.invalid("[shortcuts] \(name): \(problem)")
            }
        }
    }
}
