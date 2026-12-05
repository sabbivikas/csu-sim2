# Mobile polish review

Tested December 5, 2026 on a local Godot 4.7.2 web export. The screenshots compare the December 5 main branch at `17be985` with the polish build. The public beta was untouched.

## What changed in play

| Problem on the original build | Change and verification |
| --- | --- |
| Dragging to look while walking caused large jumps. A lifted thumb or an open menu could leave movement engaged. | Movement and look now track separate fingers and use each finger’s own coordinates. Opening a panel, losing focus, resizing or releasing the thumb clears the input. Chromium replayed a 40 CSS-pixel look movement while walking and checked the camera angle, player travel and released joystick. |
| The campus controls crowded the phone screen, and an iPad requesting a desktop site could miss the touch layout. | Touch-capable iPads get the mobile HUD. The Campus menu folds secondary actions and the Class card into a scrollable panel. The nearby food action remains directly accessible. Menus yield control of their touches to buttons and scroll containers. Room names sit above the joystick. |
| A shoulder camera could jump into place on a stair or lose sight of the player beside a wall. | The camera predicts obstructions, pulls the eye towards the player in tight quarters and eases the arm back out. On a 60 Hz scripted doorway turn the largest three-dimensional third difference was 0.0237 m/frame³ against a 0.12 limit, with zero blocked eye-to-player samples. The separate stair check recorded a peak third difference of rendered eye height of 0.0123 m/frame³ against a 0.035 limit over 708 walks on 177 flights. These are sampled walks, so corners outside the tests still need playtesting. |
| Apartment rooms were hard to distinguish. | Nine rental interiors gained room and unit signs, door treatments, directional signs and a home highlight tied to the lease. The minimap marks the player’s own unit. Fixtures, beds and seating distinguish room functions. The room-name check covers 86 regions across all nine buildings. A lease-change test also verified the home marker and highlight on five floor-specific doors and cleared them after moving out. Window panels use silhouettes from the simulated city. |
| Some street doors blended into the wall, nine food venues offered service only from the sidewalk and the arena transported players past the entrance. | The game has 49 marked exterior entry thresholds. Threshold trim, a flush mat and a nearby prompt mark the passage. Restaurant glazing reveals the room used for service. Nine new walk-in dining rooms preserve the existing sidewalk service points. The arena’s simulated concourse joins its existing street threshold and interior continuously. |
| Some dining rooms lacked recognizable counters, and an opaque slab crossed the tables at Viking Public House. | Updated counter finishes, equipment, signs, seating and storefront treatments from the photo review. The Viking shell now clears the dining room. Campus counters have individual serving fronts. The existing food models, menu prices and pickup actions carry through to the new rooms. |
| No one appeared to take an order or prepare the food. Restoring an order could also replay the handoff. | A fictional cashier and kitchen worker share preparation, drinks, service and wiping duties. Their models appear as the player approaches the counter, wearing plain work clothes and aprons. A confirmed purchase triggers the register, kitchen and handoff sequence. A reconnect restores the usable meal without charging again or waiting for another handoff. The opening-hours calendar also controls cleanup and departure. |
| Graphics quality could stall at a scale too high for dense views on a high-DPI mobile display. | Mobile Auto caps the 3D pixel budget, drops multisampling and adapts resolution under load. The HUD retains native resolution. Open parking decks draw adjoining levels and nearby outdoor chunks. Mobile window views omit small street props, and open campus interiors use the existing lower-detail skyline. Restaurant windows retain the detailed street landmarks. The measured limits are below. |

## Apartments and visual fidelity

Apartment 301 at 1900 Euclid Lofts retains the exact main-branch scene and furniture. Their Git blob IDs are `68b08f21707df67c333a99bb50a7fd19a87d3717` and `9a1a4381fab5e5441c7a5745c1db168909c35cb6`. The separately named `in_HOUSING_LOFTS` represents other rentable units.

University and leasing material informed room types. The units use representative geometry and simulated window views. Exact individual floor plans, physical room numbers and actual views from particular windows are unverified. The entrance positions follow the existing game world. The photo audits identify the entrances with recognizable visual evidence. The new wayfinding refers to the game world. [Housing references](../../research/polish-housing-2026-12-05.md) · [Public entrance appearance](../../research/polish-entrances-2026-12-05.md)

