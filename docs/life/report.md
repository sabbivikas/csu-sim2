# Downtown life playtest

The ticket windows, venue gates, shops and street activity run on the downtown map. The player keeps the same character and wallet. The game clock uses Cleveland time, including daylight saving time. The city’s existing theatre calendar, holiday events and rail service dates remain in use.

## Playing a game day

At a stadium entrance, choose **Tickets**, select an upcoming home fixture and buy a section. At the advertised gate time, **Enter gate** checks the issued ticket. Walk along the concourse to that section’s portal. Concession stands use the same wallet. A gate checks the venue and fixture again on entry. A ticket for another night does not open it.

| Venue | Where to walk | What runs there |
|---|---|---|
| Huntington Bank Field | Southeast plaza | Browns football, pregame tailgating at the Municipal Lot, inbound and outbound foot traffic |
| Progressive Field | Home-plate entrance at Ontario and Carnegie | Guardians baseball, concessions and section seating |
| Rocket Arena | Huron Road atrium | Cavaliers basketball or Monsters hockey, according to the booked fixture |
| Rock & Roll Hall of Fame | Public lobby inside the glass pyramid | Dated admission, atrium, connected exhibit floors, instrument and costume displays and silent listening stations |

The sports schedules include away dates, neutral sites and unconfirmed starts. Only a timed home event at the actual downtown venue activates its gate. December users can visit a quiet ballpark. The baseball playtest replays an October home game using the game’s clock option. Each scoreboard labels its fictional action and score as simulated.

## Evidence and estimates

The schedule files record official dates, opponents and announced starts. Operators supply opening hours and admission policies. The sport simulation, approximate game durations, crowd sizes, aisles, section views and indoor layouts are original interpretations. Point-of-sale prices are integer cents. Source-backed estimates are marked on ticket or menu choices.

The museum panels describe genres and periods. The game uses generic instruments, costumes, fictional visitors and silent listening stations. Player avatars wear plain colours without identifying numbers. Bank machines display the current game balance. All photographed references used for comparison stay local.

[Research ledger](../../research/life-2026-12-05.md) · [Local relay proposal and transaction tests](server-proposal.md)

## Branches, shops and offices

KeyBank on Public Square, Huntington’s Public Square branch and Citizens on Euclid follow their retail hours. Huntington has a walk-up ATM. The bank interiors put a teller counter, waiting area and balance display inside the mapped storefront. Approaching the corresponding entrance or ATM shows the action. Staff and customers use the shared Cleveland clock. The two office lobbies have security receptions. Closed hours darken the office and remove the daytime visitors. The underlying facade collision stays on the downtown branch’s map. The enter/return transition moves the player to and from a walkable cell beneath the same location.

Butcher and the Brewer and Cordelia use downtown’s baked dining rooms. The Street Life shops complement the existing dining system with clock-driven staff and guests. The Arcade and Tower City use their existing concourses. Public Square’s evening and December holiday patterns share the same street schedules. Branch addresses and merchant sources are listed in the [business research](../../research/life-2026-12-05-shops.md).

## Shared files touched

| File | Reason |
|---|---|
| `scripts/features/downtown.gd` | Starts the life components when the downtown world loads |
| `export_presets.cfg` | Packages the JSON schedules, concessions, hours and ticket catalogs for native and web builds |
| `scripts/downtown/street_life.gd` | Feeds active event pressure into the existing street-level crowd calculation |
| `scripts/downtown/street_sim.gd` | Applies game-day demand to the existing traffic simulation |
| `scripts/downtown/street_traffic.gd` | Uses the event-aware rider renderer for the existing buses and stops |

Each shared integration is marked `downtown-life`. The proposed server code and its disposable local worker are under `tools/life/server/`.

## Schedule and purchase coverage

There are 581 official fixture records. Of these, 176 have a published start and take place at the mapped home venue (10 Browns, 87 Guardians, 43 Cavaliers and 36 Monsters). The dated 2027 MLB schedule adds 81 Cleveland home dates eligible for advance purchase. Until MLB publishes the first pitch, the kiosk says **Time TBD**, the game-day crowds stay away and the gate stays closed. The ticket keeps its fixture ID when a start is added. The Guardians playthrough uses the October 18, 2026 home postseason game.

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

The gallery close-up comes from the native museum tour. The other frames on the three sheets come from the Chrome playthrough. Full-resolution captures and the native tours are under `shots/life/`. The local comparisons pair captures with a historical stadium exterior, a Key Tower lobby reference, the Butcher and the Brewer architect's interior photograph and a Public Square winter photograph. See `shots/life/comparisons/stadium.jpg` and `shots/life/shops/*-comparison.jpg`. The bank reference shows the tower lobby, and the winter reference shows the real rink. The simulated teller area is original and the inherited square mesh retains its fountain.

## Web performance

