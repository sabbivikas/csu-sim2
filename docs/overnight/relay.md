# Relay (Phase 1, server side) — overnight build, 4 Dec 2026

The story update replaces public chat frames with friends-only Messages and roommate threads. Current behavior and local verification are in the [story report](../story/README.md). The sections below describe the original relay build.

## Built

- **Cloudflare Worker `csu-relay`** (plain JS ES modules, no build step besides a tiny data copy) with a
  SQLite-backed Durable Object class `Shard` using the **WebSocket Hibernation API**, and a **D1 database
  `csu-game`**. Live at **`wss://relay.csusimulator.com`** (also `https://csu-relay.sabbi-vikas.workers.dev`).
- **Old protocol byte-compatible** with `tools/net/relay.mjs` (hello/look/s/chat up; welcome/count/join/leave/look/
  snap/chat down; same look cleaning, chat 1/s 140 chars, look ≤ 2/s). Tested with old-protocol clients.
- **New messages** (contract): `acct` (guest create: id + 256-bit device key + one-time 100-bit recovery code;
  resume; `google_token` → `{t:'err', e:'not yet'}`), `recover`, `profile` (name + look in D1), `act`/`res`/`st`/`ev`,
  `emote` (to players within 60 m), `ping`/`pong` (auto-response, does not wake the object), `hop`.
- **Zones** (`relay/src/zones.js`, world metres from data/places.json + world.json): playhouse (x < -400), west
  (-400..-120, z < 125), lawn (-120..150), east (150..420), residential (x ≥ 420 and the Euclid Ave strip
  -400..-120, z ≥ 125: 1900 Euclid Lofts, The Edge, Rascal House), interiors (y ≥ 3.5: Innerlink at 4.6, upper
  floors). 15 m border hysteresis, 1 m height hysteresis.
- **Two shard layouts** (`SHARDS` var): `one` (deployed): all six zones in one Durable Object "campus"; zone changes
  are in-memory hand-offs (counted), the client keeps one socket, no `hop` is ever sent. `zones`: one object per zone;
  a signed-in player crossing a border gets `{t:'hop', url}` and reconnects (same id), and shards exchange the players
  within 185 m of each other's zones by RPC 5 times a second, so players near borders keep seeing each other with no
  leave/join flicker (tested). Classic clients never hop; they stay on their shard and still see neighbours via the feed.
- **Interest management**: `join` within 170 m, `leave` past 185 m; snaps within 60 m at every new position (≤ 5/s),
  60–170 m ~3/s, none beyond; a player who stops is sent 3 s more, then nothing (last position kept). Snaps chunked at
  40 entries.
- **Rate limits**: all messages 30/s; `s` 5/s (the last position is kept); chat 1/s; look 2/s; emote 1/s; act 4/s;
  profile 1/2 s; acct 6 tries/connection; recover 5 tries/connection + 30 failures/IP/hour (codes are 100 random
  bits, so brute force is impossible anyway); account creation 30/IP/10 min + 300/shard/hour; 12 sockets per IP;
  600 per shard; frames > 4096 bytes close the socket.