The local gallery covers 17 of 18 commercial interiors and 17 of 18 storefronts. Missing views are the interior of the specific Subway branch and the present Dunkin’ storefront. Several exterior photos show a patio or sign only. The YumVillage evidence spans a move. The seven campus ordering points share one building entrance. The Choolaah image establishes the dining hall’s appearance but does not establish that station’s individual design. The corresponding game/photo pairs match the available approach or viewing direction. Exact lens and camera positions are unknown. The gallery and original photos are local at `shots/polish/restaurant-comparisons/index.html`. The repo contains game images and links to public photo sources. [Commercial photo audit](../../research/polish-restaurants-2026-12-05.md) · [Campus counter photo audit](../../research/polish-campus-food-2026-12-05.md)

Staff use the shared character rigs and the existing `walk`, `talk`, `carry_tray` motions with procedural arm poses. Staff are virtualized beyond counter viewing distance. The two workers cross-train at nearby stations. Dedicated clips still wanted from the owner are grill/fryer basket handling, working a tandoor or pizza oven, espresso preparation, plating, wiping a table and passing a tray across a register. Calendar fidelity follows the dated service sources, including changes in operators and seasonal service. A closed listing does not acquire an active shift. [Campus service evidence](../../research/food-status-campus.md) · [Restaurant service evidence](../../research/food-status-interiors.md) · [Street counter service evidence](../../research/food-status-storefronts.md)

## Before and after

Each plate covers an apartment, building entrance, restaurant entrance, staffed counter, tight corridor and stairs. Each pair uses the same simulated position and camera aim, with the baseline on the left. Plates come from Chrome device emulation. The separate register and counter comparisons use native Godot renders. Safari supplied the simulator control checks and FPS measurements.

| Phone | Tablet |
| --- | --- |
| [iPhone portrait](screens/iphone-portrait.jpg) | [iPad portrait](screens/ipad-portrait.jpg) |
| [iPhone landscape](screens/iphone-landscape.jpg) | [iPad landscape](screens/ipad-landscape.jpg) |

[Register and kitchen staff](rascal-staff-before-after.jpg) · [Safari Settings in four orientations](safari-settings.jpg) · [Seven campus food counters](campus-before-after.jpg) · [Two entrance comparisons at phone size](entrances/iphone.jpg) · [Two entrance comparisons at tablet size](entrances/ipad.jpg) · [Viking dining room obstruction](viking-room.jpg)

## Tests and performance

### Safari frame rate

**The 30 FPS minimum remains open.** Foreground Safari visited 68 views spanning all 59 shipped interior scene chunks. Each device used Auto quality in landscape, the normal renderer and a fixed lunch-hour game clock. At each view, the runner verified that the chunk had loaded, the player was within two simulated metres of the target and the player was indoors. After four seconds of settling it collected four engine FPS readings about one second apart and a separate browser animation-frame average. Every measurement stayed visible. These short stationary samples cover the shipped interiors but cannot establish a sustained frame-rate floor while walking. [Every view, FPS samples and draw counts](fps.csv)

| Simulator | CSS viewport during benchmark | Views with every reading ≥30 FPS | Median of all readings | Lowest reading |
| --- | --- | ---: | ---: | ---: |
| iPhone 17 Pro | 750 × 292 | 49 / 68 | 46 FPS | 12 FPS at Gochujang |
| iPad (A16) | 1180 × 734 | 54 / 68 | 47 FPS | 14 FPS at Gochujang |

The Student Center atrium, West Garage and several street-facing restaurants also fell below target. Four supplemental parking-aisle views cover normal player sightlines alongside the existing stress views beneath the ramps. In matched Chrome diagnostic views, simplifying the surrounding campus reduced draw calls from 271 to 180 at West Garage and from 289 to 222 at the upper atrium. Those are desktop rendering measurements. Safari produced the FPS values above.

A separate check quit Safari on both simulators, then ran only one simulator browser at a time. These are all four engine readings, in FPS. The normal parking aisle cleared 30 on both devices. Four demanding views still missed the target.

| Isolated view | iPhone 17 Pro | iPad (A16) |
| --- | --- | --- |
| West Garage ramp | 25, 24, 24, 24 | 27, 27, 27, 27 |
| Student Center upper atrium | 21, 22, 21, 21 | 23, 23, 23, 24 |
| Gochujang | 19, 18, 19, 20 | 21, 21, 21, 21 |
| Viking Public House | 21, 21, 20, 21 | 22, 23, 23, 23 |
| West Garage parking aisle | 37, 38, 38, 38 | 38, 37, 38, 38 |

### Touch and menus

Safari ran on the iPhone 17 Pro and iPad (A16) simulators with iOS/iPadOS 26.5. Each of the four device/orientation combinations passed native WebDriver taps for Run, View, Jump, Campus menu, Settings and Resume. Safari’s browser-injected two-thumb replay moved and turned the player simultaneously and released the stick in all four combinations. Browser chrome reduced the measured page area to 402 × 714 and 750 × 338 on the phone and 820 × 1094 and 1180 × 734 on the tablet for these control tests. [Safari Settings screenshots](safari-settings.jpg)

