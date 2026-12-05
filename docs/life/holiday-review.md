# Public Square during a December home game

At 6:15 p.m. Cleveland time on Sunday, December 6, 2026, native Godot 4.7.2 and desktop Chrome 158 rendered the lit, fenced tree and the operating Public Square rink. The Rocket Arena schedule and street inspector both identified Cavaliers–Orlando Magic as in progress (`cavaliers-0022601207`). The rink view recorded 14 skaters, 10 promenade spectators and one game-related rail passenger. The arena's 18,117 attendees are a simulator estimate.

| Cleveland time | Streamed fixtures in the native game | Skaters |
| --- | --- | ---: |
| Dec 6, 2026, 6:15 p.m. | Tree, light tunnels and rink visible. Fountain jets hidden. | 14 |
| Dec 10, 2026, 9:01 p.m. | Tree, lights and rink still visible after the special 9 p.m. close. | 0 |
| July 10, 2026, 1 p.m. | Fountain visible. Winter fixtures hidden. | 0 |

The holiday rig and schedule come from the existing seasonal bake. Spectator positions and counts are modeled. The earlier shop notes describe the plaza before the seasonal bake was integrated. [Seasonal build and source photographs](../../research/downtown-2026-12-05-seasons-build-square.md) · [Holiday calendar sources](../../research/downtown-2026-12-05-holiday.md)

## Clearance

The previous spectator lanes ran from the west promenade toward the skate rentals. Five pairs now walk short stretches along the mapped path between world X/Z `(-1547.8, 346.7)` and `(-1539.9, 336.5)`. A single preload in `scripts/downtown/downtown.gd` selects the downtown walker subclass. It limits sideways drift and dodging to 0.55 m from the path center near installed fixtures. Skaters return to that same walker pool at closing, including when the camera can see the entire oval.

The native tour exercised 28,791 walker placements on the actual baked paths, including companion spread and sideways avoidance. It checked the tree fence, rink and boards, kiosk, tent, tunnel posts and picture frames with a 0.38 m body allowance. All 3,210 spectator poses cleared both those footprints and a capsule query against the streamed world's collision geometry. It also checked venue and shop anchors, storefront approaches, the gate routes and all 132 members of baked stationary groups.

Across 120 live physics frames, all 1,200 spectator positions, 18,720 ordinary walker positions and 120 game-fan positions cleared the winter footprints. All 1,680 skater positions were on the ice inside the boards. These counts are position samples and include repeat observations of the same people. The existing shop, event street, season and downtown street suites also passed.

## Matched captures

Both cameras use the normal streamed world at 1100 × 650. The lit star and fence are visible in the tree close-up. The rink view shows people on the ice, the boards, the west-side rental buildings and the tree beyond. Full-resolution evidence is local under `shots/life/review/`.

| View | World camera → look-at (X, Y, Z) | Native | Chrome |
| --- | --- | --- | --- |
| Tree | `(-1568, 2.8, 276) → (-1551.5, 6.1, 297.2)` | [Tree PNG](../../shots/life/review/holiday-native-tree.png) | [Tree PNG](../../shots/life/review/holiday-web-tree.png) |
| Rink | `(-1502, 5.2, 358) → (-1529, 3.6, 326)` | [Rink PNG](../../shots/life/review/holiday-native-rink.png) | [Rink PNG](../../shots/life/review/holiday-web-rink.png) |

See the [native check counts and three seasonal states](../../shots/life/review/holiday-native-checks.json), [Chrome rink inspection](../../shots/life/review/holiday-web-rink.json) and [Chrome tree inspection](../../shots/life/review/holiday-web-tree.json).

## Reproduce

From the project root, run the headless tour. It starts on campus and then moves the normal player to Public Square.

```sh
godot --headless --fixed-fps 60 --path . -- --notitle --server=off --econ-offline --weather=off --tour=holiday --tour-script=res://tools/life/test_holiday_square.gd
```

For a native image, create `shots/life/review` and start the renderer with the selected camera. The example captures the rink.

```sh
godot --path . --resolution 1100x650 -- --at=-1547,341 --time=2026-12-06T18:15 --cam=-1502,5.2,358,-1529,3.6,326 --notitle --nohud --server=off --econ-offline --weather=off --bench --bench-seconds=4 --shot=shots/life/review/holiday-native-rink.png
```

For Chrome, serve the project's Web export including its streamed chunk packs on loopback. With desktop Chrome and `playwright-core` available to Node, run `LIFE_BASE=http://127.0.0.1:18981/ node tools/life/test_holiday_web.cjs`. The test captures both views and asserts the loaded geometry, rink occupancy and game state. This review used a separate local export to isolate concurrent work in the shared checkout.
