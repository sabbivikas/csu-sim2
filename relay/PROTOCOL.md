# csu-relay wire protocol (overnight build, 4 Dec 2026)

JSON text frames over one WebSocket: `wss://relay.csusimulator.com` (any path; production). Frames up to 4096
bytes (bigger: the socket is closed, code 1009). Unparseable JSON closes the socket (as the old relay did).
Unknown `t` values are ignored. Positions are world metres (+x east, +z south); `h` is the **old game's** heading
(0 faces +Z) as in `scripts/net/protocol.gd`.

## Old messages (byte-compatible with `tools/net/relay.mjs`; the classic three.js game uses only these)

| Up | Meaning / limits |
| --- | --- |
| `{t:'hello', look}` | join (once). `look` cleaned exactly like the old relay (12 strings `^[a-z]{1,10}$`, 6 colour ints, `name` ≤ 16) |
| `{t:'look', look}` | changed look; at most 2 a second |
| `{t:'s', x, y, z, h, r, v}` | position; **at most 5 a second used** (faster ones are dropped, the last position is kept), stationary checkout can refresh a sample |
| `{t:'chat', text}` | campus chat: 1 a second, 140 characters, control characters → spaces |

| Down | Meaning |
| --- | --- |
| `{t:'welcome', id, name}` | your id (an integer) and name ("Viking N" if none) |
| `{t:'count', n}` | connections on the campus (sent on connect, then at most every 2 s when it changes) |
| `{t:'join', id, name, look}` | a player came within 170 m of you (interest management; see below). Players signed in with an account also carry `aid` (their account id, e.g. `"gK3M..."`), an extra field old clients ignore; use it to pair people across a hop |
| `{t:'leave', id}` | a player went past 185 m, or left |
| `{t:'look', id, name, look}` | a player you know (or you) changed look |
| `{t:'snap', p:[[id, x, y, z, h, r, v], ...]}` | positions, at most 40 per message (several messages if more) |
| `{t:'chat', id, name, text}` | campus chat, to everyone on the shard |

Differences from the old relay that old clients cannot tell apart from normal play: `join`/`leave` follow distance
(not connection), snaps carry only players within 170 m who moved recently, and a player who stops is sent for
3 s more and then not at all (clients keep the last position).

## Interest management

- within 60 m: every new position (up to 5 a second each);
- 60-170 m: about 3 a second;
- beyond 170 m: nothing (`leave` past 185 m, `join` again within 170 m);
- standing still: snaps for 3 s after the last move (so interpolated speed falls to 0), then none.

## Cleveland weather

Joined Godot clients receive `{t:"weather", interval, expires, current}` after welcome and on the quarter-hour broadcast. All room shards use one SQLite-backed Durable Object named `cleveland-weather`. It reserves each upstream attempt in storage before contacting NOAA. A join can bootstrap an empty cache. Subsequent joins and zone hops reuse the broadcast observation.

