// ABOUTME: A key combination that runs a command from anywhere on the Mac,
// ABOUTME: read from text such as "ctrl+opt+cmd+l".

struct Shortcut: Hashable, Sendable, CustomStringConvertible {
    /// In the order a shortcut prints them.
    enum Modifier: String, CaseIterable, Sendable {
        case control = "ctrl"
        case option = "opt"
        case shift
        case command = "cmd"

        init?(named name: String) {
            switch name {
            case "ctrl", "control": self = .control
            case "opt", "option", "alt": self = .option
            case "shift": self = .shift
            case "cmd", "command": self = .command
            default: return nil
            }
        }
    }

    enum Problem: Error, Equatable, CustomStringConvertible {
        case unknownKey(String)
        case unknownModifier(String)
        case needsModifier(String)

        var description: String {
            switch self {
            case let .unknownKey(key): "\"\(key)\" is not a key that can be used"
            case let .unknownModifier(name): "\"\(name)\" is not a modifier; use ctrl, opt, shift or cmd"
            case let .needsModifier(text): "\"\(text)\" needs ctrl, opt or cmd"
            }
        }
    }

    /// The keys a shortcut may end in: letters, digits, f1 to f12, and space.
    static let keys: [String] = "abcdefghijklmnopqrstuvwxyz0123456789".map(String.init)
        + (1...12).map { "f\($0)" } + ["space"]

    let modifiers: Set<Modifier>
    let key: String

    init(_ text: String) throws {
        let parts = text.lowercased().split(separator: "+", omittingEmptySubsequences: false)
            .map { $0.filter { !$0.isWhitespace } }
        let key = parts.last ?? ""
        guard Self.keys.contains(key) else { throw Problem.unknownKey(key) }
        var modifiers = Set<Modifier>()
        for name in parts.dropLast() {
            guard let modifier = Modifier(named: name) else { throw Problem.unknownModifier(name) }
            modifiers.insert(modifier)
        }
        guard !modifiers.isDisjoint(with: [.control, .option, .command]) else {
            throw Problem.needsModifier(parts.joined(separator: "+"))
        }
        self.modifiers = modifiers
        self.key = key
    }

    var description: String {
        (Modifier.allCases.filter(modifiers.contains).map(\.rawValue) + [key]).joined(separator: "+")
    }
}

struct ShortcutBinding: Equatable, Sendable {
    let shortcut: Shortcut
    let command: Command
}
