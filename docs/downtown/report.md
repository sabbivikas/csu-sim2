# Downtown extension: report

Branch `downtown`. The world of the Cleveland State University Simulator, extended from campus west to Public Square
and Tower City and north to the Lake Erie shoreline. One section per stage, written when that stage ended.
Sources and dates: `research/downtown-2026-12-04.md` (and the `research/downtown-2026-12-04-*.md` files it names).

Nothing here was pushed to `main`, published or deployed.

## Shared files touched (all stages)

Everything else lives in `tools/downtown/`, `scripts/downtown/`, `data/downtown/`, `research/downtown-*.md`,
`docs/downtown/`, and the generated `world/chunks/dt_*.scn`, `world/manifest_parts/downtown.json` and
`world/meshes/dt_*.res`.

| File | Change (each marked "downtown" in the file) | Why |
| --- | --- | --- |
| `tools/build_world.gd` | `_init()` now calls a new `_bake()` that holds the old body, unchanged | so `tools/downtown/build_downtown.gd` can extend the campus bake and reuse its wall, roof and mesh code |
| `tools/outdoor/streets.gd` | `const REACH` became `var REACH` | the downtown bake lifts the campus module's 760 m limit; the campus value is unchanged |
| `scripts/world/manifest.gd` | one line: a manifest part's `names` are appended to the manifest's | named buildings outside the campus map (the place label in the HUD) |
| `scripts/features/downtown.gd` | new file, 20 lines | the feature loader's hook: loads `scripts/downtown/downtown.gd` only if the downtown manifest part exists |
| `world/materials/*`, `world/meshes/*` (not `dt_*`) | none: the campus street module re-saves its shared materials when the downtown bake reuses it, so the downtown bake puts back the exact bytes of every shared file it did not create | a rebake of downtown must not change campus files |
| `export_presets.cfg` | `data/downtown/*, docs/downtown/*` added to both presets' `exclude_filter` | keeps the bake-time map data and these documents out of the first download |

Not changed, though the full pipeline needs it: `tools/export_web.sh` runs the campus bake, which empties
`world/chunks`; after it, run `godot --headless --path . --script res://tools/downtown/build_downtown.gd` (or use
`tools/downtown/export_web.sh`, which exports without rebaking campus). Adding that one line to `tools/export_web.sh`
is left for the merge, so this branch does not collide with the main build's edits to that script.

## Stage 1: the map

**Done.** The map now runs west to West 10th Street (x = -2400 m) and north past Voinovich Park and Burke Lakefront
Airport's terminal to the lake (z = -1490 m), joined to the campus map with no doubles: anything the campus map
already draws is left to it.

### What was built

| | Count | Source | Label |
| --- | --- | --- | --- |
| Buildings (outlines and 3D parts) | 452 (49 are parts of 11 buildings mapped in 3D: Terminal Tower, Key Tower, 200 Public Square, the Rock Hall, the Science Center and others) | OpenStreetMap, 4 Dec 2026 | positions and outlines **verified as mapped** |
| Heights | 72 from an OSM height, 128 from OSM levels, 16 from a source viewed this session (`data/downtown/height_refs.json`), 236 guessed from footprint size | OSM; `research/downtown-2026-12-04-heights.md` | height tag **verified as mapped**; levels and sourced storey counts **approximate**; guesses **no reference** |
| Named buildings | 161 (the HUD shows the name when you stand at one) | OSM names, real and current as mapped | **verified as mapped** |
| Walls and windows | every building: a seeded wall family and window grid, as on campus; OSM colour and roof-shape tags where mapped | by rule | **no reference** (stage 2 replaces the landmarks) |
| Streets and paths | 1,897 ways: 817 streets and service roads with kerbs, lane lines and names, 1,080 walks | OSM | **verified as mapped**; widths from lanes, **approximate** |
| Junctions | 747, 72 with signals; 934 crossings; 38 transit stops | OSM | signals **verified as mapped** (a junction is signalised if a mapped signal is within 28 m) |
| Ground | 224 areas: lawns, woods, plazas, parking, pitches, piers, breakwater rock, harbour water | OSM | **verified as mapped** |
| Rail | 132 lines of track as ballast strips (RTA Red Line and Waterfront Line, the lakefront freight line); tunnels left out | OSM | **verified as mapped**; flat at street level, **approximate** |
| Shoreline | 697 points of Lake Erie's edge (kept for stage 3's water) | OSM relation 4039900 | **verified as mapped** |
| Trees | 2,640: 267 mapped, the rest by rule in parks and along streets, thinned to at most 80 within any 150 m | OSM; rule | mapped **verified**; the rest **no reference** |
| Street lamps | 565: 31 mapped, 534 by rule | OSM; rule | rule-placed **no reference** |
| Distant city | every downtown building again in one always-loaded mesh (9,794 triangles), so the skyline shows from campus | the same data | same as the buildings |

