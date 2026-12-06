// ABOUTME: The changes a person can ask for. Every command acts on the
// ABOUTME: whole rig by changing the desired state.

enum Command: Equatable, Sendable {
    case on
    case off
    case toggle
    case brightness(Int)
    case brighter
    case dimmer
    case temperature(Int)
    case warmer
    case cooler
    case reset

    /// The command with this name, for the commands that take no value.
    init?(named name: String) {
        switch name {
        case "on": self = .on
        case "off": self = .off
        case "toggle": self = .toggle
        case "brighter": self = .brighter
        case "dimmer": self = .dimmer
        case "warmer": self = .warmer
        case "cooler": self = .cooler
        case "default": self = .reset
        default: return nil
        }
    }
}