The source is the latest METAR at Cleveland Burke Lakefront Airport (KBKL). The relay maps reported weather and cloud coverage to the game’s weather code and converts temperature to Fahrenheit and wind to mph. `interval` is the refresh time in UTC quarter-hours since the Unix epoch. `expires` is Unix seconds, two hours after the station observation. A failed refresh retains the previous reading until that deadline. A null `current` selects fair weather. Clients discard out-of-order intervals. Personal sky presets affect rendering while multiplayer NPCs follow shared conditions. [NOAA Aviation Weather Center data API](https://aviationweather.gov/data/api/)

## New messages (Godot client only)

| Up | Down | Notes |
| --- | --- | --- |
| `{t:'acct'}` | `{t:'acct', id, key, code, st, name, look}` | create a guest. `id` = `"g"` + 12 Crockford base32; `key` = 43-char secret (store on the device); `code` = recovery code `XXXXX-XXXXX-XXXXX-XXXXX` shown **once** |
| `{t:'acct', id, key}` | `{t:'acct', id, st, name, look}` or `{t:'err', e:'bad key'}` | resume. Send right after connect, before `hello` (a `hello` sent meanwhile waits for it) |
| `{t:'acct', google_token}` | `{t:'err', e:'not yet'}` | reserved for Google sign-in |
| `{t:'recover', code}` | `{t:'acct', id, key, st, name, look}` or `{t:'err', e:'unknown code'}` | play on another device: a new device key; old devices keep working. Code: any case, spaces/dashes ignored, O→0, I/L→1 |
| `{t:'profile', name, look}` | (the usual `look` broadcast if joined) | saved in D1; returned as `name`/`look` in the `acct` answer; a `hello` without a name uses the saved name |
| `{t:'act', rid, a, p}` | `{t:'res', rid, ok, err, st}` | economy action `a` (`core.*`, `housing.*`, `jobs.*`, `school.*`, `food.buy`, `food.eat`, not `*.tick`), params object `p` (≤ 2000 bytes JSON). `st` is always your current state |
| | `{t:'st', st}` | pushed when your state changed by someone else's action or a tick |
| | `{t:'ev', kind, text}` | events (rent reminders, ...); events for offline players wait in D1 and arrive on the next `acct` |
| `{t:'emote', e}` | `{t:'emote', id, e}` | `e` lower-case `[a-z0-9_]` ≤ 16; sent to players within 60 m (not back to you); 1 a second, burst 3 |
| `{t:'ping'}` | `{t:'pong'}` | keepalive; answered without waking the Durable Object (auto-response) |
| | `{t:'hop', url}` | zone hand-off to another shard (only when the relay runs with `SHARDS=zones`) |
| | `{t:'err', e}` | `not yet`, `bad key`, `unknown code`, `slow down`, `already signed in`, `signed in elsewhere`, `server busy` |

`st` = the Player dictionary of the contract (`{id, name, origin, money, created, lease, housing, jobs, school,
ledger, ...}`) plus `units: {id: Unit}` and `groups: {id: Group}` the player belongs to. Money is integer cents and
only ever changed by the rules functions on the server.

With an account, your `id` in `welcome`/`join`/`snap` is your account number (the same on every shard and every
session); without one (classic game) it is a per-connection number above 1,000,000.

## Food orders

Signed-in state includes `st.food_catalog`, the generated catalog version. A held serving appears in `st.meal` as `{venue, name, shape, serving_id}`. An empty hand has no meal field.

| Action | Required params | Success |
| --- | --- | --- |
| `food.buy` | `{catalog, order_id, venue, item}` | Charges integer cents, appends one debit to the last 50 ledger entries, and saves the meal. Venue and item must match the catalog keys exactly. |
| `food.eat` | `{catalog, order_id}` | Consumes the saved meal wherever the player is. Clients also send its `serving_id` to guard against a newer meal from another device. |

Send a fresh `s` with finite numeric coordinates after signing in and before buying. The relay uses the latest accepted sample on that socket for up to 10 seconds. Repeating the same position refreshes it. Checkout checks the serving side, height and horizontal distance to the catalog counter. Opening and meal periods use server time in Cleveland. Date overrides precede date-range schedules, which precede weekly hours. The previous service day can extend past midnight. Marketplace entry uses the jobs swipe price. Takeout and retail use catalog cents.

Use a new `order_id` for each logical action (1–96 ASCII letters, digits, underscores or hyphens). Persist the original parameters across timeouts, reconnects and retries. Each successful `res` includes `receipt: {order_id, action, catalog, at, cents, meal}`. `at` is Unix seconds and `cents` is the positive price paid or zero for eating. The durable receipt, debit and held meal commit in one transaction. Replaying a committed action returns the original receipt and current state, even after consumption, a catalog update or a reconnect. A player reusing a committed ID with different action parameters gets `order_id already used`. Refusals leave the ID available. Different accounts may use the same ID independently.

## Hop (zone hand-off) — exact client behaviour

Only sent when the relay is deployed with `SHARDS=zones` (the free-plan deployment uses `SHARDS=one`: all six zones
in one Durable Object, hand-off between zones happens in memory and no `hop` is ever sent). Only sent to clients that
signed in with `acct` (the classic game never gets one).

1. On `{t:'hop', url}`: check `url` has the same scheme and host as the relay address in use (`Protocol.hop_ok`);
   otherwise ignore it. `url` is `<scheme>://<host>/?shard=<name>`.
2. Close the current socket (normal close 1000) and open `url` at once. Do **not** show "disconnected", do not clear
   other players, do not count it as a reconnect attempt.
3. On open send, in this order: `{t:'acct', id, key}` (the stored account), then `{t:'hello', look}` (same look).
4. The answer is the usual `acct` then `welcome` with the **same id** as before. Keep the existing peers: the new
   shard already knows the players near the border and sends `join` only for ones you did not have; ids you get a
   `join` for that you already have: just update name/look. Players you had that are not near any more get `leave`.
5. Keep sending `s` as normal. If the new socket fails to open, fall back to the normal reconnect path with the
   original relay address.

The old shard keeps drawing you for 2.5 s (no `leave`) until the new shard's border feed takes over, so others see
no flicker.

## Rate limits (per connection unless said)

all messages 30/s (burst 60; 300 dropped → closed 1008) · `s` 5/s · `chat` 1/s · `look` 2/s · `emote` 1/s burst 3 ·
`act` 4/s burst 8 (`res` with `err:'slow down'`) · `profile` 1 per 2 s · `acct` 6 tries per connection ·
`recover` 5 tries per connection and 30 failures per IP per hour · new accounts 30 per IP per 10 min and 300 per shard
per hour · 12 connections per IP · 600 connections per shard.

## Exams: the paper without the key (review 4 Dec 2026)

`{t:'act', a:'school.paper', p:{code, exam}}` opens an exam of this college week; the answer's `st.school.open.paper`
is `{title, q: [{s, c: [4 choices]}]}`, without the key. The relay mixes its secret `EXAM_SECRET` (a Worker secret,
`wrangler secret put EXAM_SECRET`; read as `env.EXAM_SECRET`) into the exam seed, so the key cannot be computed from
the public data; unset (local dev, tests) the seed is the public one. Hand in with
`{a:'school.exam', p:{code, exam, answers: [int]}}`; the server scores with the seed the exam was opened with.
Compatibility for one release: `school.exam` without `answers` still opens an exam with the public seed (clients of
the previous release build that paper themselves); remove it in the next release. A new client that gets
`unknown action` for `school.paper` (a relay of the previous release) falls back to that old open.

## Economy dispatcher (server)

`act` → queue (one action at a time per shard) → run due ticks (`housing.tick`, `jobs.tick`, `school.tick`, at most
once a minute per player; also on `acct` and every 5 minutes by alarm while online) → load the rows the action needs
from D1 (the player; units/groups named in their row or the params; units of `params.building`; players by
`params.name`/`who`; members of loaded units/groups; plus the rules module's optional
`needs(world, pid, action, params, data) -> {players, units, groups, buildings}`) → `apply(world, pid, action, params,
now, data)` → refuse if any money is not an integer → write only the changed rows in one D1 batch; every UPDATE sets
`ver = old + 1` and a trigger aborts the batch if someone else wrote the row first (reload, retry up to 3 times).
