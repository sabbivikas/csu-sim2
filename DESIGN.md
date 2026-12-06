# CSU Simulator — Godot rebuild

An unofficial simulator of Cleveland State University's campus, rebuilt in Godot 4.7.2 (GDScript only)
from the three.js game at ~/projects/csu-sim (read-only source material). No real people's names or likenesses.

**Lettering rule (owner, 3 Dec 2026; replaces "no CSU logos, seals or wordmarks"):** names and letters are shown
exactly as they physically appear on real buildings, in plain lettering (modelled shapes or a plain typeface), each
from a photo recorded in research/ with its date. Never official logo artwork, seals, crests, brand marks or anything
that suggests the game is official. First case: the green "CSU" letters on the Rhodes Tower crown, as in the
three.js game (`tools/blender/rhodes_tower.py`; Commons photo of 11 Jun 2014, viewed 3 Dec 2026; no newer photo
found yet, so their presence today is not confirmed). Second case: the freestanding green "CSU" letter sculpture on
the McCombs Family Plaza north of the Student Center (installed late 2025; `tools/outdoor/csu_letters.gd`, plain
modelled letters, photos of Oct 2025 and Oct 2026 in `research/csu-letters-sculpture-2026-12-03.md`; its exact spot
on the plaza is approximate). Other buildings' lettering: not started.

Credits (in game, bottom-left): Created by Vikas Sabbi · Map data © OpenStreetMap contributors · Weather: Open-Meteo.

## Status labels

Every item below is one of:

- **verified**: checked against a named source (photo, floor plan, official page, OSM, the schedule).
- **approximate**: shape or layout guessed from partial evidence; it says what the evidence was.
- **no reference**: no photo or source found; built plain (generic windows, a wall material, night lighting only:
  no invented signs, names, entrances or awnings) and never presented as real.
- **placed by rule**: generic street detail (trees without an OSM node, lamps, benches, bins, curbs, lane lines)
  that the old game placed by a rule, not from a survey. It stays, labelled so.

