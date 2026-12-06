# keylight

macOS menubar app and CLI that control a set of Elgato Key Lights as one rig.

- `docs/design.md` is the source of truth for what the product does. Read it before any non-trivial change.
- `GLOSSARY.md` fixes the vocabulary. Use its terms in code, tests and docs.
- `docs/adr/` records the decisions that are hard to reverse.
- `docs/elgato-http.md` is the reference for the lights' HTTP interface.

## The rules

### 1. Red/green TDD

No production code lands without a failing test first. Tests use Swift Testing (`@Test`), not XCTest. Watch the test fail, write the minimum code to pass, then run `just check`.

### 2. Hexagonal architecture

```
Sources/
├── App/        composition root: @main, AppDelegate, RigMonitor
├── CLI/        the `keylight` command, on the same Core
├── Core/       pure domain. No UI or system framework imports.
│   └── Ports/  protocols the Core needs
└── Adapters/   implementations of Ports that touch the outside world
    ├── Elgato/   HTTP to the lights (URLSession)
    ├── Files/    config file, desired state file, paths, directory watching
    ├── TOML/     TOML parser, copied from the muto repo
    └── AppKit/   NSStatusItem, NSMenu and shortcut registration (app only)
```

`just check-core-purity` fails if `Sources/Core` imports a UI or system framework.

### 3. Tests never touch real lights

Tests run against `FakeLightClient`. Real lights are touched only by the CLI, the app, and `just smoke`, which is run by hand.

### 4. Justfile is the command surface

Use `just` recipes. Never run `xcodebuild` or `swiftlint` directly. `keylight.xcodeproj` is generated from `project.yml` and gitignored.

### 5. Nothing personal in commits

The repo is public. Real light addresses, network details and anything else private go in the gitignored `.llm/` directory. Committed examples use placeholder addresses.

## Releases

`just bump 0.2.0` sets the version in `Resources/Info.plist`, commits, tags with release notes and pushes. The tag triggers `.github/workflows/release.yml`. `just retag 0.2.0` runs the release again for an existing tag. Both take a bare version number.

## Toolchain

Xcode 26 or newer, Swift 6 with strict concurrency, macOS 14 deployment target. Install the rest with `brew install swiftlint xcodegen just`. Build output lives in `/tmp/keylight-build`.
