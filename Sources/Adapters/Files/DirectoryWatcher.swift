// ABOUTME: Reports when the contents of a directory change, such as a file
// ABOUTME: in it being replaced. Used to notice config and desired state edits.

import Foundation

final class DirectoryWatcher {
    private let source: DispatchSourceFileSystemObject

    /// Creates the directory if needed and calls `onChange` on the main queue after each change.
    init?(directory: URL, onChange: @escaping @MainActor () -> Void) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let descriptor = open(directory.path, O_EVTONLY)
        guard descriptor >= 0 else { return nil }
        source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: descriptor, eventMask: .write, queue: .main)
        source.setEventHandler {
            MainActor.assumeIsolated { onChange() }
        }
        source.setCancelHandler { close(descriptor) }
        source.resume()
    }

    deinit {
        source.cancel()
    }
}
