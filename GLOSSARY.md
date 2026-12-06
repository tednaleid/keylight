# Keylight

Keylight controls a set of Elgato Key Lights from one Mac as if they were a single light. This glossary fixes the words used for the lights, their settings and how the two are kept in agreement.

## Language

### The lights

**Light**:
One physical Elgato Key Light, reached at a configured address.
_Avoid_: Device, accessory, lamp

**Rig**:
All configured lights, controlled as one. Commands act on the rig; reachability is reported per light.
_Avoid_: Group, pair, target, scene

### Settings

**Brightness level**:
One of a short configured list of brightness percentages offered as choices. The rig can also be at a brightness that is not a level.
_Avoid_: Step, preset, slider value

**Temperature level**:
One of a short configured list of color temperatures, in Kelvin, offered as choices. The rig can also be at a temperature that is not a level.
_Avoid_: Color, step, preset

**Default**:
The brightness level and the temperature level marked as the usual ones. Together they are the setting the rig returns to on reset.
_Avoid_: Preset, scene, usual

### Control

**Shortcut**:
A key combination that runs a command on the rig from any app.
_Avoid_: Hotkey, keybinding, global shortcut

### Agreement

**Desired state**:
The on/off, brightness and temperature the rig is meant to be at. It is the only source of truth; a light's actual state is never adopted as desired.
_Avoid_: Target, intended state, expected state

**Drift**:
A light whose actual state differs from the desired state. Drift is always corrected toward the desired state.
_Avoid_: Out of sync, mismatch
