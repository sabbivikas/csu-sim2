# Food-place Chrome measurements

## Optimized food service

The acceptance targets were a minimum one-second engine reading of **60 FPS in normal Chrome** and **30 FPS at CDP 4× CPU throttling** on the M4 Pro.

**Lunch** passed 28/28 at 1× (lowest 97 FPS) and 28/28 at 4× (lowest 34 FPS). The mean and minimum use ten engine readings per view. All 56 timing windows retained foreground focus. At normal speed, 118 of 33,403 browser intervals exceeded 16.67 ms (0.4%). At 4×, 348 of 20,691 exceeded 33.33 ms (1.7%). The longest intervals were 18.3 ms at Barrio and 51.0 ms in the Marketplace room, respectively.

**Dinner** passed 4/4 at 1× (lowest 120 FPS) and 4/4 at 4× (lowest 49 FPS) at the four evening-only counters. All four streamed the matching menu pack and showed stocked servings at 18:00 Cleveland time. At lunch the same counters showed empty fixtures and made no requests for their own menu packs. Barrio showed neutral architecture.

**Closed-well correction** passed 2/2 at 1× (lowest 119 FPS) and 2/2 at 4× (lowest 120 FPS) in the two open-camera retests on the revised pack. The separate 03:00 captures verified the closed state. Both builds and the distinct per-view results are identified below.

### Method and build identity

A 14-core Apple M4 Pro MacBook Pro (Mac16,7, 20 GPU cores, 48 GB, macOS 26.3.1) ran windowed Chrome 158.0.8127.108 at 1280 × 720. Each fresh browser context used the prior camera, spawn, date, default quality, shadows, weather and active crowd. The game ran locally with the relay off. Each view waited for playability, draw calls, and its required interior and open-venue menu responses. The same page then ran at normal renderer CPU speed and at CDP 4×. Each setting got 12 seconds of warmup and a 10-second sample. The harness tracked foreground focus and sampled the Godot FPS monitor every second. The four dinner views used this same procedure. The shorter late-night checks are identified separately.

“Min” is the lowest sampled one-second engine FPS. “Late” counts individual Chrome frame intervals over the unrounded 1000/60 ms budget at 1× or 1000/30 ms at 4×. Chrome average FPS, percentile timings, and these counts capture stalls that a one-second engine minimum can conceal. Raw JSON contains all samples, scene timings, screenshots' hashes and host activity before and after each measurement. A separate campus QA headless screenshot was timestamped during the occupied-booth 4× window. That foreground sample recorded a 119 FPS engine minimum. The 4× readings describe this M4 Pro with CDP renderer throttling. Physical slower-Mac measurements remain unavailable.

| Evidence | Revision or identity | Local result directory under `shots/codex/food/` |
| --- | --- | --- |
| Pre-optimization lunch | Project pack `208584e79119ca746c0ab526e7a34316bc6c6adeb6ccb1d47d59bdbe2db287d5` | `gallery-final/` |
| Optimized lunch and dinner reference | `ca3d9b01b7413209b15dc54e991c1cb6fc6088a1`, web project pack `64afab85a478d347d8b2fff28ed3abc3c10d141553c32143dd9e0515d3fbe978` | `opt-final-1-lunch/`, `opt-final-1-evening/` |

The reference export passed the native 26-venue, 161-model fixture test and a Marketplace runtime startup check. Its staged runtime-input manifest SHA-256 was `de094c3f2cfc1f9824bce34f892fdcff117db401e771b2d53041e079c475ab13`. The 265 world chunks and all 26 menu packs matched the pre-optimization export byte for byte. The base project pack changed. Required menu payloads were verified against the bytes served over loopback.

### Short lunch diagnostics

On the pre-optimization export, six-second samples reproduced the room and station 1 misses. In the integrated probe using the committed crowd implementation from `527c86a` plus concurrent diner and food changes, the room’s normal / 4× engine minima rose from 98 / 24 to 119 / 33. Station 1 rose from 99 / 26 to 120 / 37. The local evidence is `optimization-baseline-lunch/` and `opt-probe-3-lunch/`. The images show the same occupied Marketplace room at lunch. These measurements quantify the combined changes. The contribution of each individual change remains unmeasured.

An earlier probe, `opt-probe-1-lunch/`, caught a snapshot in which a crowd caller assigned `pose_interval` before the renderer defined it. Its apparent speedup was excluded. The next integrated snapshot, `opt-probe-2-lunch/`, included the property and passed the runtime check. Its 4× minimum was 37 FPS in both views. All original probe data remains local.

### Comparable Wednesday lunch views

The baseline is the ten-second pre-optimization run. The new columns use the single optimized reference export for all 28 rows. Six counters were closed at this lunch hour. Their two player-facing measurements stay in the table. The two revised-pack retests appear separately below.

