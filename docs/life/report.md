# Downtown life playtest

The ticket windows, venue gates, shops and street activity run on the downtown map. The player keeps the same character and wallet. The game clock uses Cleveland time, including daylight saving time. The city’s existing theatre calendar, holiday events and rail service dates remain in use.

## Playing a game day

On a game day, walk to the staffed ticket window, join the back of the line and wait for the seller to call you forward. Choose a section in the conversation and collect the pass. **Phone** on the HUD (or **P**) opens advance sales and the ticket wallet. At the stadium, walk through the bag-check and screening lane, choose **Scan ticket** and present the matching pass. The usher at the section entrance checks the section before directing you to your row. The scoreboard labels the score as simulated.

At the Rock Hall, enter the public lobby and speak to the admissions clerk. Your CSU student ID applies the $40 rate, with $0 on published free days. Scan the dated ticket to enter the galleries. [Box offices, locations and staffed hours](../../research/life-2026-12-05-box-offices.md) · [Phone purchase, wallet and local relay tests](phone-wallet.md)

| Venue | Where to walk | What runs there |
|---|---|---|
| Huntington Bank Field | South ticket office on Alfred Lerner Way | Browns football, pregame tailgating at the Municipal Lot, inbound and outbound foot traffic |
| Progressive Field | Left Field District ticket window | Guardians baseball, concessions and section seating |
| Rocket Arena | Ticket Lab at East 6th and Huron | Cavaliers basketball or Monsters hockey, according to the booked fixture |
| Rock & Roll Hall of Fame | Public lobby inside the glass pyramid | Dated admission, atrium, connected exhibit floors, instrument and costume displays and silent listening stations |

The sports schedules include away dates, neutral sites and unconfirmed starts. Only a timed home event at the actual downtown venue activates its gate. December users can visit a quiet ballpark. The baseball playtest replays an October home game using the game’s clock option. Each scoreboard labels its fictional action and score as simulated.

| Ticketing screenshots | Game capture |
|---|---|
| Staff at the three sports windows | [Browns south plaza](screens/box-offices/browns-line.jpg) · [Guardians Left Field](screens/box-offices/guardians-line.jpg) · [Rocket Arena Ticket Lab](screens/box-offices/cavaliers-line.jpg) |
| Rock Hall admissions | [Clerk in the public lobby](screens/rockhall/admissions-desk.jpg) · [Student ticket handoff](screens/rockhall/admissions-handoff.jpg) |
| Entry and seating | [Bag check](screens/box-offices/browns-bag-check.jpg) · [Show the pass at the scanner](screens/box-offices/browns-gate-wallet.jpg) · [Usher at the assigned section](screens/box-offices/guardians-usher.jpg) |

## Evidence and estimates

The schedule files record official dates, opponents and announced starts. Operators supply opening hours and admission policies. The sport simulation, approximate game durations, crowd sizes, aisles, section views and indoor layouts are original interpretations. Point-of-sale prices are integer cents. Source-backed estimates are marked on ticket or menu choices.

The museum panels describe genres and periods. The game uses generic instruments, costumes, fictional visitors and silent listening stations. Player avatars wear plain colours without identifying numbers. Bank machines display the current game balance. All photographed references used for comparison stay local.

[Research ledger](../../research/life-2026-12-05.md) · [Local relay proposal and transaction tests](server-proposal.md)

## Branches, shops and offices

KeyBank on Public Square, Huntington’s Public Square branch and Citizens on Euclid follow their retail hours. Huntington has a walk-up ATM. The bank interiors put a teller counter, waiting area and balance display inside the mapped storefront. Approaching the corresponding entrance or ATM shows the action. Staff and customers use the shared Cleveland clock. The two office lobbies have security receptions. Closed hours darken the office and remove the daytime visitors. The underlying facade collision stays on the downtown branch’s map. The enter/return transition moves the player to and from a walkable cell beneath the same location.

