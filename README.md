# keylight

A macOS menubar app and command line tool that control a set of Elgato Key Lights as if they were one light.

Keylight keeps a single desired state (on or off, brightness, color temperature) and holds every configured light to it. If a light misses a change or comes back from a power cut with different values, the app corrects it at the next poll.

It needs no discovery and no Elgato software. Light addresses come from a config file, so it works when the lights sit on a separate guest or IoT network.

## Menubar

Click the icon for on and off, a short list of brightness levels, a short list of color temperatures, reset to default, and a status line per light.

| Icon | Meaning |
|---|---|
| Filled bulb | On, every light matches |
| Outline bulb | Off, every light matches |
| Arrows | A change or a correction is in flight |
| Struck-out bulb | At least one light is not answering |

## Shortcuts

Key combinations that work from any app while Keylight is running. Add them to the config file:

```toml
[shortcuts]
toggle = "ctrl+opt+cmd+l"
```

The commands are `toggle`, `on`, `off`, `brighter`, `dimmer`, `warmer`, `cooler` and `default`. A combination is `ctrl`, `opt`, `shift` and `cmd` in any mix that includes `ctrl`, `opt` or `cmd`, then a letter, a digit, `f1` to `f12`, or `space`.

## Command line

```
keylight on | off | toggle
keylight brightness <percent>     keylight brighter | dimmer
keylight temperature <kelvin>     keylight warmer | cooler
keylight default
keylight status [--json]
keylight power-on-default
keylight config path | check
```

Exit codes: `0` every light answered, `1` at least one did not, `2` usage error, `3` config problem.

## Install

```bash
brew install --cask tednaleid/keylight/keylight
```

This installs the app and puts the `keylight` command on your PATH. To upgrade:

```bash
brew update && brew upgrade --cask keylight
```

Or download the DMG from [Releases](https://github.com/tednaleid/keylight/releases). The command line tool is inside the app at `Keylight.app/Contents/Helpers/keylight`.

## Configuration

`~/.config/keylight/config.toml` (or under `$XDG_CONFIG_HOME`). A commented starter file is written on first run.

```toml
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
levels = [3000, 4000]       # Kelvin, 2900 to 7000
default = 3000

[shortcuts]                 # optional
toggle = "ctrl+opt+cmd+l"
```

Anything else that changes the lights, such as Elgato Control Center or the Stream Deck's Elgato plugin, is reverted at the next poll. Point those tools at the `keylight` command instead.

## Build from source

Requires macOS 14 or newer, Xcode 26 or newer, and:

```bash
brew install xcodegen swiftlint just
just check      # core purity, lint, tests, build
just install    # app to ~/Applications, CLI linked into ~/.local/bin
```

See [`docs/design.md`](docs/design.md) for the design and [`CLAUDE.md`](CLAUDE.md) for the rules this codebase follows.

## License

MIT