| View | Baseline min 1× / 4× | New min 1× / 4× | Engine mean 1× / 4× | Chrome FPS 1× / 4× | p95 ms 1× / 4× | p99 ms 1× / 4× | Worst ms 1× / 4× | Late / total 1× · 4× |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Viking Marketplace (dining room) | 101 / 23 | 120 / 34 | 120.0 / 38.8 | 120.02 / 38.77 | 9.7 / 34.8 | 10.2 / 42.3 | 10.4 / 51.0 | 0/1201 · 46/388 |
| Yours Truly (occupied booth) | 120 / 98 | 120 / 119 | 120.0 / 120.1 | 120.00 / 120.00 | 9.8 / 9.9 | 10.3 / 10.2 | 10.4 / 10.4 | 0/1201 · 0/1201 |
| Viking Public House | 120 / 34 | 120 / 47 | 120.0 / 50.9 | 120.00 / 50.12 | 9.6 / 26.2 | 10.3 / 26.7 | 10.4 / 33.1 | 0/1200 · 0/502 |
| Bombay Chaat | 120 / 90 | 119 / 118 | 120.0 / 119.8 | 120.00 / 119.81 | 9.9 / 10.0 | 10.3 / 10.3 | 10.4 / 15.1 | 0/1200 · 0/1199 |
| Café Ah-Roma | 120 / 85 | 120 / 112 | 120.0 / 118.3 | 120.02 / 118.10 | 9.6 / 10.1 | 10.2 / 16.4 | 10.4 / 18.4 | 0/1201 · 0/1182 |
| Subway | 120 / 88 | 120 / 119 | 120.0 / 119.8 | 120.00 / 119.70 | 10.0 / 10.2 | 10.3 / 10.3 | 10.4 / 17.1 | 0/1201 · 0/1198 |
| Rascal House Pizza | 120 / 78 | 120 / 113 | 120.0 / 118.8 | 120.00 / 118.80 | 9.8 / 10.1 | 10.3 / 15.5 | 10.4 / 18.2 | 0/1201 · 0/1189 |
| Dunkin' | 120 / 84 | 120 / 117 | 120.0 / 118.5 | 120.00 / 118.80 | 9.9 / 10.1 | 10.3 / 10.4 | 10.4 / 26.6 | 0/1200 · 0/1189 |
| Pizza Hut | 120 / 70 | 120 / 111 | 120.0 / 117.5 | 120.00 / 117.50 | 8.8 / 9.3 | 9.3 / 16.6 | 9.4 / 17.6 | 0/1200 · 0/1176 |
| YumVillage (closed) | 120 / 74 | 120 / 115 | 120.0 / 119.1 | 120.01 / 119.11 | 9.0 / 9.3 | 9.3 / 9.4 | 9.4 / 24.7 | 0/1201 · 0/1192 |
| Hofbräuhaus Cleveland | 119 / 39 | 120 / 51 | 120.0 / 52.9 | 120.00 / 53.06 | 8.8 / 25.4 | 9.1 / 25.9 | 9.4 / 26.1 | 0/1201 · 0/531 |
| Moe's Tavern & Brewing (closed) | 119 / 49 | 120 / 64 | 120.0 / 65.8 | 120.00 / 66.25 | 9.2 / 17.6 | 9.3 / 25.0 | 9.4 / 25.8 | 0/1200 · 0/663 |
| Corbo's Bakery | 120 / 34 | 120 / 47 | 120.0 / 49.2 | 120.00 / 49.46 | 9.0 / 25.8 | 9.3 / 25.9 | 9.4 / 50.3 | 0/1200 · 1/495 |
| Bin 216 (closed) | 120 / 40 | 120 / 48 | 120.0 / 50.0 | 120.00 / 50.46 | 9.0 / 25.9 | 9.3 / 26.6 | 9.4 / 42.3 | 0/1200 · 1/505 |
| Sushi En | 120 / 37 | 120 / 49 | 120.0 / 51.6 | 120.00 / 51.51 | 9.6 / 25.8 | 10.1 / 26.8 | 10.4 / 42.3 | 0/1200 · 1/516 |
| Republic Food and Drink (closed) | 120 / 29 | 119 / 51 | 119.9 / 52.7 | 120.00 / 52.60 | 9.9 / 26.0 | 10.3 / 26.6 | 10.4 / 26.9 | 0/1200 · 0/526 |
| Gochujang | 119 / 36 | 120 / 49 | 120.0 / 50.2 | 120.00 / 49.48 | 9.5 / 26.2 | 10.3 / 26.7 | 10.4 / 33.3 | 0/1200 · 0/496 |
| Brel's (closed) | 120 / 39 | 120 / 52 | 120.0 / 54.3 | 120.00 / 54.55 | 9.8 / 25.4 | 10.3 / 26.4 | 10.5 / 27.0 | 0/1201 · 0/546 |
| Yours Truly | 119 / 103 | 119 / 119 | 120.0 / 120.0 | 120.00 / 120.01 | 9.7 / 10.0 | 10.3 / 10.3 | 10.4 / 10.4 | 0/1201 · 0/1201 |
| Sittoo's Lebanese Grill | 120 / 90 | 120 / 119 | 120.0 / 119.9 | 120.00 / 119.98 | 9.7 / 9.9 | 10.2 / 10.2 | 10.4 / 10.4 | 0/1200 · 0/1200 |
| Viking Marketplace station 1 | 92 / 21 | 120 / 42 | 120.0 / 44.1 | 120.00 / 43.93 | 9.8 / 33.7 | 10.2 / 35.1 | 10.4 / 41.9 | 0/1201 · 32/440 |
| Viking Marketplace station 2 | 96 / 26 | 119 / 40 | 120.0 / 42.8 | 120.00 / 42.69 | 9.2 / 33.3 | 10.2 / 35.0 | 10.4 / 41.7 | 0/1201 · 21/427 |
| Viking Marketplace station 3 | 92 / 25 | 119 / 38 | 119.9 / 40.0 | 119.90 / 40.04 | 9.4 / 34.5 | 10.3 / 41.5 | 16.6 / 49.4 | 0/1199 · 44/401 |
| Viking Marketplace station 4 | 105 / 26 | 120 / 37 | 120.0 / 40.9 | 120.02 / 41.07 | 9.9 / 34.0 | 10.3 / 41.2 | 10.4 / 41.9 | 0/1201 · 36/411 |
| Starbucks | 98 / 28 | 120 / 34 | 120.0 / 36.2 | 120.00 / 36.34 | 9.5 / 34.9 | 10.2 / 42.3 | 10.4 / 43.3 | 0/1201 · 62/364 |
| Chick-fil-A | 99 / 28 | 119 / 34 | 119.8 / 36.1 | 119.80 / 36.26 | 10.0 / 34.7 | 10.4 / 42.8 | 16.6 / 42.9 | 0/1199 · 59/363 |
| Viking Express | 120 / 61 | 120 / 74 | 120.0 / 80.1 | 120.00 / 80.10 | 9.9 / 18.0 | 10.3 / 18.5 | 10.4 / 26.2 | 0/1200 · 0/801 |
| Barrio (closed) | 82 / 28 | 97 / 34 | 98.9 / 38.9 | 99.19 / 38.86 | 16.7 / 34.7 | 17.2 / 41.9 | 18.3 / 43.7 | 118/992 · 45/389 |

### Stocked evening-only counters

Wednesday at 18:00 Cleveland was 23:00 UTC. The runtime availability API reported all four open. Chrome fetched each corresponding mesh pack with HTTP 200, and the runner matched the response bytes to the staged export. The screenshots and signature closeups were reviewed at this hour.

| Venue | Visible signature | Menu SHA-256 | Min engine 1× / 4× | Chrome FPS 1× / 4× | p95 ms 1× / 4× | p99 ms 1× / 4× | Worst ms 1× / 4× |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| Moe's Tavern & Brewing | Meat at Moe's (10-inch) | `29a15f9332c438ee58288ba35ad2b0fb88818ae8a43b3e35b905aea80091ecc0` | 120 / 55 | 119.99 / 63.21 | 10.0 / 23.2 | 10.3 / 25.7 | 10.4 / 41.8 |
| Bin 216 | CAB Craft Sliders (2) + Patatas Bravas | `286865590aebcad0649e35a28f58c50f5d410f4462029d92239705e27ba31a23` | 120 / 49 | 120.00 / 50.61 | 9.7 / 26.1 | 10.2 / 26.9 | 10.4 / 40.6 |
| Republic Food and Drink | Roasted Half Chicken | `535d71f89c73a86687a759ffbda8d371fba4ed15c46ecc2a37282d35ac83f2ec` | 120 / 51 | 120.85 / 54.95 | 9.7 / 25.5 | 10.2 / 26.5 | 11.7 / 41.2 |
| Brel's | Shrimp Alfredo | `98e00014e4436dbde7a9159bfef61b2a05e176bfaf32e635f361afa58f52637e` | 120 / 55 | 120.20 / 61.77 | 9.8 / 22.8 | 10.3 / 25.3 | 10.4 / 130.2 |