Butcher and the Brewer and Cordelia use downtown’s baked dining rooms. The Street Life shops complement the existing dining system with clock-driven staff and guests. The Arcade and Tower City use their existing concourses. Public Square’s evening and December holiday patterns share the same street schedules. Branch addresses and merchant sources are listed in the [business research](../../research/life-2026-12-05-shops.md).

## Stadium seats and concourses

The seat pans measure 0.48 m wide by 0.46 m deep, 0.46 m above the tread. A visitor can sit, see over the row ahead and return through the assigned section. Within 30 m, seats and spectators have individual shapes. Farther rows share one patterned surface. The three concourses draw on published venue photographs. Numbered piers and a grill mark the Browns concourse, white trusses frame the Progressive Field market, and a glazed lounge and wine-colored portal distinguish Rocket Arena. Direction signs sit on architectural surfaces. Short prompts appear at the seller, scanner and usher. The gate panel animates a bag on the tray and the visitor crossing an arch before the attendant accepts the pass. [Photo references and matched concourse and seating captures](../../research/life-concourses.md)

[Staffed ticket offices, queue, scanner and usher](screens/box-offices/2026-12-05-ticket-visit.jpg) · [Rock Hall handoff](screens/rockhall/admissions-handoff.jpg) · [Student receipt](screens/rockhall/rockhall-receipt.jpg) · [Gallery scanner](screens/rockhall/rockhall-scanner.jpg)

## Shared files touched

| File | Reason |
|---|---|
| `scripts/features/downtown.gd` | Starts the life components when the downtown world loads |
| `export_presets.cfg` | Packages the JSON schedules, concessions, hours and ticket catalogs for native and web builds |
| `scripts/downtown/street_life.gd` | Feeds active event pressure into the existing street-level crowd calculation |
| `scripts/downtown/street_sim.gd` | Applies game-day demand to the existing traffic simulation |
| `scripts/downtown/street_traffic.gd` | Uses the event-aware rider renderer for the existing buses and stops |
| `project.godot`, `scripts/main.gd` | Detect mobile WebGL, including desktop-mode iPad, select startup, streaming and light budgets, and reuse the current building label while the player stands still |
| `scripts/features/settings.gd` | Pick the mobile Auto resolution from actual backing pixels and preserve explicit quality choices |
| `scripts/features/minimap.gd`, `scripts/downtown/minimap_dt.gd` | Bind the map when the district changes and redraw the overlay when its player, display or markers change |
| `scripts/world/streamer.gd` | Switch distant stadiums to the baked city shell and choose lightweight trees and labels for phone tiles |
| `scripts/world/sky.gd`, `shaders/look_common.gdshaderinc` | Render the same weather and Cleveland day/night cycle with cheaper mobile sky and noise sampling |
| `scripts/downtown/downtown.gd` | Avoid preparing tree-shadow passes on shadowless phones |
| `scripts/downtown/street_crowd.gd`, `scripts/downtown/street_rail.gd`, `scripts/features/traffic.gd` | Reduce background walkers and off-screen transport rendering on handhelds |

Each shared integration is marked `downtown-life`. The proposed server code and its disposable local worker are under `tools/life/server/`.

## Schedule and purchase coverage

There are 581 official fixture records. Of these, 176 have a published start and take place at the mapped home venue (10 Browns, 87 Guardians, 43 Cavaliers and 36 Monsters). The dated 2027 MLB schedule adds 81 Cleveland home dates eligible for advance purchase. Until MLB publishes the first pitch, advance sales display **Time TBD**, the game-day crowds stay away and the gate stays closed. The ticket keeps its fixture ID when a start is added. The Guardians playthrough uses the October 18, 2026 home postseason game.

| Team | Lowest simulated section price | Ordinary hot dog | Ticket price basis |
|---|---:|---:|---|
| Browns | $70.00 | $7.92 | Published membership divided by ten home dates |
| Guardians | $22.02 | $7.67 | Season plan divided by 81 |
| Cavaliers | $26.00 | $12.00 | Historical team group order form; current section inventory could not be verified |
| Monsters | $21.25 | $12.00 | Per-seat price of the published family package, including loaded value |