The 15 plain skyline boxes the campus build drew on the horizon are hidden (`scripts/downtown/downtown.gd`): each is
now a real building in the map.

### The check: walk from campus to Public Square and to the lake

`tools/downtown/walk_test.gd` drives the player along routes found on the mapped streets and paths
(`tools/downtown/route.py`; routes stay outdoors: a mapped path that passes through a building footprint is not used).
It fails on any fall to the safety net, any hole in the ground under the player, feet off the ground, or being
blocked for more than 6 s.

| Route | Distance | Result |
| --- | --- | --- |
| Campus (Student Center) to Public Square, along Euclid | 1,708 m | PASS: falls 0, holes 0, blocked 0 |
| Public Square to the lake (Mall, East 9th, Rock Hall, Voinovich Park) | 2,688 m | PASS: falls 0, holes 0, blocked 0 |
| Campus to the lake, one walk | 4,400 m | PASS: falls 0, holes 0, blocked 0 |
| Gateway: Public Square, Tower City, East 4th, the ballpark and arena | 1,610 m | PASS: falls 0, holes 0, blocked 0 |
| Lakefront: Voinovich Park, the harbour, the Rock Hall, the stadium | 1,881 m | PASS: falls 0, holes 0, blocked 0 |

Found and fixed on the way: the first routes ran through the Rock Hall's plaza building and the Science Center
(OSM maps paths through them); the walker was stopped at the walls. Routes now keep to outdoor ways.

### Speed

Chrome, the real web export served locally, one fresh profile per view (`tools/downtown/fps.mjs`, the method of
`tools/perf/web_bench.mjs` with a throttled pass added): 1280x720 window at device pixel ratio 2 on this Mac,
4 Dec 2026 1 pm game time, settle 8 s, then 8 s of frames at full speed and 8 s with the CPU throttled 4x
(DevTools `Emulation.setCPUThrottlingRate`). Run of 4 Dec 2026, 23:31 to 23:39, nothing else of this project
running (load average about 5 from other desktop apps). Raw numbers: `docs/downtown/fps/stage1.json`.