### Revised Subway and Pizza Hut export

The closed-only ingredient-well covers were exported from `b0814002beeafbc8905491b1d566c3a633e3a489`. The revised main pack SHA-256 is `648de639b44d6a22869995df38277eb4cecf44b2b90a01025bb4f1a13038cfc9`. Comparing both pack directories found 0 changed world or menu packs among 291. Of 379 original main-pack members, the following paths differed in the revised export: `scripts/food/displays.gdc`.

The 28-view table retains the reference measurements. These two open counter retests used the same cameras, crowd settings, Wednesday lunch clock, 12-second warmups and 10-second samples. The separate 3 a.m. visit used six-second windows to check the closed displays.

| View | Reference min 1× / 4× | Revised min 1× / 4× | Revised Chrome FPS 1× / 4× | Revised p95 ms 1× / 4× | Revised p99 ms 1× / 4× | Worst ms 1× / 4× |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Subway | 120 / 119 | 119 / 120 | 120.40 / 120.22 | 9.9 / 10.1 | 10.3 / 10.3 | 10.9 / 15.5 |
| Pizza Hut | 120 / 111 | 120 / 120 | 120.85 / 120.25 | 9.7 / 10.1 | 10.3 / 10.3 | 10.4 / 16.2 |

The revised local evidence is in `opt-covers-final-lunch/` and `opt-covers-final-closed/` under `shots/codex/food/`. Each contains the two player-facing views at both CPU rates, poses and network records. The lunch run also includes both dish closeups.

The front cameras showed empty counters at 03:00 and made zero menu-pack requests. Two supplementary Chrome stills at that same closed hour used the native evidence cameras, FOV 59° and a 1024 × 640 viewport. The end-of-guard angle shows Subway’s metal lids, and the Pizza Hut angle shows the covered row. Both stills made zero menu-pack requests. The files are `opt-covers-final-closed/subway/wells.jpg` and `opt-covers-final-closed/pizza_hut/wells.jpg`. The accompanying `well-stills.json` records the precise poses and hashes.

The strict `bench-report.mjs --require-targets` check passed on all four measured datasets. All screenshots and raw files remain local.

### Repeating these captures

Use the exported web directory with its matching project pack, all chunks and corresponding capture-time anchors. Start a Python HTTP server bound to loopback. Set `FOOD_BENCH_ANCHORS` to the JSON from that export’s `bench_views.gd`, or let the runner invoke Godot from the matching worktree. With Chrome and Playwright Core available, these commands reproduce the full protocol. Each output label must be new.

```sh
node tools/food/chrome-bench.mjs http://127.0.0.1:18479/ check-lunch --paired
node tools/food/bench-report.mjs shots/codex/food/check-lunch/results.json --require-targets

node tools/food/chrome-bench.mjs http://127.0.0.1:18479/ check-evening --paired --evening
node tools/food/bench-report.mjs shots/codex/food/check-evening/results.json --require-targets

node tools/food/chrome-bench.mjs http://127.0.0.1:18479/ check-lids --paired --quick --time=03:00 subway pizza_hut
```

For an external anchor file, invoke the exporter with `-- --at-unix=1796252400` for 18:00 Cleveland on December 2. The harness checks the anchor timestamp against the actual page clock. Per-view JSON preserves observed menu requests and response SHA-256s. Timing results, local JPEGs and the two storefront-cover shots are available under the corresponding local run directories.

## Lunch optimization baseline

The acceptance targets use each view’s lowest one-second Godot FPS sample. The targets are 60 at normal speed and 30 with Chrome CDP 4× CPU throttling. The original 28-view release run on the M4 Pro met the normal target in all 28 views and the throttled target in 19. The nine throttled minima below target were Marketplace dining room (23), stations 1–4 (21, 26, 25, 26), Starbucks (28), Chick-fil-A (28), Republic Food and Drink (29), and Barrio (28).

For fast iteration, the same export and cameras ran again with six seconds to settle and six seconds to measure at each CPU setting. The original ten-second reference and the new quick control are both preserved. The latter used normal gameplay settings at the same Wednesday lunch time.

| Quick control view | Engine min 1× / 4× | Chrome avg FPS 1× / 4× | 4× p95 frame ms |
| --- | ---: | ---: | ---: |
| Marketplace dining room | 98 / 24 | 101.67 / 25.66 | 42.7 |
| Marketplace station 1 | 99 / 26 | 101.19 / 26.02 | 42.6 |

Use `--paired --quick viking_marketplace market_0` with the runner and matching exported anchors to repeat this diagnostic. The control used project pack `208584e79119ca746c0ab526e7a34316bc6c6adeb6ccb1d47d59bdbe2db287d5`. Local results are in `shots/codex/food/optimization-baseline-lunch/results.json`.

## Final food release candidate

*Historical comparison from before the service-hour and crowd updates.*

The final run covers 26 food counters, including nine streetfronts and the historical Barrio counter, plus the Marketplace lunch room and an occupied booth at Yours Truly. Both CPU modes used the same corrected release export and stationary camera at each location. Barrio displays a historical menu and has no current lunch service.

**Normal Chrome** had 28 of 28 views keep every one-second engine reading at or above 60 FPS. The lowest was 82 FPS at Barrio. The longest browser frame interval was 18.6 ms at Viking Marketplace station 4.

**Chrome at 4× CPU slowdown** had 11 of 28 views keep every one-second engine reading at or above 60 FPS. The lowest was 21 FPS at Viking Marketplace station 1. The longest browser frame interval was 133.6 ms at Brel's.

Across the 56 measured windows, Chrome retained continuous foreground focus in 56 windows. The final JSON SHA-256 is `7ed0bd406d630c2eabfeb102bc0ea8887fc593a8821b3ee956f0267d5398c419`.

### Machine and method