The [sports ledger](../../research/life-2026-12-05-sports.md) identifies the source and calculation for each section and concession. Ordinary concession estimates use comparable venue catering portions. Dollar Dog and Monsters Friday promotions require a specific eligible fixture. The menu can show an item without selling it when a price could not be substantiated, such as Spicy Thai Fries. At Rock Hall, the CSU student pays $40 at the staffed desk inside the public lobby and scans the dated ticket to enter the gallery. [Native ticket handoff](screens/rockhall/admissions-handoff.jpg) · [Chrome receipt](screens/rockhall/rockhall-receipt.jpg) · [Gallery scanner](screens/rockhall/rockhall-scanner.jpg). The [museum ledger](../../research/life-2026-12-05-museum.md) covers eligibility, holiday hours, special dates and the floor guide.

Offline purchases persist with the player's wallet. For connected play the client waits for the relay to confirm the debit, ticket or food. The [server proposal](server-proposal.md) includes the candidate handler, D1 storage and loopback tests against two independent accounts. Publishing that change to the live relay remains a separate step.

## Playthrough evidence

| Sequence | Captures |
|---|---|
| Browns before and during a home game | [Tailgate, stadium approach, unpaid gate, issued ticket, concourse and kickoff](screens/browns-game-day.jpg) |
| Gateway sports | [Progressive Field exterior and bowl, Rocket Arena concourse, basketball and hockey](screens/gateway-games.jpg) |
| A week downtown | [Rock Hall atrium and gallery, bank interior, East Fourth lunch and Public Square at dusk](screens/downtown-week.jpg) |

The gallery close-up comes from the native museum tour. The other frames on the three sheets come from the Chrome playthrough. Full-resolution captures and the native tours are under `shots/life/`. The local comparisons pair captures with a historical stadium exterior, a Key Tower lobby reference, the Butcher and the Brewer architect's interior photograph and a Public Square winter photograph. See `shots/life/comparisons/stadium.jpg` and `shots/life/shops/*-comparison.jpg`. The bank reference shows the tower lobby, and the winter reference shows the real rink. The simulated teller area is original. The December build now displays the seasonal rink and fenced, illuminated tree. The home-game tour checks spectators and skaters against both footprints. [Winter crowd test and captures](holiday-review.md)

## Web performance

All results below use the same exported game, SHA-256 `eab6d4b6e4e1aecfc313109e8478b6a93dfe0f0d1a944b5bb9e7b31149065ef7`. FPS figures are averages over a timed interval. Browser requestAnimationFrame (rAF) counts animation callbacks. Drawn FPS uses the change in Godot’s rendered-frame counter between two engine timestamps. The p95 columns give the 95th percentile of browser frame intervals in milliseconds.

### Desktop Chrome

Chrome 158.0.8127.108 ran at 1280 × 720 on an Apple M4 Pro with 48 GiB RAM, macOS 26.3.1 and Godot 4.7.2. All 13 playthroughs had a passing capture. The harness allowed 3.5 seconds after the game became playable, then 2.5 seconds after setting each DevTools CPU rate before the eight-second timing window. Each FPS pair below is rAF / drawn.

| Scene | Normal FPS | 4× CPU FPS | Normal / 4× p95 (ms) | Normal / 4× draw calls |
| --- | ---: | ---: | ---: | ---: |
| Huntington Bank Field entrance | 120.01 / 120.00 | 43.45 / 43.41 | 8.90 / 33.30 | 437 / 419 |
| Progressive Field entrance | 119.99 / 120.01 | 32.00 / 32.07 | 9.20 / 41.80 | 778 / 736 |
| Rocket Arena entrance | 119.99 / 119.98 | 31.47 / 31.49 | 9.10 / 41.70 | 489 / 473 |
| Browns seat | 120.00 / 120.04 | 45.16 / 45.09 | 9.20 / 33.30 | 76 / 76 |
| Guardians seat | 119.99 / 119.99 | 47.24 / 47.20 | 9.10 / 25.80 | 71 / 71 |
| Cavaliers seat | 120.00 / 120.00 | 47.12 / 47.28 | 9.10 / 25.90 | 62 / 62 |
| Monsters seat | 120.00 / 120.00 | 47.32 / 47.49 | 9.20 / 33.30 | 60 / 60 |

