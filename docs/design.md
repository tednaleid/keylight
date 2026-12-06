# Keylight design

Keylight is a macOS menubar app, with a small CLI, that controls a set of Elgato Key Lights from one Mac as if they were a single light. This document is the source of truth for what v1 is. Terms in bold on first use are defined in [`GLOSSARY.md`](../GLOSSARY.md). The lights' HTTP interface and the network constraints are in [`elgato-http.md`](elgato-http.md).

## Goal

Make it easy to turn the lights on and off and to set their brightness and color temperature from this Mac: by clicking in the menubar, by pressing a shortcut, by running a command, or by typing an Alfred keyword. Control from other machines or devices is not a goal.

## Model

- A **light** is one physical Key Light at a configured address. The **rig** is all configured lights, controlled as one. Every command acts on the rig. There are no per-light controls, groups or targets.
- The rig has one on/off, one brightness (percent) and one temperature (Kelvin).
- **Brightness levels** and **temperature levels** are two short, independent lists in the config file. They are the choices the menu offers. One entry in each list is the **default**.
- Levels are offers, not limits. The CLI can set any brightness or temperature the lights support, and the rig is then at a value that is not a level.
- Key Lights have no hue. "Color" always means color temperature.

## Desired state

See [ADR 0001](adr/0001-desired-state-file-is-the-only-source-of-truth.md).

- The **desired state** (on/off, brightness, temperature) lives in a state file. The file is the only source of truth. A light's actual state is never adopted as desired.
- With no state file, the desired state starts as: on, default brightness, default temperature.
- The app and the CLI both change the desired state. Every change is a read-modify-write under a file lock, written with an atomic replace.
- Whoever changes the desired state also applies it to the lights. After applying, the writer re-reads the file and applies again if it changed in the meantime.
- Writes to a light are absolute values, so applying the same state twice is harmless.
- The app watches the state file and reacts to a CLI change immediately.
- The app polls every light every 30 seconds, when the menu opens, and after every command. A light in **drift** is corrected toward the desired state.
- An unreachable light does not block the others. The app applies what it can and retries the rest on each poll, with no limit and no notification.
- With the app closed the CLI still works, but nothing corrects drift.

