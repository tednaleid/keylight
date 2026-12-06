// ABOUTME: Tests that the directory watcher reports a file being replaced
// ABOUTME: the way the config and desired state files are replaced.

import Foundation
import Testing

@MainActor
@Suite("DirectoryWatcher")
struct DirectoryWatcherTests {
    @Test("replacing a file in the directory is reported")
    func reportsReplace() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("keylight-tests-\(UUID().uuidString)")
        let (changes, continuation) = AsyncStream.makeStream(of: Void.self)
        let watcher = try #require(DirectoryWatcher(directory: directory) { continuation.yield() })

        try Data("x".utf8).write(to: directory.appendingPathComponent("desired.json"), options: .atomic)

        var iterator = changes.makeAsyncIterator()
        await iterator.next()
        withExtendedLifetime(watcher) {}
    }
}
