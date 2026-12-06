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

# regenerate the AppIcon PNGs via scripts/generate-icon.swift
icon:
    swift scripts/generate-icon.swift

# build the app and the CLI in Debug
build: generate
    xcodebuild build -quiet \
        -project {{project}} \
        -scheme {{scheme}} \
        -destination '{{destination}}' \
        -configuration Debug \
        SYMROOT={{symroot}}

# build the app and the CLI in Release for both architectures, as the release workflow ships them
build-release: generate
    xcodebuild build -quiet \
        -project {{project}} \
        -scheme {{scheme}} \
        -destination 'generic/platform=macOS' \
        -configuration Release \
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
    forbidden='^import[[:space:]]+(AppKit|UIKit|SwiftUI|ServiceManagement|Network|Carbon)'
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

# bump CFBundleShortVersionString, commit, tag with release notes, push.
# Usage: just bump 0.1.0  (bare version, tag prefix is empty)
bump version:
    #!/usr/bin/env bash
    set -euo pipefail
    test -n "{{version}}" || { echo "Usage: just bump 0.1.0"; exit 1; }

    current=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Resources/Info.plist)
    echo "Bumping $current -> {{version}}"

    /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString {{version}}" Resources/Info.plist
    git add Resources/Info.plist
    git commit -m "Bump version to {{version}}"

    prev_tag=$(git describe --tags --abbrev=0 HEAD~1 2>/dev/null || echo "")
    if [ -n "$prev_tag" ]; then
        commit_log=$(git log "${prev_tag}..HEAD" --oneline --no-merges)
    else
        commit_log=$(git log --oneline --no-merges -20)
    fi

    notes_file=$(mktemp)
    trap 'rm -f "$notes_file"' EXIT

    if command -v claude &>/dev/null; then
        prompt="Generate concise release notes for version {{version}}.
    Commits since ${prev_tag:-the beginning}:

    ${commit_log}

    Guidelines:
    - Group related commits into a single bullet point
    - Focus on user-facing changes, not implementation details
    - Skip version bumps, CI changes, and purely internal refactors
    - Keep each bullet to one line, use past tense
    - Output only a bullet list (- item), nothing else"

        if claude -p "$prompt" > "$notes_file" 2>/dev/null; then
            echo "Release notes (generated by Claude):"
        else
            echo "$commit_log" | sed 's/^[0-9a-f]* /- /' > "$notes_file"
            echo "Release notes (from commit log):"
        fi
    else
        echo "$commit_log" | sed 's/^[0-9a-f]* /- /' > "$notes_file"
        echo "Release notes (from commit log):"
    fi
    cat "$notes_file"

    git tag -a "{{version}}" -F "$notes_file"
    git push && git push --tags
    echo "{{version}} released!"

# re-trigger the release workflow for an existing tag while preserving
# the annotated tag message. Usage: just retag 0.1.0
retag version:
    #!/usr/bin/env bash
    set -euo pipefail
    tag="{{version}}"
    notes=$(git tag -l --format='%(contents)' "$tag" 2>/dev/null || echo "$tag")
    notes_file=$(mktemp)
    trap 'rm -f "$notes_file"' EXIT
    echo "$notes" > "$notes_file"
    gh release delete "$tag" --yes || true
    git push origin ":refs/tags/$tag" || true
    git tag -d "$tag" || true
    git tag -a "$tag" -F "$notes_file"
    git push && git push --tags

# clean all build artifacts
clean:
    rm -rf {{symroot}} keylight.xcodeproj DerivedData
