# Elgato Key Light HTTP interface

Reference for the lights' HTTP interface. Elgato does not publish this interface. Each item says whether it was confirmed on first-generation Key Lights (firmware 1.0.3) or comes from community sources, which are listed at the end.

## Basics

- Base URL: `http://<address>:9123/elgato`
- Plain HTTP/1.1. No TLS, no login, no tokens.
- Bodies are JSON. Send `Content-Type: application/json` on `PUT`.
- The lights cannot be made to push changes. State has to be polled.

## Endpoints

| Method and path | Purpose | Status |
|---|---|---|
| `GET /elgato/accessory-info` | Model, firmware, name, Wi-Fi signal | Confirmed |
| `GET /elgato/lights` | Current on/off, brightness, temperature | Confirmed |
| `PUT /elgato/lights` | Change on/off, brightness, temperature | Confirmed |
| `GET /elgato/lights/settings` | Power-on behavior and fade times | Confirmed |
| `PUT /elgato/lights/settings` | Change those settings | Confirmed for writing back unchanged values |
| `PUT /elgato/accessory-info` | Set the display name | Community docs only |
| `POST /elgato/identify` | Flash the light briefly | Community docs only |
| `POST /elgato/restart` | Restart the light | Community docs only |

## `GET /elgato/accessory-info`

```json
{
  "productName": "Elgato Key Light",
  "hardwareBoardType": 53,
  "hardwareRevision": "1",
  "macAddress": "XX:XX:XX:XX:XX:XX",
  "firmwareBuildNumber": 222,
  "firmwareVersion": "1.0.3",
  "serialNumber": "XXXXXXXXXXXX",
  "displayName": "Elgato Key Light",
  "features": ["lights"],
  "wifi-info": { "ssid": "example", "frequencyMHz": 2400, "rssi": -20 }
}
```

- `displayName` can be empty.
- `wifi-info.rssi` is in dBm. Closer to zero is stronger.

## `GET /elgato/lights` and `PUT /elgato/lights`

```json
{
  "numberOfLights": 1,
  "lights": [
    { "on": 1, "brightness": 23, "temperature": 333 }
  ]
}
```

| Field | Type | Range | Meaning |
|---|---|---|---|
| `on` | integer | `0` or `1` | Off or on |
| `brightness` | integer | `0` to `100` | Percent. Elgato's own app stops at 3 at the low end |
| `temperature` | integer | `143` to `344` | Color temperature in mireds. Lower is cooler |

`PUT` takes the same shape. Send `numberOfLights` and a `lights` array with one object that holds only the fields to change. A body that carries only `on` is accepted.

```bash
curl -s -m 3 -X PUT -H 'Content-Type: application/json' \
  -d '{"numberOfLights":1,"lights":[{"brightness":23,"temperature":333}]}' \
  http://<address>:9123/elgato/lights
```

Key Lights have no `hue` or `saturation`. Those belong to Light Strips.

Observed on a first-generation Key Light:

- A `PUT` answers `200` with the full new state in the same shape as `GET`, in about 50 ms.
- Setting `brightness` or `temperature` while the light is off stores the value and leaves the light off. Turning on needs `on` sent explicitly.
- `brightness` above 100 is ignored without an error: the answer is `200` with the old value. `0` and `1` are accepted and stored.
- `temperature` outside 143 to 344 is accepted and stored as sent (100 and 400 both read back unchanged). The light does not clamp it, so the caller must.
- Ten writes sent one after another were all accepted, at 90 to 140 ms each.

## Color temperature

The lights use mireds: `mireds = 1,000,000 / Kelvin`, rounded, then kept inside 143 to 344.

| Kelvin | Mireds | Look |
|---|---|---|
| 2900 | 344 | Warm |
| 3000 | 333 | Warm |
| 4000 | 250 | Warm white |
| 4950 | 202 | Neutral |
| 5950 | 168 | Cool white |
| 7000 | 143 | Cool, daylight |

## `GET /elgato/lights/settings`

Real response from a first-generation Key Light:

```json
{
  "powerOnBehavior": 1,
  "powerOnBrightness": 20,
  "powerOnTemperature": 213,
  "switchOnDurationMs": 100,
  "switchOffDurationMs": 300,
  "colorChangeDurationMs": 100
}
```

A `PUT` of the same body is accepted and answers `200` with an empty body.

The three `Duration` fields are fade times in milliseconds. One library notes that the light accepts negative values and stores 0, so reject negatives before sending.

## Safety rules for working against real lights

- Talk only to the configured hosts on their configured port. Do not scan the network.
- Read before writing. Make one small change and read it back.
- Ask the owner before calling anything that restarts a light, updates firmware, or changes Wi-Fi settings.
- Do not change router, Wi-Fi or firewall settings from this project.

## Lights on a separate network

Keylight is built to work when the lights sit on a guest or IoT network that the Mac can reach but that cannot reach the Mac.

- **Requests must start at the Mac.** A firewall of that kind lets the Mac open connections to the lights and lets the replies back. The lights cannot open connections to the Mac.
- **Discovery does not work across networks.** The lights announce themselves with Bonjour (`_elg._tcp`), but those announcements stay inside their own network unless the router relays mDNS. `.local` names for the lights do not resolve from the Mac, and Elgato Control Center shows no accessories. Addresses come from configuration only, so give each light a fixed address in the router.
- **The lights can be slow.** First-generation Key Lights are on 2.4 GHz Wi-Fi, and ping times of 50 to 260 ms were seen. Use timeouts and expect the odd failure.

Troubleshooting:

| Symptom | Likely cause | Check |
|---|---|---|
| Every light times out | The Mac is off the home network, or the router blocks traffic between the two networks | `curl -m 5 http://<address>:9123/elgato/accessory-info` |
| One light times out | The light is hung or off Wi-Fi | Unplug it for 10 seconds |
| A light answers at a different address | The router's address reservation was lost | Compare the router's client list with the config file |
| Lights answer from a device on their own network but not from the Mac | The router is dropping traffic between the networks | Check the router's guest or isolation rules |

## Sources

Elgato:

- Communication protocol used by Elgato Wi-Fi lights: https://help.elgato.com/hc/en-us/articles/360060048331

Community:

- keylightd device notes, with endpoints, ranges and a Kelvin table: https://jmylchreest.github.io/keylightd/docs/supported-devices/elgato
- `python-elgato`, the library behind Home Assistant's integration. Covers identify, restart, display name, power-on behavior and fade times: https://github.com/frenck/python-elgato
- Field ranges in one page: https://gist.github.com/sebinside/4812d8979764f4ef8a6c7fb796f285e7
- Endpoint list with `lights/settings` examples: https://gist.github.com/andypiper/29d7a0c70a078318e342999c52bbb2e1
- How the interface was worked out by watching Control Center's traffic: https://apihandyman.io/hacking-elgato-key-light-with-postman/
