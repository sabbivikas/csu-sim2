# Net agent (Phase 1, client side): overnight 4 Dec 2026

Brief items 2, 3, 4 (client), 5 (client), 6 (client): the Godot client's side of multiplayer for thousands,
guest accounts and the server-authoritative economy. Server side: `docs/overnight/relay.md` (relay agent).

## What was built

1. **Protocol and connection** (`scripts/net/protocol.gd`, `scripts/net/relay.gd`, `scripts/features/net.gd`)
   - Old messages unchanged (byte-compatible; the classic game and `tools/net/relay.mjs` still work: an old relay
     ignores the new types).
   - Position `s` at most **5 a second** (was 10) and **nothing while standing still**: `Protocol.moved_since()`
     sends only when the player moved > 3 cm, turned > 0.03 rad, mounted/dismounted or changed speed; the first tick
     after stopping still sends (the final position, speed 0). After 50 s of silence a `{"t":"ping"}` (the relay
     answers it with its hibernation auto-response, so idle players do not wake the Durable Object).
   - New messages: `acct` (create guest / resume with id + key / reserved `google_token`), `recover`, `profile`,
     `act`/`res`/`st`/`ev`, `emote` up/down, `hop`, `ping`/`pong`.
   - Order on connect: `{t:'acct', id?, key?}` at once, then `hello` when the account is answered (or after 3 s,
     for old relays), then `profile` (name + look) 0.5 s later and whenever the look changes.
   - **Zone hand-off** `{t:'hop', url}`: followed only to the same scheme + host + port as the relay we were given
     (the account key is sent there). `relay.hop(url)` reconnects without reporting a close; net.gd resumes the
     account and re-sends `hello` quietly (no chat line), keeps every other player drawn where they were, matches
     them to their new ids on `join` (by `aid` if the relay sends it, else by name), and removes those not seen
     again within 4 s. The player notices nothing.
   - The socket is closed in `_exit_tree` (an open WebSocketPeer at exit aborted the desktop build once).
2. **Accounts UI** (`scripts/features/account.gd`): device storage `csu.acct.v1` `{id, key, code?}` via
   common.gd `save_json`. A new guest's recovery code is shown once the player is playing (not over the title
   screen), in a panel "Write this down to play on another device" with the code in groups of four, **Copy** and
   **I wrote it down** (the code is kept on the device only until that press). "**Play on another device**": a
   button top-right on the title screen and a row in the settings Online tab (with "Guest account xxxx, saved on
   the campus server"), a panel to type the code; on success the server's name and look replace this device's
   (saved locally, applied to the avatar) and `look`/`profile` are re-sent. Both entries are added at run time
   without editing ui.gd / settings.gd (they use `register_title_button` / `register_online_row` instead if those
   hooks are ever added). **Google sign-in hook**: `GOOGLE_SIGN_IN := false`, a hidden disabled "Sign in with
   Google" button in the recovery panel, `sign_in_google(token)` sends `{t:'acct', google_token}` (documented in
   the file header: what to turn on).
3. **Drawing others** (net.gd): at most **30 full characters** (skeletons) among other players, **12 on phones**,
   the nearest (re-ranked 4 times a second by setting `lod_distance` 0 on the rest); everyone else the existing
   crowd MultiMeshes; none beyond 170 m (`view_distance` raised to 170 so 160-170 m are drawn too). person.gd's
   global `max_near` is raised to the same number while other players are present and restored after. Received
   emotes: `person.play_emote(e)` (present: the anim agent added `play_emote`, `stop_emote`, `emote_length`), held
   for `emote_length(e)` while that person stands still, stopped when they move; without the method, a wave.
4. **Economy client** (`scripts/features/economy.gd` = `main.features.economy`) exactly as the contract:
   `request(action, params)`, `signal result(action, ok, error, state)` (deferred, one per request), `signal
   changed(state)`, extra `signal event(kind, text)` (also shown with `ui.show_banner`), `me()`, `online()`,
   `money()`. Online: `act` with a request id, `res`/`st`/`ev` handled; requests made while reconnecting wait up to
   20 s, then fail with `"offline"`; no answer in 15 s fails with `"timeout"`. Offline: `scripts/econ/econ.gd`
   runs the GDScript rules on the world in `csu.econ.v1`, `<domain>.tick` at start and every 60 s. New player:
   `start_money_cents` from data/college.json, origin "".
5. **Offline runner** `scripts/econ/econ.gd`: dispatch by prefix to `scripts/econ/<domain>_rules.gd` (guarded with
   `ResourceLoader.exists`; a file that does not compile is reported once and treated as missing), deep copy in, a
   failed action changes nothing; missing domains answer like the relay's stubs; `core.state` as
   `relay/src/rules/core.js`; `data` built with the same keys as `relay/tools/gen.mjs` (college, housing, jobs,
   exams by path); `state_for()` = player + units/groups they belong to.
