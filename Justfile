# keylight Justfile
# Every dev-facing command goes through `just`. Never call xcodebuild
# or swiftlint directly.

set shell := ["bash", "-cu"]

project := "keylight.xcodeproj"
scheme  := "keylight"
symroot := "/tmp/keylight-build"
destination := "platform=macOS"
app := "Keylight"

# default: show recipes
default:
    @just --list

# regenerate the Xcode project from project.yml
generate:
    xcodegen generate --quiet

# build the app and the CLI in Debug
build: generate
    xcodebuild build -quiet \
        -project {{project}} \
        -scheme {{scheme}} \
        -destination '{{destination}}' \
        -configuration Debug \
        SYMROOT={{symroot}}

# run all tests (optionally filter: `just test KeylightCoreTests/LevelsTests`)
test filter="": generate
    #!/usr/bin/env bash
    set -euo pipefail
    args=(
        -project "{{project}}"
        -scheme "{{scheme}}"
        -destination '{{destination}}'
        SYMROOT="{{symroot}}"
    )
    if [[ -n "{{filter}}" ]]; then
        args+=(-only-testing:"{{filter}}")
    fi
    xcodebuild test "${args[@]}"

# run only the core tests (pure Foundation)
test-core filter="":
    just test "KeylightCoreTests{{ if filter == '' { '' } else { '/' + filter } }}"

# run only the adapter tests
test-adapters filter="":
    just test "KeylightAdapterTests{{ if filter == '' { '' } else { '/' + filter } }}"

# enforce Core purity: no UI/system framework imports under Sources/Core
check-core-purity:
    #!/usr/bin/env bash
    set -euo pipefail
    forbidden='^import[[:space:]]+(AppKit|UIKit|SwiftUI|ServiceManagement|Network)'
    if grep -rEn "$forbidden" --include='*.swift' Sources/Core; then
        echo "ERROR: forbidden imports found in Sources/Core/" >&2
        exit 1
    fi
    echo "Sources/Core purity: OK"

# run SwiftLint in strict mode (warnings become errors)
lint:
    swiftlint lint --strict --quiet

# auto-fix fixable SwiftLint issues
fmt:
    swiftlint lint --fix

# everything CI runs
check: check-core-purity lint test build
    @echo "just check: OK"

# build, copy the app to ~/Applications, and launch it detached
dev: build
    @pkill -x {{app}} 2>/dev/null || true
    @mkdir -p ~/Applications
    @rsync -a --delete {{symroot}}/Debug/{{app}}.app ~/Applications/
    @open ~/Applications/{{app}}.app
    @echo "{{app}} launched from ~/Applications. Use 'just stop' to quit."

# quit the running app
stop:
    @osascript -e 'tell application "{{app}}" to quit' 2>/dev/null || echo "{{app}} is not running"

# install the app to ~/Applications and link the CLI into ~/.local/bin
install: build
    @pkill -x {{app}} 2>/dev/null || true
    @mkdir -p ~/Applications ~/.local/bin
    @rsync -a --delete {{symroot}}/Debug/{{app}}.app ~/Applications/
    @ln -sf ~/Applications/{{app}}.app/Contents/Helpers/keylight ~/.local/bin/keylight
    @echo "Installed ~/Applications/{{app}}.app and ~/.local/bin/keylight"

# exercise the real lights through the built CLI; run by hand, the lights will change briefly
smoke: build
    #!/usr/bin/env bash
    set -euo pipefail
    keylight="{{symroot}}/Debug/{{app}}.app/Contents/Helpers/keylight"
    "$keylight" config check
    "$keylight" toggle
    "$keylight" toggle
    "$keylight" brightness 30
    "$keylight" status
    "$keylight" default
    "$keylight" status

# install the git pre-commit hook that runs `just check` before every commit
install-hooks:
    #!/usr/bin/env bash
    set -euo pipefail
    hook=".git/hooks/pre-commit"
    printf '#!/bin/sh\njust check\n' > "$hook"
    chmod +x "$hook"
    echo "Installed pre-commit hook: $hook"

# clean all build artifacts
clean:
    rm -rf {{symroot}} keylight.xcodeproj DerivedData
