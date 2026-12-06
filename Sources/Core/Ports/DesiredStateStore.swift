// ABOUTME: Port for the stored desired state, the only source of truth for
// ABOUTME: what the rig should be at. Shared by the app and the CLI.

protocol DesiredStateStore: Sendable {
    /// The stored desired state, or nil when nothing has been stored.
    func load() throws -> DesiredState?

    /// Replaces the stored state with `change` applied to it, as one step
    /// that no other writer can interleave with. Returns the new state.
    func update(_ change: (DesiredState?) -> DesiredState) throws -> DesiredState
}
