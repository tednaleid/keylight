// ABOUTME: Builds the rig the app and the CLI both use: the config file,
// ABOUTME: the desired state file, and lights reached over HTTP.

import Foundation

enum LiveRig {
    static func load(paths: KeylightPaths = KeylightPaths()) throws -> Rig {
        Rig(
            config: try ConfigFile(file: paths.config).load(),
            lights: HTTPLightClient(),
            store: FileDesiredStateStore(file: paths.desiredState)
        )
    }
}
