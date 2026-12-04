# Part: multiplayer (other players, name tags, chat), 3 Dec 2026

## What was built

A port of the three.js game's `src/net.js` that talks to the **same relay** (`tools/relay.mjs`), byte for byte the
same messages, so one relay serves both games and old and new players see each other.

- **Wire format** (`scripts/net/protocol.gd`): up `hello {look}`, `look {look}`, `s {x,y,z,h,r,v}`, `chat {text}`;
  down `welcome`, `count`, `join`, `leave`, `look`, `snap {p:[[id,x,y,z,h,r,v]...]}`, `chat`. Positions are world
  metres in both games (same projection). Headings differ (old 0 faces +Z, ours 0 faces -Z): we send
  `h = heading + PI` wrapped, and turn received headings back. The look we send is only the relay's 12 string + 6
  colour fields and the name (the rebuild's new fields, scarf / eyes / features, are dropped as the relay would).
- **Connection** (`scripts/net/relay.gd`): `WebSocketPeer` (the only socket a browser has; the desktop build uses
  the same class), polled each frame, malformed messages ignored quietly, reconnect after 2, 4, 8, 16, 32 s then
  play alone (old behaviour).
- **Relay address** (`Protocol.relay_url`): `?server=` / `--server=` (`ws://host:port`, `wss://...`, a bare
  `host:port`, or `off`), else `window.CAMPUS_RELAY` on the web page, else `ws://<host>:8138` when the page is
  served from localhost. **None: single-player**, and the module does nothing (no socket, no UI): it prints
  `net: no relay address, playing alone`.
- **Joining**: `hello` with the saved look when Play is pressed (ui.gd mode `play`; at once when there is no title
  screen), position 10 times a second, `look` 0.6 s after the character editor's last change (avatar.gd
  `look_changed`; the relay drops looks closer than 0.5 s apart).
