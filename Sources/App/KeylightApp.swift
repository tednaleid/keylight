// ABOUTME: Entry point for the Keylight menubar app.
// ABOUTME: Hands control to AppDelegate, which owns the status item.

import SwiftUI

@main
struct KeylightApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}