| Safari simulator | CSS viewport | Two-thumb replay travel | Turn | End state |
| --- | --- | --- | --- | --- |
| iPhone portrait | 402 × 714 | 6.58 m | 0.224 rad | Released |
| iPhone landscape | 750 × 338 | 4.55 m | 0.266 rad | Released |
| iPad portrait | 820 × 1094 | 5.10 m | 0.110 rad | Released |
| iPad landscape | 1180 × 734 | 4.51 m | 0.123 rad | Released |

Chrome device mode used 402 × 874, 874 × 402, 820 × 1180 and 1180 × 820 CSS pixels at DPR 1. The two-touch input replay, Run, View, Campus menu, Settings and Resume passed in every case. A measured 40-pixel swipe changed yaw by about 0.224 radians at phone size and 0.110 at tablet size. Original two-thumb traces could produce turns of 1.48–2.96 radians. Native simulator digitizer input in portrait produced 4.539 m of movement with 0.269 radians of look on iPhone and 4.062 m with 0.272 radians on iPad. Both released the stick. Native landscape input passed on both devices as well. The iPad paired swipe moved 1.602 m and turned 0.461 radians. On iPhone, the XCTest pinch-and-rotate gesture on the game canvas moved 3.034 m and turned 0.269 radians. Each native run recorded two contacts and a released stick.

Physical iPad and iPhone GPU speed, battery drain, thermal throttling, touch latency under real fingers and sustained sessions remain unmeasured. The benchmark used an offline local relay setting and a fixed date and time. Production latency, production saves and live checkout were outside this run.

### Regression suites

**All 24 groups passed in the final full headless run.** It completed all 708 stair walks and measured 80 µs per person/frame against the unchanged 150 µs animation limit. An earlier run alongside both Safari benchmarks passed 23 of 24, measuring 830 µs for animation. Standalone runs under that load measured 413 µs on main and 316 µs on polish. After closing the simulator browsers, the isolated retry passed at 104 µs and the complete rerun then passed. Run the repository suite with `TIMEOUT=3600 zsh tools/test/all.sh`. The longer timeout lets all 708 stair traversals finish on the shared Mac. The camera and stair checks above, the 4,800-step economy parity check and the local old-save Chromium suite (84 passed) all passed.

The local relay ran `npm test -- --food-client`, its complete socket suite in both operating modes, including a purchase, account isolation, concurrent retries and restoring a meal after reconnect. All passed. The nine new restaurants also passed actual indoor purchases using an offline wallet and the relay’s range checks for all nine alternate indoor tills. The entrance test checked 49 thresholds and 18 restaurant fronts. The arena walk crossed the simulated concourse in both directions and the venue retained 1,146 fixtures. The furniture test found 41,110 objects in 48 furnished interiors with zero failures. [Dining regeneration and checks](dining-regeneration.md)

## Repeating the mobile checks

Build a local web export and its separate chunk packs. Generate the view list with `godot --headless --script tools/polish/views.gd`, then start `python3 tools/polish/device_server.py /path/to/export 8972`. In a foreground simulator Safari tab, open the local `/measure.html` with query parameters `polish-qa`, `notitle`, `server=off`, `weather=off`, `time=2026-12-02T12:15` and a unique `measurement` value. The server appends observations under `shots/polish/device/`. Keeping that tab visible throughout prevents background throttling.

The Chromium runner uses Playwright Core with the Chrome channel. Point `POLISH_WEB` at the local export and run `node tools/polish/chrome_touch.cjs`. For Safari buttons and browser-level touch replay, run a local safaridriver, build the XcodeGen test project in `tools/polish/rotation`, set `POLISH_DRIVER`, `POLISH_WEB` and `POLISH_ROTATION_TEST` (the resulting xctestrun), then run `python3 tools/polish/safari.py DEVICE_LABEL SIMULATOR_UDID`. Native paired touches use `simulator_gesture.py DEVICE_LABEL SIMULATOR_UDID Portrait` against the local measurement server and a `POLISH_AXE` binary. The gesture must change both yaw and position and release the stick to pass.

## Files shared with existing systems

The isolated `polish` worktree was rebased on `origin/main` at 01:58, 02:30 and 02:47 CST on December 5. All checks found main at `17be985`.

The intersection with the fetched `wardrobe2` branch was `scripts/main.gd`.

The intersection with the fetched `downtown` branch was empty.