- **Other players** (`scripts/features/net.gd`): drawn 0.15 s behind real time, interpolated between snapshots
  (heading the short way round), in their own looks (checked by `Look.clean` first), with the avatar part's
  `person.gd` (`main.features.avatar.make_person`): the nearest 8 (4 on phones) get a skeleton, everyone else the
  shared crowd MultiMeshes. Idle / walk / run / jump from how they move (speed measured over the ~1 s snapshot
  buffer so legs do not flicker), riders on a bike (`scripts/player/bike.gd`) with the pedalling pose from
  `scripts/player/body.gd` when near. Not drawn past 170 m. Bodies are built one per frame after joining (a new
  look's mesh takes a few ms; 50 arrive at once).
- **Name tags and bubbles** (`scripts/net/overlay.gd`): one canvas item under every HUD panel; names within 70 m
  (dim white, dark outline), the last chat line in a rounded panel above the head for 6 s. Drawn grouped by kind
  so the canvas renderer batches them. Settings "Name tags" / "Campus chat" (old `tags` / `chat`) turn them off.
- **Chat** (`scripts/net/chat_ui.gd`): bottom-left, last 7 lines (sender dim), fading after 14 s, back at 0.7
  while typing; "N on campus now" / "You are the first one here" above; Enter (the settings `chat` key) or `/`
  opens the box ("Say something to campus", 140 characters) while connected; Enter sends, Esc closes; the player
  is held still while typing (`common.gd hold("chat")`), the mouse is freed and recaptured. On touch screens a
  Chat button goes in the right-hand column. Text is only ever set as plain Label text (never markup).
- **Settings**: `status_text()` feeds the Online tab ("Connected. 49 other players on campus." / "Not connected:
  playing alone.") through the hook settings.gd already has.
- **Tests and tools** (`tools/net/`): `relay.mjs` (an unchanged local copy of the old relay for tests only, header
  says so), `bots.mjs` (N clients in the old look format that walk / run / ride / stand round a point and chat,
  generic names "Bot 01".., prints bandwidth), `bench.sh` (relay + 49 bots + a second Godot client, then the
  spawn bench without and with this module), `test_protocol.gd` (22 checks of the wire format).

## Checklist rows (Multiplayer)

| Row | New status | Why |
| --- | --- | --- |
| Other players at their positions with their looks (net.js) | **done** (desktop) | built; two Godot desktop clients and 49 bots on the old relay saw each other in their looks, walking, running, riding (`players50.png`, `players_close.png`); web build not run (this task may not export) |
| Name tags | **done** (desktop) | 50 tags drawn, 70 m range, settings toggle; screenshots |
| Chat and chat bubbles | **done** (desktop) | client A's chat reached client B's log and bubble; the box opened by a real Enter key event held the player (`chat_typing.png`, log `chat box open=true, player held=true`) |
| Same relay messages (hello, look, s, chat up; welcome, count, join, leave, look, snap, chat down) | **done** | all eleven used against the unmodified relay; `test_protocol.gd` 22 PASS; disconnect / relay restart / rejoin tested. Not yet run against a live three.js client in a browser at the same time (bots speak its exact format) |
| 50 players at once | **done** (desktop measured; phone measured in `--phone` mode on the desktop, not on a phone) | 50 others + tags + chat: +89 draw calls, +57k primitives desktop; +67 draw calls, +21k primitives phone mode; this module's own CPU 0.38 ms a frame at steady state; 15 KB/s down, 0.55 KB/s up per player |
| Relay address from `?server=`, single-player when none | **done** (desktop) | `--server=`, `off`, none tested; `window.CAMPUS_RELAY` and localhost rules written for the web, untested there |

## Files (all new; no shared file edited)

- `scripts/features/net.gd`
- `scripts/net/protocol.gd`, `scripts/net/relay.gd`, `scripts/net/overlay.gd`, `scripts/net/chat_ui.gd`
- `tools/net/relay.mjs` (test copy), `tools/net/bots.mjs`, `tools/net/bench.sh`, `tools/net/test_protocol.gd`
- `research/multiplayer-2026-12-03.md`
- `shots/multiplayer/*.png`

No class_name, no imports, no baked chunks, no manifest part, nothing added to the first download (scripts only,
a few KB).

## How to test

```
godot --headless --path . --script res://tools/net/test_protocol.gd        # 22 PASS, exit 0
node tools/net/relay.mjs 8140 &                                             # local relay (test copy)
node tools/net/bots.mjs --url=ws://127.0.0.1:8140 --n=49 --chat=2 &         # 49 players walking round the spawn
godot --path . -- --server=ws://127.0.0.1:8140 --net-name="Tester A"        # play; Enter or / to chat
godot --path . -- --server=ws://127.0.0.1:8140 --net-name="Tester B" --net-chat="hello" --net-chat-every=4
tools/net/bench.sh 8141 [--phone]                                           # cost, back to back
```

Switches (desktop `--x`, web `?x`): `server=URL|off`, `net-name=Name`, `net-chat=text` (+ `net-chat-every=S`),
`net-type=text` (opens the chat box with a real Enter event and types), `net-stats` (a `NET {...}` line every 5 s:
count, peers, shown, skeletons, bytes per second, this module's ms). `--nofeature=net` turns it off.

## Screenshots (`shots/multiplayer/`, 1280 x 720, 3 Dec 2026 14:00)

- `players50.png`: 49 bots + a second Godot client ("Tester A") round the spawn, seen from 12 m up: 50 name
  tags, chat bubbles, chat log, "51 on campus now".
- `players_close.png`: close view: walkers, two riders on bikes pedalling, tags, bubbles.
- `chat_typing.png`: the player's view with the chat box open and text typed.
- `bench_without.png`, `bench_with50.png`: the bench frames (phone mode, last `bench.sh --phone` run).

## Measured cost (desktop bench at the spawn, 1280 x 720, 12 s, back to back, 49 bots + 1 Godot client online)

| Case | Draw calls | Primitives | avg ms | p95 ms | render CPU ms |
| --- | --- | --- | --- | --- | --- |
| desktop, `--nofeature=net` | 733 | 923,809 | 11.67 | 12.12 | 3.40 |
| desktop, 50 other players | 822 | 980,965 | 14.18 | 16.67 | 4.60 |
| phone mode, `--nofeature=net` | 518 | 531,904 | 9.21 | 10.42 | 2.79 |
| phone mode, 50 other players | 585 | 553,076 | 11.01 | 11.67 | 3.49 |

- This module's own CPU (`net_ms`, message handling + interpolation + tags): **0.38 ms** a frame at steady state;
  about 0.45 ms of that is moving 50 people. During the first second after joining it builds one body per frame
  (about 3 ms each, cached by shape), so `net_ms` averages 2-4 ms over the first 5 s.
- Most of the frame-time increase is the 50 people themselves (person.gd / crowd_mm.gd: each distinct look is its
  own crowd shape, so 50 different players are up to 50 far draw calls; the avatar part measured 50 `--avatar-players`
  at +18 draw calls / +27k primitives in phone mode with shared looks).
- Name tags: drawn interleaved (first version) the phone-mode case was 676 draw calls; grouped by kind (outlines,
  names, boxes, bubble text) 608, then 585 in the final 12 s run.
- Bandwidth per player with 50 online (measured by the bots and the Godot client): **15 KB/s down** (two `snap`
  messages ten times a second), **0.55 KB/s up**; a join burst of 50 looks is about 17 KB once.
- The machine is shared and its load varies: compare draw calls and primitives; ms only within a pair.

## Sources

`research/multiplayer-2026-12-03.md` (the old relay, net.js, main.js, index.html, settings.js; Godot's
WebSocketPeer page). No photos are needed for this part. Labels: other players are people the players made
(their looks, their names); bots exist only in tests.

## Open problems

- **Web untested**: the export is not this task's to run. Browsers allow only `wss://` from an `https://` page,
  so the deployed site needs a `wss://` relay address (`?server=` or `window.CAMPUS_RELAY`); the old repo sets
  `window.CAMPUS_RELAY` nowhere in its sources, so where the live relay is, if any, is not known from this session.
- **Origin check**: a relay started with `ALLOWED_ORIGINS` refuses the desktop build (it sends no Origin header;
  `handshake_headers` could add one on desktop only). The web build sends the page's origin like the old game.
- **Not tested against a live three.js client at the same time** (the bots speak its exact format through the
  unmodified relay, and the old client's heading convention is what the bots use).
- Riders near the camera pedal; far riders use the crowd's `sit` (no pedalling). A rider's height is
  approximate (sit pose lifted 0.42 m).
- People inside buildings are drawn wherever they are, as in the old game; when you are outdoors the building
  shell hides them, but nothing culls them by interior zone.
- Distinct looks each add a crowd shape (up to 50 far draw calls for 50 different players).
- Headless runs sometimes crash with signal 11 in `scripts/world/streamer.gd:359` (`ps.instantiate()`), with or
  without this module's peers (seen twice in long headless client runs; windowed runs did not crash). Not from
  this part; reported for the streamer owner.

## Integration requests

1. `DESIGN.md`, parity checklist, Multiplayer: set every row as in the table above (done on desktop; web
   untested), e.g.
   - "Other players at their positions with their looks (net.js) | done on desktop (docs/parts/multiplayer.md); web untested"
   - "Name tags | done on desktop" ; "Chat and chat bubbles | done on desktop"
   - "Same relay messages ... | done (all eleven, unmodified relay; tools/net/test_protocol.gd)"
   - "50 players at once | done: +89 draw calls / +57k primitives desktop, +67 / +21k phone mode, 15 KB/s down per player"
   - "Relay address from ?server=, single-player when none | done on desktop; web rules written, untested"
   and the Step list's "Multiplayer (new)" row: "built (docs/parts/multiplayer.md)".
2. Web export (`export_presets.cfg`, `html/head_include`), only once the owner names a deployed relay: add
   `<script>window.CAMPUS_RELAY = "wss://<relay host>";</script>`. Without it the web build plays alone unless
   `?server=` is given (or the page is on localhost, where it tries ws://localhost:8138).
3. `scripts/features/settings.gd`: nothing required; `open()` already calls `status_text()` from
   `main.features["net"]`. Key rebinding of "chat" is honoured (net.gd reads `settings.action("chat")`).
4. `scripts/world/streamer.gd` owner: see the headless crash note above.
