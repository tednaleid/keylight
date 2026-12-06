# The desired state file is the only source of truth

The lights cannot push changes to the Mac and a write can reach one light and miss the other, so something has to decide what the rig should be at. We decided that the desired state lives in one file written by the menubar app and the CLI, that the app corrects any light that drifts from it, and that a light's actual state is never adopted as desired, not even at startup. A first run with no file starts at the default.

## Considered Options

- **Lights are the truth, no stored state.** Commands write absolute values and the app only displays disagreement. Rejected because a light that missed a write stays wrong until the next manual command.
- **App holds the desired state in memory and the CLI talks to it over a local socket.** Rejected because the CLI would fail or need a second code path when the app is not running.
- **Adopt the lights' state when all lights agree with each other.** Rejected because it makes two sources of truth, and after a power cut all lights agree at their power-on values, which would be adopted wrongly.

## Consequences

- Anything that changes the lights without going through keylight (the Stream Deck's Elgato plugin, Elgato Control Center) is reverted at the next poll. Other tools must call the CLI.
- The CLI and the app both write the file, so every change is a locked read-modify-write with an atomic replace, and the writer re-reads after applying to catch a change that landed in between.
- With the app closed the CLI still works, but nothing corrects drift until the app runs again.
