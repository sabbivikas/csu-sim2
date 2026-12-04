# Multiplayer: sources (3 Dec 2026)

Multiplayer is not a real place, so no photos are involved. Its spec is the three.js game; everything below was
read or viewed on 3 Dec 2026.

| Source | What it gave | Viewed |
| --- | --- | --- |
| `~/projects/csu-sim/tools/relay.mjs` (read only) | The wire protocol: message names and fields, limits (80 connections, 1024-byte frames, `s` at most every 45 ms, chat once a second and 140 characters, look once per 500 ms), snapshots ten times a second in groups of 40, look cleaning (12 string fields `^[a-z]{1,10}$`, 6 colour ints, name up to 16 letters/digits/` _.-`), the default name "Viking N", `HOST`/`ALLOWED_ORIGINS` | 3 Dec 2026 |
| `~/projects/csu-sim/src/net.js` (read only) | Client behaviour: relay address (`?server=`, `window.CAMPUS_RELAY`, localhost:8138), hello on Play, 10 states a second, 0.15 s interpolation delay with up to 12 snapshots, heading the short way round, 170 m draw range, 70 m tag range, 6 s bubbles, 7 chat lines fading after 14 s, reconnect after 2·2^n s up to 5 times, chat only ever inserted as text | 3 Dec 2026 |
| `~/projects/csu-sim/src/main.js` (read only) | Heading convention (h = 0 faces +Z; velocity = (sin h, cos h)·speed), Enter or / opens chat, `net.setLook` on editor Done, what `s` carries (`riding`, `speed`) | 3 Dec 2026 |
| `~/projects/csu-sim/index.html` (read only) | Look of tags, bubbles, chat log, chat box ("Say something to campus", 140 max), `#online` text, no-tags / no-chat settings | 3 Dec 2026 |
| `~/projects/csu-sim/src/settings.js` (read only) | Online tab: "Name tags", "Campus chat" | 3 Dec 2026 |
| https://docs.godotengine.org/en/stable/classes/class_websocketpeer.html | `WebSocketPeer` defaults (in/out buffers 65,535 B, 4,096 queued packets, heartbeat off), web export uses the browser's WebSocket and has no custom handshake headers | 3 Dec 2026 |

## Choices made without a source (recorded so they are not mistaken for the old game's)

- Bodies for other players are built one per frame after joining (a new look's mesh takes a few ms); the old game
  built them at once.
- Animation speed comes from the whole snapshot buffer (about 1 s), not frame to frame, because the relay samples
  on its own 100 ms clock and single steps alternate between none and double.
- Riders: person.gd's `sit` lifted 0.42 m onto the saddle, plus the player's pedalling pose numbers from
  scripts/player/body.gd (old character.js) when near.
- No 12-player cap on full characters (old SHOWN = 12): person.gd already limits skeletons (8 desktop, 4 phone) and
  draws the rest with the crowd MultiMeshes.
- Test bots are named "Bot 01" ... "Bot 49": generic, no real people.