6. **Tests**: `tests/test_econ_rules.gd` (every `tests/econ/*_cases.json` action case), `tools/net/test_protocol.gd`
   (extended), `tools/net/test_live.gd` (new: the protocol against a running relay, headless, with `--zones` for the
   hand-off), `tools/net/mock_relay.mjs` (new: a no-dependency mock of the new protocol, used when wrangler is not
   available), `tools/net/mp_tour.sh` (new: two windowed Godot clients through the mock or wrangler dev).

## Files

New: `scripts/features/account.gd`, `scripts/features/economy.gd`, `scripts/econ/econ.gd`,
`tests/test_econ_rules.gd`, `tools/net/test_live.gd`, `tools/net/mock_relay.mjs`, `tools/net/mp_tour.sh`,
`docs/overnight/net.md`. Changed: `scripts/net/protocol.gd`, `scripts/net/relay.gd`, `scripts/features/net.gd`,
`tools/net/test_protocol.gd`. Shots: `shots/net/` (mp_a.png, recovery_code.png, recover.png, title.png,
settings_online.png, crowd60.png; 1280x720).

## How to test

```
gtimeout 600 godot --headless --path . --script res://tools/net/test_protocol.gd          # 54 PASS
gtimeout 600 godot --headless --path . --script res://tests/test_econ_rules.gd            # all econ cases
node tools/net/mock_relay.mjs 8150 &                                                      # or the real relay:
#   cd relay && node tools/gen.mjs && npx wrangler@4 d1 migrations apply csu-game --local --persist-to /tmp/x &&
#   npx wrangler@4 dev --local --port 8790 --var SHARDS:one --var PUBLIC_WS:ws://127.0.0.1:8790 --persist-to /tmp/x
gtimeout 120 godot --headless --path . --script res://tools/net/test_live.gd -- --server=ws://127.0.0.1:8150 [--zones]
tools/net/mp_tour.sh mock          # two windowed clients, mock relay, hand-off after 15 s
tools/net/mp_tour.sh wrangler      # the same through the real relay (wrangler dev on 8791, its own local D1)
```

Switches (desktop `--x`, web `?x`): net `--net-emote=NAME [--net-emote-every=S]`, `--net-walk=S`, `--net-log`,
`--net-stats` (now also `max_near`, `people_near`); account `--acct-reset`, `--acct-store=NAME`, `--acct-show`,
`--acct-recover=CODE`, `--acct-settings`; economy `--econ-offline`, `--econ-reset`, `--econ-log`,
`--econ-try=action:{json}`.

## Results (4 Dec 2026, this Mac)

| Test | Result |
| --- | --- |
| `tools/net/test_protocol.gd` | **54 PASS, 0 FAIL** (22 old + 32 new: rate, still/moving, acct, recover, profile, act, emote, ping, parse of acct/res/ev/emote, hop host rule, the five scripts load) |
| `tests/test_econ_rules.gd` | **239 passed, 0 failed** (232 cases: housing, jobs, school; + 7 runner checks), 6 skipped (college clock vectors). Earlier tonight jobs_rules.gd did not compile (jobs agent mid-edit) and the runner reported it as one clear FAIL |
| `tools/net/test_live.gd` vs mock | **28 passed, 0 failed** |
| `tools/net/test_live.gd` vs **real relay** (wrangler dev, SHARDS=one) | **28 passed, 0 failed** |
| `tools/net/test_live.gd --zones` vs **real relay** (SHARDS=zones) | **36 passed, 0 failed** (hop received walking lawn to west campus, url passes the same-host rule, account resumed on the new shard, the watcher across the border still gets the walker) |
| `tools/net/mp_tour.sh mock` | **15 PASS, 0 FAIL**: both joined, accounts, chat both ways, wave and dance both ways, economy online and answered by the server, both hand-offs quiet, A kept B drawn through its hand-off, at most **5** `s` in any second while walking, **0** in every 5 s window after stopping |
| `tools/net/mp_tour.sh wrangler` (real relay) | **10 PASS, 0 FAIL** (same minus the mock-only hand-off and rate counters); `shots/net/mp_a.png`: A's view, B 3 m away mid-dance with name tag, "2 on campus now" |
| Account UI | `recovery_code.png` (panel, code, Copy, I wrote it down), `recover.png` (code typed, "Welcome back, Player R"; the second device then joined as Player R and the server kept the name), `title.png` (Play on another device top right), `settings_online.png` |
| 60 players around the spawn (bots, mock) | desktop: 60 shown, **23 player skeletons** (+1 own) under `max_near` 30, 8.3 ms avg; phone mode: `max_near` 12, 5 player skeletons; net.gd 0.32 ms/frame, 18 KB/s down, ~0 up while standing (`crowd60.png`) |
| Offline economy in game (`--server=off`) | `economy: offline (no relay), rules for housing, school` then `housing.set_origin ok`, world saved in `csu.econ.v1` |