All seven game-day views cleared **60 FPS normally and 30 FPS at 4× CPU throttling** on this Mac. The lowest average was outside Progressive Field. Its throttled p95 frame took 41.7 ms, so individual frames fell below 30 FPS.

Chrome 158.0.8127.108 ran the Godot 4.7.2 Web release at 1280 × 720 on an Apple M4 Pro with 48 GiB of memory and macOS 26.3.1. Each sample lasted eight seconds. Chrome DevTools applied CPU throttling. Rendered FPS uses Godot’s drawn-frame counter and elapsed engine time. The p95 uses browser animation-frame intervals. The draw-call column shows the end of the normal sample. The test completed all 13 scenarios, including the four ticket-to-seat journeys, downtown visits and the off-season advance sale.

| Scene | Normal rendered FPS | 4× rendered FPS | Normal / 4× p95 frame (ms) | Draw calls |
|---|---:|---:|---:|---:|
| Huntington Bank Field exterior | 124.8 | 42.4 | 9.8 / 33.4 | 426 |
| Progressive Field exterior | 119.8 | 32.9 | 9.9 / 41.7 | 767 |
| Rocket Arena exterior | 126.2 | 44.5 | 9.8 / 30.4 | 468 |
| Huntington Bank Field, football | 122.3 | 59.6 | 9.7 / 25.2 | 69 |
| Progressive Field, baseball | 122.0 | 61.1 | 9.9 / 24.8 | 68 |
| Rocket Arena, basketball | 120.4 | 63.3 | 9.6 / 24.0 | 59 |
| Rocket Arena, hockey | 120.7 | 65.9 | 9.8 / 24.8 | 57 |

### Apple Simulator Safari

| Simulator, iOS 26.5 | Scene | CSS viewport | Safari FPS | p95 frame |
|---|---|---:|---:|---:|
| iPhone 17 Pro | Huntington Bank Field gate | 874 × 292 | 14.6 | 74 ms |
| iPad (A16) | Rocket Arena gate | 1180 × 688 | 11.1 | 132 ms |

Both simulators loaded the same exported game, showed the venue controls and reported touch input support. Each Safari sample spans eight seconds of animation frames. The results show a mobile simulator performance limitation. Physical-device performance remains unmeasured. The native simulator screenshots are in `shots/life/mobile/`.

[Detailed measurements, frame counts and capture hashes](measurements.json)

## Regression verification

The full existing headless suite passed all 24 groups on runtime commit `1edb882`, including 804 stair walks across 201 flights and 4,800 economy parity steps. The schedule and price catalog passed 3,074 checks, the street simulation passed 209, and the calendar passed 20. The museum passed 17 calendar and pricing checks. A native playthrough bought admission and walked all seven levels in both directions. Other native tours exercised the four sports, six business entrances, two ATMs and eight outdoor scenes. The downtown regression tours covered 31 entrance markers, 19 water checks and five walking routes. The existing relay suite passed in both shard configurations. The browser save suite passed all 84 checks in installed Chrome.

The loopback relay test bought a ticket and a concession for each of the four teams and checked replay, reconnect and account isolation. It separately bought and recovered a dated Guardians ticket, tested its cutoff, and confirmed that its concessions stayed closed. The same transaction rules cover ordinary offline play. Some native tours emitted Godot resource warnings at process shutdown. The final four-sport native tour exited successfully on three consecutive runs.

The final offline economy run passed 108 checks. Four SQLite transaction tests passed, including concurrent purchases, insufficient balance, retries, and a dated ticket remaining valid when a start time is published. The untouched parent initially missed the animation microbenchmark under load (437 µs against a 150 µs threshold). The integrated suite subsequently passed that check.

## Reproducing the checks

1. Run `tools/test/all.sh`, then `tools/life/checks.sh`. For the unchanged relay tests run `npm test` inside `relay/`. The life tests create their worker and D1 database locally.
2. Run `tools/life/export_local.sh`, then `python3 tools/life/simulator_server.py 18473`. This uses the downtown branch's baked map and serves it on loopback.
3. With installed Chrome and the repository's Playwright Core dependency available to Node, run `node tools/life/chrome.mjs`. The 13 scenarios and their Cleveland times are in `tools/life/views.json`. Individual scene names can be passed as arguments. Use a separate `LIFE_OUTPUT` for a partial run to preserve full-tour evidence.
4. Boot an iPhone and iPad simulator and run `python3 tools/life/simulators.py --iphone <iPhone-UDID> --ipad <iPad-UDID>`. After both captures, run `python3 tools/life/sheets.py` and `python3 tools/life/measurements.py`. The latter checks that the desktop and simulator records match the same exported game package.

## Boundaries

The street cycle derives from the Cleveland clock and shared schedules. Crowd counts, routes, attendance and scores are simulated. Sport prices are estimates, and schedule or operating-hour changes after December 5 require a data refresh. The museum desk automatically applies the CSU student ID rate and displays other eligibility-based rates for reference. The production relay still needs the reviewed server change to accept connected purchases.
