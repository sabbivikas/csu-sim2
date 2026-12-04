# Hand-over: pointing the classic three.js game at the new relay (4 Dec 2026)

The classic game (`~/projects/csu-sim`, served at the root of csusimulator.com) was **not** changed tonight: that
folder is not on this Mac and must not be edited by the overnight build. This note is what to change there.

## The one change needed

The relay is live at **`wss://relay.csusimulator.com`** (Cloudflare Worker `csu-relay`). It speaks the classic
game's protocol unchanged (`hello`, `look`, `s`, `chat` up; `welcome`, `count`, `join`, `leave`, `look`, `snap`,
`chat` down; same fields, same look cleaning, same limits for chat and look).

Either (preferred) add to the classic `index.html`, before `src/main.js` loads:

```html
<script>window.CAMPUS_RELAY = "wss://relay.csusimulator.com";</script>
```

or test first without deploying anything: open `https://csusimulator.com/?server=wss://relay.csusimulator.com`.

`net.js` already reads `?server=` and `window.CAMPUS_RELAY` (relayUrl()), so nothing else is required. The Godot beta
uses the same relay; players of both games see each other.

## What behaves differently (all compatible, worth knowing)

1. **`join`/`leave` follow distance.** A player gets `join` when someone comes within 170 m and `leave` when they go
   past 185 m (or disconnect), not one `join` per connection as before. `net.js` already handles any order of
   join/leave. The `count` message is still the number of people connected.
2. **Snapshots only carry players within 170 m who moved recently**: within 60 m every new position, 60-170 m about
   3 a second; someone who stops is sent for 3 more seconds, then not at all (keep drawing them where they are).
3. **ids** of classic players are numbers above 1,000,000 (Godot players with accounts have small numbers). They
   are still integers.
4. **Position rate**: the relay uses at most 5 `s` a second per player (the old relay used up to 20). `net.js`
   sends 10; every second one is dropped, which the interpolation hides.
5. Chat still goes to everyone (on the one campus shard).
6. No emotes are sent to the classic game (only to clients that use the new messages).

## Recommended (saves free-plan budget, optional)

Cloudflare bills every incoming WebSocket message (20 messages = 1 Durable Object request; 100,000 requests a day
free). A classic player sends 10 positions a second even when standing still, which costs 4 times a Godot player
(research/cloudflare-free-plan-2026-12-04.md). In `src/net.js`:

- send `s` every 200 ms instead of 100 ms (`SEND_EVERY`), and
- skip sending when position, heading, riding and speed are unchanged since the last `s` (send one keepalive
  `{"t":"ping"}` every 50 s while still if the page wants the socket kept open; the relay answers `{"t":"pong"}`).

That makes a classic player as cheap as a Godot one (~220 player-hours a day on the free plan instead of ~55).

## Checking it

`curl https://relay.csusimulator.com/` answers `campus relay (csu-relay): connect with a WebSocket...`.
Two browser tabs of the classic game with `?server=wss://relay.csusimulator.com` should see each other and chat.