For a building (owner's rule, 3 Dec 2026), **verified** means every street-facing side matches photos that were
viewed; sides no photo shows are listed in its notes. Under that rule no building qualifies yet: each referenced
building still has a street-facing side no viewed photo shows. Count on 3 Dec 2026: verified 0, approximate 57,
no reference 1,450.

Buildings use the first three (`research/reference-index.md`, `data/building_labels.json`). Run with `?labels`
(web) or `--labels` (desktop) to tint every building by its label: green verified, amber approximate, red no
reference (`shots/parity/labels_overview.png`).

Sources are listed in `research/` (one file per building or topic).

## Engine and budgets

| Item | Value | Status |
| --- | --- | --- |
| Engine | Godot 4.7.2.stable.official (latest stable installed; `godot --version`) | verified |
| Renderer | Compatibility (WebGL 2 on the web, OpenGL 4.1 on desktop) | verified |
| Physics | Jolt | verified |
| Web export | single-threaded (`variant/thread_support=false`), so no COOP/COEP headers are needed | verified (Chrome 156, iOS 26.5 Safari in Simulator, Safari 26.6 desktop) |
| Export templates | Godot_v4.7.2-stable_export_templates.tpz from the official GitHub release, SHA-512 checked against SHA512-SUMS.txt | verified |
| Boot splash | Godot logo turned off (`boot_splash/show_image=false`): no brand logos | verified |
| Budgets | first download < 25 MB, playable < 10 s, 60 fps mid-range laptop, 30 fps phone | measured at steps 1 and 3 |
| Godot MCP tools | none available in this environment; the `godot` CLI is used (headless runs, `--bench` screenshots) | verified |

## Coordinates

One conversion, `Geo.to_world()` in `scripts/geo.gd`; nothing else converts units.

- Source: old `data/world.json`, decimetres, +x east, +z south, origin lat 41.5025, lon -81.6752.
- Projection (old `tools/build_world.py`): x = (lon − lon0) · 111320 · cos(lat0), z = −(lat − lat0) · 110574, metres.
- Godot: metres, +x east, +y up, +z south (north is −z).
- `tests/test_geo.gd` checks: constants equal world.json `origin` and `k`; north/east signs; round trips at the
  bbox corners (< 0.1 mm); and 20 raw OSM node lat/lons (old `data/osm.json`) against their world.json
  decimetre points (worst 0.062 m, inside the 1 dm rounding). **verified**

Run: `godot --headless --path . --script res://tests/test_geo.gd`

## Content

| Thing | Status | Notes / source |
| --- | --- | --- |
| Building footprints (1,507) | verified | OSM building outlines via old world.json; positions checked by `tests/test_geo.gd` |
| Building heights | approximate (1,344), verified from OSM (163) | 9 from OSM `height`, 154 from `building:levels`; 1,344 have neither tag and use the height the old game guessed (world.json `hs: guess`) |
| Building colours and window pattern | approximate (46 + 8 landmark buildings with a photo or OSM tag), no reference (1,453) | photo-matched style and tone for referenced buildings (`data/building_refs.json`, `data/campus_refs.json`); OSM `building:colour`, `roof:colour`, `roof:shape`, `material` where tagged (6 buildings, `data/osm_building_tags.json`); otherwise a seeded generic family, the same on every visit |
| Named landmark exteriors: Fenn Tower, Rhodes Tower + Schwartz Library podium, Student Center, Berkman Hall, Wolstein Center | approximate | old project's Blender scripts (`tools/blender/`), rebuilt; photo notes in `research/landmarks-inherited.md`, sources not re-viewed in this rebuild yet. Lettering removed: "CSU" on Rhodes, university and building names on the Student Center (street number "2121" kept) |
| Other campus buildings (23) and class buildings (4) | approximate | old `campus_batch.py` / `class_buildings.py` massing; same inherited notes |
| Streets, footpaths, parking, lawns, pitches, water | verified (layout), approximate (widths) | OSM ways/areas; road widths by highway class |
| Trees | verified (positions), approximate (shape) | OSM `natural=tree` nodes: only 158 in the whole area, so the campus looks barer than it is; generic bare (Nov–Apr) or leafy (late Apr–early Nov, approximate dates) tree |
| Lake Erie shoreline | verified | OSM coastline (old setting.json) |
| Downtown skyline | as each building's label | the far-city chunk: every building's walls and roof again, always loaded, drawn past the streamed tiles (no shadows) |
| Street detail: lamps, benches, bins, curbs, lane lines, signals, unmapped trees | placed by rule | ported from the old game's rules (`tools/outdoor/`); rule-placed trees are kept 3.5 m clear of the Innerlink bridges (5 dropped) |
| Places (38: shops, restaurants, bars, theatres, apartments) | verified (name, address, building), plain front | a plain door and the name as plain text on each; an awning only where a viewed photo shows one (Moe's, Republic, Sittoo's; Pizza Hut and YumVillage under the Langston's metal canopy), `data/places.json` `awning_src`. Viking Public House: 2300 Euclid, the Administration Center (OSM 510784003), sources in `data/places.json` |
| Keith Building | approximate | 82.9 m, 21–22 storeys (CTBUH, Wikipedia); the tower is a 20 m band along Euclid, the rest of the footprint (the Palace Theatre) keeps the OSM height. The band depth is guessed (`tools/build_world.gd` `TALL_PARTS`) |
| Storey counts without photos (Plant Services, Wallingford, Ceramics) and garages | approximate height | `data/height_refs.json`: storey counts from county and CSU records; metres per storey guessed |
| West, Central and Prospect garages | approximate | built from the photos found on 3 Dec 2026 (`data/campus_refs.json` lists what each photo shows and does not); sides not shown are plain |
| Fenn Hall | approximate | the only photos found date from about 1959–62; no current photo |
| 510784005 | as OSM has it | probably two buildings merged in OSM; left as mapped and noted |
| 1900 Euclid Lofts brick | both kept | dark brown (photo, default) or the old red (`CSU_LOFTS=old` at bake time); pair in `shots/parity/lofts_1900_shops_pair.jpg`; the owner picks |
| Sun position, day/night | verified (formula) | low-precision almanac formula, Cleveland DST; `tests/test_clock.gd` (hand-derived expectations, not NOAA tables) |
| Sky, fog, light levels | approximate | look choices, tuned by eye (see step 2 notes) |
| Innerlink and Berkman Hall | see step 3 below | each element carries its own label |
| Everything else in the task list | not yet ported | steps 4–9 |

## Measurements

### Step 1 — empty scene (sky, sun, 2.2 km ground, two markers, HUD)

Served by `tools/serve_web.py` (precompressed brotli/gzip, logs bytes sent; `?report` makes the page send its
timings back to the server). All web numbers are on localhost, so network time is not included.

| Measure | Result |
| --- | --- |
| Download, brotli (Chrome; HTTPS hosts) | 7.08 MB: wasm 6.90, js 0.06, pck 0.11, html 0.002 (+ 0.04 MB icons/worklets uncompressed) |
| Download, gzip (Safari over plain http) | 10.27 MB: wasm 10.05, js 0.07, pck 0.15 |
| Uncompressed | wasm 39.5 MB, js 0.28 MB, pck 0.48 MB (world.json is most of the pck) |
| First frame after navigation, Chrome | 0.50 s |
| First frame, iOS 26.5 Safari (Simulator, iPhone size 402×874 pt) | 1.44–1.59 s warm; the very first visit took minutes while the simulator booted (not timed) |
| First frame, desktop Safari 26.6 | 7.92 s first visit (wasm compile), 2.18 s next visit |
| Frame time, Chrome (M1, pane visible) | 16.67 ms avg, 17.4 ms p95, 17.7 ms max (vsync-capped 60 fps); render CPU 0.4 ms |
| Frame time, iOS Safari (Simulator) | 17.6 ms avg, 18.1 ms p95 (60 fps); render CPU 3 ms. A simulator, not a phone |
| Frame time, desktop Safari | 18.4–19.9 ms avg, 20–27 ms p95 (41–56 fps); window may have been in the background, not checked by eye |
| Desktop native (M1, Compatibility, vsync off) | 2.22 ms avg, 2.38 ms p95; first frame 5.5 s cold, 2.3 s warm |

Screenshots: `shots/step1.png` (desktop), `shots/step1_web_chrome.jpg`, `shots/step1_web_ios_safari.png`,
`shots/step1_web_ios_safari_noshadow.png`.

**Known issue (open): directional shadows on WebKit.** In iOS Safari (Simulator) the ground inside the shadow
distance renders fully shadowed; with `?noshadow` it renders correctly, and Chrome is correct. Switching the
directional shadow atlas to 32-bit did not help (reverted). Not yet checked on a real iPhone or by eye in desktop
Safari. Options: baked lightmaps for static shadows (planned anyway) plus blob or no dynamic shadows on WebKit; or
find the engine-side cause.

**Verdict at step 1:** download (7.1 MB brotli, 10.3 MB gzip) meets the 25 MB budget with ~15 MB to spare for
streamed content. Playable < 10 s is met everywhere measured, but desktop Safari's first visit (7.9 s on localhost
+ ~3.3 s to fetch 10.3 MB gzip at 25 Mbit/s) would miss it unless the host serves brotli over HTTPS (+2.3 s → ~10.2 s,
still borderline). 60 fps is met on the M1 laptop in Chrome. 30 fps on a phone is not verified: only the Simulator
was measured.

### Step 2 — outdoor campus

What is built: OSM footprints, streets, walks, areas and trees baked by `tools/build_world.gd` into 195 tiles of
200 m plus 8 landmark chunks (`world/manifest.json`); the chunks stream in around the player (700 m desktop,
400 m phone; landmarks +300/+200 m). On the web each chunk is its own `.pck` (`tools/pack_chunks.gd`), fetched
with HTTPRequest and mounted, so none of it is in the first download. Real Cleveland time drives the sun, sky
and lit windows at night (`?time=` / `--time=` override). The HUD shows the OSM name of the building you are
next to.

| Measure | Result |
| --- | --- |
| First download, brotli | 7.02 MB (wasm 6.90, js 0.06, pck 0.06, html 0.002); gzip 10.19 MB |
| All streamed chunks | 203 files, 2.62 MB brotli (2.88 MB raw) |
| Streamed at the spawn | Chrome: 66 chunks, 1.75 MB on the wire; iPhone size: 32 chunks, about 1.6 MB raw |
| Playable after navigation, Chrome (localhost, clean profile) | 3.5–3.8 s; 13.9 s in one run while the simulator was running the game at the same time (machine load 15) |
| Frame time, Chrome (M1) | 16.7 ms avg, 16.7 ms p95 (vsync 60 fps), shadows on, 161 draw calls, ~40–47k primitives |
| Playable, iOS 26.5 Safari (Simulator, 402×874 pt) | 3.6–4.1 s warm; 8.0 s on the visit after a re-export; 12.7 s on the very first visit (about 8 s of wasm compile) |
| Frame time, iOS Safari (Simulator) | 25–32 ms avg (30–42 fps), shadows off, 58 draw calls. A simulator on a busy Mac, not a phone |
| Desktop native (M1, vsync off) | 4.2–5.5 ms avg at the spawn; 5–7 ms over the whole campus from 230 m up (~240 draw calls, ~76k primitives); playable 4.4–6 s after engine start |

Screenshots: `shots/step2_spawn.png`, `step2_overview.png` (Dec 2, 2 pm), `step2_rhodes.png`, `step2_euclid.png`,
`step2_night.png` (7:30 pm), `step2_summer.png` (Jul 15, 5 pm), `step2_web_ios_safari.png`. Desktop shots are
made with `tools/shot.sh` (it kills a hung Godot after 60 s).

Findings and fixes:

- **Ground plane covering the streets.** A two-triangle 30 km ground plane sometimes drew over roads, walks and
  lawns (depth precision across one huge triangle). Fixed: the plane is subdivided into 500 m cells and sits
  0.4 m below the street layers; the street layers are opaque (`shaders/ground.gdshader`) and kept apart by
  pulling each layer slightly towards the camera along the view ray; camera near plane 0.25 m.
- **Lighting with shadows (Compatibility renderer).** A shadowed sun is blended in sRGB space (Godot docs,
  "3D lights and shadows"), so its energy differs with shadows on (0.35) and off (1.3), and with shadows on the
  sky share of the ambient light is 0.3 (0.6 without) so flat ground is not blue. The sun is softened as it
  climbs (×1.0 at the December noon altitude, ×0.5 at the June one) so pale paving does not clip to white.
  Daytime fog density 0.0002. All tuned by eye: approximate.
- **WebKit shadows** (step 1 issue) still open: shadows are off in Safari/iOS, so the phone view has no shadows.
- **Phone layout.** In portrait the camera widens to 90° vertical and pulls back to 5.5 m, and the HUD text is
  scaled 2.6× (the canvas is stretched from a 1280×720 base).

**Verdict at step 2:** first download 7.0 MB plus about 1.7 MB streamed to become playable: inside 25 MB.
Playable < 10 s is met in Chrome (3.5–3.8 s) and warm iOS Safari (3.6–4.1 s), but a first visit in Safari-family
browsers is about 8 s of wasm compile plus the download, so it can miss 10 s on a slow connection (same finding as
step 1). 60 fps is met in Chrome on the M1. 30 fps on a phone is still unverified: the Simulator's 30–42 fps on a
loaded Mac says little about a real iPhone.

### Step 2, parity with the old game (2 Dec 2026)

The rest of the old game's outdoor detail is ported as `tools/outdoor/` modules (lamps, streets, furniture, transit,
flora, skybridges, places, Playhouse Square, Krenzler). Eighteen views (16 day, one night, one snow) are compared
side by side in `shots/parity/<view>_pair.jpg`; `shots/parity/NOTES.md` has, per pair, what matches, what is worse
and what is better, and where each of the 20 "worse" items stands (13 fixed, 4 by design, 3 open and minor:
shadows ~30% longer than the old game's, one tan ground strip, one edge-on window sliver).

Reference index (`research/reference-index.md`): 1,507 buildings: verified 0, approximate 54, no reference 1,453.
No building is fully verified, because every photo leaves some faces unseen.

Switches: `?labels` / `--labels` (label tint, above), `?phone` / `--phone` (force the phone path), `?time=`.

| Measure | Result |
| --- | --- |
| First download, brotli | 7.59 MB (wasm 6.90, js 0.06, pck 0.62, html 0.002); gzip 10.78 MB |
| All streamed chunks | 215 files, 4.98 MB brotli (5.38 MB raw); 67 chunks, 4.10 MB at the spawn |
| Cold first visit, Chrome, clean profile, localhost | first frame 1.4–3.0 s, playable 4.4–6.3 s |
| Cold first visit, Chrome, throttled to 20 Mbit/s | first frame 5.5 s, playable 8.8 s |
| Frame time, Chrome (M1) | 16.7 ms avg and p95 (vsync 60) at the spawn |
| Desktop native (M1, vsync off), 1280×720, 5 s per view | 11.8–15.5 ms avg, p95 12.1–16.2 ms; 314–832 draw calls; 1.6–3.6 M primitives (shadow cascades included) |
| Phone | not measured: no free simulator, and a simulator would not show phone performance anyway. Flora has a reduced phone path (`look_phone`) |

### Step 3, the Innerlink and Berkman Hall (3 Dec 2026)

Sources: `research/step3-innerlink-berkman-2026-12-03.md` (R = route sources, B = Berkman sheets, P = photos).
Route data: `tools/innerlink_route.py` → `data/innerlink_route.json`. Bake: `tools/build_interiors.gd` → one
streamed chunk per building, `world/chunks/in_<key>.scn` (kind `interior`, loaded within 250 m, hidden until the
player goes in). Bridges' look: `tools/outdoor/skybridges.gd`. Runtime: `scripts/world/interiors.gd`.

How it played in step 3 (replaced in step 3b, below: no teleport doors): walk to a door, press E to go in or out. Inside, the player and camera collide
only with interior geometry (collision layer value 4), and the HUD shows, word for word, what the space around
the player is built from. While inside, the building shells open a doorway where each bridge meets them (a discard
in `shaders/look.gdshaderinc`, `LOOK_PORTAL`), because the modelled shells need not stand on the OSM outline
(Berkman's west wall is 3 m further out). Debug: `--inside` with `--cam` shows the interiors from a fixed camera;
`--enter=BH` goes in through that chunk's first door.

| Element | Label | Evidence |
| --- | --- | --- |
| Buildings on the route and their order: West Garage, Urban, Business, Law, Music and Communication, Student Center, Berkman, Science and Research, Fenn Hall, Recreation Center, East Garage | verified | R1 (CSU news 2022: 11 buildings + 2 garages = 13), R4 (2026 campus map), R5 (2014 master plan) |
| Hours 6 am to midnight; three access points (West Garage level 2, Student Center Euclid entrance, East Garage level 3) | verified | R1, R2. Out of hours the access points admit CSU ID holders (R1), so those doors always open and say so. **Superseded 3 Dec 2026:** CSU's access page viewed in the parallel build says the Innerlink is locked overnight to everyone but Police and Facilities; the doors now lock |
| Which links are sky bridges (7), short joins (2) and joined buildings (1), and the street each bridge crosses | verified | R4, R7 (Student Center level-2 plan labels the bridge to Berkman) |
| Each bridge's position | approximate | closest facing walls of the two OSM outlines; Law to Music from OSM way 774730581 |
| Bridge width 3.6 m, clear height 3 m, walking level 4.6 m | approximate | P1 photo (four people abreast); no section drawing found. East Garage really joins at its level 3 and R5 marks a floor change at Business/Law: neither modelled |
| Glass bridges' look: glazing, white mullions and transom, white Warren truss, dark floor, strip light, small green signs | verified for one bridge, approximate on each | P1 (CSU photo; which bridge it shows is not stated) |
| Music bridge: concrete sides with a glazed band | approximate | structural concrete in a contractor's text (R8), no photo; the band is a guess |
| West Garage and Urban joins | no reference (form) | R4 draws the blocks touching; built as plain connectors |
| Bridge supports | not built | no reference |
| Corridor path inside each building | approximate | R5 (unscaled) |
| Corridor walls, floors, ceilings, lights | no reference | built plain |
| Green signs with the two-letter building code | approximate | R9 sign manual (codes on Innerlink signs, University Green PMS 342); where each hangs: no reference |
| Berkman auditorium: 502 seats as drawn (rows A–M, no I; N–V), blocks 5 + 11…15 + 5, aisles, exits on floors 1, 2 and 3, stage stairs at both ends | verified | B1 seating chart (its title says 503 = 290 + 213; the drawn seats count 289 + 213) |
| Auditorium finishes: folded cherry wood wall panels, maple stage with a curved apron, dark front seats, brown/mauve rear seats, wood-capped cross-aisle walls | verified | P3 (five CSU photos) |
| Auditorium size, rake, seat pitch, stage width (35 ft used; the sheet's 35/85 is unreadable) | approximate | B1 dimensions where legible |
| Where the auditorium sits in Berkman | no reference | |
| Lobby by the auditorium: beige walls, wood double doors, round banded column, curving soffit and carpet band, "← AUDITORIUM" sign | verified (look) | P2, one photo c. 2014; where it is and the street door: no reference |
| BH 201 and 202: 228 seats each | verified | CSU room list |
| Their position, tiers, desks, checker acoustic wall | approximate | position from unlabelled blocks on the 2014 plan; look from photos taken before the 2015–21 renovations, the rooms today unknown |
| Berkman street door hours (Mon–Fri 7 am–10 pm, Sat 8:30 am–5:30 pm, Sun 10 am–4 pm) | verified | CSU access page |
| Floors 1 and 3 of the corridors, stairs and elevators between the street and the Innerlink | built in step 3b (Berkman); other buildings from step 4 | see "Step 3b" |

Screenshots (desktop, 2 pm): `shots/step3/` — `bridge_outside`, `bridge_inside`, `bridge_end_bh` (the doorway into
Berkman), `corridor_bh`, `aud_rear`, `aud_stage`, `lobby`, `hall_202`, `enter_BH`/`enter_SC`/`enter_WG` (gone in
through each door, HUD on).

| Measure | Result |
| --- | --- |
| First download, brotli | 7.59 MB (unchanged); gzip 10.79 MB |
| All streamed chunks | 226 files, 5.03 MB brotli; the 11 interior chunks are 93 KB (Berkman 47 KB) |
| Cold first visit, Chrome, localhost | first frame 2.2–3.1 s, playable 9.4 s (one run stalled and never became playable within 25 s) |
| Cold first visit, Chrome, 20 Mbit/s | first frame 7.1 s, playable 13.5 s |
| Frame time, Chrome (M1) at the spawn | 37 ms avg, 47 ms p95 |
| Desktop native, 5 s per view | spawn 25 ms; inside the auditorium 37 ms (3.7 M primitives, 1,048 draws); inside a bridge 34 ms |
| Doorway discard, A/B at the spawn, same load | +1.5 to +2.3 ms per frame (about 4 %) |
| Phone | not measured |

**These timings are not valid as absolutes.** The machine was shared with other sessions compiling Swift and
running an iOS simulator: load average 21 at the start of the measurements and 111 at the end (8 cores). The
same build measured 11.8–15.5 ms per view and 4.4–6.3 s to playable in step 2 under light load. What can be said:
the download is unchanged and far under 25 MB; the interiors add 93 KB of chunks; the doorway discard costs about
4 % of a frame; inside a room the whole outdoor city still draws.

### Step 3b, Berkman Hall floors 1 to 4, and the performance fix (3 Dec 2026)

The owner did not accept step 3: performance failed the budgets, and Berkman was entered by teleport doors.
Sources and labels: `research/step3b-berkman-floors-2026-12-03.md`.

**Berkman Hall, floors 1 to 4.**
- **Layout.** Rule: `tools/berkman_layout.py` → `data/berkman_layout.json`. Plan drawing: `shots/step3b/plan_view.png`.
- **Bake.** `_bh_floors` in `tools/build_interiors.gd`.
- **Rooms.** All 60 rooms with Fall 2026 sections (the old `courses.json`) are built:
  - floor 1: 4 rooms; floor 2: 4 rooms; floor 3: 24 rooms; floor 4: 28 rooms;
  - each on the floor its number gives, with a number plate by its door;
  - each has exactly its seat count in tablet-arm chairs (MultiMesh, one per floor);
  - each faces a whiteboard and a table.
- **Seat counts.**
  - They match the old `innerlink.json` room for room, except BH 134.
  - BH 134: 73 per CSU's 2020 table and room sheet, against a 125-cap section in the timetable. Built with 73; the room says so.
  - BH 201/202: 228 each (CSU table).
- **Corridors.** A main corridor on the Innerlink line runs the length of every floor. Floor 3 adds a north link; floor 4 adds a west corridor.
- **Cores.** Two cores, north and south, each with:
  - a switchback stair, floors 1–4: 13 risers a flight, walked on a ramp under drawn steps;
  - an elevator, floors 1–4: `scripts/world/elevator.gd`, a car you stand in and ride; it is called with E at a landing, and floors are picked with 1–4 or the on-screen buttons; landing doors fold aside.
- **Street door.** Walked through, no teleport:
  - its "near" band inside the shell switches collision to the interiors;
  - its "far" band on the pavement switches back;
  - outside Berkman's posted hours the door stays shut, and a prompt gives the hours.
- **Removed.** The three Innerlink access doors (teleports) are removed. They return, walked in, with the Student Center (step 4) and the garages (step 6). Until then the Innerlink is reached through Berkman.
- **Labels.**
  - Room numbers and floors: verified.
  - Seats: verified where CSU lists the room, otherwise the timetable cap (approximate).
  - Everything about positions, corridors, stairs and elevators: no reference. No plan of these floors was found.
  - The HUD shows each space's label.

Tour (all steps really walked, `tools/test/tour.gd`, run with `--tour=bh`): in from the street, floor 1 corridor, the
north stair to floor 2 (4.60 m), the elevator to floor 3 (8.80 m), the floor 3 corridor, the elevator to floor 4
(13.00 m), into BH 405. 13 checks, 0 failed (`shots/step3b/tour_log.txt`). Screenshots in `shots/step3b/`:
`01_lobby_walked_in`, `02_stair_flight_up`, `03_stair_flight_2`, `04_elevator_riding` (car at 6.6 m),
`05_elevator_arrived_floor3`, `06_floor3_corridor`, `07_floor4_classroom_405`, `08_floor4_classroom_405_wide`.

**What had changed since step 2, and what was done.**

| Suspect named by the owner | Finding | Done |
| --- | --- | --- |
| Always-loaded far city | No cost at the spawn: draw calls and primitives identical with it skipped (`--skip=far`) | kept |
| 3.7 M primitives in the auditorium | The whole outdoor city drew behind the walls. The real cost at the spawn was grass: 26.8 M triangles loaded, 1.4 M drawn, because every lawn tile drew its full 18 × 18 patch grid; and near trees, 1.2 M | Outdoor world hidden (chunks, ground, sun shadows) in any space with no view out; grass drawn only on lawn blocks near the camera; trees culled to their distance band per tile |
| Doorway discard | About 4 % of a frame | Now on only near a street door or while you can see out of a bridge |
| Shadow cascades | Shadows double the draw calls (684 vs 316 in Chrome). Two cascades at 200 m cut them to 478 | kept at four cascades: with the fixes Chrome holds 60 fps at the spawn with them |
| Seats | Already instanced (MultiMesh), one per floor | – |
| Step 3 measurements | Taken while another session's iOS simulator held the machine at load average 21–111 | Re-measured below at load 6–10 |

**Before (step 3) and after (step 3b).** M1, Chrome with Metal, 1280 × 720. "After" was measured at load average
6–10 (quiet machine), 3 runs each unless noted.

| Measure | Step 3 | Step 3b |
| --- | --- | --- |
| Chrome, frame at the spawn | 37 ms avg, 47 ms p95 | 16.7 ms avg and p95: 60 fps, every frame (vsync) |
| Chrome, inside (floor 3 corridor, auditorium, BH 405) | – | 16.7 ms: 60 fps |
| Desktop, frame at the spawn | 25 ms | 8.5 ms avg, 9.1 ms p95 (117 fps, vsync off) |
| Desktop, inside the auditorium | 37 ms, 3.7 M primitives, 1,048 draws | 2.9 ms, 165 k primitives, 61 draws |
| Desktop, floor 3 corridor / BH 405 | – | 3.0 ms / 2.7 ms (91 / 43 draws) |
| Primitives and draws at the spawn (with shadows) | 3.25 M, 783–810 | 814 k, 657 |
| Cold visit, Chrome, localhost | playable 9.4 s, one run stalled | playable 4.1–4.5 s |
| Cold visit, Chrome, 20 Mbit/s | first frame 7.1 s, playable 13.5 s | first frame 4.1–4.8 s, playable 6.4–8.3 s |
| First download, brotli | 7.59 MB | 7.61 MB (wasm 6.90, pck 0.65, js 0.06) |
| Berkman interior chunk | 47 KB | 165 KB (fetched after play starts) |
| Phone | not measured | not measured |

Under load (load average 60–140, the iOS simulator running), Chrome at the spawn was 31–35 ms. Inside it stayed at
60 fps, and the desktop at the spawn was 11.6–17.6 ms. The budgets hold on a quiet laptop, not on a saturated one.

**The stalled run: cause found.**
- **What happens.** The first time the world's materials are drawn, the browser compiles their shaders, and the page stops while it does.
  - Measured with an uncapped clock: Godot's `delta` is capped near 150 ms and hid the stop.
  - The stop is one frame of 0.85–1.25 s on a quiet machine, 2.6–4.3 s under load, and 8 s at load average 143.
- **Why loading stalls.** While the page is stopped, Godot reads no downloads and starts no fetches.
- **What it is not.**
  - Loading and instancing all 40 first chunks takes about 0.1 s of CPU (per-chunk log, `load_log` in the stats).
  - The network is fine: in the stalled run all 10 first chunks arrived within 0.8 s of being asked for, and the next fetch started 8 s later.
  - It is not "the first load after an export": a fresh export loaded normally twice.
- **When it hits.** It needs a busy machine; the owner's stalled run and mine both came with the iOS simulator running.
- **Mitigations, kept.**
  - All spawn chunks are requested before that frame (10 at once).
  - Each response is taken in one piece.
  - Interiors wait until play starts.
  - A hung request times out after 30 s and is asked for again.
- **Tried and dropped.** Compiling every shader behind the loading screen: it compiled variants the world never draws, and playable got later (7.2–7.4 s against 4.2–4.4 s).

**Test and bench switches:**
- `--tour=bh`: the walk above, with screenshots;
- `--inside-at=x,y,z,yaw`: start indoors (also `?inside-at=` on the web);
- `--prof`: per-system ms in the console and `window.csuProf`;
- `--census`: which nodes cost the most primitives;
- `--skip=far,interior`: chunk kinds not loaded;
- `--hide=PREFIX`: geometry hidden by name;
- `--shadow=SPLITS,DIST,...`: shadow variants;
- `--enter`: removed.


### Parallel build: steps 3a–11 built at once, then integrated (3 Dec 2026)

Fifteen agents built the remaining checklist rows in parallel, each as a feature module (`scripts/features/*.gd`)
or a manifest part (`world/manifest_parts/*.json`) with its notes in `docs/parts/`. I then merged their integration
requests, rebaked, exported, and ran the whole game with every module loaded. Owner requests of 3 Dec 2026 done in
this step: reference captions hidden unless `?labels`; the capsule replaced by the player's character; interiors
dressed (doors, windows, finishes, notice boards, clocks, bins, fountains, signage, carpet and tile) from CSU
photos where found (`research/interior-style-2026-12-03.md`), house style labelled approximate elsewhere.
The step 3 feedback was answered in step 3b (accepted); nothing further was changed for it here.

**Integration fixes (agent work that did not hold once combined):**

| Agent claim | What happened | Fix |
| --- | --- | --- |
| Export needs no change | `build_world.gd` empties `world/chunks`, deleting every agent's interior chunk | `tools/export_web.sh` runs all interior bakes after it |
| `hours_light` instance uniform per object | ~330 "Too many instances" errors per run; Godot's buffer is capped at 4096 by the hardware, so raising `buffer_size` does nothing | `hours.gd` gives each building one material copy; plain uniform in both interior shaders |
| Baked doorways make `sc_join` and the class-building runtime cut do nothing | They still cut 72 (SC) and 40–200 (class buildings) triangles | Runtime cutters kept |
| Dining hall done | A hall you walked into stayed empty in front of you (seats fill only out of view) | First fill after a room comes in range fills visible seats too |
| `--inside-at` needs no change | Starting inside the Student Center fell to floor 1 | Start waits for every interior holding the start point |
| Library module done | "Previously freed instance" script errors (18 in the traffic tour) | Untyped chunk references; 0 errors |
| School done | Showed real instructor names (owner rule) | Names no longer loaded; data file keeps them |
| School tour passes | Senate check broke once the Ballroom became a built room | Tour stands inside the Ballroom |

**Whole-game tour:** `tools/test/game_tour.sh` and `tools/test/game_tour_mp.sh`, output `shots/game_tour_final/`
(21 stops, every check ok, 0 script errors after the library fix). Headless: test_protocol 22/22, school_test 43/43,
test_hours 48/48, test_people 0 failures, test_player 44/44.

**Budgets:** in the checklist's Budgets table (`tools/perf/web_bench.mjs`, Chrome over CDP at 20 Mbit/s).

**Open:** Euclid Avenue TV cam faces a wall; seated poses raise an arm; Film & Media Arts and Magnet Building have
no hours; web build tries `ws://127.0.0.1:8138` from localhost; `in_BH` is 301k triangles (still 60 fps); TV
YouTube overlay and sound untested in a browser; touch on a real phone; HealthLine riders; 14 rooms;
library floor-2 Innerlink doorway shut; tyre lines uncalled; East Garage shell height; old `shots/school` images may
show instructor names.

## Plan: step list with the owner's additions (2 Dec 2026)

The Godot build replaces csusimulator.com only when every row of the parity checklist below is **done**.
Anything about CSU "as it is now" must come from a source viewed in the session that builds it, with the date;
where CSU's pages disagree or nothing is found, the row says so and nothing is guessed.

| Step | What | Additions (owner, 2 Dec 2026) |
| --- | --- | --- |
| 1 | Setup, coordinates, empty web export | – |
| 2 | Outdoor campus | – |
| 3 | Innerlink and Berkman Hall (built 3 Dec 2026; see "Step 3" above) | Innerlink hours 6 am–midnight: confirmed from CSU news, 4 Nov 2022 (R1, viewed 3 Dec 2026 via a Wayback snapshot, since the live page refuses scripts); Berkman street-door hours from CSU's access page. Both go into `data/hours.json` in 3a |
| 3a | **Hours research (new, before step 4)** | One file, `data/hours.json`: every building, library, Rec Center, each dining location, bookstore, garages, Innerlink; weekday, weekend and break hours; each entry with the CSU page URL and the date checked. Known from the owner: Student Center Mon–Fri 6 am–10 pm, Sat–Sun 7:30 am–10 pm; Innerlink 6 am–midnight. Conflicts between CSU pages are listed, not resolved by guessing |
| 4 | Student Center | Dining: Viking Marketplace and the retail food spots open at their real hours (from 3a; which spots exist and where is to be confirmed from CSU's dining pages). Closing rule for every building from here on: doors lock, lights dim, people leave |
| 5 | Library | Closing rule; hours from 3a |
| 6 | Class buildings and garages | Closing rule; garage hours from 3a |
| 7 | People, navigation, animation | Varied faces, skin tones, hair and head coverings, all genders, no stereotypes. Character editor with at least the old editor's options (list in the checklist); old saved looks (`csu.look`) still load. Dining crowd: queueing, carrying trays, sitting and eating, busier at meal times, empty when closed |
| 8 | Classes, grades, SGA | Real Fall 2026 timetable from the old `data/courses.json`; attendance, homework, grades, GPA, SGA meeting; a teacher at the front of every class in session. Built 3 Dec 2026: the SGA senate meets Mondays 7 pm (CSU's Fall 2026 page, viewed 3 Dec 2026) in CSU's listed room on its dates, the SC Ballroom otherwise; instructor names are not shown (no real names) |
| 9 | Apartment 301, traffic, buses, weather | 301 in full: interior, seven roommates (all South Indian men), sofa, TV. TV: see "TV in a web export" below; the YouTube-overlay workaround there was approved by the owner on 2 Dec 2026 |
| 10 | **Multiplayer (new)** | Other players with their looks, name tags, chat. Same messages as the old `tools/relay.mjs`, so one relay serves both games. WebSocket (`WebSocketPeer`; browsers have no other socket). Planned for 50 players on campus at once |
| 3a–11 | **Built in parallel, 3 Dec 2026** | See "Parallel build" below and the checklist. The Innerlink is locked overnight (CSU access page, viewed 3 Dec 2026); its three access points are walk-in doors with card hours |
| 11 | **Remaining parity and switch-over (new)** | Everything still not **done** in the checklist (title screen, settings, Viking Run, bike, Extras, minimap, sound, saves), then the owner decides on replacing the site. No deploy without asking |

At the end of every step this checklist is updated and shown to the owner.

### TV in a web export (checked 2 Dec 2026, Godot 4.7 docs)

- Godot's own player (`VideoStreamPlayer`) plays only Ogg Theora files, decoded on the CPU; "Streaming a video
  from a URL is not supported", and on Web "video playback *will* perform poorly"
  (docs.godotengine.org/en/stable/tutorials/animation/playing_videos.html and
  .../classes/class_videostreamplayer.html, viewed 2 Dec 2026). The docs do not say outright that Theora plays
  in a web export; that is unconfirmed until tried.
- So **live channels are not possible natively.** The old game does not decode video either: it lays the
  broadcaster's own YouTube player over the page, lined up with the TV (old `src/lofts.js`, `data/tv.json`).
- **Workaround (approved by the owner, 2 Dec 2026: "Yes, use overlay"; not built yet):** the same thing in the web build. GDScript asks the
  page, through `JavaScriptBridge`, to place a YouTube iframe over the canvas rectangle where the TV screen is
  drawn, and removes it when the player stands up. The campus cams and the weather channel are drawn by Godot
  itself (SubViewport cameras), as in the old game.
- Limits of the workaround: web build only (the desktop build would show the cams and weather channels and a
  "live channels are on the web version" card); the iframe sits on top of the canvas, so nothing in the game can
  pass in front of it; stream ids in `tv.json` still need updating by hand when a broadcaster starts a new stream.

## Parity checklist: three.js game → Godot (updated 3 Dec 2026, evening: fix round, beta at csusimulator.com/play)

Status is one of **done**, **in progress**, **not started**. "Done" means built **and** tested in the combined build
(every feature module loaded together), not only in the agent's own run; the "Tested in the combined build" column
says how. Rows marked *(new)* are owner additions the three.js game does not have. Tour names are the folders of
`shots/game_tour_beta/` (the full tour re-run after the fix round, every stop passed; run by `tools/test/game_tour.sh`, `tools/test/game_tour_mp.sh` and the stop commands in
the "Parallel build" section); each agent's own notes are in `docs/parts/<name>.md`.

### World outdoors

| Feature (old file) | Godot | Tested in the combined build |
| --- | --- | --- |
| Building footprints, heights, facades, roofs (world.js, roofs.js) | done (walkable roofs: not started) | step 2 |
| 31 named campus buildings modelled in Blender (landmarks.js) | done (inherited models; photo sources not re-viewed) | step 2 |
| Streets, curbs, lane lines, crossings, traffic-light poles, signal cycle with traffic (streets.js) | done | `15_traffic`: a red-light queue of 3 cars at signal 46 |
| Trees, grass, wind (flora.js) | in progress: wind done; grass parting round the feet patched into `flora_grass.gdshader` at integration, compiles, not checked by eye | `14_weather` (wind) |
| Street furniture, signs, wayfinding posts (furniture.js) | done | step 2 |
| 38 real places with fronts by kind (places.js) | done (the plain door panel at 1900 Euclid Lofts removed: its interior has real doors) | step 2; `11_apartment301/00_street_door` |
| Playhouse Square, Krenzler Field and winter dome (playhouse.js, krenzler.js) | done | step 2 |
| Downtown skyline and Lake Erie (setting.js) | done | step 2 |
| Sky, sun by real Cleveland time, fog, stars, lit windows, lamps (look.js) | done (stars hidden under heavy cloud or overcast, as in the three.js game) | step 2; `14_weather`; `shots/star_fix/` (clear 11 pm: stars; live overcast 9 pm: none) |
| "CSU" lettering on Rhodes Tower's crown (landmarks.js) | done (owner's lettering rule; photo of 2014, no newer one found) | `00_now_rhodes` (live time and weather) |
| Freestanding "CSU" letter sculpture *(new)* | done (spot approximate, see `research/csu-letters-sculpture-2026-12-03.md`; solid) | `shots/csu_letters/` |
| Clouds and their ground shadows (look.js) | done | `14_weather/02_cloud_shadows_aerial` |
| Four fixed times of day to switch to | done (T key, `?time=morning\|afternoon\|golden\|night\|now`) | `14_weather`: presets 0–4 checked |
| Live weather from Open-Meteo: cloud, wind, fog, rain, snow (weather.js, precip.js) | done (desktop and web) | every run logs `weather: live …`; the web build in Chrome logged `weather: live Overcast, 54°F` |
| Snow cover, footprints and tyre lines, puddles (tracks.js) | in progress: snow, footprints and puddles done; tyre lines wait for the bike and traffic code to call `stamp()` | `14_weather/06, 08` |
| Thunderstorms with lightning and thunder (storm.js) | in progress: bolt and flash done; thunder is generated but nobody has listened to it | `14_weather/09, 10` |
| Cars, buses, HealthLine stops, traffic by hour and weekday (traffic.js, transit.js) | done: cars, city buses, HealthLine at RTA's timetable, riders boarding and leaving at the stops | `15_traffic`: rush hour, a HealthLine bus at East 14th Street with doors open; `15b_riders` |
| Garage traffic and parking fullness (garageTraffic.js) | done (fullness is a rule, labelled) | `15_traffic/04_garage_entrance`: a car into a garage mouth |

### Indoors

| Feature | Godot | Tested in the combined build |
| --- | --- | --- |
| Innerlink: 13 buildings, 7 sky bridges, 2 joins, 1 joined pair, three access doors | done: route, bridges, corridors; Berkman; Student Center Euclid access door (walk-in); West Garage level 2 and East Garage level 3 access doors (walk-in, card hours); Innerlink buildings' ground floors, stairs and elevators up to 4.6 m; the library's floor 2 Innerlink doorway is open and walked | `04_innerlink_bh` (13 checks), `05_sc_walk` (corridor join both ways), `10_garage`, `18_garage_east`, `19_access_night` |
| Five class buildings off the Innerlink (CH, TA, FM, CM, JH) | done (layouts placed by rule, labelled no reference) | `17_class_CH/TA/FM/CM/JH`: street door walked, corridor, a classroom, stair and elevator; 39 checks, 0 failed |
| Real rooms with real seat counts, corridors, room signs | done: 232 of 232 timetable rooms built, each with its number plate and its seat count in chairs (Rhodes Tower, Physical Education and Health Sciences added; layouts by rule, labelled) | `17_rooms_count` (232/232), `17_rooms_PE/HS/RT`, `04`, `08_class_sga`, `09_class_crowd` |
| Elevators with cabs and sliding doors (interiors.js) | done: Berkman, Student Center, library, both garages, the Lofts (8 floors), every multi-storey class building; buttons show each car's own stops and names | `04`, `05`, `07`, `10`, `11`, `17_*` rode them |
| Furniture kit, solid furniture, Berkman auditorium (interiors.js) | done (`tools/interiors/kit.gd`) | used by every interior above |
| Interiors look real: doors on rooms, windows on outside walls, wall finishes, notice boards, clocks, bins, fountains, signage, carpet and tile *(owner, 3 Dec 2026)* | done in Berkman, the Innerlink corridors, Student Center, library, garages, Lofts and class buildings. Style from CSU photos where found (`research/interior-style-2026-12-03.md`); house style, labelled approximate, where none were found (corridors, fountains, notice boards, bins, library) | shots in `04`, `05`, `07`, `11`, `17_*` |
| Student Center atrium (baked) with loose things to push (physics.js) | done | `05_sc_walk/atrium_pushed` (chair moved 0.38 m) |
| Student Center floors 2 and 3: dining hall, SGA, retail, lounge (campusRooms.js) | done (SGA's room today: no source; placed where SC-P2/P4 put it, labelled) | `05_sc_walk` (31 checks) |
| Library floors 1–3, floor 4 closed for construction | done (floor 4 closed July–Dec 2026, CSU page viewed 3 Dec 2026); floors filled with stacks, study tables and carrels | `07_library` (23 checks) |
| Garages with posted clearances, joined to corridors and elevators | done for West and East Garages (stalls placed by rule; East Garage has 212 against CSU's 600, noted; East Garage height 9.0 m from `height_refs.json`) | `10_garage` (13 checks), `18_garage_east` (8 checks) |
| 1900 Euclid Lofts: lobby, elevator to 8 floors, stairs, floor-3 corridor (lofts.js) | done | `11_apartment301` (19 checks) |
| Apartment 301: hall with kitchen, two bedrooms, two bathrooms, fireplace, player's bed, real window views | done | `11_apartment301/08–15` |
| Seven roommates (South Indian men): TV, kitchen, rest, wander, sleep 11:30 pm–7 am | done | `11_apartment301/21`, `20_apartment_night`: 5 of 7 asleep at 11:54 pm, 7 at 1:30 am, up at 7:30 am |
| Sofa: sit and stand | done | `11_apartment301` |
| TV: three campus cams, weather channel, live embeds from tv.json, sound toggle | done: cams (the Euclid Avenue cam now looks down the avenue), weather channel, desktop card; the web YouTube overlay plays muted with the sound toggle in Chrome; channel arrows drawn as shapes | `11_apartment301/16–20`, `11_apartment301/web_tv_live_chrome.jpg` |

### Hours *(new)*

| Feature | Godot | Tested in the combined build |
| --- | --- | --- |
| `data/hours.json` with source URL and date for every place | done (55 places; Film & Media Arts and the Magnet Building have no posted hours and count as open, with a warning) | `tests/test_hours.gd`: 59 checks, 0 failed |
| Weekend and break hours | done (CSU's building page does not cover holidays; buildings keep weekly hours then, as the data says) | `tests/test_hours.gd` |
| Innerlink open 6 am–midnight; access points | done. **Changed:** CSU's access page (viewed 3 Dec 2026) says the Innerlink is locked overnight to everyone but Police and Facilities; step 3's note (ID holders get in) is replaced | `19_access_night`: the West Garage access door is locked at 1 am and cannot be walked through |
| Doors lock, lights dim, people leave at closing | done: doors, lights (one material per building) and people leaving at closing | Berkman lights 1.00 at 2 pm, 0.28 at 11:30 pm (`--hours-debug`); `05_sc_walk` counters shut at 3 am; `21_dining_closing` (the hall empties at closing) |

### Dining *(new)*

| Feature | Godot | Tested in the combined build |
| --- | --- | --- |
| Viking Marketplace and retail food spots open at real hours | done (one week of posted hours used for the term, labelled approximate) | `05_sc_walk/dining_counter_open, dining_counter_closed` |
| Students queue, carry trays, sit and eat | done (fixed at integration: a hall you walked into stayed empty in front of you) | `06_sc_lunch`: 77 seated in the Marketplace, queues of 6, 4 carrying trays; web build in Chrome, `shots/budgets/web_bench_lunch.jpg` |
| Busier at meal times, empty when closed | done (the meal curve is a rule) | `06_sc_lunch` vs `21_dining_closed`: 0 seated and no queue at 9 pm |

### People

| Feature | Godot | Tested in the combined build |
| --- | --- | --- |
| Shared rig, looks from body, height, skin, face, hair, headwear, clothing (people.js, character.js) | done | `tools/people/test_people.gd` (0 failures); every tour shot |
| Varied faces, skin tones, hair, head coverings, all genders, no stereotypes; winter clothes in winter | done (hijab and turban shapes from written descriptions only) | `02_editor`; crowds in `06`, `09`, `12` (winter dress on in December) |
| Outdoor crowd by the clock: walking, groups at doors, sitting; fuller at class change (crowd.js) | done | `12_crossing`; Chrome crowd bench at 12:25 (198 walkers) |
| Walkers wait for the light at crossings (34, not 28: every signal crossing on the crowd's footpaths) | done | `12_crossing` |
| Indoor walkers, seated students | done | `09_class_crowd`: BH 405, CHM 151, 72 seated |
| Teacher at the front of every class in session | done | `09_class_crowd`: teacher present |
| Emotes (X waves, F dances, Emote button) seen near and far; jump, fall and land read as such *(4 Dec 2026; clips 4 Dec evening)* | done: dances, yawn, the wave (Waving, upper body over the idle), jump (Jump), fall (Falling Idle) and landing (Falling To Landing) are Mixamo clips; far people (crowd) dance, wave and yawn from 488 emote rows (251 KB of texture), and idle crowd people sigh, stretch or yawn now and then | `tools/anim/test_anim.gd` 67/67; `shots/anim_2026-12-04/` |
| Locomotion from motion capture: idle, walk, jog and sprint blended by measured speed; start, stop, turn on the spot, sit down and stand up as their own clips; no foot slide, no foot under the floor, no knee bent backward *(clip phase, 4 Dec 2026)* | done for everyone with a skeleton (player, near NPCs, remote players, roommates): foot slide 0.0–0.9 cm a step on flat ground at 1.4, 2.3, 3.5 and 6.5 m/s, 0.9 cm starting and stopping, 1.2 cm turning on the spot; far crowd people play the same clips baked, without IK | `tools/anim/test_anim.gd`; strips `shots/rig_2026-12-04/after/` beside `before/` (old rig) and `mixamo/` (the Mixamo files in Blender) |
| Feet on the stairs: each foot on a drawn tread, not on the smooth ramp the body slides on *(clip phase, 4 Dec 2026)* | done: foot-IK rays on 1\|4\|16\|128, never the ramp (64); whole treads a step (one walking slowly, two at the player's 2.3 m/s, three sprinting); checked on Berkman Hall (32 degrees, 2.3 m) and the 1900 Euclid Lofts (28 degrees, 1.9 m) at the player's walk, up and down: slide 1.1–1.8 cm a step, no sole under a tread, knees never backward; a planted foot at most 0.6–1.0 cm over its tread (going down the Lofts flight it was 7.4 cm at the head of the flight until 4 Dec) | `tools/anim/stair_strips.gd` (Berkman and Lofts flights, up and down, side and 3/4: `shots/rig_2026-12-04/after/stairs_*.png`); `tools/anim/test_anim.gd` stairs checks |
| Moments: seated typing, writing, asking a question; carrying a tray; texting while standing and walking; pushing a button, opening doors *(clip phase)* | done in person.gd (Typing, Writing, Asking Question, Box Idle over the walk with the tray placed in its hands, Texting While Standing, Walking While Texting, Button Pushing, Opening Door Inwards / Open Door Outwards as upper-body moments); **the button and door moments still need a call from the doors and lifts** (`person.play_emote("button" / "door_in" / "door_out")`, not in the people files) | `tools/anim/test_anim.gd` (moments, carry_tray, sit_type / sit_write / sit_raise); `shots/rig_2026-12-04/after/props_*.png` |
| Natural day: arrive in the last 10 minutes, leave in a wave, corridors fill at class change, lounges between classes, fewer at night and weekends, no straight lines; a few seated students raise a hand briefly; green on at most 1 in 6, coats in winter *(owner, 3 Dec 2026)* | done (curves are rules, labelled; measured 10% green, 83% coats outdoors in December) | `22_room_arrive`, `23_corridor_change`, `23b_corridor_class`, `24_lounge_between` |

### Player

| Feature | Godot | Tested in the combined build |
| --- | --- | --- |
| The player is a person, not a capsule *(owner, 3 Dec 2026)* | done (the editor's look) | every tour shot |
| Walk, run, jump, collision (main.js) | done | `tools/player/test_player.gd`: 44 checks, 0 failed; `03_campus` |
| Camera: third person, shoulder swap, first person, indoor limits | done | `03_campus/02–04` |
| Bike | done | `03_campus/05, 06` |
| Extras: double jump, glider, rope swing, wall run, ledge grab, charge jump | done on desktop | `03_campus/07–09`; `test_player.gd` |
| Touch controls and portrait layout | done in the iOS Simulator's Safari (the live beta loads, Play, joystick walks); not on a real phone. the class panel stops short of the date and weather line in portrait | `16b_ui_phone`; `shots/iphone_safari/4_panel_fixed_now_2200.png` |
| Character editor (all old options plus height, face, facial hair, lanyard) | done; the web save (`localStorage`) runs in headless Chromium | `02_editor`; `tools/test/web_saves/run.sh` |
| Old saved looks load (`csu.look`) | done in a browser test: looks saved by the three.js game (full and early, fewer-field saves) load from `localStorage`, damaged ones fall back, and what this build writes back reads the same in the three.js game. The live site shares the saves because /play is on the same origin (`tools/publish_play.sh`); not yet seen with a player's real save on csusimulator.com | `tools/test/web_saves/run.sh` (headless Chromium, 4 Dec 2026: 84 checks, 0 failed) |

### School

| Feature | Godot | Tested in the combined build |
| --- | --- | --- |
| Fall 2026 timetable: 895 courses, 1,491 meetings, rooms | done. **Changed:** instructor names are no longer shown (owner rule: no real people's names); `data/courses.json` keeps them | `tools/test/school_test.gd`: 43 checks, 0 failed |
| Choosing classes, today's schedule, next class | done | `08_class_sga/01–03` |
| Attendance (12 s in the room; on time, late, missed) | done | `08_class_sga`: CHM 151 in BH 405 attended on time |
| Homework: one per class attended, done in the library | done | `08_class_sga/06` |
| Grades (60% attendance, 40% homework) and GPA | done | `08_class_sga/05`; `school_test.gd` |
| SGA senate; senator at 2.5 GPA | done. **Changed:** Mondays 7 pm (CSU's Fall 2026 page, viewed 3 Dec 2026), CSU's room on its dates, the SC Ballroom otherwise; the old game used Tuesday 6:30 pm | `08_class_sga/08`: attended inside the Ballroom |
| Old progress loads (`csu.school.v2`) | done in a browser test, as for looks; also `csu.settings`, `csu.run`, `csu.home`. **Fixed 4 Dec 2026:** saving rounded class times to 15 digits (9:10 am became 9.16666666666667), so the three.js game could no longer match a timetable item to its section; now saved at full precision. **Review 4 Dec 2026:** the old attendance and homework counts are clamped to the classes held so far this semester | `school_test.gd`; `tools/test/web_saves/run.sh`; 5 shared school cases (both runners) |
| Exams online *(new)*: paper without the key, server-only secret in the seed | done in the rules and relay (`school.paper`, `EXAM_SECRET`); the exam panel takes the paper from the state. The secret must be set on the live relay (`wrangler secret put EXAM_SECRET`) and the relay deployed | 11 shared school cases with and without a secret; `relay/test/rules.test.mjs` secret checks; protocol test (`school.paper` reaches the rules, one local relay with a secret) |

### Multiplayer

| Feature | Godot | Tested in the combined build |
| --- | --- | --- |
| Other players at their positions with their looks (net.js) | done | `13_multiplayer`: desktop player A and web player B (Chrome) on the old relay's local copy saw each other |
| Name tags | done | `13_multiplayer` (both views) |
| Chat and chat bubbles | done | desktop player A and web player B in Chrome chatted both ways |
| Same relay messages: `hello`, `look`, `s`, `chat` up; `welcome`, `count`, `join`, `leave`, `look`, `snap`, `chat` down | done | `tools/net/test_protocol.gd`: 22 passed |
| 50 players at once *(new target)* | in progress: agent's bench +89 draw calls desktop; not re-run here, no phone | – |
| Relay address from `?server=`, single-player when none | done. The beta launched without a hosted relay, so csusimulator.com/play is single-player for now | `13_multiplayer` (web `?server=`); every other run played alone |

### Activities, UI and sound

| Feature | Godot | Tested in the combined build |
| --- | --- | --- |
| Viking Run: five landmarks, timer, best times (`csu.run`) (run.js) | done | `16_ui/09–11`: a full run, best time saved |
| Title screen with flyover, Play, Customize | done | `01_title`, `16_ui/01, 02` |
| HUD: place banner, minimap, full map (hud.js) | done | `16_ui/03, 08` |
| Settings: key rebinding, quality, FPS, minimap, trees, sound, online, Extras (`csu.settings`) | done | `16_ui/04–07` (rebind checked in the InputMap) |
| Quality presets and automatic scaling | done | `16_ui/07` (Low) |
| Reference captions hidden unless `?labels` *(owner, 3 Dec 2026)* | done | tour shots show no captions |
| Ambient sound: traffic, wind, birds, footsteps, murmur (ambient.js) | in progress: runs and reacts (checked in `16_ui`); nobody has listened to it | `16_ui` |
| Credits line | done | every shot |

### Physics and access *(owner's bug list, 3–4 Dec 2026)*

| Requirement | Godot | Tested in the combined build (`tools/test/physics_test.gd`, headless) |
| --- | --- | --- |
| Everything that looks solid is solid (walls, glass, windows, railings, columns, counters, furniture, shelters, vehicles, the CSU letters), baked | done: `tools/bake_collision.gd` (run by `tools/export_web.sh`) turns solid meshes and all glass into collision. Interior walls are baked as 0.1 m boxes (29,796), because Jolt let a fast capsule sink 0.1 m into a zero-thickness wall, or pass through it with a larger margin. Exceptions: the stretches the Innerlink doorway cuts open at run time stay triangles | glass sweep: **6,674 runs, 0 crossings** (every pane in every interior, centre and both ends, both sides, plus 4,029 runs into outdoor walls); 1,489 starts skipped where nobody can stand (mostly the outside of upper-floor windows) |
| One collision world | done: the player's mask is always 1\|4\|16\|32 (outdoors, interiors, loose things, people); no more swapping at doors. Outdoor shell pieces that an interior replaces switch off while it is loaded, but only where the interior has its own wall behind them | wall fuzz: **1.9 million steps, 0 failures** (25 probes × 800 steps per floor, every building and floor; never 0.15 m into a wall or furniture, never out except by a door, never below the world). 6 drops over railings onto a lower floor or ramp are listed in the run's notes |
| Safety net | done: a drop of 3 m below the last floor (or below −30 m) puts the player back at the last safe spot, with no fall animation, and prints `SAFETY NET:` | fall test: **53 of 53 caught**, 51 gaps found by the test (stair wells, atria, out through upper-floor windows), plus off the world's edge and below the world |
| People are solid; walkers avoid the player | done: a pool of 40 capsules (layer 32) on the nearest people; walkers steer with navigation-server RVO avoidance, and a walker never steps within 0.65 m of the player | NPC test (8 sides each, at sprint speed): diners **96/0**, seated students **88/0**, walkers **92/0**, roommates **40/0** |
| Loose chairs, bins, boxes stay pushable | done (atrium RigidBody3D, layer 16) | `05_sc_walk/atrium_pushed` in the game tour |
| Doors follow hours.json; no after-hours card unless a CSU page says students have one | done: `data/hours.json` → `student_card` lists only the Innerlink access points and the library (sources and dates in `research/physics-access-2026-12-03.md`). Card-only buildings are locked to the player. Leaving a closed building works; re-entry, including from the Innerlink side, does not | hours test: **267 checks, 0 failed** (19 keys at 5 minutes before and after each posted time, on a weekday, Saturday and Sunday), plus walks: Berkman 9:55/10:05 pm, Student Center Thursday 10:06 pm (in, by the Euclid door, an Innerlink access point until midnight) and 1:00 am (locked). **Student Center Euclid Avenue door (owner, bug 4, 4 Dec 2026: "until midnight")**: it opens by Viking Card until midnight, after the building's own 10 pm close, because CSU Access Control's *Current Open Building Hours* (https://www.csuohio.edu/access-security/current-open-building-hours, re-viewed 4 Dec 2026; the page carries no date of its own) says: "All students, faculty, and staff may enter through … the Euclid Ave. entrance to the Student Center … with their CSU Viking Cards", with the Innerlink open "beginning at 6am until midnight" and locked overnight to all but Police and Facilities. Checks in `tests/test_hours.gd` (Fri 23:55 open by card, Sat 00:05 shut), the Innerlink into Fenn Hall, leaving Berkman after closing |
| Holes found and closed this round | Lofts: the corridor's north door on every floor but 3 was never placed, leaving a hole into the unbuilt apartments and out of the building. Class buildings BU, PE and HS: no basement floor under the stair (slab added under every basement zone). Lofts north side: the outdoor shell was switched off with no interior wall behind it | fuzz before these fixes: 537 failures; after: 0 |
| Doors drawn open | an open leaf is not solid (`tools/interiors/kit.gd` `_leaf`), as the kit always said; the first bake made them solid, which shut the Lofts stair and the library's floor 4 stair door, both drawn open across the way | game tour: Lofts stop 22/0 |
| Merged with the overnight build (4 Dec, 03:40) | rebaked with its new interiors (9 housing buildings, restaurants, Wolstein): 34,228 wall boxes | glass **9,487 runs, 0 crossings**; hours 267/0; fall 53/0; NPC 96/88/92/40, 0 failed; **fuzz 3,150 runs, 13 escapes, all in tonight's new interiors: Lumen 6, Edge 4, EC 1, U Studios 1, Pizza Hut 1. Open.** Lumen's is a wall gap where the floor 2 corridor's west end meets the model unit (about (−444.5, 185.0)); the others need a look. `tools/test/all.sh` 18/18; game tour 14 stops, 0 failed (08 needed `--econ-offline --econ-reset --graduation-test`, which the school tour's own header asks for: 17/17) |
| Housing holes (4 Dec, after the per-bed rent and stair commit) | the floor-2 corridor's far side was only the units' walls, open to the outside at the stair end, the far end and between units (Lumen, Edge): closed. A collision-only lid at the floor-2 ceilings (probes climbed furniture onto the wall tops; floor 3 is not built). The lobby desk sits flush with the west wall (a 0.55 m slot wedged the player at The Langston). Open glass leaves stay solid (the glass test walked through The Edge's open street doors) and are drawn at least 90° open, so they make no acute wedge with the wall. The fuzz test now judges an exit by where the probe left the zones (it logs that point) and takes `--only=<id prefix>` | see the next run's numbers below |
| Interiors from photos merged (4 Dec, afternoon) | housing, restaurants and Wolstein rebuilt from research/interiors-photos-2026-12-04.md; talking groups kept 2.6 m from every street door (a group blocked The Langston's door once people were solid) | glass **9,534/0**; hours 267/0; fall 53/0; NPC walkers 92/0; **fuzz 3,150 runs, 1 escape** (East Garage, a probe on the level-3 ledge, open); `all.sh` 21/21; housing walk tour 40/40; school tour 0 failed; game tour 14 stops, 0 failed except the school stop's BH 405 placement (a tour race: it teleported before the floor loaded; now waits) |
| Quit after release (4 Dec) | `bodies.gd` stops calling the navigation server once its agents are released (two "agent is null" errors at quit) | school tour: 0 engine errors |
| Quit after the people bodies | the walkers' avoidance callbacks were GDScript lambdas; the navigation server still held them at quit and the engine aborted (exit 134, `recursive_mutex lock failed`) in 9 of 14 tour stops and in the fall test. Now a bound method on the world's navigation map | every tour stop and physics test exits 0 |
| Garage wall cap | `tools/interiors/garages.gd` drew the 1.07 m spandrel wall's cap as one axis-aligned box over each wall's ends: on the West Garage, set at an angle, that made a 5 cm sheet over the whole level at waist height, across the vehicle entrance too. Baked solid, it shut the garage. The cap now follows the wall and stops at its openings | game tour: garage stop 13/0 |
| Interior gaps closed (4 Dec, evening) | East Garage roof: a metal pipe rail on the parapet with a collision sheet 1.1-1.55 m (a probe jumped the 1.12 m cap by the Innerlink stub and walked off). Housing unit and lobby doors: the frame is drawn but no longer solid (`kit.gd` door option `frame_solid`); the 15 cm frame stood proud of the zero-thickness wall and made a pocket that wedged the player walking in off centre (The Edge, Tower Press, University Studios walk-tour flake); the walk tour also waits for a person standing in a doorway. Photo pass (`research/interiors-photos-2026-12-04.md` section 12): Fenn lobby and rooms, Lumen desk and mailroom, University Studios desk, The Edge parcel lockers, Dunkin' interior from photos; Wolstein commencement stage moved to the west end (CSU Flickr, Dec 2025). Still approximate: EC, Edge, Langston and Tower Press desks, Fenn mailroom and entrance face. **Furniture check** (`tools/test/furniture_check.gd`, in `tools/test/all.sh`; owner: The Lumen's leasing desk lay on its side, its red screen floated, the chair hovered, the EXIT sign poked through the wall): the kit records every box, prop, cylinder and label it makes (`kit.gd`, `rec_kit.gd`), `bake_collision.gd` saves them to `world/furniture/<chunk>.bin` (zstd, not exported), and the check tests each thing in all 39 kit-built interiors: base on a floor (within 2 cm, not sunk), held up (touching a floor, ceiling, wall or a thing that is), upright (allowlist: clock hands, Ah-Roma's vault, open door leaves), inside a room, not through a wall (door and window frames allowed), labels on something. 10,239 failures on its first run (most of them gaps in the check), 1,365 once the check was right, 0 now: Lumen desk rebuilt upright with its chair on the floor and the red feature wall floor to ceiling; hung signs and lights given rods to the ceiling; garage beams clipped to the outline and the clearance bar fitted under the deck; Student Center, Lofts, library, class-building and garage pieces moved off walls or onto supports. Not covered: `tools/build_interiors.gd` chunks (Innerlink, Berkman: not kit-built) and direct `K.k.add_box` calls. Shots: `shots/interiors_check_2026-12-04/` | furniture check 39,784 things, 0 failures; glass 9,534/0; hours 267/0; fall 53/0; NPC 24/0; full fuzz 3,150/0 (no flakes); housing walk tour 40/40 ×3 |
| Stairs, frame rate, Bombay Chaat columns (4 Dec, night) | **Stairs** (owner): under every drawn flight, one smooth invisible ramp on collision layer 64 (`Kit.RAMP_LAYER`; `StairRamps` bodies in each chunk), the drawn treads on layer 128 (`Kit.TREAD_LAYER`; `StairTreads`, for the feet: foot IK mask 1\|4\|16\|128); the player masks 1\|4\|16\|32\|64, floor snap 0.5 m, max slope 45° (steepest ramp 36.9°, Berkman stage steps), no upward speed kept on the floor and a snap at a flight's head (it hopped 8 mm over the top at a sprint); the camera's height follows the body smoothly (14/s, never more than 0.35 m behind). Ramps run through the steps' noses (from a tread out on the floor, flush with the top landing), in every generator; drawn steps are never solid to the player (`Kit.box`/`_box` with `tread` set; Lofts steps had baked solid). Bugs found on the way: Berkman's stair loop shadowed the `tread` flag with its tread depth (steps 1 m deep); a housing stairwell light hung in the upper flight's headroom; the East Garage Innerlink vestibule's wall above the bridge began 1.4 m over the bridge floor (no way in). `tools/test/stair_test.gd` (in `all.sh`): 177 flights in 29 interiors, up and down at walk and sprint: never airborne, tilt ≤ 2°, no bounce, camera pivot jerk < 1.5 cm/frame, arrives on both landings; every tread has a ramp over it, none under its top. **Frame rate** (`tools/perf/interiors_fps.mjs`, real web export in Chrome on the M1): **all 44 views (39 interiors, Lumen leasing, Bombay Chaat, the atrium gallery, both garage roof decks) average 60.0 fps, worst frame 18.8 ms** (21:40 run). The garages and the Student Center are open zones (the city seen through them): they used to draw the whole city with sun shadows (622-1,055 draw calls; 35-55 fps when the machine was shared, the atrium gallery 34.6). Now inside an open zone only outdoor chunks within 160 m are drawn, the far city takes over from 100 m (`look_far_switch`), so the skyline stays whole, and the sun casts no shadows: 195-324 draw calls, 60 fps even beside another agent's windowed Godot (`interiors.gd` `_set_outdoor`, `streamer.gd` `set_outdoor`). Table and method in `docs/perf/interiors-fps-2026-12-04.md`. East Garage roof: a player-only sheet (layer 64) over the guard to 3.6 m (a double jump landed on its 1.55 m top and walked off: fuzz). **Bombay Chaat's columns**: round, 0.5 m, a mottled bronze-gold leaf finish from the Google Maps interior photo (Nov 2026, viewed 4 Dec 2026), not a yellow square with terrazzo chips. Shots: `shots/interiors_check_2026-12-04/restaurant_bombay*.jpg` | stairs 708 walks/0 failed; all.sh pass; fuzz 3150/0; 44 views at 60 fps |

### Budgets (combined web build, 3 Dec 2026; physics round re-measured 4 Dec 2026)

| Budget | Result |
| --- | --- |
| First download under 25 MB | **8.21 MB** brotli (wasm 6.90, pck 1.24) |
| Playable under 10 s | **9.0–9.4 s** cold at 20 Mbit/s from csusimulator.com/play (5 runs, fresh Chrome profile, version 20261203205519); 5.8 s unthrottled. The page fetches the 12 chunks the spawn waits for while the engine starts and hands them over whole (`tools/publish_play.sh`, `tools/web_preload.gd`); before, 12.0–15.4 s |
| 60 fps on a laptop (Chrome, M1, 1280×720) | **60 fps** on the live beta outdoors, indoors (Berkman floor 3), in the class-change crowd and at lunch in the dining hall; worst frame 18.8 ms |
| After the physics round (4 Dec, local build, Chrome, M1) | first download **8.34 MB** brotli; playable **8.2 s** cold at 20 Mbit/s (local server); **60.1 fps** outdoors, indoors and in the class-change crowd; lunch in the dining hall 57–58 fps, about 2 fps under the live pre-round beta measured alternately under the same load (59.6 vs 57.3; 51.5 vs 49.3 with other apps busy). The cost is the people: avoidance steering and capsules (natively +0.3 ms crowds, +0.5 ms physics). Cut so far: people rescanned every 6 frames (0.45 → 0.13 ms), capsules moved only when their person moves, ranges 8 m (capsules) and 16 m (avoidance). **Done** on a quiet machine (4 Dec, 21:47, final build): outdoors, the crowd and lunch all **60.1 fps**, worst frame 18.8 ms |
| 200 animated people (`web_bench.mjs` case `people200`: 200 crowd + 30 person.gd players, Mixamo skeleton clips) | **60.0 fps** in Chrome on the M1 (4 Dec, 21:47, final build, no other Godot running), one 33 ms frame in 10 s; playable 6.6 s. Earlier runs on a saturated Mac (load 11–17) gave 37.7–49.8, the same with the clips off, so the load was the cause. clips.res 0.46 MB of the download. **Done** |
| 30 fps on a phone | **not measured** (the iOS Simulator plays it but its frame rate says nothing about a phone) |
| Native outdoor frame under 16.7 ms | 14.3 ms looking north at 2 pm; **16.8 ms looking south** (just over), after one shadow mesh per chunk |

### Not carried over, on purpose


Clubs and elections (left out on the owner's request in the old game too). Logo artwork, seals and brand marks
on buildings (plain lettering as physically on the building is allowed, see the lettering rule at the top).

## Overnight decisions (4 Dec 2026)

The owner's overnight brief (`docs/overnight/brief.md`) was built by six parallel agents under one contract
(`docs/overnight/contract.md`); each part's full report is `docs/overnight/<part>.md`. Decisions by the lead:

- **This Mac was new**: Godot 4.7.2 and its web templates were installed from the official GitHub release (SHA-512 checked); the zip download in ~/Downloads was turned into a git checkout of main. No `~/.csu-deploy` here, so the beta could not be published (see MORNING_REPORT.md).
- **Mixamo source**: the brief's FBX files were not on this Mac; the clips came from the owner's `~/Documents/heatmap-assets/mixamo/` (walk, jog, run, idles, sitting, phone, texting, getting up). Fighting, pistol, drunk, smoking and hit files were not used.
- **College time**: one value, `data/college.json` `real_days_per_college_week` = 1.0; semester 1 starts Fri 4 Dec 2026 00:00 Cleveland (EST), semesters follow with no break; weeks start Monday; DST is ignored for the college calendar (fixed 24 h periods from the epoch).
- **One rules function, two runners**: every money/lease/shift/grade change is an action run by a pure `apply()` with identical GDScript (offline) and JS (server) versions, checked by shared cases in `tests/econ/`.
- **Physics round**: no unfinished glass/NPC/falling work existed on GitHub main, so nothing was finished there; the two failing player checks were a stale test (it never set `indoor`), fixed.
- **Emote keys**: X waves, F cycles three dances; a touch Emote button cycles all four.
- **Real prices kept (owner, 4 Dec 2026, morning)**: no extra start money or aid (start money and aid replaced later the same day, see "Money and work, second decision" below). Players pay the bills the way real students do: share a room and work, and domestic students may also work off campus (F-1 students stay on campus, 20 h a week). `tools/test/economy_semester_test.gd` plays a full 15-week semester through the offline rules: four strangers sign alone at 1900 Euclid Lofts 2BR and are matched into one unit ($387.50 a bed); a domestic student working Viking Marketplace plus Subway (40 h a week, Ohio $11.00/h) ends the semester well ahead; an F-1 student on 20 h a week on campus in the same unit stays above zero; one player alone in a Fenn Tower double on 20 h a week runs out of money and is evicted, as in real life.
- **Off-campus rent is charged by the bed (owner's choice A, 4 Dec 2026)**: every tenant of a per-unit listing pays rent ÷ beds (the first (rent mod beds) beds in move-in order pay the odd cent), however many have moved in; the landlord carries empty beds. Before this, the first signer of an empty unit paid the whole unit's rent. This replaces the Phase 2 rule "split evenly among occupants" below; deposits were already per bed. `share_of` in `scripts/econ/housing_rules.gd` and `shareOf` in `relay/src/rules/housing.js`; 7 shared cases rewritten.
- **Housing stairs**: the walk-in test from every street door (`tools/test/housing_walk_tour.gd`, 40 checks) found the open stair door's leaf lying across the foot of the stair in 7 of 8 buildings (only the mirrored Langston was clear), and the drawn steps being baked solid. The door now hinges on the street side and the steps stay out of the collision bake (the ramps under them are what you walk on).
- **Free-plan capacity (relay)**: Durable Object requests (100,000 a day, incoming WebSocket messages billed 20:1) bind first: about 220 player-hours a day, i.e. ~440 players a day at 30-minute sessions, or ~200 at once for an hour; a classic-game player costs 4× (10 positions a second, also standing). Over the cap, requests fail until 00:00 UTC and both games play alone; nothing is charged (`research/cloudflare-free-plan-2026-12-04.md`).
- **Exams online**: question papers are built from public data, so a determined player could precompute answers; a server-only salt is the fix, not done tonight. *Done 4 Dec 2026 (review finding 7):* the relay mixes the Worker secret `EXAM_SECRET` into the exam seed and the new action `school.paper` puts the paper without the key in the player's state; the client no longer builds papers (only as a fallback against a relay of the previous release). Unset, the seed is the public one (local dev, tests). The questions are still about public facts (an open-book quiz): the secret stops computing the answer positions from the generator, not looking each answer up.
- **Rent is paid automatically (review 4 Dec 2026, money balance option 2)**: at each due date the rules pay the rent from the player's money when it covers everything owed (event "Rent for … was paid automatically", ledger "rent … (paid automatically)"); otherwise it stays owed as before (Pay button, 2-day grace, late fee, eviction). Real prices unchanged, no extra start money or aid (the owner's decision stands). Both runners; 4 new shared housing cases.
- **Money and work, second decision (owner, 4 Dec 2026)**: replaces "no extra start money or aid" and the F-1 and campus-job hour caps. (1) **Start money $5,000** (`data/college.json` `start_money_cents` 500000; the relay's new accounts, `scripts/econ/econ.gd` and the client fallback read it). (2) **CSU financial aid: a game rule, approximate, not a real CSU aid figure.** `data/college.json` `aid_cents_month` = **$1,300 a college month**, paid automatically (event and ledger line "CSU financial aid") for each college month of a semester while the student is enrolled that semester in good standing (not on academic notice; suspended students cannot enroll). Months run 4 college weeks from the semester's start (the 4th is 3 weeks); paid on enrolment and by `school.tick`, a late tick paying the months it missed. The owner asked for about a third of the cheapest single-room CSU rent: The Edge or The Langston 4 bedrooms 4 baths, private bedroom, $1,186.25 a month, a third $395. That failed the owner's hard check (next point): the least that passes is $1,287.50, set by the first month of a semester, which carries the $500 of books; raised to the next round $100. `aid` in `scripts/econ/school_rules.gd` and `relay/src/rules/school.js`; 13 shared school cases. (3) **Hard check** (`tools/test/economy_semester_test.gd`): a student enrolled and living alone in the most expensive per-person CSU option (Euclid Commons 4 bedrooms 2 baths, $1,326.50 a bed), 20 h a week at Viking Marketplace ($11.00, Ohio minimum), groceries, phone and books, ends every college month at break-even or better, the refundable deposit counted as the student's: +$12.50, +$512.50, +$512.50, +$371.50. (4) **One weekly work limit, 40 h, for everyone and every job**: no F-1 rule, no CSU 20 h campus cap, no on/off-campus restriction (`rules.max_week_hours`; `f1_week_hours`, `campus_week_hours` and the jobs' `f1` flags removed). Origin no longer changes any rule, so the domestic/international choice is gone from onboarding and the housing panel; `housing.set_origin` still works and an old save's origin is kept and ignored. Numbers in `docs/overnight/review-2026-12-04.md`.
- **Drop-in shifts (review 4 Dec 2026, money balance option 6)**: a player may clock in at their job at any time for a drop-in shift (`jobs.shift_start {job, drop_in: true}`, `rules.drop_in_hours` = 4 hours, or what is left of the weekly limits: F-1 20 h, CSU jobs 20 h, 40 h in all). Fixed weekly shifts are now optional commitments chosen when applying (the apply card shows the job's usual shift; ticking none is fine); only a committed shift can be missed, and 3 misses still get the player let go. A committed shift the weekly limit no longer allowed (hours already worked before it) is not a miss. Why not "no warning for slots missed while offline": presence is knowable (ticks run only while a player is online, in both runners), but excusing misses does not raise income; and drop-ins only while the job is open give about 8.7 h a week to a player online one hour a day (best three F-1 campus jobs, every start time simulated), short of the 19.6 h a Lofts bed needs. With drop-ins at any time, 5 tasks (about 10 real minutes) reach the F-1 limit: `tools/test/economy_semester_test.gd` plays such a student through a semester (never evicted, nothing owed). Numbers in `docs/overnight/review-2026-12-04.md`.
- **A job you leave is kept for the semester (review 4 Dec 2026, finding 9)**: quitting (or being let go) moves the job record to `jobs.left`; its hours still count toward the weekly limits, and applying for the same job again in the same semester brings its missed-shift warnings back. Chosen over refusing a re-application because quitting also wiped the week's hours from the limits (with drop-ins that would have been unlimited hours), which a refusal alone does not fix; and a player who quit by mistake can come back with the same standing.

### Phase 1 relay (Cloudflare)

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

### Phase 1 client

- Hello waits for the account answer (max 3 s) so the relay knows the account before the player joins; old relays never answer, so after 3 s hello goes anyway.
- The recovery code is shown only once the player presses Play, not on the title screen: someone opening the game on a second device to enter their code would otherwise first be shown a throwaway guest's code.
- The code is stored on the device until "I wrote it down" (so a closed tab does not lose it forever); it is deleted on that press.
- A new device still creates a guest account first (the relay needs an account for the economy before the player can type a code); after recovery that guest is simply unused.
- After `recover`, no `profile` is sent until the answer arrives, and the server's name/look replace the device's (otherwise the new device's default look would overwrite the saved one: seen in a test and fixed).
- Hand-off only to the same scheme, host and port: the account key goes wherever the hop points.
- After a hand-off, others are matched by account id (`aid`) if the relay adds it to `join`, else by name; unmatched ones disappear after 4 s.
- Economy mode is decided once per session: online if the relay answers the account within 10 s, else offline for the rest of the session (a late connection does not swap money, lease and grades in the middle of play). The offline world (`csu.econ.v1`, player id `local`) is separate from the server's; it is not uploaded (clients never set money).
- Requests made before the mode is known are queued; while reconnecting they wait 20 s then fail "offline"; no answer in 15 s fails "timeout".
- `event` signal added (not in the contract) and events shown as a 5 s banner, so rent reminders reach the player even if a domain UI is closed.
- Keepalive is `{"t":"ping"}` after 50 s of silence, exactly the string the relay registers for its hibernation auto-response.
- Full-character cap uses person.gd's own `lod_distance` per player (0 = crowd) plus raising the shared `max_near` to 30 (12 phones) while players are present; the person budget is shared with NPCs (anim agent's file), so NPCs near the camera share those 30.
- Emote names are not restricted to a list (lower-case letters, digits, `_`, 16 chars); person.gd maps unknown names to a wave.
- Two test clients on one machine share user://, so `--acct-store=NAME` keeps their accounts apart.
- wrangler dev for my tests runs on ports 8790-8792 with its own `--persist-to` folder, never 8787 or `relay/.wrangler` state the relay agent uses.

### Phase 0 animation

- **Baked our own 11-bone tracks offline** (BoneMap + SkeletonProfileHumanoid in a tool script) instead of a
  humanoid Skeleton3D per person. Why:
  - Our people are procedural meshes skinned to 11 bones, and the crowd is drawn from a baked bone texture.
  - A 50+-bone humanoid skeleton per person would mean new meshes and a new crowd shader, and it would cost more
    CPU per skeleton, which is already the measured bottleneck (about 0.5 ms each).
  - Baking keeps player, NPCs, roommates, remote players and crowds all on the same clips.
- **A cheap layered controller in person.gd instead of AnimationTree.** Why:
  - We need clip legs with procedural arms, gestures and props, foot IK and crowd baking from the same data.
    An AnimationTree per person would still need all of that as custom code, and it costs more per instance.
  - Only 8 people have skeletons; the rest are baked.
- **Loaded with `ResourceLoader.load_threaded_request` on first use, but shipped inside the pck, not fetched
  separately after the title.** Why: 128 KB (0.5% of the 25 MB budget) doesn't justify an HTTP side-load, and
  loading is threaded with a procedural fallback, so it never blocks the title or first play.
- **Foot slide is fixed with foot locking (IK) on top of speed matching.** Why: speed-matched clips alone give
  about 2–3 cm, which is borderline. With locking the slide is 0–1.2 cm, and turning and stopping are covered too.
- **Jog is baked but not in the blend chain.** Why: Mixamo Jogging (1.93 m/s) is almost the same speed as Walking
  (1.82 m/s), so it adds nothing between walk and run.
- **The player's sprint (6.5 m/s) plays Unarmed Run Forward at 2.3× speed.** Why: it is the only run clip on
  this Mac (2.13 m per cycle). The feet stay planted, but the cadence is fast. A faster run clip would fix it; it
  is on the download list.
- **Standing Arguing is used as the standing `talk`, damped to 55%.** Why: it is gesturing, not aggressive.
  Damping makes it a calmer conversation.
- **Smoking, fighting, kicking, boxing, zombie, pistol, cover, drunk, hit and fall clips are not used.**
  Why: the brief and the lead said not to use them.
- **Seated clips are shifted to the old pelvis height (-0.40 m).** Why: the seats in the existing interiors were
  placed for that height.
- **The dances, yawn, sleep, Sad Idle and Warming Up are clips (4 Dec 2026); the wave, jump, fall and land stay
  hand-made (procedural)**, marked "needs a Mixamo download". Why: Mixamo's Waving Gesture is a low two-handed
  waist gesture that does not read as a wave on our people, and there is no jump, fall or land file on this Mac
  (checked again 4 Dec 2026, ~/Downloads, ~/Documents and assets/anim_src: only Jump Attack, a fighting move,
  and Floating). The hand-made ones (`scripts/people/anim.gd` `emote_pose` "wave", `air_pose`;
  `person.gd` `_additive` landing):
  - Wave: the right elbow above the shoulder, the forearm swinging side to side about 3 times (1.45 Hz) over
    2.6 s, eased in and out, the body leaning a little away from the arm and the head tilting toward it.
  - Jump: a takeoff crouch (knees bent, leaning in, arms back) that springs open in the first 0.17 s, arms swung
    up over the head going up, knees tucked at the top, legs reaching down and arms out to the sides coming
    down, then a landing squash (down in 0.07 s, knees bent, leaning in, arms forward, a slow rise with a small
    stretch; deeper for harder landings). The crouch shows after the feet have left the ground, because the
    player jumps on the key press (player.gd, not the animation's file); a real anticipation would need the
    jump delayed by ~0.1 s.
- **Far people emote (4 Dec 2026)**: the crowd texture has emote rows after the 20 base animations: dance1
  (112 frames), dance2 (128), dance3 (32), wave (40), yawn (80), Sad Idle (32), Warming Up (64), each covering
  its clip's length (~15 frames a second for dances, ~10 for the slow idles). Why: remote players emote within
  the relay's 60 m, mostly beyond person.gd's 25 m full-character distance, and stood still there before.
  - Cost: 488 rows × 33 RGBA float texels = 251 KB of texture memory (the whole texture 581 KB, was 338 KB),
    nothing in the download (baked at start, then re-baked from the clips: 16 → 27 ms once). Rows stay under
    2048, so the row index is exact in half-float instance data.
  - Per frame: an emote is a negative `row` (one dictionary read for both), its start and end on the crowd's own
    clock, so nothing is written per person per frame. Bench (300 crowd people, headless, 1200 frames, 5 runs
    alternating with the previous crowd_mm.gd): 470–534 µs before, 481–534 µs after, within the noise.
  - A far person.gd sends its emote to the crowd when it starts or stops and keeps its clock running, so it ends
    on time and stops when the person walks off. No blend in the crowd (it switches rows).
  - Standing idle crowd people now and then (every 25–70 s each) sigh (Sad Idle), stretch (Warming Up) or yawn
    by themselves (`variety`, looked at 4 times a second). Why: the near NPCs already did; far ones stood still.
  - Shots: `shots/anim_2026-12-04/` (wave sheet, far dancers at 45 m through a long lens, jump arc strobe),
    from `tools/anim/tour_emotes.gd -- --only=wave_near|far|jump --out=shots/anim_2026-12-04`.

### People animation: Mixamo clips on the 22-bone rig (clip phase, 4 Dec 2026)

Replaces the Phase 0 notes above where they differ (the 11-bone tracks, the jog not in the chain, the sprint at
2.3x, the hand-made wave and jump). Code: `tools/anim/bake.gd` (bake), `scripts/people/clips.gd` (decode, crowd
rows), `scripts/people/person.gd` (controller and foot IK), `scripts/people/rig.gd` (`leg_ik`, `lift_soles`).

- **Clips** (41 in `assets/anim/clips.res`, **465,788 bytes**, 458 KB brotli: the whole animation download; it
  ships in index.pck): walk = Unarmed Walk Forward, jog = Jogging, run (sprint) = Running (2), Walking While
  Texting, Catwalk Walk Forward (12% of NPCs), Start / Stop Walking, Left / Right Turn 90, Jump, Falling Idle,
  Falling To Landing, Standing Idle, Texting While Standing, Box Idle (tray), Button Pushing, Opening Door Inwards,
  Open Door Outwards, Sitting Idle, Sitting, Seated Idle, Typing, Writing, Asking Question, Stand To Sit, Sit To
  Stand, Waving, the three dances, Yawn, Laying Sleeping, Sad Idle, Warming Up, Ascending Stairs (upper body
  only). Kept from before, converted to 22 bones at bake: talk, look, lean, phone_call (feet lifted onto the
  floor, 1.6–2.6 cm); sit_talk and get_up unchanged. Per clip 3–32 KB (dances and the long talking idles largest).
- **Travel stripped at bake**, speed and stride measured from the stance foot: walk 1.29 m a cycle, jog 1.26,
  sprint 3.85 m (Running (2) moves 6.1 m/s). Played by distance: walk at 1.4 m/s = 130 steps a minute, 3.5 m/s =
  202, 6.5 m/s = 203. Blend weights by measured ground speed: move 0.05–0.5 m/s, jog 1.7–2.4, sprint 2.0–6.0.
- **Seated clips** keep the Hips 0.40 m down (the seats were placed for it); Seated Idle, Writing and Asking
  Question put a foot up to 4.9 cm through the floor (Mixamo's chair is lower): lifted at bake with the leg IK.
- **Descending Stairs is not used**: Mixamo's in-place version keeps both feet on one level while the Hips sink
  0.48 m (a squat). **Ascending Stairs' legs are not used**: it climbs 43 degrees with 23 cm risers (ours 17 / 28
  cm), so its feet land between our treads. On stairs the walk's legs are warped to whole treads a step, with the
  foot IK on the treads, and going up Ascending Stairs' upper body is laid over them.
- **Foot IK and the stair layers (with the interiors agent)**: the body slides on the invisible ramp (layer 64);
  the IK rays use 1|4|16|128 (floors and the drawn treads, never 64). A landing foot that would straddle a nosing is
  moved onto one tread; the Hips drop to the lower foot; a planted foot rests on its tread; a foot out of the leg's
  reach (or pulled more than 30 cm, when the body starts or stops at once) leaves with a short lifted step instead
  of jumping or sliding. The knee bends about the thigh's own hinge axis, so it never folds backward.
- **Props**: the tray is placed between Box Idle's hands and the laptop under Typing's hands (carried by the
  Hips, so typing does not move it).
- **Clips still needed from Mixamo** (download FBX Without Skin, 30 fps): talking idles (standing and seated, to
  replace the old talk and sit_talk), eating (seated, with a fork), a sleeping idle that breathes (Laying Sleeping
  is 1.7 s), a tray carry walk (Box Idle's arms over the walk stand in), and a stairs pair at about 30 degrees.
- **Owner's choices to confirm**: the player walks at 2.3 m/s (player.gd `WALK`), not the 1.4 m/s of the brief,
  so the player's walk is already a brisk jog blend; NPCs walk at 1.4.
- **Sprint speed read right** (4 Dec): avatar.gd counted any move over 6.0 m/s as a teleport (below the 6.5 m/s
  sprint, so a sprint read as standing). Now `avatar.gd move_speed` drops only a move faster than 16 m/s or longer
  than 1.5 m in a frame (above the 11 m/s bike sprint), and other players (net.gd) take their speed from
  `avatar.gd snap_speed`: the snapshot buffer with teleport steps (over 16 m/s) left out, so a tour or elevator
  hop no longer reads as a second of sprinting either. test_anim.gd checks walk, sprint and bike sprint at 30, 60
  and 144 fps, jittered snapshots, and teleports standing and mid-sprint.
- **Stairs, head of a flight** (4 Dec): a foot landing straddling a nosing is moved onto one tread on every
  landing (it was only once `_stair` > 0.2, so not on the first step down), and a planted foot out of the leg's
  reach is released on stairs or with a foot on another level (it was only once well onto a flight): going down
  the Lofts flight a planted foot hovered 7.4 cm over its tread at the top; now 0.7 cm. No collider was wrong.

### Phase 2 housing

- **Monthly CSU rent is the semester rate ÷ 4, without winter break.** A 15-week semester holds 4 rent months of 4 college weeks, and the game's semester has no winter break. Over a semester it charges exactly CSU's semester rate (checked in the flow test).
- **Off-campus listings are priced per unit and split evenly at each due date** (floor of rent ÷ n; the first (rent mod n) occupants in move-in order pay one cent more). This was the brief's rule; the shares always add up to the rent. *Superseded the next morning: rent is by the bed (rent ÷ beds), see the lead's decisions above.*
- **CSU halls are priced per bed.** That is how CSU bills (per person).
- **Off-campus beds are 2 per bedroom, at most 4; a studio is 1.** Otherwise most off-campus listings were unaffordable with $2,000, and real student leases commonly allow 2 per bedroom.
- **Off-campus deposits are one month's rent divided by the beds (approximate).** None of these buildings publishes a deposit, and one month is common practice. The Ohio deposit law (ORC 5321.16) is cited for the return rules.
- **One built "model unit" per listing.** Every unit number of that listing leads to it, and housing.gd shows your number on its door. Building hundreds of units would blow the download budget, and the brief asks for one real unit type per building.
- **Only the ground floor and floor 2 are built**, joined by stairs. Elevators are drawn closed with the building's floor range. This keeps the chunks small (under 80 KB each); the zone texts say so.
- **Unit doors stand open; the keys are the lease**, so there is no lock mechanic in the CSU and off-campus buildings. The exception is the Lofts, where lofts.gd's doors are shut and leaves, so a key prompt passes you through.
- **Signing happens only at an office or desk.** The CSU halls are signed at Residence Life (EC 198); off campus, at the leasing desk or the street door. The listings can still be read anywhere. This fits the brief's flow. The street-door fallback keeps signing possible even where the baked interior collision pass has not run.
- **The Euclid Commons entrance is 9 m from the sign's door.** EC's wings are about 12 m wide, and the core (lobby, stair, Residence Life) and a 4-bedroom unit only fit there. The bake searches the outline for the nearest wall where everything fits.
- **The Langston is built mirrored** (stair on the east), because the wall at its pin is 4.8 m from the corner.
- **Fenn Tower has no place pin.** The bake runs places.gd's own door rule on a pin on its Euclid Ave wall, and an integration request below adds the pin.
- **The Lofts units are k02 on floors 4 to 8**, behind lofts.gd's shut doors on the upper corridors. Floor 3, the floor with 301, is left alone.
- **The late fee is applied once per overdue period, not per day.** This follows the Ohio court guidance on reasonable late fees cited in research.
- **Unpaid rent beyond the deposit is written off at eviction**, not kept as a debt. A debt would lock a player out of housing, and so out of classes and jobs, forever.
- **Group ids are `grp-<code>`, where the code is 6 characters (FNV-1a of the player id and time).** This keeps the rules deterministic and identical in GDScript and JS.
- **The onboarding is skipped in test runs unless `--onboarding` is given.** That keeps other agents' tours unchanged.

### Phase 3 jobs

- **The playable task stands for the whole shift.** A paid 4 h shift is 34 real minutes of college time, so the task takes at least 62 real seconds and at most 150 s (300 s for walking tasks), and pays the scheduled hours. Asking players to stand at a counter for 34 real minutes is not playable.
- **Shifts are weekly college-time slots the player picks when applying, and each one recurs every real day.** A player who picks times they are online can keep the job, even though missed shifts get them fired. *Changed 4 Dec 2026 (review): the slots are optional commitments; drop-in shifts at any time pay the same (see the lead's decisions above).*
- **Opening hours bind the slot times, but not the real clock.** Every slot lies inside the place's real opening hours on that weekday (checked by `run_cases.mjs`). The shift itself runs in college time, so it can fall at a real hour when the building is shut. Clocking in only needs the player within 22 m of the place, so it works from the door. Staff entrances were out of scope.
- **(Replaced 4 Dec 2026 by the owner's 40 h limit for everyone, above.)** **The CSU 20 h/week cap applies to all students' on-campus jobs** (S2), not only to F-1 students. Semesters follow each other with no break in college time, so the cap always applies. "Full-time in breaks" never comes up and is not built.
- **Tips depend on the task score.** The score is a whole percentage, `(done - errors / 2) / target`. Tips are paid on the tipped job only, capped at 2 × target done. The Ohio make-up to the minimum wage is always paid. Counter jobs get no tips, because Ohio's tipped-employee rule concerns servers (S3/S4).
- **A shift left open (window closed, browser gone) is paid the wage only and is not counted as missed.** The player was clocked in.
- **Living costs live in `jobs.tick`, starting from the lease.** Books are charged once per semester, the phone monthly, and food weekly by plan. Unpaid bills become `owed` instead of negative money, so the housing rules never see a negative balance.
- **RA reward.** The owner's brief asks for reduced or free rent. The research (S19, around 2023) says CSU now pays RAs $13.60/h with a free meal plan and bills the room. I implemented a monthly housing credit (labelled approximate) plus free meals (S19). The credit is paid by the jobs rules, so the housing rules stay untouched.
- **School data is read as written by the school agent's rules.** The GPA is `school.qp10 / (10 × att_cr)` and completed semesters are the distinct `school.hist` semesters with a grade other than W. `school.gpa` and `school.semesters_done` are also accepted.
- **(Replaced 4 Dec 2026: origin changes nothing; anyone may apply.)** **Origin "" cannot apply** ("choose domestic or international first"). Origin is set by housing onboarding.
- **Restaurant interiors are generic and labelled no reference.** The room goes behind the storefront wall nearest the place's sign point, at most 9 × 10 m. Pizza Hut and YumVillage are limited to 7.2 m wide because their signs are 8 m apart. The menu boards list generic dishes, not the real menus.
- **Keys:** F (job prompt), O (jobs panel; J was taken by school), L (budget), B (call bike).
- **On-campus counters use the existing interiors.** The Student Center hall, the library help desk and the Berkman Hall door are used as they are. Berkman rooms 112, 115 and 233 are not built, so those jobs start at Berkman's street door. The Rec Center desk uses the building's centre with a 22 m radius (approximate).
- **The tour adds a slot for the demo.** If no Subway slot is open at the real current time, the tour adds one weekly slot starting this college hour to the in-memory data. This is marked in its header and log.

### Phase 4 school

- **College time.**
  - The timetable's days and times are college days and hours. Why: the brief says classes run on college time;
    keeping CSU's real pattern (MWF 9:10) inside each college week keeps the data true.
  - "Missed" still counts only while you were playing. Why: a college day is 3.4 real hours, so counting every
    unplayed meeting would fail anyone who sleeps. The client reports misses; this is honour-based.
  - The SGA senate is a weekly game meeting on college Mondays at 7 pm. Why: CSU's real Fall 2026 dates no longer
    map onto college weeks.
  - Skip to class was removed. Why: the server keeps real time.
- **Exams.**
  - Quizzes in weeks 3, 6, 10 and 13, the midterm in week 8, the final in week 15. Any day of that week, once,
    with a real-time limit. Why: one college week is one real day, so a player who comes once a day can take them.
  - Exams are generated on demand from templates rather than stored. Why: download size. Storing them would have
    been 5,370 papers per semester; deterministic generation plus a 168-row cross-language fixture gives the same
    guarantee.
  - The server makes the paper and scores it; the client sends only answers. The key is derivable from the public
    bank (like a public question bank). Why: offline play needs the same files. Adding a server-only salt to the
    choice order would hide it online (see Not done). *Done 4 Dec 2026: `EXAM_SECRET` and `school.paper`, see the
    lead's decisions.*
- **Grades and standing.**
  - The grade weights 15/10/15/25/35. Why: they keep the old game's attendance:homework 60:40 and its old grade
    numbers while no exam is taken (the old tests still pass), and the exams carry 75 % as in a typical syllabus.
  - Grades at the end count missing exams and homework as 0. In-progress grades count only what has happened.
  - D earns undergraduate credit, and C is the lowest passing graduate grade. Why: CSU's grade pages (C7, C8); no
    page opened says otherwise.
  - Probation is CSU's "academic notice", and suspension (2 semesters) is checked after every semester. Why: CSU's
    rule (C9); the game has no spring term label.
  - Every attempt counts in the GPA, and passed courses are not retaken. Why: simple, and CSU's repeat policy was
    not checked.
- **Credits.**
  - Credits are estimated from minutes where not verified, and labelled. Why: `data/courses.json` has no credit
    hours. The brief allowed a typical 3; the estimate is closer (MTH 181's estimate matches CSU's 4).
  - Master's needs 30, CIS 32; PhD needs 90. Why: CSU program pages (C3–C6); no CSU-wide master's minimum was
    found.
  - The PhD research block gives 9 credits a semester. Why: CSU PhDs include at least 30 dissertation credits (C5),
    and a 2-course PhD timetable could never reach 90 otherwise.
  - A degree resets the credit record for the next level, and the graduate GPA is separate. Why: as at CSU.
- **Enrolment and saves.**
  - The server enrolls by code and section (and start time). Why: sections in `courses.json` can meet twice
    (MTH 181 lecture and recitation); only the picked meeting is enrolled. The second meeting is not attended.
  - Re-enrolment in the same semester is allowed; a dropped course that had work gets a W. Why: the old "change"
    button still works.
  - Old v2 counts are imported once and clamped. Why: keep old progress without letting a save edit grant credits.
    *4 Dec 2026 (review finding 8):* also clamped to the class meetings held so far this semester (attendance) and
    to the meetings attended (homework), since the server cannot check them.
- **Commencement.**
  - Walking needs earned + in-progress credits, and the degree comes at the end of the semester. Why: CSU holds
    commencement before final grades post.
  - Commencement is on Saturday of week 15 from 12:30 pm. Why: the date and times of CSU's Fall 2026 ceremony (C11).
  - Doctoral graduates walk in the same arena. Why: one venue to build; CSU uses Waetjen Auditorium (noted).
  - The Wolstein Center is entered by a button. Why: the exterior shell's collision is not mine to cut (see
    Integration requests).
  - NPC people at the ceremony are simple capsule figures in MultiMeshes. Why: 1,900 figures at 2 draw calls;
    the anim agent's animated people would be heavier.
  - The announcer and every name read are fictional. Why: owner rule.
