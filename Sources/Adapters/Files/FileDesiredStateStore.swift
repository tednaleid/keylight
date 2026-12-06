// ABOUTME: Keeps the desired state in a JSON file shared by the app and CLI.
// ABOUTME: Updates hold a file lock and replace the file atomically.

import Foundation

struct FileDesiredStateStore: DesiredStateStore {
    struct LockFailed: Error {}

    let file: URL

    func load() throws -> DesiredState? {
        guard FileManager.default.fileExists(atPath: file.path) else { return nil }
        return try JSONDecoder().decode(DesiredState.self, from: try Data(contentsOf: file))
    }

    func update(_ change: (DesiredState?) -> DesiredState) throws -> DesiredState {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        return try withLock {
            let next = change(try load())
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(next).write(to: file, options: .atomic)
            return next
        }
    }

    /// Holds an exclusive lock on a file beside the state file, so writers in any process take turns.
    private func withLock<T>(_ body: () throws -> T) throws -> T {
        let descriptor = open(file.appendingPathExtension("lock").path, O_CREAT | O_RDWR, 0o644)
        guard descriptor >= 0, flock(descriptor, LOCK_EX) == 0 else { throw LockFailed() }
        defer {
            flock(descriptor, LOCK_UN)
            close(descriptor)
        }
        return try body()
    }
}