All seven scenes cleared 60 FPS at normal speed and 30 FPS at 4× CPU throttling on both counters. Taking the lower of rAF and drawn FPS for each sample, the lowest averages were **119.98 FPS normally** and **31.47 FPS at 4×**, both at the Rocket Arena entrance. At the Progressive Field entrance, the throttled p95 interval reached 41.8 ms, above the 33.3 ms frame budget for 30 FPS.

### Apple Simulator Safari

The mobile target is 30 FPS. Each row comes from Safari in a landscape Apple Simulator running the game with touch input. The iPad and desktop measurements overlapped on this Mac. The iPhone run followed the desktop timing windows.

| Simulator | Screen pixels | Safari viewport (CSS px) | Canvas / WebGL buffer (px) | Godot viewport | DPR | Quality / 3D scale |
| --- | --- | --- | --- | --- | ---: | --- |
| iPhone 17 Pro, iOS 26.5 | 2622 × 1206 | 874 × 292 | 874 × 292 / 874 × 292 | 2155 × 720 | 3 | Auto / 0.510–0.608 |
| iPad (A16), iOS 26.5 | 2360 × 1640 | 1180 × 688 | 2360 × 1376 / 2360 × 1376 | 1280 × 746 | 2 | Auto / 0.234–0.278 |

Both profiles used a 450 m far plane, a 130 m streaming radius, mesh LOD threshold 6, and disabled MSAA and sun shadows. The configured scale caps were 0.680 on iPhone and 0.311 on iPad.

| Scene | iPhone rAF / drawn FPS | iPhone p95 (ms) | iPad rAF / drawn FPS | iPad p95 (ms) |
| --- | ---: | ---: | ---: | ---: |
| Huntington Bank Field entrance | 30.82 / 30.81 | 35 | 32.13 / 32.12 | 34 |
| Progressive Field entrance | 39.70 / 39.71 | 28 | 31.97 / 32.09 | 30 |
| Rocket Arena entrance | 30.57 / 30.58 | 35 | 32.19 / 32.17 | 34 |
| Browns seat | 50.44 / 50.45 | 23 | 40.15 / 40.17 | 26 |
| Guardians seat | 49.80 / 49.80 | 23 | 41.29 / 41.30 | 26 |
| Cavaliers seat | 51.99 / 51.94 | 22 | 46.62 / 46.58 | 24 |
| Monsters seat | 51.05 / 51.00 | 22 | 48.03 / 48.04 | 25 |

All seven scenes on each simulator cleared 30 FPS on both counters. The lower-counter minima were **30.57 FPS** at the Rocket Arena entrance on iPhone and **31.97 FPS** at the Progressive Field entrance on iPad. Individual frames exceeded 33.3 ms in some exterior scenes.

Safari allowed a two-second warm-up after playability and, for seat views, after entry into the bowl. The mobile harness waited for at least three fresh engine reports and two seconds of unchanged loaded-chunk and fetched-byte counts before sampling. The recorded wait for the selected interval was 2.02–3.07 seconds. Measured rAF intervals spanned 8.001–8.031 seconds. The engine timing bracket also includes the inspections on either side of that interval.

Navigation to playable took 7.77–22.57 seconds across the selected simulator runs. Loading and the walk from the ticket line to the seat happened before the timing window.

All 14 mobile cases completed on the first stable eight-second sample. Every reported measurement came from its primary run.

The machine-readable file includes raw frame counts and elapsed times, configured quality and observed scale, draw calls, screenshots’ SHA-256 values, and the selected and failed attempts. Godot’s rolling p95 covers up to 600 frames and is recorded separately from the timed rAF p95. [Detailed measurements](measurements.json)