## Overnight decisions

- Hello waits for the account answer (max 3 s) so the relay knows the account before the player joins; old relays never answer, so after 3 s hello goes anyway.
- The recovery code is shown only once the player presses Play, not on the title screen: someone opening the game on a second device to enter their code would otherwise first be shown a throwaway guest's code.
- The code is stored on the device until "I wrote it down" (so a closed tab does not lose it forever); it is deleted on that press.
- A new device still creates a guest account first (the relay needs an account for the economy before the player can type a code); after recovery that guest is simply unused.
- After `recover`, no `profile` is sent until the answer arrives, and the server's name/look replace the device's (otherwise the new device's default look would overwrite the saved one: seen in a test and fixed).
- Hand-off only to the same scheme, host and port: the account key goes wherever the hop points.
- After a hand-off, others are matched by account id (`aid`) if the relay adds it to `join`, else by name; unmatched ones disappear after 4 s.
- Economy mode is decided once per session: online if the relay answers the account within 10 s, else offline for the rest of the session (a late connection does not swap money, lease and grades in the middle of play). The offline world (`csu.econ.v1`, player id `local`) is separate from the server's; it is not uploaded (clients never set money).
- Requests made before the mode is known are queued; while reconnecting they wait 20 s then fail "offline"; no answer in 15 s fails "timeout".
- `event` signal added (not in the contract) and events shown as a 5 s banner, so rent reminders reach the player even if a domain UI is closed.
- Keepalive is `{"t":"ping"}` after 50 s of silence, exactly the string the relay registers for its hibernation auto-response.
- Full-character cap uses person.gd's own `lod_distance` per player (0 = crowd) plus raising the shared `max_near` to 30 (12 phones) while players are present; the person budget is shared with NPCs (anim agent's file), so NPCs near the camera share those 30.
- Emote names are not restricted to a list (lower-case letters, digits, `_`, 16 chars); person.gd maps unknown names to a wave.
- Two test clients on one machine share user://, so `--acct-store=NAME` keeps their accounts apart.
- wrangler dev for my tests runs on ports 8790-8792 with its own `--persist-to` folder, never 8787 or `relay/.wrangler` state the relay agent uses.

## Not done / known issues

- Web build not exported or run (not allowed tonight): `localStorage`, clipboard Copy and `wss://` behaviour in a browser are untested (all go through existing, browser-tested paths: common.gd save_json, DisplayServer.clipboard_set, WebSocketPeer).
- In-game hand-off was run against the mock (both clients); against the real relay only through `test_live.gd --zones` (raw protocol), not with two game windows walking across a border.
- `ping` got no `pong` from wrangler dev in `test_live.gd` (informational: nothing depends on the answer).
- Some desktop runs aborted at exit (`recursive_mutex lock failed`, exit 134) while other agents' scripts were mid-edit (person.gd / school.gd parse errors in the same log); runs without those errors exited 0, with and without a relay and with 60 players.
- Skeleton budget: with 60 players within 6 m, only 23 player skeletons of the 30 were used: person.gd ranks every person ever added, including ones not visible (interiors), whose stale distances keep slots (request 4 below).

## Integration requests

1. `scripts/features/ui.gd` (lead, optional): a hook instead of my run-time button: `func register_title_button(text: String, fn: Callable)` that adds a small button top-right of `_title`; account.gd already calls it when present.
2. `scripts/features/settings.gd` (lead, optional): `func register_online_row(text: String, fn: Callable)` adding a button to the Online page; account.gd already calls it when present. Also refresh `_status.text` from `net.status_text()` while the panel is open (it is read once at `open()`, so it can say "Connecting..." after joining).
3. Anim agent / `scripts/features/avatar.gd` (where the player triggers an emote): also call `var n = main.features.get("net"); if n and n.has_method("send_emote"): n.send_emote(name)` so other players see it (names: wave, dance / dance1-3, yawn).
4. Anim agent, `scripts/people/person.gd` `_rank_all()`: skip people that are not visible in the tree (or reset their `_dist` to INF when hidden), so hidden interior NPCs do not hold skeleton slots.
5. Relay agent (optional): include `aid` (account id) in `join` so a hand-off keeps people matched even when two have the same name.
6. Lead, web export `html/head_include`: `<script>window.CAMPUS_RELAY = "wss://relay.csusimulator.com";</script>` once the relay is deployed (net.gd reads it; without it the web build plays alone unless `?server=`).
7. Lead, DESIGN.md "Overnight decisions": copy the decisions above.
