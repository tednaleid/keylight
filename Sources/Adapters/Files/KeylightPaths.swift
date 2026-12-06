// ABOUTME: Where the config file and the desired state file live.
// ABOUTME: Follows the XDG base directory rules, falling back to the home directory.

import Foundation

struct KeylightPaths {
    let config: URL
    let desiredState: URL

    init(
        environment: [String: String] = ProcessInfo.processInfo.environment,
        home: URL = FileManager.default.homeDirectoryForCurrentUser
    ) {
        config = Self.base(environment["XDG_CONFIG_HOME"], fallback: home.appendingPathComponent(".config"))
            .appendingPathComponent("keylight/config.toml")
        desiredState = Self.base(environment["XDG_STATE_HOME"], fallback: home.appendingPathComponent(".local/state"))
            .appendingPathComponent("keylight/desired.json")
    }

    /// An XDG variable counts only when it holds an absolute path.
    private static func base(_ value: String?, fallback: URL) -> URL {
        guard let value, value.hasPrefix("/") else { return fallback }
        return URL(fileURLWithPath: value)
    }
}
