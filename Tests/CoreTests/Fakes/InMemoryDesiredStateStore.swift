// ABOUTME: A desired state store that lives in memory, for tests.
// ABOUTME: Updates are serialized the way the file store serializes them.

import Foundation

final class InMemoryDesiredStateStore: DesiredStateStore, @unchecked Sendable {
    private let lock = NSLock()
    private var state: DesiredState?

    init(_ state: DesiredState? = nil) {
        self.state = state
    }

    func load() throws -> DesiredState? {
        lock.withLock { state }
    }

    func update(_ change: (DesiredState?) -> DesiredState) throws -> DesiredState {
        lock.withLock {
            let next = change(state)
            state = next
            return next
        }
    }
}