Local source captures are in `shots/life/staff-screening-qa/final` for desktop, iPhone 17 Pro in `shots/life/mobile/09e78c90802942d7b8ce36029a52d337`, iPad (A16) in `shots/life/mobile/d4ca22a74423472cbd304c7baaf7bea3`. The Chrome gate-to-seat sequence includes the staffed line, bag tray and pass presentation. The native usher and holiday comparison sheets use the corresponding visual review captures. [Browns game day](screens/browns-game-day.jpg) · [Native gate and usher](screens/gate-to-seat.jpg) · [Public Square in December](screens/public-square-holiday.jpg)

## Regression verification

The reviewed runtime at `54a6bf7` passed all 24 groups of the existing headless suite, including 804 stair walks across 201 flights and 4,800 economy parity steps. All 15 downtown-life test groups passed, including the mobile HUD and street tests, local WebSocket purchases and the museum walkthrough. A second client recovered a phone-bought ticket, presented it at the matching scanner and kept the same section. The schedule and price catalog passed 3,074 checks, the street simulation passed 209, and the calendar passed 20. The museum passed 17 calendar and pricing checks. A native playthrough bought admission and walked all seven levels in both directions. Other native tours exercised the four sports, six business entrances, two ATMs and eight outdoor scenes. The downtown regression tours covered 31 entrance markers, 19 water checks and five walking routes. The existing relay suite passed in both shard configurations. The browser save suite passed all 84 checks in installed Chrome.

The loopback relay test bought a ticket and a concession for each of the four teams and checked replay, reconnect and account isolation. It separately bought and recovered a dated Guardians ticket, tested its cutoff, and confirmed that its concessions stayed closed. The same transaction rules cover ordinary offline play. Some native tours emitted Godot resource warnings at process shutdown. The final four-sport native tour exited successfully on three consecutive runs.

The ticketing revision passed all 114 offline economy checks in the Godot and JavaScript rule tests. The ticket-office calendar passed 17 boundary checks. An actual Godot client completed all four sports purchases and the museum student purchase against a disposable local D1 database, including the walk from the seller to the scanner, a single wallet debit and reconnect recovery. Four SQLite transaction tests passed, including concurrent purchases, insufficient balance, retries, and a dated ticket remaining valid when a start time is published. The untouched parent initially missed the animation microbenchmark under load (437 µs against a 150 µs threshold). The integrated suite subsequently passed that check.

## Reproducing the checks

1. Run `tools/test/all.sh`, then `tools/life/checks.sh`. For the unchanged relay tests run `npm test` inside `relay/`. The life tests create their worker and D1 database locally.
2. Run `tools/life/export_local.sh`, then `python3 tools/life/simulator_server.py 18473`. This uses the downtown branch's baked map and serves it on loopback.
3. With installed Chrome and the repository's Playwright Core dependency available to Node, run `node tools/life/chrome.mjs`. The 13 scenarios and their Cleveland times are in `tools/life/views.json`. Individual scene names can be passed as arguments. Use a separate `LIFE_OUTPUT` for a partial run to preserve full-tour evidence.
4. Boot an iPhone and iPad simulator and run `python3 tools/life/simulators.py --iphone <iPhone-UDID> --ipad <iPad-UDID>`. After both captures, run `python3 tools/life/sheets.py` and `python3 tools/life/measurements.py`. The latter checks that the desktop and simulator records match the same exported game package.

## Boundaries

The street cycle derives from the Cleveland clock and shared schedules. Crowd counts, routes, attendance and scores are simulated. Sport prices are estimates, and schedule or operating-hour changes after December 5 require a data refresh. Some venues publish a gate or atrium opening but no separate window closing time. The box-office research records each modeled interval. Progressive Field offers assisted digital buying at the Left Field window. Rocket Arena uses its published event-day Ticket Lab schedule. The museum desk automatically applies the CSU student ID rate and displays other eligibility-based rates for reference. The production relay still needs the reviewed server change to accept connected purchases.
