// ABOUTME: Tests for where the config and state files live, following the
// ABOUTME: XDG rules with a fallback under the home directory.

import Foundation
import Testing

@Suite("KeylightPaths")
struct KeylightPathsTests {
    let home = URL(fileURLWithPath: "/Users/someone")

    @Test("without XDG variables the files live under the home directory")
    func fallback() {
        let paths = KeylightPaths(environment: [:], home: home)
        #expect(paths.config.path == "/Users/someone/.config/keylight/config.toml")
        #expect(paths.desiredState.path == "/Users/someone/.local/state/keylight/desired.json")
    }

    @Test("absolute XDG variables are honored")
    func xdg() {
        let paths = KeylightPaths(environment: ["XDG_CONFIG_HOME": "/cfg", "XDG_STATE_HOME": "/st"], home: home)
        #expect(paths.config.path == "/cfg/keylight/config.toml")
        #expect(paths.desiredState.path == "/st/keylight/desired.json")
    }

    @Test("empty or relative XDG variables are ignored")
    func invalidXDG() {
        let paths = KeylightPaths(environment: ["XDG_CONFIG_HOME": "", "XDG_STATE_HOME": "relative/dir"], home: home)
        #expect(paths.config.path == "/Users/someone/.config/keylight/config.toml")
        #expect(paths.desiredState.path == "/Users/someone/.local/state/keylight/desired.json")
    }
}