This MacBook Pro (Mac16,7) has an Apple M4 Pro with 10 performance cores, four efficiency cores, 20 GPU cores and 48 GB of memory. The benchmark used macOS 26.3.1, windowed Chrome 158.0.8127.108, Godot 4.7.2, and a 1280 × 720 viewport at device scale factor 1. The game clock started at 12:15 p.m. on Wednesday, December 2, with the normal HUD and default fair weather. All requests stayed on loopback. The multiplayer relay was off.

Each location opened in a fresh Chrome context. The runner waited for the playable signal, draw calls and HTTP responses for its interior and required menu packs. It checked the SHA-256 of each downloaded response body against the staged file served over HTTP. The wide Marketplace camera required all four station menu packs. One Chrome page ran both CPU modes in order. Each mode got a 12-second settle followed by a 10-second animation-frame sample, with a screenshot taken afterward. The runner applied CDP `Emulation.setCPUThrottlingRate` on the renderer. The hardware and GPU were the same in both modes.

Chrome FPS uses the full interval count divided by elapsed time. Engine minimum is the lowest of ten once-per-second Godot FPS readings. The web HUD publishes engine stats every 20 engine frames, so very slow scenes can return a repeated reading. Percentiles and worst-case timing use individual Chrome animation-frame intervals. A late interval exceeded the unrounded 1000/60 ms budget. Timestamp precision can place nominal 60 Hz frames on either side of that threshold. These windows measure steady-state views after streaming. The JSON preserves the engine readings, scene load, hashes, focus state and host activity snapshots.

### Build identity

| Artifact | Verified value |
| --- | --- |
| Runtime input commit | `809b2eb5a66da4c88a377e360deb60fc8363e17d` |
| Final web project pack | `208584e79119ca746c0ab526e7a34316bc6c6adeb6ccb1d47d59bdbe2db287d5` |
| Student Center native scene | `f3ba302548efcb90ff5893480cf8c6e412f510d4b4326f38ce583cd25fe44cb8` |
| Student Center HTTP chunk | `eac95e14ac408ae1e363d4a9af4e5f3be6ab66ac7ff1d61c93aee0c085cfa371` |
| Food location catalog | `fdbd3ebf3d91cc3693b529858fefc9a73f62602f09ac150371f032ea11f83aea` |
| Final local evidence | `shots/codex/food/gallery-final/` |
| Earlier paired diagnostic | `shots/codex/food/signature-rc/`, project pack `cc2defbb23d1a9fd56c0f077babc4df7bebdcd0a0a250bfa189f43d540c7e26b` |

The export used a private filesystem snapshot of the shared checkout. A native fixture test passed for all 26 venues and 161 models, with a maximum of 792 triangles per mesh. The run used 265 world packs and 26 streamed menu packs totalling 1,374,476 menu bytes. Both corrected retail cameras use a player floor of 0.1 m. The upstairs stations and Viking Express use 4.7 m. The QA camera adjustments are independent of the runtime assets.

### Normal Chrome CPU speed

28 of 28 views kept every sampled one-second engine FPS reading at or above 60. 8 views recorded at least one browser frame interval over 16.67 ms (953 of 31842 intervals, 3.0%).

| View | Chrome FPS | Engine mean FPS | Engine min FPS | p95 ms | p99 ms | Worst ms | Over budget / frames |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Viking Marketplace (dining room) | 104.12 | 104.2 | 101 | 16.7 | 17.3 | 17.6 | 64 / 1042 |
| Yours Truly (occupied booth) | 120.00 | 120.0 | 120 | 8.9 | 9.3 | 9.4 | 0 / 1201 |
| Viking Public House | 120.00 | 120.0 | 120 | 9.1 | 9.3 | 9.4 | 0 / 1201 |
| Bombay Chaat | 120.00 | 120.0 | 120 | 9.0 | 9.3 | 9.4 | 0 / 1200 |
| Café Ah-Roma | 120.00 | 120.0 | 120 | 9.1 | 9.3 | 9.4 | 0 / 1201 |
| Subway | 120.00 | 120.0 | 120 | 9.0 | 9.3 | 9.4 | 0 / 1201 |
| Rascal House Pizza | 120.00 | 120.0 | 120 | 9.2 | 9.3 | 9.4 | 0 / 1200 |
| Dunkin' | 120.01 | 120.0 | 120 | 9.0 | 9.3 | 9.4 | 0 / 1201 |
| Pizza Hut | 119.99 | 120.0 | 120 | 9.7 | 10.3 | 10.4 | 0 / 1200 |
| YumVillage | 120.00 | 120.0 | 120 | 9.9 | 10.2 | 10.4 | 0 / 1200 |
| Hofbräuhaus Cleveland | 120.00 | 120.0 | 119 | 9.8 | 10.3 | 10.4 | 0 / 1201 |
| Moe's Tavern & Brewing | 120.02 | 120.1 | 119 | 9.6 | 10.3 | 10.4 | 0 / 1201 |
| Corbo's Bakery | 119.98 | 120.0 | 120 | 10.0 | 10.3 | 10.4 | 0 / 1200 |
| Bin 216 | 120.00 | 120.0 | 120 | 9.7 | 10.1 | 10.3 | 0 / 1201 |
| Sushi En | 120.00 | 120.0 | 120 | 10.0 | 10.3 | 10.4 | 0 / 1200 |
| Republic Food and Drink | 120.01 | 120.0 | 120 | 9.9 | 10.3 | 10.4 | 0 / 1201 |
| Gochujang | 120.00 | 120.0 | 119 | 9.9 | 10.2 | 10.4 | 0 / 1200 |
| Brel's | 120.00 | 120.0 | 120 | 9.8 | 10.3 | 10.4 | 0 / 1201 |
| Yours Truly | 120.00 | 120.0 | 119 | 9.8 | 10.2 | 10.3 | 0 / 1201 |
| Sittoo's Lebanese Grill | 119.99 | 120.0 | 120 | 9.5 | 10.1 | 10.3 | 0 / 1200 |
| Viking Marketplace station 1 | 94.03 | 94.1 | 92 | 16.9 | 17.5 | 18.3 | 139 / 941 |
| Viking Marketplace station 2 | 96.92 | 97.1 | 96 | 16.9 | 17.5 | 18.4 | 128 / 970 |
| Viking Marketplace station 3 | 96.30 | 96.9 | 92 | 16.9 | 17.4 | 18.5 | 128 / 963 |
| Viking Marketplace station 4 | 107.31 | 107.6 | 105 | 16.7 | 17.1 | 18.6 | 70 / 1074 |
| Starbucks | 100.83 | 100.7 | 98 | 16.8 | 17.4 | 18.4 | 99 / 1010 |
| Chick-fil-A | 99.50 | 99.9 | 99 | 16.8 | 17.3 | 17.9 | 126 / 995 |
| Viking Express | 120.00 | 120.0 | 120 | 9.9 | 10.3 | 10.4 | 0 / 1200 |
| Barrio | 83.60 | 83.7 | 82 | 17.3 | 18.3 | 18.6 | 199 / 836 |

