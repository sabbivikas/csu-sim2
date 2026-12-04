# Cloudflare free-plan limits and the relay's capacity (viewed 4 Dec 2026)

All figures from Cloudflare's docs, read on 2026-12-04 (page "last modified" dates in brackets). Account plan:
Workers **Free**; zone csusimulator.com: **Free Website** (checked with the Cloudflare API the same night).

## Limits that matter

| Product | Free limit | Source |
| --- | --- | --- |
| Workers requests | 100,000 / day (reset 00:00 UTC); over it: error 1027 | https://developers.cloudflare.com/workers/platform/pricing/ (2026-12-03), https://developers.cloudflare.com/workers/platform/limits/ (2026-11-25) |
| Workers CPU | 10 ms per request (our Worker only routes the upgrade) | workers/platform/limits |
| Workers script size | 64 MiB uncompressed (ours: ~170 KB with data) | workers/platform/limits |
| WebSocket through a Worker | the Upgrade is one Worker request; messages are not Worker requests | workers/platform/pricing (footnote 2) |
| Durable Objects requests | 100,000 / day. HTTP requests, **each RPC call**, WebSocket messages and **alarm invocations** count | https://developers.cloudflare.com/durable-objects/platform/pricing/ (2026-11-13) |
| WebSocket billing | 1 request to open; **incoming messages billed 20:1** (20 messages = 1 request); outgoing messages free; protocol pings free | durable-objects/platform/pricing (footnote 2) |
| Durable Objects duration | 13,000 GB-s / day; billed at 128 MB per active object; objects that can hibernate are **not** billed while idle; `setWebSocketAutoResponse` replies add no duration | durable-objects/platform/pricing (footnotes 3-5) |
| DO storage | SQLite-backed objects only on Free; 5 GB per account; `setAlarm()` = 1 row written | durable-objects/platform/pricing |
| DO throughput | soft limit ~1,000 requests / second per object (then queued, then "overloaded") | https://developers.cloudflare.com/durable-objects/platform/limits/ (2026-11-13) |
| Hibernation | `setTimeout`/`setInterval`, alarms and incoming events keep an object awake; attachments ≤ 16 KiB survive hibernation | https://developers.cloudflare.com/durable-objects/best-practices/websockets/ (2026-11-18) |
| D1 rows read | 5,000,000 / day | https://developers.cloudflare.com/d1/platform/pricing/ (2026-10-30) |
| D1 rows written | 100,000 / day | d1/platform/pricing |
| D1 storage | 5 GB per account, 500 MB per database, 10 databases | https://developers.cloudflare.com/d1/platform/limits/ (2026-11-30) |
| D1 queries | 50 per Worker invocation on Free (a `batch()` counts as one) | d1/platform/limits |
| Over a free limit | operations of that type fail with an error until 00:00 UTC; **no charges** on Free | durable-objects/platform/pricing, d1/platform/pricing (FAQ) |

## What the relay costs (design: `relay/`, measured: `tools/net/bots300.mjs`)

Per player, measured with 300 local bots (docs/overnight/relay.md):
- Godot client: `s` at most 5 a second while moving, nothing while standing, `{t:'ping'}` every 50 s while still
  (auto-response). Average with play that is half walking, half standing: **~2.5 incoming messages a second**.
- Classic three.js client: sends `s` 10 a second all the time (old net.js; the relay uses only 5 of them but every
  incoming message is billed): **~10 a second**.
- Other messages (chat, look, emote, act): < 0.1 a second.
- Downstream (free): ~7.5 KB/s and ~12 messages a second per player with 300 on campus.

Durable Objects requests (the binding limit):
- 100,000 requests × 20 = **2,000,000 incoming messages a day**.
- Godot player: 2.5 × 3,600 = 9,000 messages = **450 requests per hour played** → **~220 player-hours a day**.
  With 30-minute sessions that is **~440 players a day**; with 20-minute sessions ~660.
- Classic player: 10 × 3,600 / 20 = **1,800 requests per hour** → ~55 player-hours a day.
- Fixed costs: 1 request per connection (+1 Worker request), 1 per alarm (every 5 min while anyone with an account is
  online: ≤ 288 a day), ticks and D1 calls cost no DO requests.
- Sustained average: 2,000,000 / (2.5 × 86,400) = **~9 players online on average all day**.
- Peak concurrent: one Durable Object takes ~1,000 requests a second (soft limit); at 2.5 a second that is ~400
  players at once (300 bots measured locally: 1,840 messages/s in, 10 % of one CPU core). But the daily budget then
  lasts 2,000,000 / (400 × 2.5) = 2,000 s ≈ 33 minutes. A realistic peak: **~200 concurrent for one hour**
  (2,000,000 / (200 × 2.5 × 3,600) ≈ 1.1 h), or 100 concurrent for 2.2 hours.

Durable Objects duration (not binding with `SHARDS=one`):
- One object awake 24 h = 86,400 s × 0.128 GB = 11,059 GB-s < 13,000. The campus object sleeps (hibernates) when
  nobody has moved for ~6 s (snapshot loop stops; WebSockets stay open), so real use is lower.
- With `SHARDS=zones` six objects could be awake at once (up to 66,355 GB-s/day) plus border-feed RPC requests (5 a
  second per busy border pair = 432,000 a day): **paid plan only**. This is why the deployment uses one shard.

D1 (not binding):
- Per session: account resume 2-3 reads + 1 write; ticks on connect and every 5 minutes: ~6 reads, writes only when a
  row changes; an action: 3-30 reads (listings: every occupied unit row), 1-4 writes.
- At ~20 actions and 12 ticks an hour: ~500 reads and ~50 writes per player-hour → 100,000 writes = 2,000
  player-hours, 5 M reads = 10,000 player-hours a day. Both far above the DO-request ceiling.
- Storage: a player row is ~2-5 KB (ledger of 50) → 500 MB ≈ 100,000+ players.

## Summary

**Free plan: about 220 player-hours a day ≈ 400-650 players a day (20-30 minute sessions), peaks of ~200 at once
for an hour, ~9 online on average around the clock.** The limit that bites first is Durable Object requests
(incoming WebSocket messages at 20:1). Classic-game players cost 4× a Godot player (they send 10 positions a second
even standing still). If the cap is hit, new connections fail until 00:00 UTC (7 pm Cleveland in winter) and both
games fall back to single-player; nothing is charged.

Levers if more is needed later, cheapest first: classic game sends 5 a second and nothing while standing (hand-over
note), Godot `s` at 3 a second (−40 %), Workers Paid ($5/month: 1 M DO requests/month included then $0.15/M) —
the owner's call, not made tonight.
