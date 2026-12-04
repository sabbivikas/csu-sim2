# Morning report: overnight build, 4 Dec 2026

All five parts of the brief (Phases 0 to 4) are built, tested and pushed to `main`. The relay is live at
**wss://relay.csusimulator.com** on Cloudflare's free plan. **The beta was not published**: `tools/publish_play.sh`
needs `~/.csu-deploy` (the copy of the live site), and this Mac doesn't have it. The live beta is unchanged.

This was a new Mac. I installed Godot 4.7.2 and its web export templates from the official GitHub release
(SHA-512 checked) and git-lfs, and turned `~/Downloads/csu-sim-godot-main` (a zip download) into a git
checkout of main. You ran `wrangler login` at 06:53 UTC. PR 1 (old-save test, class-time rounding) is merged.

Six agents built the parts in parallel under one contract (`docs/overnight/contract.md`). Each part's full report
is `docs/overnight/<part>.md` (relay, net, anim, housing, jobs, school).

## What's done

| Part | What it does now | Report |
| --- | --- | --- |
| Phase 0, movement and animation | 14 Mixamo clips mapped onto our 11-bone rig through BoneMap + SkeletonProfileHumanoid and baked into `assets/anim/clips.res` (128 KB). Idle, walk and run blend by real ground speed with matched playback; two-bone IK foot locking; jump, fall and land; stairs lean; sit down, sit, stand up; sleep; idle variety (looking around, texting, phone, yawn); emotes (X waves, F cycles 3 dances, an Emote button on phones) that other players see | `docs/overnight/anim.md` |
| Phase 1, multiplayer | Cloudflare Worker `csu-relay` + Durable Objects (hibernation) + D1 `csu-game`; old relay messages unchanged so the classic game works; six campus zones; full-rate updates within 60 m, reduced to 170 m, none beyond; at most 30 full characters (12 on phones); positions at most 5 a second and none while standing; guest accounts with a one-time recovery code ("Write this down to play on another device"); name and look saved on the server; a hidden Google sign-in hook; server-authoritative money, leases, shifts, wages, grades and credits; rate limits on everything | `docs/overnight/relay.md`, `docs/overnight/net.md` |
| Phase 2, housing first | College time: 1 real day = 1 college week (`data/college.json`, one value). New players get $2,000, choose domestic or international (F-1), and must sign a lease before classes and jobs open. 9 real buildings (Fenn Tower, Euclid Commons, The Edge, The Langston, 1900 Euclid Lofts, The Lumen, Tower Press, Euclid Grand, University Studios), 633 units, real prices dated 4 Dec 2026; groups by name or code, random matching, max 4 per unit, rent split evenly, deposit + first month, reminders, 2-day grace, late fee, eviction, renew or move at semester end. 9 interiors with lobby, stairs, corridor and a model unit. Apartment 301 unchanged, visitable, never rentable | `docs/overnight/housing.md` |
| Phase 3, jobs | 19 jobs: 10 on campus (Viking Marketplace, Student Center food, info desk, library desk and shelving, Rec Center desk, Parking Services BH 115, Viking Card office, tour guide, tutor, Resident Assistant) and 9 off campus (Rascal House, Bombay Chaat, Subway, Dunkin', Pizza Hut, YumVillage, Sittoo's, Café Ah-Roma, Yours Truly as a tipped server). Ohio $11.00/h, tipped $5.50 + tips with make-up; F-1 on campus only, 20 h a week; 14 playable shift tasks; warnings then firing; food, books and phone bills in one Budget panel; 9 restaurant interiors | `docs/overnight/jobs.md` |
| Phase 4, classes to graduation | The real Fall 2026 timetable runs on college time; 4 quizzes, a midterm and a final per course, multiple choice generated from each course's real title, subject and level (cached in `data/exams/`); credits (120 bachelor's, 30 master's or 32 in CIS, 90 PhD); academic notice below 2.0; graduation at the Wolstein Center (arena interior, names called, walk the stage, caps thrown, other players and NPC families present) | `docs/overnight/school.md` |

## Test results (final run, all on this Mac)

| Test | Result |
| --- | --- |
| `tools/test/all.sh` (whole headless suite, new tonight) | **18 of 18 suites pass**: geo, clock, hours, college, econ rules 239/239, protocol 54/54, school 51/51, exams 26/26, school flow 25/25, housing flow 22/22, jobs flow 33/33, people, player 44/44, anim 42/42, relay unit tests, housing rules JS 71/71, school rules JS 74/74, jobs rules JS 88/88 |
| `cd relay && npm test` (against `wrangler dev`) | all pass: college 6, rules 232, zones 20, protocol 41 (one shard) and 45 (zones) |
| Load test, local only, 300 bots for 150 s | no errors; 1,842 messages/s in, 3,645 out, about 10% of one CPU core; 614/614 economy actions, p95 64 ms |
| Live relay smoke test (3 clients) | 9/9 |
| **Two real Chrome windows on the live relay** (`tools/net/browsers_live.mjs`) | **6/6**: both connected and drew each other, chat both ways, wave and dance seen both ways |
| Tours with screenshots at the real time and weather | anim, net, housing 22/22, jobs, school 17/17 (each in its report) |
| Phone layout (Chrome, iPhone 13 portrait and landscape) | checked; I fixed two problems (see below) |

## Budgets (web build exported tonight, served locally, Chrome)