A consequence: anything that changes the lights without going through keylight (the Stream Deck's Elgato plugin, Elgato Control Center) is reverted at the next poll. Stream Deck buttons must run the CLI.

## Behavior rules

- Choosing a brightness or temperature while the rig is off also turns it on. `off` is the only way to turn it off.
- `brighter` and `dimmer` move to the next level above or below the current brightness, whether or not the current value is a level. They stop at the ends and do not wrap. `warmer` and `cooler` do the same for temperature.
- `default` sets default brightness and default temperature and turns the rig on.
- Kelvin is used everywhere a person sees a temperature. Mireds, the unit the lights store, are never shown.
- Network calls have a 3 second timeout per light. Lights are written concurrently.

## Menubar app

A plain menu, no popover and no sliders:

- On / Off
- Brightness levels, the current one marked. If the desired brightness is not a level, it appears as an extra marked entry in position among the levels and disappears once a level is chosen.
- Temperature levels, same treatment.
- Reset to default
- One status line per light: name, reachable or not, Wi-Fi signal
- A config error line, when the config file is broken
- Open config file
- Launch at login, a toggle that is off until chosen
- Quit

Icon states:

| State | Meaning |
|---|---|
| On | Desired state is on and every light matches it |
| Off | Desired state is off and every light matches it |
| Applying | A command or a drift correction is in flight |
| Unreachable | At least one light is not answering |

The on icon is a filled bulb with rays, colored to suggest the desired temperature: amber at 2900K, warm white at 4000K, blue at 7000K. The rays grow stronger with brightness in four steps: faint below 15%, regular below 40%, bold below 75%, and heavy above that. The other icons are plain shapes in the menubar's own color, and off is an empty bulb.

## CLI

All commands act on the rig.

```
keylight on | off | toggle
keylight brightness <percent>     keylight brighter | dimmer
keylight temperature <kelvin>     keylight warmer | cooler
keylight default
keylight status [--json]
keylight power-on-default
keylight config path | check
```

- `power-on-default` writes the default into each light's power-on settings, so the lights come back at the default after losing power. It runs only when asked.
- Exit codes: `0` every light answered, `1` at least one did not, `2` usage error, `3` config problem.
- Alfred integration is an Alfred workflow that runs these commands.

## Shortcuts

A **shortcut** is a key combination that runs a command from any app while the menubar app is running. Shortcuts are listed in the config file. There are none until some are configured, and there is no recorder window.

- A shortcut can run any command that takes no value: `toggle`, `on`, `off`, `brighter`, `dimmer`, `warmer`, `cooler`, `default`.
- A shortcut is written as modifiers and one key joined by plus signs, such as `ctrl+opt+cmd+l`. The modifiers are `ctrl`, `opt`, `shift` and `cmd`. The key is a letter, a digit, `f1` to `f12`, or `space`.
- A shortcut needs `ctrl`, `opt` or `cmd`, so plain typing is never captured.
- Keys are registered by their position on a US keyboard.
- A shortcut that another app already holds is reported in the menu's config error line. The other shortcuts still work.
- Shortcuts follow the config file: editing it replaces them without a restart.

## Configuration

One TOML file at `$XDG_CONFIG_HOME/keylight/config.toml`, falling back to `~/.config/keylight/config.toml`. The app and the CLI read the same file. There is no settings window.

```toml
# Lights are controlled together as one rig.
[[lights]]
name = "left"
host = "192.168.1.50"

[[lights]]
name = "right"
host = "192.168.1.51"

[brightness]
levels = [7, 23, 50, 100]   # percent, up to 5
default = 23

[temperature]
levels = [3000, 4000]       # Kelvin
default = 3000

[shortcuts]                 # optional
toggle = "ctrl+opt+cmd+l"
```

- With no config file, the app and the CLI write a commented starter file with placeholder addresses and report that the addresses need filling in. There is no discovery.
- The app reloads the file when it changes. If the file does not parse or lists no lights, the app keeps the last good config and shows the error in the menu. The CLI exits with code `3`.
- The state file is JSON at `$XDG_STATE_HOME/keylight/desired.json`, falling back to `~/.local/state/keylight/desired.json`.
- The app is not sandboxed, because it reads and writes under the home directory.

## Project shape

Same layout and rules as `grounded`: hexagonal, test-first, Justfile as the command surface, xcodegen, macOS 14 minimum.

- `Sources/Core`: pure domain with no UI or system framework imports. Desired state, levels, the behavior rules above, drift correction.
- `Sources/Core/Ports`: light client, desired state store, config source, clock.
- `Sources/Adapters`: HTTP light client, state and config files, file watching, AppKit menu, shortcut registration, launch at login.
- `Sources/App`: composition root for the menubar app.
- `Sources/CLI`: the `keylight` command on the same Core. The binary ships inside the app bundle and a `just install` recipe links it onto the PATH.

Dependencies: swift-argument-parser for the CLI, and a copy of the TOML parser from `muto`.

Bundle id `com.tednaleid.keylight`. MIT license.

## Testing

- Tests never touch real lights. They run against an in-process fake light behind the light client port. The fake models unreachable lights, slow answers and writes that land out of order.
- A `just smoke` recipe exercises the real lights and is run by hand.

## Not in v1

Sliders, named presets or scenes, per-light control, automations such as following the camera, a window for recording shortcuts, discovery, a Stream Deck plugin, a settings window, notifications.

Nothing in the design is specific to one network: addresses and levels all come from the config file, so it can be published as it is.

## Releases

Releases are built by GitHub Actions when a version tag is pushed: a signed and notarized DMG attached to a GitHub release, and a Homebrew cask in the `tednaleid/homebrew-keylight` tap that installs the app and links the `keylight` command. `just bump <version>` sets the version, tags and pushes.

## What the lights' behavior requires

From a probe of a real light, recorded in [`elgato-http.md`](elgato-http.md):

- Every write to a light sends on/off, brightness and temperature together. A light does not turn on when only its brightness is set, and sending the whole desired state is what makes a repeated write harmless.
- The light client clamps brightness and temperature to the supported ranges before sending. The light ignores brightness above 100 without an error and stores out-of-range temperatures as sent.
- A write answers with the light's full new state, so applying a change needs no follow-up read.