- **Server-authoritative economy** (`relay/src/econ.js`): per-shard action queue; loads the rows an action touches
  (player; units/groups in their row or params; units of `params.building`; players by `params.name/who`; members of
  loaded units/groups; plus the rules module's optional `needs()` — housing.js uses it), runs
  `apply(world, pid, action, params, now, data)` of `relay/src/rules/<domain>.js`, refuses non-integer money, writes
  only changed rows in one D1 batch with row versions (a trigger aborts the batch on a concurrent write; retried 3×),
  answers `res` with `st`, pushes `st` to other online players whose rows or units/groups changed, delivers `ev`
  (stored in D1 `inbox` for offline players, delivered on next `acct`). Clients can't run `*.tick` or unknown domains.
  Ticks (`housing.tick`, `jobs.tick`, `school.tick`) run on `acct`, before an action if ≥ 60 s since the last, and by a
  Durable Object alarm every 5 minutes while signed-in players are online.
- `relay/src/rules/core.js` (`core.state`, read-only); stubs in `relay/src/rules/stubs/` used only if a domain file is
  missing (all three real ones exist now and are used). Static data (`data/college.json`, `housing.json`,
  `jobs.json`, `data/exams/**`) bundled into `relay/src/gen/data.js` by `relay/tools/gen.mjs` (run by every npm
  script); 143 KB, upload 268 KiB / 71 KiB gzip.

## Files (all new)

`relay/wrangler.jsonc`, `relay/package.json`, `relay/.gitignore`, `relay/schema.sql`, `relay/migrations/0001_init.sql`,
`relay/src/index.js` (Worker), `relay/src/shard.js` (Durable Object), `relay/src/zones.js`, `relay/src/econ.js`,
`relay/src/accounts.js`, `relay/src/util.js`, `relay/src/ids.js`, `relay/src/rules/core.js`,
`relay/src/rules/stubs/{housing,jobs,school}.js`, `relay/src/gen/{data,domains}.js` (generated), `relay/tools/gen.mjs`,
`relay/test/{client.mjs,protocol.test.mjs,rules.test.mjs,zones.test.mjs,run-all.mjs,smoke.mjs}`,
`relay/PROTOCOL.md`, `relay/HANDOVER-classic.md`, `tools/net/bots300.mjs`, `tools/net/load_test.sh`,
`research/cloudflare-free-plan-2026-12-04.md`. (`relay/test/college.test.mjs` and `relay/src/rules/college.js` were
the lead's; unchanged.)

## How to test

```
cd relay && npm test                 # college + rules vectors + zones, then protocol tests against two local
                                     # wrangler dev relays (SHARDS=one and SHARDS=zones), fresh local D1 each
npm run dev                          # local relay on ws://127.0.0.1:8787 (wrangler dev + local D1)
tools/net/load_test.sh one 300 150   # LOCAL load test: wrangler dev + 300 bots; JSON in shots/relay/load-one.json
tools/net/load_test.sh zones 300 150 # same with one Durable Object per zone (hops, border feeds)
node relay/test/smoke.mjs wss://relay.csusimulator.com   # live smoke: ≤ 3 sockets at once, no load
npm run deploy                       # gen + remote D1 migrations + wrangler deploy (free plan)
```
`bots300.mjs` refuses any URL that is not localhost.

## Results

- `cd relay && npm test` (4 Dec 01:40 CST): **college 6/6, rules 232 passed / 0 failed** (tests/econ/housing,
  jobs, school case files against relay/src/rules/*.js), **zones 20/20, protocol SHARDS=one 41/41, protocol
  SHARDS=zones 45/45** (old-protocol clients, accounts, recovery and its limits, profile, economy through the real
  housing rules incl. two players matched into one unit with a pushed `st`, interest rates, standing still, emotes,
  `aid`, hop + border visibility). npm test: all passed.
- Net agent's Godot client (`tools/net/test_live.gd`) against this relay under wrangler dev: **28/28** (one),
  **36/36** (`--zones`, incl. hop hand-off).
- **Load test, local only, 300 bots** (200 Godot-protocol with accounts at ≤ 5/s and silent when standing, 100
  classic at 10/s), walking between real places across all zones, 150 s, steady state (after the 30 s ramp):

  | | SHARDS=one (deployed layout) | SHARDS=zones |
  | --- | --- | --- |
  | sockets open (min) | 300 | 300 |
  | messages into the relay | 1,842 /s | 1,852 /s |
  | messages out of the relay | 3,645 /s | 4,110 /s |
  | per bot down | 12.2 msgs/s, 7.5 KB/s | 13.7 msgs/s, 8.1 KB/s |
  | per bot up | 0.44 KB/s | 0.45 KB/s |
  | snap size avg / max | 661 B (18.7 entries) / 1,462 B | 675 B / 1,476 B |
  | workerd CPU (whole runtime, % of one core) avg / max | 9.6 % / 12.1 % | 11.1 % / 15.7 % |
  | workerd memory | 138 MB | 147 MB |
  | zone changes (in-memory hand-offs) | 239 | 252 |
  | hops (socket hand-offs) | 0 | 337, border feeds 59 RPC/s |
  | economy actions ok / sent, latency p50 / p95 | 614 / 614, 29 / 64 ms | 622 / 622, 22 / 80 ms |
  | errors: socket errors, unexpected closes, server errors, dropped | 0, 0, 0, 0 | 0, 0, 0, 0 |
  | players per zone at the end | lawn 86, west 79, playhouse 67, residential 47, east 21 | similar |

  It holds up comfortably (raw output: `shots/relay/load-one.json`, `load-zones.json`; earlier zones run with 600
  closes was caused by my own code edits reloading wrangler dev mid-run and is not counted).
- **Live smoke** (`node relay/test/smoke.mjs wss://relay.csusimulator.com`, ≤ 3 sockets at once, twice, last after
  the final deploy): **9/9** — classic + Godot clients see each other (join + snap), chat, emote, acct create
  ($2,000), economy action `housing.set_origin`, leave, resume with server-saved progress, recover on another device,
  `google_token` → `not yet`. No load test against live.

## Capacity (free plan; details and sources in research/cloudflare-free-plan-2026-12-04.md)

- Binding limit: Durable Object requests, 100,000/day, incoming WebSocket messages billed 20:1 → 2 M messages/day.
- Godot player ~2.5 incoming messages/s averaged (5/s walking, 0 standing) = 450 requests per hour played →
  **~220 player-hours/day ≈ 440 players/day at 30-minute sessions (~660 at 20 minutes)**; **~200 concurrent for
  about an hour** at peak (one object's ~1,000 req/s soft limit is ~400 concurrent); ~9 online on average all day.
- Classic game players cost 4× (10 positions/s even standing): ~55 player-hours/day if everyone were classic.
- Duration: one shard awake 24 h = 11,059 GB-s < 13,000 GB-s/day; the object stops its loop ~6 s after the last
  movement and can hibernate. D1: ~500 reads and ~50 writes per player-hour → 10,000 / 2,000 player-hours/day: not
  binding.
- Over a limit: requests fail until 00:00 UTC (7 pm Cleveland); both games fall back to single-player; no charges.

## Cloudflare resources created (account 219dcb0b370d0103b737398e8f632ffc, Workers Free; zone Free Website)

| Resource | Name | Id |
| --- | --- | --- |
| D1 database (region ENAM) | `csu-game` | `bbb11a42-7e82-48df-bd35-667466e2bfa9` (migration 0001_init applied remotely) |
| Worker | `csu-relay` | current version `9cd3397a-dcc3-4425-ba74-4e49a7dc84e0` (first deploy `b0189947-...`) |
| Durable Object class | `Shard` (SQLite-backed, migration tag v1) | object "campus" |
| Custom domain | `relay.csusimulator.com` → csu-relay | zone csusimulator.com `ceadbd6d89b4a94dea0aa615eaddfc72` |
| workers.dev route | `csu-relay.sabbi-vikas.workers.dev` | |

Nothing paid was used: no plan change, no payment method, no paid product.

## Overnight decisions

- Deployed with **one Durable Object for all six zones** (`SHARDS=one`), zones handled in memory — because on the free
  plan every cross-object RPC is a billed request (border feeds would be ~430,000/day per busy border) and six awake
  objects would exceed the 13,000 GB-s/day duration; one object also keeps one socket per client as the contract
  asks. Real per-zone sharding with `hop` is built and tested (`SHARDS=zones`) for a paid plan.
- Zone boundaries by x/z rectangles from data/places.json; "interiors" = height ≥ 3.5 m (Innerlink 4.6 m) because
  ground-floor interiors share the street's coordinates and the wire format carries no "indoors" flag.
- Interest: `join`/`leave` by distance (170 m in, 185 m out) instead of one join per connection — so a client never
  holds a stale far-away player; the client cannot tell the difference.
- Stopped players are re-sent for 3 s before going silent, because both clients compute walk speed from the
  snapshot buffer and would otherwise keep walking in place.
- `s` above 5/s is dropped (classic sends 10/s): the last accepted position is used; identical positions are not
  re-broadcast.
- Account number (D1 rowid) is the player's network id, so ids stay the same across hops and sessions; classic
  players get per-connection ids above 1,000,000.
- Device keys: 256 random bits, recovery code: 20 Crockford base32 characters (100 bits), both stored only as SHA-256.
  Recovery gives the new device its own key and leaves old devices signed in (play on two devices).
- Per-IP limits generous (30 creates/10 min, 30 recover failures/hour) because a campus Wi-Fi NAT puts many players on
  one IP; brute force is still impossible (2^100 codes).
- Economy writes use optimistic concurrency (row `ver` + SQLite triggers) inside one D1 batch rather than locks,
  because D1 has no interactive transactions; one action at a time per shard on top.
- Ticks: on connect, before an action (≥ 60 s since the last), and every 5 minutes by alarm while online (the
  contract says at most once a minute; 5 minutes saves D1 reads and alarm requests; 1 college hour = 8.6 real
  minutes, rent is counted in college days).
- Events for offline players are kept in a D1 `inbox` table and delivered on the next `acct`.
- Emotes are only sent to clients that used a new message (acct/ping/...), never to the classic game, in case its
  net.js does not ignore unknown message types.
- Static data bundled by a generate step (`tools/gen.mjs` → `src/gen/data.js`) instead of importing ../../data
  directly, so missing files (other agents) never break a build.
- `/stats` endpoint exists only with `--var STATS:on` (local); the live relay answers only a text line on HTTP.
- `join` carries `aid` (account id) for signed-in players (net agent's request, via the lead) so hops pair people
  reliably; classic players' `join` is unchanged.
- `tools/gen.mjs` only rewrites generated files when they change, because a rewrite makes every running
  `wrangler dev` (other agents run their own) reload and drop all sockets.
- Hop URLs use `PUBLIC_WS` when set (local dev rewrites the request host to the custom domain).

## Not done

- Two real **browsers** on the live relay (brief Phase 1.6): not possible from this agent (no web export allowed
  for agents); the live relay was smoke-tested with 3 node clients (classic + Godot protocol). The lead/net agent
  should do the browser check after the web build points at the relay.
- The "interiors" zone gets no players from the load test bots (they walk at y = 0); covered by the zones unit test.
- Per-IP and per-connection limits live in Durable Object memory, so they reset when the object hibernates or a new
  version deploys (acceptable: codes are unguessable).
- In `SHARDS=zones` mode `count` is per shard and `chat` is forwarded to every shard by RPC (paid-plan mode only).
- Google sign-in: only the reserved hook.

## Integration requests

1. **net agent** (`scripts/net/relay.gd`, `scripts/features/net.gd`): follow `{t:'hop', url}` exactly as
   `relay/PROTOCOL.md` "Hop" says (same scheme+host check you already wrote; close, reconnect, `acct {id,key}`, then
   `hello`; keep peers; same id comes back). The deployed relay never sends it today (`SHARDS=one`). The `acct`
   answer also carries `name` and `look` (saved profile). `{t:'ping'}` every 50 s while still is right (auto-answered
   `{"t":"pong"}`). Update the header comment of `scripts/net/protocol.gd`: relay limits are now `s` 5/s, look 2/s,
   frames 4096 bytes, 600 connections, 12 per IP.
2. **lead** (web export, `export_presets.cfg` / `html/head_include`): add
   `<script>window.CAMPUS_RELAY = "wss://relay.csusimulator.com";</script>` so the beta uses the relay by default.
3. **lead** (`DESIGN.md`): free-plan capacity line: "Relay on Cloudflare free plan: ~220 player-hours/day (≈ 440
   players/day at 30 min), peaks ~200 concurrent for an hour; limit = Durable Object requests (incoming WebSocket
   messages 20:1). research/cloudflare-free-plan-2026-12-04.md". Plus the overnight decisions above.
4. **classic game owner**: `relay/HANDOVER-classic.md` (set `window.CAMPUS_RELAY`; optional: send `s` 5/s and not
   while standing, 4× cheaper).
5. **housing / jobs / school agents**: rules must never change `Player.name` (the relay saves it from `profile`);
   `needs()` is supported (housing.js already uses it); ids of real players look like `g` + 12 base32 characters, and
   the loader finds players referenced anywhere in unit/group rows by that pattern.