| Budget | Result |
| --- | --- |
| First download under 25 MB | **8.72 MB** brotli (was 8.21) |
| Playable under 10 s at 20 Mbit/s | **6.95 s** with the title screen, 7.0 s without (local server, so no internet latency; last night's live figure was 9.0–9.4 s) |
| 60 fps in Chrome | outdoors 120 fps (display cap), indoors 120, class-change crowd 120, lunch 100, **200 animated people + 30 players 112.8 fps** (worst frame 18.4 ms), real current time 120 |
| Foot slide | 0.0 cm per step with foot locking; far crowd without IK at most 3.3 cm (the only number just over 3 cm) |

## Cloudflare resources created (free plan only; no plan change, no payment method)

- Worker **csu-relay** (Durable Object class `Shard`, SQLite-backed, hibernation API)
- D1 database **csu-game** (id bbb11a42-7e82-48df-bd35-667466e2bfa9), migration 0001 applied
- Custom domain **relay.csusimulator.com**
- The beta's page now sets `window.CAMPUS_RELAY = "wss://relay.csusimulator.com"` (in `export_presets.cfg`), so the
  next publish goes online. The classic game: hand-over note in `relay/HANDOVER-classic.md`; that folder wasn't touched.

## Free-plan capacity

The first limit is Durable Object requests: 100,000 a day, with incoming WebSocket messages billed 20 to 1. That
gives about **220 player-hours a day**: roughly **440 players a day** at 30-minute sessions, or about **200 at once
for an hour**. A classic-game player costs 4 times as much (10 positions a second, even standing still). Over the
cap, connections fail until 00:00 UTC and both games play alone; nothing is charged. The six zones run in one
Durable Object, because six separate ones would exceed the free plan's daily limits; the per-zone layout is built
and tested (`SHARDS=zones`) for a paid plan later. Sources: `research/cloudflare-free-plan-2026-12-04.md`.

## What's not done, or needs you

1. **Publish the beta.** Copy `~/.csu-deploy` from the old Mac (`scp -r oldmac:.csu-deploy ~/`), then
   `tools/export_web.sh` and `tools/publish_play.sh`. Every test passes, so it's ready.
2. **Money balance.** With real prices, one player alone in a CSU hall pays $1,044.75 a college month while 20 h a
   week on campus earns $880. Sharing an off-campus unit works (1900 Euclid Lofts 2BR with 4 is $387.50 each). Choose
   whether to keep it real, raise the start money, or add financial aid.
3. **The FBX files from the brief weren't on this Mac.** I used the ones in `~/Documents/heatmap-assets/mixamo/`.
   Wave, dances, sleep, yawn, jump/fall/land are procedural stand-ins until you download the list below.
4. **Exam answers online**: the question papers are built from public data, so a determined player could
   precompute answers. A server-only salt would fix it.
5. **Restaurants**: you can't walk into them in the desktop editor run until `bake_collision.gd` runs; the export
   does run it, so the web build is fine.
6. **Wolstein Center**: the shell has no doorway yet, so a button takes you in and out.
7. **Casa**: most likely CASSA Kitchen & Catering, once at 1900 Euclid Ave. That storefront is closed (it's the
   "For Lease" storefront already in the game) and the business moved to Rocky River, so it wasn't added.
8. **Physics round** (glass, NPC collision, falling, hours): nothing unfinished was on GitHub main, so there was
   nothing to finish. If it was on the old Mac, push it from there.
9. Smaller gaps are listed in each part's report (the far crowd has no IK on stairs, the stairs walk doesn't place
   feet on steps, no transcript view, rate-limit counters reset when the relay sleeps).

## Fixes I made during integration

- Two player test failures: the test never set `indoor`; fixed, 44/44.
- Phone layout: Housing, Jobs and Budget now share one row (they covered the touch buttons in landscape); job and
  housing prompts sit above the touch controls; the big panels now draw above the HUD, nearly opaque, and hide the
  touch stick while open; Esc closes a panel instead of opening Settings.
- `tools/perf/web_bench.mjs` gained `people200` and `now` (real time) cases and never joins the live relay.

## Screenshots

`shots/` (not in git): `anim/`, `net/`, `net_live/` (the two browsers on the live relay), `housing/`, `jobs/`,
`school/`, `phone/`, `relay/` (load-test numbers).

## Every overnight decision

In `DESIGN.md` under "Overnight decisions (4 Dec 2026)": the lead's decisions, then each part's.

## Animations to download from Mixamo next (FBX, Without Skin, 30 fps)

Put them in `assets/anim_src/`, add a line to `tools/anim/bake.gd`, run the bake (details in `docs/overnight/anim.md`).

| Mixamo name | Use |
| --- | --- |
| Waving (or Waving Gesture) | wave emote, wave idle |
| Hip Hop Dancing | dance 1 |
| Macarena Dance | dance 2 |
| Bboy Hip Hop Move (or Robot Hip Hop Dance) | dance 3 |
| Sleeping Idle (or Laying Sleeping) | sleeping in beds |
| Yawn | idle |
| Jump; Falling Idle; Falling To Landing | jump, fall, land |
| Ascending Stairs; Descending Stairs | stairs |
| Stand To Sit; Sit To Stand | chairs, sofas, benches |
| Typing; Sitting Writing; Sitting Eating; Texting (Sitting) | desks, dining, phone |
| Carrying (Walking With Tray) | dining trays |
| Button Pushing; Opening A Door | elevators, doors |
| Running / Fast Run | the sprint (now the run clip at 2.3× speed) |
| Left Turn 90; Right Turn 90 | turning on the spot |
| Sad Idle; Warming Up; Catwalk Walk Forward | from your original list |
