# Mobile polish review

Tested December 5, 2026 on a local Godot 4.7.2 web export. The original play-through plates use main at `17be985`. The updated entrance plates compare the draft of PR #6 with the review build on main at `5dd1e6f`. The public beta was untouched.

## Owner’s second review

- On a phone, tapping **Classes** expands a two-line housing hint in place. Tapping it again folds it into a 44-point-high tab. The enrolled timetable opens in a bounded scrolling panel with a close control above it. Budget food-plan options wrap, recovery headings and codes fit their dialog, and ceremony captions respect the viewport width. [iPhone portrait](entrances/iphone.jpg) · [iPhone landscape](entrances/hud-landscape.jpg)
- All 49 modeled thresholds now carry a small brass door glyph at handle height. A screen-space **Walk in** hint appears on the approach side within 2.8 metres. In a Chrome walk-through it was absent four metres away, visible at 1.8 metres, and gone on stepping inside. The Student Center and Yours Truly plates use the same cameras as the draft. [iPad comparison](entrances/ipad.jpg) · [Nearby prompt](entrances/nearby.jpg)
- Each of the four Safari profiles completed a full route with every engine and browser window at or above 30 FPS. Three browser stalls in the first sweeps prompted two complete reverse-order rechecks. At Gochujang the first landscape engine minimum rose from 12 to 46 FPS on iPhone and from 14 to 42 on iPad. [Performance and original stalls](#safari-frame-rate)
- **Subway’s branch interior and Dunkin’s current storefront are unverified.** The local gallery labels those two game views individually. The retained Dunkin’ photograph shows its drink station. [Dated restaurant reference status](../../research/polish-restaurants-2026-12-05.md)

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
| Graphics quality could stall at a scale too high for dense views on a high-DPI mobile display. | Mobile Auto caps the 3D pixel budget, drops multisampling and adapts resolution under load. The HUD uses the game canvas independently of 3D resolution. Open parking decks draw adjoining levels and nearby outdoor chunks. Mobile window views omit small street props, and open campus interiors use the existing lower-detail skyline. Restaurant windows retain nearby streets and landmark silhouettes. The frame-rate table gives the measured results. |

## Apartments and visual fidelity

Apartment 301 at 1900 Euclid Lofts retains the exact main-branch scene and furniture. Their Git blob IDs are `fe79dcf414322683fe71c451d19fa639f6998ff1` and `9a1a4381fab5e5441c7a5745c1db168909c35cb6`. The separately named `in_HOUSING_LOFTS` represents other rentable units.

University and leasing material informed room types. The units use representative geometry and simulated window views. Exact individual floor plans, physical room numbers and actual views from particular windows are unverified. The entrance positions follow the existing game world. The photo audits identify the entrances with recognizable visual evidence. The new wayfinding refers to the game world. [Housing references](../../research/polish-housing-2026-12-05.md) · [Public entrance appearance](../../research/polish-entrances-2026-12-05.md)

The local gallery covers 17 of 18 commercial interiors and 17 of 18 storefronts. Missing views are the interior of the specific Subway branch and the present Dunkin’ storefront. Several exterior photos show a patio or sign only. The YumVillage evidence spans a move. The seven campus ordering points share one building entrance. The Choolaah image establishes the dining hall’s appearance but does not establish that station’s individual design. The corresponding game/photo pairs match the available approach or viewing direction. Exact lens and camera positions are unknown. The gallery and original photos are local at `shots/polish/restaurant-comparisons/index.html`. The repo contains game images and links to public photo sources. [Commercial photo audit](../../research/polish-restaurants-2026-12-05.md) · [Campus counter photo audit](../../research/polish-campus-food-2026-12-05.md)

Staff use the shared character rigs and the existing `walk`, `talk`, `carry_tray` motions with procedural arm poses. Staff are virtualized beyond counter viewing distance. The two workers cross-train at nearby stations. Dedicated clips still wanted from the owner are grill/fryer basket handling, working a tandoor or pizza oven, espresso preparation, plating, wiping a table and passing a tray across a register. Calendar fidelity follows the dated service sources, including changes in operators and seasonal service. A closed listing does not acquire an active shift. [Campus service evidence](../../research/food-status-campus.md) · [Restaurant service evidence](../../research/food-status-interiors.md) · [Street counter service evidence](../../research/food-status-storefronts.md)

## Before and after

The following four plates preserve the first-round comparisons against main for an apartment, two entrances, a staffed counter, a corridor and stairs. The revised Classes HUD and door marker appear in the second-review entrance plates linked above. Each pair uses the same simulated position and camera aim, with the baseline on the left. Plates come from Chrome device emulation. The separate register and counter comparisons use native Godot renders. Safari supplied the simulator control checks and FPS measurements.

| Phone | Tablet |
| --- | --- |
| [iPhone portrait](screens/iphone-portrait.jpg) | [iPad portrait](screens/ipad-portrait.jpg) |
| [iPhone landscape](screens/iphone-landscape.jpg) | [iPad landscape](screens/ipad-landscape.jpg) |

[Register and kitchen staff](rascal-staff-before-after.jpg) · [Safari Settings in four orientations](safari-settings.jpg) · [Seven campus food counters](campus-before-after.jpg) · [Two entrance comparisons at phone size](entrances/iphone.jpg) · [Two entrance comparisons at tablet size](entrances/ipad.jpg) · [Viking dining room obstruction](viking-room.jpg)

## Tests and performance

### Safari frame rate

The first profile ranked views by the lowest one-second engine reading across either device. The ten slowest included both Student Center views, both West Garage stress views and six restaurants. A scene census at those cameras found street labels, traffic and crowds submitting geometry through building walls. Gochujang’s original iPhone sample submitted 220 draws. In the Student Center, each furniture type submitted instances across the entire building. The upper atrium also submitted clock hands more than 40 metres away and counters on a different floor.

Mobile Auto uses the low shadow and mesh-detail preset. Windowed rooms keep the nearby street and a lower-detail skyline. Rectangular restaurants skip the outdoor view when their entire glazed front is outside the camera frustum. Street traffic and crowd detail have shorter draw distances through windows. While indoors the streamer prefetches nearby outdoor chunks within 110 metres of their bounds and retains streets already loaded within the normal unload radius. Local light sources fade from six to nine metres, and staff use the shared distant character renderer beyond 4.5 metres. The Student Center groups 460 furniture instances into 33 spatial batches by floor and 18-metre section. A clean headless hall bake reproduced all 33 cells, their 49,880 triangles and the kit material. Per-cell indices matched the checked-in scene and vertex positions agreed within one millimetre. Batches draw within 24 metres. That raises the streamed hall scene from 636,480 to 1,220,082 bytes. Other kit rooms retain their existing merged surfaces and instanced props.

Each foreground Safari run visited 68 named views across all 59 interior chunks at lunch hour. At every stop the runner checked the active chunk, indoor state and distance to the requested position (under two metres). After four seconds of settling, it collected four engine readings about one second apart, four browser frame-count windows, a browser average and the longest frame interval. A view passes the engine check if all four readings reach 30 FPS. The independent browser check requires all four frame-count windows and the mean to reach 30 FPS. The CSVs include individual browser windows and hitches. [All landscape views](fps.csv) · [All portrait views](fps-portrait.csv) · [Before and after profiling for the ten slowest views](profile-worst-ten.csv)

| Foreground Safari simulator | Orientation | CSS viewport | Engine pass | Browser pass | Median engine FPS | Lowest engine FPS | Lowest mean browser FPS |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| iPhone 17 Pro | Landscape | 750 × 292 | 68 / 68 | 67 / 68 | 60 | 46 | 1.7 |
| iPhone 17 Pro | Portrait | 402 × 714 | 68 / 68 | 68 / 68 | 60 | 50 | 51 |
| iPad (A16) | Landscape | 1180 × 688 | 68 / 68 | 68 / 68 | 60 | 42 | 43.1 |
| iPad (A16) | Portrait | 820 × 1048 | 68 / 68 | 66 / 68 | 60 | 44 | 0 |

The draft landscape sweep reached 30 FPS in 49/68 iPhone views and 54/68 iPad views. Gochujang fell to 12 and 14 FPS respectively. That sweep ran concurrent simulators. Separate single-device draft measurements still put Gochujang at 18–21 FPS and Viking Public House at 20–23 FPS. The review sweeps used one dedicated simulator at a time on the same shared Mac. Scene draw counts and primitive counts provide a comparison independent of the concurrency change.

The browser counter recorded three stalls in the forward sweeps. The app stayed foregrounded. Godot reported 60 FPS during each affected window.

| Profile | View | Four engine readings (FPS) | Four browser windows (FPS) | Mean browser FPS |
| --- | --- | --- | ---: | ---: |
| iPhone landscape | Fenn Hall | 60, 60, 60, 60 | 7, 0, 0, 0 | 1.7 |
| iPad portrait | Fenn Hall | 60, 60, 60, 60 | 7, 0, 0, 0 | 1.7 |
| iPad portrait | Idea Center (Film & Media Arts) | 60, 60, 60, 60 | 0, 0, 0, 0 | 0 |

Safari revisited the two affected iPad classrooms individually. Both recorded 60 FPS in all four engine and browser windows. We then repeated all 68 views in reverse order on the two affected profiles. The second full runs counted Godot’s rendered frames independently against wall time and tracked browser callbacks. All four windows in both complete replays cleared 30 FPS. The cause of the three original callback stalls is unverified. [Every reverse-route view and both classroom revisits](frame-rechecks.csv)

| Complete reverse route | Engine pass | Browser pass | Lowest engine FPS | Lowest one-second browser FPS |
| --- | ---: | ---: | ---: | ---: |
| iPhone landscape | 68 / 68 | 68 / 68 | 48 | 48 |
| iPad portrait | 68 / 68 | 68 / 68 | 46 | 47 |

| Ten slowest draft views | iPhone lowest FPS, draft → review | iPad lowest FPS, draft → review | iPhone draw calls, draft → review |
| --- | ---: | ---: | ---: |
| Gochujang | 12 → 46 | 14 → 42 | 220 → 81 |
| Student Center upper atrium | 14 → 49 | 15 → 45 | 224 → 85 |
| Student Center hall | 15 → 48 | 15 → 44 | 216 → 86 |
| Viking Public House | 16 → 55 | 15 → 52 | 192 → 71 |
| West Garage ramp | 15 → 50 | 18 → 48 | 192 → 88 |
| West Garage roof | 16 → 49 | 18 → 47 | 195 → 89 |
| Corbo’s | 17 → 54 | 19 → 52 | 159 → 74 |
| Bin 216 | 18 → 60 | 19 → 60 | 154 → 65 |
| Sushi En | 20 → 56 | 19 → 55 | 156 → 70 |
| Bombay Chaat | 19 → 56 | 24 → 52 | 134 → 75 |

The iPhone renders its touch HUD at CSS resolution. Mobile Auto also reduces the 3D buffer under load. At Gochujang in iPhone landscape, the game used a 750 × 292 canvas and a final estimated 375 × 146 3D buffer. This softens distant detail. Safari did not expose a usable GPU timer. Short stationary measurements cannot establish the frame rate during an extended walk or on physical devices.

### Touch and menus

On the dedicated iPhone 17 Pro simulator, portrait Safari gave the game 402 × 713 CSS points with its toolbar showing. All 26 panel and state checks passed there and in Chrome device mode at 402 × 874. Chrome also opened and folded the two-line Classes hint in both orientations. The audit opened the real controls in an offline game and used display fixtures for enrolled classes, the exam, recovery code and ceremony. It checked panel bounds and buttons, including width inside vertical scrollers. An earlier pass found Budget expanding to 709 points and the account confirmation extending past the screen. Account, enrollment and purchase checks used offline display states. [All portrait panel checks](portrait-panels.csv)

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

**All 24 groups passed on the rebased review branch.** The camera test recorded 0.0237 m/frame³ of jerk at the doorway and zero blocked frames. On 177 flights, all 708 stair walks passed. The largest stair value was 0.01226 m/frame³. Character animation measured 67 µs per person/frame against a 150 µs limit. The economy replay matched all 4,800 steps, and all 41,110 furniture placements passed. Run the headless suite with `TIMEOUT=3600 zsh tools/test/all.sh`.

The old-save browser suite passed all 84 checks. The dining walk initially raced the deferred checkout confirmation under fixed-step simulation. It now waits for the real handoff and uses the player’s eat action. All nine restaurant walks passed the checkout, preparation, handoff and eating checks. The complete local relay suite passed in both operating modes, including account isolation, simultaneous retries and restoring a meal after reconnect. Its second run with `npm test -- --food-client` also exercised the Godot client against a local relay and passed. The entrance test checked 49 thresholds and 18 restaurant fronts. The arena walk crossed the simulated concourse in both directions and the venue retained 1,146 fixtures. The furniture test found 41,110 objects in 48 furnished interiors with zero failures. [Dining regeneration and checks](dining-regeneration.md)

## Repeating the mobile checks

Build a local web export and its separate chunk packs. Generate the view list with `godot --headless --script tools/polish/views.gd`, then start `python3 tools/polish/device_server.py /path/to/export 8972`. In a foreground simulator Safari tab, open the local `/measure.html` with query parameters `polish-qa`, `notitle`, `server=off`, `weather=off`, `time=2026-12-02T12:15` and a unique `measurement` value. The server appends observations under `shots/polish/device/`. Keep Safari in the foreground. Add `reverse` to traverse the view list in the opposite order. Use distinct measurement labels so both routes are retained.

The Chromium runner uses Playwright Core with the Chrome channel. Point `POLISH_WEB` at the local export and run `node tools/polish/chrome_touch.cjs`. For Safari buttons and browser-level touch replay, run a local safaridriver, build the XcodeGen test project in `tools/polish/rotation`, set `POLISH_DRIVER`, `POLISH_WEB` and `POLISH_ROTATION_TEST` (the resulting xctestrun), then run `python3 tools/polish/safari.py DEVICE_LABEL SIMULATOR_UDID`. Native paired touches use `simulator_gesture.py DEVICE_LABEL SIMULATOR_UDID Portrait` against the local measurement server and a `POLISH_AXE` binary. The gesture must change both yaw and position and release the stick to pass.

The panel regression tour runs in a normal rendering window with `godot --resolution 390x844 -- --touch --notitle --server=off --tour=panels --tour-script=res://tools/polish/test_panels.gd`. Its Safari run used a scratch export containing the tour script and a loopback-only server. The standard Student Center generator builds the mobile furniture cells from the same placement transforms as the desktop MultiMeshes. The headless web rebuild includes this step automatically.

## Files shared with existing systems

The review round rebased the seven draft commits on main at `5dd1e6f` at 07:22 CST on December 5. The 07:54, 08:25 and 09:01 rebases found the same main commit. Main had reserialized the scenes. For the 20 conflicting generated assets, the rebase retained the polish versions. Apartment 301 matches the updated main scene and furniture blobs listed above. The intersection with the fetched wardrobe2 diff is `scripts/main.gd`. The intersection with the downtown diff is empty.

The following tracked files already existed on main. New mobile-specific runtime helpers, tests and research live in the polish directories.

- `project.godot`
- `relay/src/food.js`
- `relay/test/food.test.mjs`
- `scripts/features/account.gd`
- `scripts/features/budget.gd`
- `scripts/features/graduation.gd`
- `scripts/features/hours.gd`
- `scripts/features/housing.gd`
- `scripts/features/jobs.gd`
- `scripts/features/library.gd`
- `scripts/features/minimap.gd`
- `scripts/features/player_extras.gd`
- `scripts/features/school.gd`
- `scripts/features/settings.gd`
- `scripts/features/traffic.gd`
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
- `tools/interiors/student_center.gd`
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
- `world/chunks/in_SC_hall.scn`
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