### Chrome with 4× CDP CPU throttling

11 of 28 views kept every sampled one-second engine FPS reading at or above 60. 28 views recorded at least one browser frame interval over 16.67 ms (7066 of 15744 intervals, 44.9%).

| View | Chrome FPS | Engine mean FPS | Engine min FPS | p95 ms | p99 ms | Worst ms | Over budget / frames |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Viking Marketplace (dining room) | 24.48 | 24.6 | 23 | 50.3 | 58.3 | 67.5 | 245 / 245 |
| Yours Truly (occupied booth) | 106.91 | 106.8 | 98 | 16.7 | 17.3 | 24.4 | 61 / 1070 |
| Viking Public House | 36.80 | 36.6 | 34 | 33.9 | 34.3 | 50.0 | 366 / 368 |
| Bombay Chaat | 94.20 | 94.7 | 90 | 17.1 | 17.5 | 17.7 | 128 / 942 |
| Café Ah-Roma | 92.40 | 92.2 | 85 | 17.2 | 17.6 | 24.8 | 135 / 924 |
| Subway | 95.60 | 96.0 | 88 | 17.2 | 17.6 | 25.0 | 117 / 956 |
| Rascal House Pizza | 87.82 | 88.5 | 78 | 17.2 | 17.6 | 24.8 | 138 / 879 |
| Dunkin' | 90.30 | 89.6 | 84 | 17.3 | 17.6 | 25.3 | 145 / 903 |
| Pizza Hut | 79.63 | 79.8 | 70 | 17.8 | 23.1 | 41.3 | 179 / 797 |
| YumVillage | 80.64 | 80.3 | 74 | 18.1 | 24.3 | 34.1 | 193 / 807 |
| Hofbräuhaus Cleveland | 43.06 | 43.2 | 39 | 31.6 | 34.6 | 35.3 | 390 / 431 |
| Moe's Tavern & Brewing | 51.17 | 51.1 | 49 | 25.8 | 26.7 | 33.7 | 361 / 512 |
| Corbo's Bakery | 38.10 | 38.6 | 34 | 33.6 | 35.3 | 43.5 | 372 / 381 |
| Bin 216 | 41.30 | 41.4 | 40 | 32.9 | 34.2 | 42.1 | 383 / 413 |
| Sushi En | 38.87 | 38.9 | 37 | 33.6 | 35.1 | 49.8 | 377 / 389 |
| Republic Food and Drink | 31.60 | 31.8 | 29 | 41.3 | 43.1 | 51.0 | 316 / 316 |
| Gochujang | 37.94 | 38.1 | 36 | 33.9 | 34.8 | 40.5 | 374 / 380 |
| Brel's | 43.73 | 43.6 | 39 | 26.7 | 33.6 | 133.6 | 382 / 438 |
| Yours Truly | 107.30 | 107.0 | 103 | 16.7 | 18.0 | 25.7 | 56 / 1073 |
| Sittoo's Lebanese Grill | 93.53 | 93.4 | 90 | 17.3 | 18.2 | 18.7 | 117 / 936 |
| Viking Marketplace station 1 | 23.28 | 23.5 | 21 | 51.1 | 58.4 | 65.8 | 233 / 233 |
| Viking Marketplace station 2 | 26.66 | 26.9 | 26 | 43.4 | 49.9 | 51.1 | 267 / 267 |
| Viking Marketplace station 3 | 26.47 | 26.4 | 25 | 43.6 | 50.7 | 56.8 | 265 / 265 |
| Viking Marketplace station 4 | 29.38 | 29.0 | 26 | 42.0 | 48.5 | 51.0 | 294 / 294 |
| Starbucks | 29.78 | 29.6 | 28 | 41.7 | 43.1 | 43.4 | 298 / 298 |
| Chick-fil-A | 29.53 | 29.3 | 28 | 41.7 | 43.4 | 48.6 | 296 / 296 |
| Viking Express | 63.80 | 63.7 | 61 | 24.6 | 25.7 | 26.6 | 285 / 638 |
| Barrio | 29.27 | 29.2 | 28 | 42.2 | 43.3 | 49.9 | 293 / 293 |

### Screenshot audit

All 56 normal and throttled player-facing JPEGs and all 26 unthrottled dish closeups were visually reviewed. The final images are 1280 × 720. Each counter view shows the display, prices and servings, including all nine streetfronts. Pedestrians occasionally enter the edge of the view. The two wide cameras show occupied tables at Marketplace and a seated diner with a meal at Yours Truly. The closed historical Barrio counter includes its service notice and displayed taco.

Starbucks and Chick-fil-A are visible at their corrected ground-floor counters. Upstairs, the station 1 detail shot shows the entire hamburger and fries beneath the sneeze guard. Station 4 uses a lower customer-side view showing the deli menu, sandwich and salad. Its camera height differs from the earlier diagnostic. Closeups also show the Subway sandwich, Rascal House pepperoni pizza, Corbo’s revised cassata slice and Viking Express boba tea.

The evidence directory contains `results.json` and `images.sha256`. Each counter directory has `view-1x.jpg`, `view-4x.jpg` and `signature.jpg`. Each wide room has both player-facing photos. All required menu responses returned HTTP 200 and matched the final staged bytes, including the four lunch station menus for the wide Marketplace view. Raw timings, captures and the transfer archive stay local.

At Starbucks, nearby characters occupy the lower left of the measured front view. Two supplemental stills use the same export. The offset view clears the product display, and the tighter view shows both shelves and all three menu prices. Their camera poses and image checksums are in the adjacent results files. The performance tables use the original measured view.

- Right-offset Starbucks counter at `shots/codex/food/starbucks-offset/starbucks/view-1x.jpg`
- Tighter Starbucks menu and servings at `shots/codex/food/starbucks-counter-detail/starbucks/view-1x.jpg`

### What limits throttled performance

A separate six-second diagnostic on the final export ran the same camera with normal features and again with the crowd subsystem disabled. Both trials used 4× renderer CPU throttling and Godot profiling. The feature switch also removes crowd meshes and diners. The timings below use the median of the per-second frame-log summaries in the measured feature-on window. Each FPS number comes from its own browser sample.

