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
}