The touch and localhost QA changes in `scripts/main.gd` occupy 14 added lines and two replaced or removed lines and are marked `polish`. The scene and furniture files below are generated binaries. Their corresponding generators or runtime integrations carry the polish comments.

Every modified path that already existed on main is listed below. New helpers and regression tests live chiefly under `scripts/polish/` and `tools/polish/`. The new restaurant scene, fixture and manifest files sit beside the assets the game loads.

- `relay/src/food.js`
- `relay/test/food.test.mjs`
- `scripts/features/graduation.gd`
- `scripts/features/hours.gd`
- `scripts/features/housing.gd`
- `scripts/features/jobs.gd`
- `scripts/features/library.gd`
- `scripts/features/minimap.gd`
- `scripts/features/player_extras.gd`
- `scripts/features/school.gd`
- `scripts/features/settings.gd`
- `scripts/food/displays.gd`
- `scripts/food/service.gd`
- `scripts/main.gd`
- `scripts/player.gd`
- `scripts/player/touch.gd`
- `scripts/school/ui.gd`
- `scripts/ui/common.gd`
- `scripts/world/interiors.gd`
- `scripts/world/streamer.gd`
- `tools/interiors/housing_buildings.gd`
- `tools/interiors/restaurants.gd`
- `tools/interiors/wolstein.gd`
- `tools/player/test_player.gd`
- `tools/test/school_tour.gd`
- `tools/test/stair_test.gd`
- `world/chunks/in_HOUSING_EC.scn`
- `world/chunks/in_HOUSING_EDGE.scn`
- `world/chunks/in_HOUSING_FENN.scn`
- `world/chunks/in_HOUSING_GRAND.scn`
- `world/chunks/in_HOUSING_LANGSTON.scn`
- `world/chunks/in_HOUSING_LOFTS.scn`
- `world/chunks/in_HOUSING_LUMEN.scn`
- `world/chunks/in_HOUSING_TOWERPRESS.scn`
- `world/chunks/in_HOUSING_USTUDIOS.scn`
- `world/chunks/in_R_ahroma.scn`
- `world/chunks/in_R_dunkin.scn`
- `world/chunks/in_R_pizzahut.scn`
- `world/chunks/in_R_rascal.scn`
- `world/chunks/in_WC_arena.scn`
- `world/chunks/t_-1_1.scn`
- `world/chunks/t_-3_-1.scn`
- `world/chunks/t_-3_0.scn`
- `world/chunks/t_-3_1.scn`
- `world/chunks/t_-4_1.scn`
- `world/chunks/t_1_0.scn`
- `world/furniture/in_HOUSING_EC.bin`
- `world/furniture/in_HOUSING_EDGE.bin`
- `world/furniture/in_HOUSING_FENN.bin`
- `world/furniture/in_HOUSING_GRAND.bin`
- `world/furniture/in_HOUSING_LANGSTON.bin`
- `world/furniture/in_HOUSING_LOFTS.bin`
- `world/furniture/in_HOUSING_LUMEN.bin`
- `world/furniture/in_HOUSING_TOWERPRESS.bin`
- `world/furniture/in_HOUSING_USTUDIOS.bin`
- `world/furniture/in_R_ahroma.bin`
- `world/furniture/in_R_dunkin.bin`
- `world/furniture/in_R_pizzahut.bin`
- `world/furniture/in_R_rascal.bin`
- `world/furniture/in_WC_arena.bin`

### New files alongside existing assets

- `scripts/features/polish_entrances.gd`
- `scripts/features/polish_entrances.gd.uid`
- `scripts/features/polish_mobile.gd`
- `scripts/features/polish_mobile.gd.uid`
- `shots/.gdignore`
- `world/chunks/in_R_bin216.scn`
- `world/chunks/in_R_brels.scn`
- `world/chunks/in_R_corbo.scn`
- `world/chunks/in_R_gochu.scn`
- `world/chunks/in_R_hof.scn`
- `world/chunks/in_R_moes.scn`
- `world/chunks/in_R_republic.scn`
- `world/chunks/in_R_sushien.scn`
- `world/chunks/in_R_vikingpub.scn`
- `world/furniture/in_R_bin216.bin`
- `world/furniture/in_R_brels.bin`
- `world/furniture/in_R_corbo.bin`
- `world/furniture/in_R_gochu.bin`
- `world/furniture/in_R_hof.bin`
- `world/furniture/in_R_moes.bin`
- `world/furniture/in_R_republic.bin`
- `world/furniture/in_R_sushien.bin`
- `world/furniture/in_R_vikingpub.bin`
- `world/manifest_parts/polish_restaurants.json`