| Diagnostic view | Full FPS | Crowds disabled FPS | Full scripts ms | Full render CPU ms | Draws full / disabled | Primitives full / disabled |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Viking Marketplace (dining room) | 29.24 | 52.96 | 18.7 | 8.4 | 1,075 / 953 | 2,113,915 / 1,026,667 |
| Viking Public House | 40.77 | 62.92 | 13.6 | 5.2 | 676 / 637 | 1,271,476 / 1,027,150 |
| Starbucks | 29.92 | 49.38 | 17.3 | 9.1 | 1,413 / 1,273 | 2,385,178 / 1,483,062 |
| Barrio | 28.38 | 49.93 | 17.0 | 8.5 | 1,044 / 1,003 | 1,558,125 / 1,298,757 |

At 4×, the crowd switch lifted Viking Public House above 60 FPS. Marketplace, Starbucks and Barrio still averaged only 49–53 FPS with crowds disabled. Each still rendered more than one million primitives. In those three profiles, traffic simulation alone averaged 2.28–2.41 ms/frame, and traffic drawing used 0.70–0.75 ms/frame.

These four controlled comparisons measure the combined cost of simulating and drawing the crowd at their specific cameras. Subsystem attribution at the other venues is limited to their engine monitors below. The diagnostics and the feature switch are excluded from the 28-view release tables. The local directories are `gallery-floor-profile-full/` and `gallery-floor-profile-no-crowds/` under `shots/codex/food/`.

On the earlier instrumented lunch preview, the wide room spent 4.12 ms/frame on outdoor crowd updates and 2.08 ms on outdoor crowd mesh updates. Indoor updates took 3.47 ms, including 1.56 ms in food synchronization. Indoor crowd mesh updates used 1.40 ms, traffic simulation 2.18 ms, and crowd navigation 1.11 ms. A targeted experiment is to update distant outdoor walkers less frequently when the player is inside the Student Center, accumulating elapsed time while preserving nearby movement and crossing logic. Retest the unchanged lunch cameras to measure any gain.

### Time spent at throttled views with one-second engine readings below 60 FPS

Each number averages the ten Godot monitor readings for the view. Process, physics and rendering timings can overlap. GPU timer readings were zero throughout the measured misses, so the samples cannot quantify GPU time.

| View | Process ms | Physics ms | Render CPU ms | Draw calls | Rendered primitives |
| --- | ---: | ---: | ---: | ---: | ---: |
| Viking Marketplace (dining room) | 41.6 | 5.1 | 9.1 | 1,079 | 2,242,829 |
| Viking Public House | 29.8 | 3.8 | 5.4 | 677 | 1,302,787 |
| Hofbräuhaus Cleveland | 23.8 | 2.9 | 5.5 | 731 | 743,967 |
| Moe's Tavern & Brewing | 21.2 | 2.7 | 3.1 | 348 | 520,887 |
| Corbo's Bakery | 28.4 | 3.3 | 6.6 | 859 | 1,091,392 |
| Bin 216 | 24.5 | 2.9 | 6.0 | 822 | 1,007,873 |
| Sushi En | 27.9 | 3.2 | 6.4 | 803 | 943,927 |
| Republic Food and Drink | 30.2 | 3.8 | 7.1 | 746 | 762,815 |
| Gochujang | 25.3 | 3.5 | 3.6 | 279 | 201,096 |
| Brel's | 32.5 | 3.3 | 3.4 | 278 | 215,318 |
| Viking Marketplace station 1 | 41.8 | 5.2 | 10.0 | 1,076 | 2,175,819 |
| Viking Marketplace station 2 | 38.8 | 4.7 | 8.5 | 1,082 | 2,230,118 |
| Viking Marketplace station 3 | 38.9 | 5.0 | 8.6 | 1,062 | 2,020,880 |
| Viking Marketplace station 4 | 35.2 | 4.4 | 7.0 | 1,019 | 1,866,484 |
| Starbucks | 33.8 | 3.6 | 9.1 | 1,412 | 2,420,296 |
| Chick-fil-A | 34.8 | 3.8 | 8.8 | 1,413 | 2,390,344 |
| Barrio | 34.5 | 3.6 | 7.6 | 1,048 | 1,571,002 |

### Paired diagnostic before the floor and mesh corrections

The earlier export was a working-tree snapshot based on `3fa2b4fdcbc9e0aa050a0d7fe86f28fcf03542b0`, with runtime input tree digest `6b111d6ea5542179cb6d7a8b9ed69fa2c824403d52018d70b3d2361161106d46`. Its six-second run remains intact in `shots/codex/food/signature-rc/`. At normal speed 27 of 28 views had all engine samples at or above 60, and 10 of 28 did so at 4×. During reported concurrent export activity, Marketplace stations 2, 3 and 4 averaged 69.83, 73.00 and 40.77 Chrome FPS at normal speed, then 11.19, 11.37 and 7.66 at 4×. The station 4 engine minimum was 38 at normal speed and 7 at 4×. The final tables above report a fresh measurement for every view.

The first attempt on the corrected pack is preserved separately in `shots/codex/food/gallery-floor/` with its five completed pairs and closure errors. Desktop input opened Settings across the Yours Truly booth view. The final run suppressed keyboard and pointer input for the stationary cameras.

### Per-venue menu pack identity

S1 is the earlier paired diagnostic export. S2 is the single final export used throughout the tables. Seven of 26 menu packs changed. The other 19 match byte for byte. The only changed world chunk was `in_SC_hall.pck`, with 264 unchanged. Its original SHA-256 was `e847ee894abeb94f299706e6fad6ada59bbf40f3badc13058f072bf3267c3724`.