**All 15 downtown views hold 60 fps. Throttled 4x, the slowest downtown view is 36 fps (Playhouse Square, which is
the campus map's own tile set); the campus spawn, for comparison, is 33.** Pass marks: 58 and 30.

| View | fps | worst frame ms | fps at 4x CPU | worst ms at 4x | draw calls | primitives | playable s |
| --- | --- | --- | --- | --- | --- | --- | --- |
| campus_spawn | 60.1 | 18.8 | 32.9 | 101 | 733 | 967434 | 5.68 |
| euclid_seam | 60.1 | 18.7 | 48.6 | 48.2 | 534 | 382788 | 4.58 |
| playhouse_square | 60.1 | 18.7 | 36.3 | 51.3 | 965 | 945677 | 5.99 |
| euclid_e9 | 60.1 | 18.8 | 48.1 | 52 | 468 | 259604 | 4.81 |
| east_4th | 60.1 | 18.7 | 51.5 | 35.2 | 487 | 540990 | 5.26 |
| public_square | 60.1 | 18.8 | 49.1 | 64.9 | 652 | 1561474 | 4.85 |
| public_square_north | 60.1 | 18.7 | 52.8 | 34.9 | 504 | 1194831 | 4.69 |
| tower_city | 60.1 | 18.7 | 48.2 | 35.3 | 661 | 1289360 | 4.95 |
| gateway | 60.1 | 18.7 | 53.6 | 35.1 | 449 | 530731 | 4.87 |
| mall | 60.1 | 18.5 | 50.6 | 49.9 | 570 | 1127048 | 4.79 |
| e9_lakefront | 60.1 | 18.7 | 46.9 | 35.3 | 669 | 876866 | 4.83 |
| rock_hall | 60.1 | 18.7 | 52.2 | 35 | 444 | 783838 | 5 |
| harbor | 60 | 18.8 | 59.1 | 35.3 | 264 | 345417 | 4.33 |
| voinovich | 60.1 | 18.7 | 59.4 | 35.2 | 193 | 226640 | 4.57 |
| stadium | 60.1 | 18.7 | 51.1 | 49.7 | 426 | 527004 | 5.03 |
| warehouse | 60.1 | 18.6 | 51.4 | 35 | 433 | 898000 | 5.06 |

- **First download: 9.13 MB brotli** (wasm 6.90, pck 2.16): unchanged by downtown, whose bake data is kept out of
  the pack. Budget 25 MB.
- **Streaming:** downtown is 175 chunks (174 tiles of 200 m and the distant city), 1.55 MB brotli in all, fetched by
  distance exactly as the campus tiles are. All streamed chunks together: 440 files, 17.63 MB.
- **Found and fixed:** the first measurement at Public Square showed 3.0 million triangles a frame. A census
  (`--census`) put 2.3 million of them in full-detail trees: the campus tree rule had planted about 390 trees
  within 150 m of the square. Rule-placed trees are now thinned to at most 80 within any 150 m (mapped trees all
  stay), and street trees are 16 to 24 m apart. Public Square is now 1.56 million.
- Tall towers already have simple distant models: beyond the streaming radius every building is drawn from the
  one distant-city mesh (9,794 triangles for all of downtown).

### Screenshots (4 Dec 2026, 1 pm game time; the game's own render, no photos)

| | |
| --- | --- |
| ![overview](img/s1_overview.jpg) From above East 9th and Prospect, looking north-west: the new map to the lake (tiles stream by distance, so the far ground is bare from this height) | ![Public Square](img/s1_public_square.jpg) Public Square, looking at Terminal Tower (OSM 3D parts, generic walls: stage 2 replaces it) |
| ![Euclid](img/s1_euclid_west.jpg) Euclid Avenue just west of the old map edge, looking towards Public Square | ![harbour](img/s1_harbor.jpg) North Coast Harbor from over Voinovich Park |
| ![from campus](img/s1_from_campus.jpg) From the campus spawn, looking west down Euclid | |

### Tests

`tools/test/all.sh`, 4 Dec 2026 23:40, on this branch rebased on `origin/main` (6f4f8a8): **all 24 tests pass**
(geo, clock, hours, college, economy rules, protocol, school x3, housing, furniture in 39 interiors, 177 stair
flights, jobs, economy semester, people, skin, player, animation, relay, and the JS rule suites). The script needs
GNU `timeout` as `gtimeout`, which this Mac does not have; a small stand-in on the PATH was used, the script itself
is unchanged. The downtown walk test above was run again on the final stage 1 bake (after the tree thinning and
the sourced heights): 5 routes, 0 failures.

### Known gaps after stage 1 (carried to later stages or to "what's left")

- Landmarks are OSM shapes with generic walls until stage 2.
- The lake is still the campus build's flat polygon until stage 3.
- Progressive Field and Rocket Arena sit inside the old campus map, which draws the ballpark as a pitch only and the
  arena as a plain box: stage 2 models them over the top.
- North Point Tower shares one OSM outline with its low neighbour, so it keeps a guessed height; the Tower City
  retail building and the Cleveland Public Library's main building are unnamed in OSM.
- Elevated roads (the Shoreway, the bridges over the tracks) are drawn flat at street level; the game's ground is flat.
- The in-game map (M) and minimap still show the campus map only.
- No grass tufts on downtown lawns (the campus grass mask covers campus only).
