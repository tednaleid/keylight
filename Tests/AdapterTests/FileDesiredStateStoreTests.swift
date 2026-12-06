// ABOUTME: Tests for the desired state file: reading, replacing, and
// ABOUTME: keeping every change when several writers update at once.

import Foundation
import Testing

@Suite("FileDesiredStateStore")
struct FileDesiredStateStoreTests {
    let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("keylight-tests-\(UUID().uuidString)")
    var file: URL { directory.appendingPathComponent("state/desired.json") }
    let usual = DesiredState(on: true, brightness: 23, kelvin: 3000)

    @Test("nothing is stored before the first update")
    func missing() throws {
        #expect(try FileDesiredStateStore(file: file).load() == nil)
    }

    @Test("an update is stored, creating the directory, and read back by another store")
    func roundTrip() throws {
        let stored = try FileDesiredStateStore(file: file).update { previous in
            #expect(previous == nil)
            return usual
        }
        #expect(stored == usual)
        #expect(try FileDesiredStateStore(file: file).load() == usual)
    }

    @Test("an update sees the state stored before it")
    func updateSeesPrevious() throws {
        let store = FileDesiredStateStore(file: file)
        _ = try store.update { _ in usual }
        let next = try store.update { previous in
            var state = previous ?? usual
            state.on = false
            return state
        }
        #expect(next == DesiredState(on: false, brightness: 23, kelvin: 3000))
    }

    @Test("simultaneous updates from separate stores all survive")
    func concurrentUpdates() throws {
        let file = file
        _ = try FileDesiredStateStore(file: file).update { _ in DesiredState(on: true, brightness: 0, kelvin: 3000) }
        DispatchQueue.concurrentPerform(iterations: 40) { _ in
            _ = try? FileDesiredStateStore(file: file).update { previous in
                var state = previous ?? DesiredState(on: true, brightness: 0, kelvin: 3000)
                state.brightness += 1
                return state
            }
        }
        #expect(try FileDesiredStateStore(file: file).load()?.brightness == 40)
    }

    @Test("a file that is not a desired state is an error, not a silent reset")
    func corrupt() throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: file)
        #expect(throws: (any Error).self) { try FileDesiredStateStore(file: file).load() }
    }
}