| Venue | S1 menu SHA-256 | S2 menu SHA-256 |
| --- | --- | --- |
| Viking Public House | `c0115d20a7181791ea4a0df5cbac2c206704d7e53f332716142d8e84bba30203` | Same bytes |
| Bombay Chaat | `be85847d0f161765ee5cba3d84872877c391cf2598b7852244870e0235f2e38a` | `bc79797f6b7a862989ddd588466ba383ef90f7f84c62bd0ac46c04b502b1ce86` |
| Café Ah-Roma | `dfd2b3fc08614fa3615909e6f0e26e25dc6b6d9456fc774ebd30d12285077230` | `5c646885bc1c75b24578452833ce0f59371d38379d84d34d06884e5c64d4ab56` |
| Subway | `ea34b393bbc4aacf6c3cbbb61c545092b9e4917212fa84a3a9d653ea02f06dc9` | Same bytes |
| Rascal House Pizza | `7137ee91fdadb57cc60cd027b1852d735818f09aa23c16e46cd41bfbc88684ce` | `01e012a922e0a3f341bf93eb168fc13e7b7372fea9bb10c7c8d9995009b5cb17` |
| Dunkin' | `c2784413475cef9ce7f170e2343f1007066d7de1014e582ff6dada93aa667949` | Same bytes |
| Pizza Hut | `a0abf9e7416378f1bfbf5a156c05b247e9c2a818d49783ed13ee6675091226d7` | Same bytes |
| YumVillage | `797f832ebee19f226ba97aba49da11d050f40224ae95f8081cd765165a14abb2` | `2d45cc51949499ed245aa9d4071e01b769ff9a944ec7b337117fc31fb75287af` |
| Hofbräuhaus Cleveland | `655a44ee77f16037f3e027aa22afc14e9479edb447db8ba2fa1d38044b980bf8` | Same bytes |
| Moe's Tavern & Brewing | `29a15f9332c438ee58288ba35ad2b0fb88818ae8a43b3e35b905aea80091ecc0` | Same bytes |
| Corbo's Bakery | `567564a865e04617ecd7bfae7c92b47d15cd603bf828582604bdac88f9e634a5` | `d149978b3c78a310506cc48f6863cbdd48ee122a873fb85d0544f827be91a6b3` |
| Bin 216 | `286865590aebcad0649e35a28f58c50f5d410f4462029d92239705e27ba31a23` | Same bytes |
| Sushi En | `086a973acf7f965414697f0348049895c7ca3f19a5653709ca932730dfdb4ad3` | Same bytes |
| Republic Food and Drink | `535d71f89c73a86687a759ffbda8d371fba4ed15c46ecc2a37282d35ac83f2ec` | Same bytes |
| Gochujang | `a2c3323227693651ad720efcd8e5d5ebae73e206488596cc6716302f11786510` | Same bytes |
| Brel's | `98e00014e4436dbde7a9159bfef61b2a05e176bfaf32e635f361afa58f52637e` | Same bytes |
| Yours Truly | `4e9d0bca227f47374ede1d04bbd9527925546262167895a3bf33da8b8f24bcf8` | Same bytes |
| Sittoo's Lebanese Grill | `acb988d059d5a5246bd433605bb0d4eb016c4940af848f88dab4a1b181d1ff70` | Same bytes |
| market_0 | `76816b4f8849b49d9e6a3946bfb9c3540a71f0e30506f2958ac192983ec06e4e` | Same bytes |
| market_1 | `8c5891657dfa823e1d4793937fdb685ce9b02ada65d0583f3c65e65c6654aa9e` | Same bytes |
| market_2 | `e331fd5421b795284ffe34cd389882b88bb4789a7cc875d2856d6f759c0937c8` | Same bytes |
| market_3 | `e3926a1450556fdd86a18d7111e0294c8941dcad0b990f14932942ff1cf30460` | Same bytes |
| starbucks | `d8a8ecdc98bc4385629486726956f2fae5f7f5baad2187c7a3629c26fde01a48` | Same bytes |
| chick_fil_a | `820d6e55658f03bb656317ea68189473f324abdfe48d875d6e14633eef1d85f3` | `5abf7ef86675fe9bd9e12b3230b08749dfba1e6cd23b82972419324bf76e83b1` |
| viking_express | `268ab7aecd4e5b880685c091016c54197739ee6fae5ea992c3bbd6ec08447a63` | `c98c4d12b1226b685583c3fb6ba6fe327545c1ffd2426901eaafc3d5930822ca` |
| Barrio | `b5287fd68f04837004a218d4d62c6dfdbd7166697c63363f19444f09ea588c62` | Same bytes |

### Repeat on another Mac

The project documents earlier M1 measurements in `DESIGN.md`. Its named project configuration supplied no accessible second Mac or remote QA runner. The measurements above are from the M4 Pro. Physical performance on the requested slower Mac remains unmeasured.

The local transfer archive `build/food-qa/food-rc-final-208584e79119.tar.gz` contains the exact final export, both QA scripts, the camera anchors, a file manifest and setup instructions. Its SHA-256 is `b47f710661b0a531d75445f36e07dfe80069ec0e281815005e2d163f7bf0496a`. Extract it and run the following in its `food-rc` directory on the target Mac, with Google Chrome, Node 22+ and Python 3 available.

```sh
shasum -a 256 -c files.sha256
npm install --prefix /tmp/food-bench-deps playwright-core@1.63.0
python3 -m http.server 18471 --bind 127.0.0.1 --directory web
```

In a second terminal in that same directory, run the benchmark and verify its screenshots and timing data.

```sh
FOOD_BENCH_ANCHORS="$PWD/anchors.json" NODE_PATH=/tmp/food-bench-deps/node_modules \
  node tools/food/chrome-bench.mjs http://127.0.0.1:18471/ target-01 --paired
node tools/food/bench-report.mjs shots/codex/food/target-01/results.json
```

Use a fresh output label for each trial and keep the browser foregrounded. For a single venue, append its ID, for example `viking_marketplace`, after `--paired`.

## Historical 27-view benchmark

This records the original 25-counter build. The signature-dish build has a new per-venue table with normal and 4× CPU measurements in the [food report](food-report.md).

The 27 lunch views cover every one of the 25 food-service counters and two dining-room scenes. The table uses the 25 unchanged views from the full run on `0c210eb` and the two front-view retests on `d274236`. Subway and Rascal House Pizza are the only anchor changes between the two exports.

All 27 views exceeded 60 FPS. Chrome averaged 101.91–120.02 FPS across the individual views, and their mean Godot readings ranged from 102.0 to 120.0 FPS. The longest observed frame interval was 18.6 ms in the Marketplace dining room.

### Lunch measurements

Chrome FPS counts browser animation-frame intervals. Engine FPS is the mean of ten one-second Godot FPS readings from the same interval. The last two columns show the 95th percentile and longest Chrome frame interval. One 10-second sample per view was taken on an Apple M4 Pro, in windowed Chrome 158.0.8127.108 at 1280×720.

| Venue or view | Local image | Pack | Chrome FPS | Engine FPS | p95 ms | Worst ms |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| Viking Marketplace (dining room) | `viking_marketplace.jpg` | A | 104.71 | 104.6 | 16.7 | 18.6 |
| Yours Truly (occupied booth) | `yourstruly.jpg` | A | 120.02 | 120.0 | 10.0 | 10.4 |
| Viking Public House | `viking_public_house.jpg` | A | 120.00 | 120.0 | 9.8 | 10.4 |
| Bombay Chaat | `bombay_chaat.jpg` | A | 120.00 | 120.0 | 9.8 | 10.4 |
| Café Ah-Roma | `cafe_ah_roma.jpg` | A | 120.00 | 120.0 | 10.0 | 10.4 |
| Subway | `subway.jpg` | B | 120.00 | 120.0 | 10.1 | 10.4 |
| Rascal House Pizza | `rascal_house_pizza.jpg` | B | 120.00 | 120.0 | 10.0 | 10.4 |
| Dunkin' | `dunkin.jpg` | A | 120.00 | 120.0 | 9.9 | 10.4 |
| Pizza Hut | `pizza_hut.jpg` | A | 120.00 | 120.0 | 10.1 | 10.4 |
| YumVillage | `yumvillage.jpg` | A | 119.89 | 119.9 | 10.1 | 16.6 |
| Hofbräuhaus Cleveland | `hofbrauhaus_cleveland.jpg` | A | 120.01 | 120.0 | 9.9 | 10.4 |
| Moe's Tavern & Brewing | `moe_s_tavern_brewing.jpg` | A | 119.99 | 120.0 | 9.5 | 10.4 |
| Corbo's Bakery | `corbo_s_bakery.jpg` | A | 120.00 | 120.0 | 10.0 | 10.4 |
| Bin 216 | `bin_216.jpg` | A | 120.00 | 120.0 | 10.0 | 10.4 |
| Sushi En | `sushi_en.jpg` | A | 120.00 | 120.0 | 9.9 | 10.4 |
| Republic Food and Drink | `republic_food_and_drink.jpg` | A | 120.00 | 120.0 | 9.7 | 10.4 |
| Gochujang | `gochujang.jpg` | A | 120.00 | 120.0 | 9.9 | 10.4 |
| Brel's | `brel_s.jpg` | A | 120.00 | 120.0 | 9.6 | 10.4 |
| Yours Truly | `yours_truly.jpg` | A | 119.99 | 120.0 | 9.4 | 10.4 |
| Sittoo's Lebanese Grill | `sittoo_s_lebanese_grill.jpg` | A | 120.00 | 120.0 | 9.7 | 10.5 |
| Viking Marketplace station 1 | `market_0.jpg` | A | 103.09 | 102.9 | 16.7 | 18.2 |
| Viking Marketplace station 2 | `market_1.jpg` | A | 101.91 | 102.0 | 16.7 | 18.3 |
| Viking Marketplace station 3 | `market_2.jpg` | A | 102.91 | 103.1 | 16.7 | 18.1 |
| Viking Marketplace station 4 | `market_3.jpg` | A | 101.91 | 102.4 | 16.7 | 18.3 |
| Starbucks | `starbucks.jpg` | A | 109.61 | 109.7 | 16.7 | 18.3 |
| Chick-fil-A | `chick_fil_a.jpg` | A | 102.72 | 102.7 | 16.7 | 18.1 |
| Viking Express | `viking_express.jpg` | A | 120.00 | 120.0 | 9.5 | 10.4 |

### Export and capture evidence

| Pack | Source revision | Project pack SHA-256 | Local evidence directory |
| --- | --- | --- | --- |
| A | `0c210eb6f9bb4c7fabc1eb630ce896ce88b8f066` | `0a1b2a5101233c4f529856d7cef333c0e2487fff416071b25736a31d709d2184` | `shots/codex/food-reviewed/` |
| B | `d27423666472cbbd32eb9f402ac69f8c6e6d87a8` | `874b01e5ae61d7c177b497db3342af3740616b88064e1f9ef576e12731d75589` | `shots/codex/food-reviewed-retest/` |

The benchmark ran from the shared food worktree with the relay disabled. Each local evidence directory contains the original JPEGs, their SHA-256 checksums in `images.sha256`, and `results.json` with the poses, raw frame counts, elapsed time, engine samples, draw counts and interior chunk hashes. The 265 chunk packs matched byte for byte across the exports. SHA-256 of the sorted `filename SHA-256` lines, newline terminated, was `e5484b2873049eb820793e951da838c2e1d01d7ddc09368f73025f6c902bf1b9`.

All views began at 12:15 p.m. Cleveland time on Wednesday, December 2, with the default fixed fair weather and normal HUD. The runner used a fresh Chrome context for each location, waited for the playable signal, nonzero draw calls, and the named interior pack when applicable, then allowed 12 seconds for the scene to settle. It sampled at least 10 seconds of animation-frame intervals and took the screenshot immediately afterward. Samples were sequential. These measurements cover stationary views after loading.

### Visual checks and comparison

All 25 counter images received visual review. The corrected Subway display sits above the sneeze guard. The Rascal House display sits beside its dessert case. Both retest images show three distinct servings and all three item and price lines. Their pack A images preserve the original obstructions. All nine streetfronts show the food and menu at the pickup counter. The wide Marketplace image shows the occupied tables and serving stations, and the Yours Truly booth image shows a seated guest with a meal.

At Marketplace station 4 a horizontal rail crosses two rows on the menu board in the measured front view. A supplemental lower camera on pack A shows all three labels and prices. Its local image is `shots/codex/food-reviewed-detail/market_3_menu.jpg`. The table retains the original front-view timing. Append `market_3_menu` to the runner command to reproduce the detail shot.

The pre-food Marketplace lunch scene averaged 102.30 Chrome FPS in the same camera (`shots/codex/food-baseline/`), versus 104.71 FPS after integration. In the first integrated comparison it measured 97.64 FPS. That comparison stopped after 13 completed views so its browser could close before the next run. The early Yours Truly camera faced the bar; the reviewed camera frames the occupied booth. The earlier runs remain available locally in `food-baseline/`, `food-integrated/` and `food-final/` under `shots/codex/`.

### Repeat a run

Use the same worktree for the food anchors and the local Web export. The export directory needs the engine files, project pack, streamed chunk packs and courses data. Serve that directory on loopback, for example with the command below from the worktree root.

```sh
python3 -m http.server 18462 --bind 127.0.0.1 --directory build/web
```

In another shell, run with Node, Godot, Google Chrome and Playwright Core installed. To use an isolated Playwright install and keep the shared worktree clean, run these commands. Use a fresh run directory name each time.

```sh
npm install --prefix /tmp/food-bench-deps playwright-core@1.63.0
NODE_PATH=/tmp/food-bench-deps/node_modules node tools/food/chrome-bench.mjs http://127.0.0.1:18462/ food-repeat
```

Append case IDs to measure a subset, for example `viking_marketplace yourstruly` for the two dining rooms. Each context plays offline with `server=off`. The runner restricts page requests to the local origin and closes WebSockets. The run directory under `shots/codex/` contains the 1280×720 screenshots and a JSON record with the build pack hash, camera coordinates, interval counts, render statistics and errors.
