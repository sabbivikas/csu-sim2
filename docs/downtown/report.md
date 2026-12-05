# Downtown extension: report

Branch `downtown`. The world of the Cleveland State University Simulator, extended from campus west to Public Square
and Tower City and north to the Lake Erie shoreline. One section per stage, written when that stage ended.
Sources and dates: `research/downtown-2026-12-04.md` (and the `research/downtown-2026-12-04-*.md` files it names).

Nothing here was pushed to `main`, published or deployed.

## Shared files touched (all stages)

Everything else lives in `tools/downtown/`, `scripts/downtown/`, `data/downtown/`, `research/downtown-*.md`,
`docs/downtown/`, and the generated `world/chunks/dt_*.scn`, `world/manifest_parts/downtown.json`,
`world/meshes/dt_*.res` and `world/materials/dt_paving.tres`.

| File | Change (each marked "downtown" in the file) | Why |
| --- | --- | --- |
| `tools/build_world.gd` | `_init()` now calls a new `_bake()` that holds the old body, unchanged | so `tools/downtown/build_downtown.gd` can extend the campus bake and reuse its wall, roof and mesh code |
| `tools/outdoor/streets.gd` | `const REACH` became `var REACH` | the downtown bake lifts the campus module's 760 m limit; the campus value is unchanged |
| `scripts/world/manifest.gd` | one line: a manifest part's `names` are appended to the manifest's | named buildings outside the campus map (the place label in the HUD) |
| `scripts/features/downtown.gd` | new file, 20 lines | the feature loader's hook: loads `scripts/downtown/downtown.gd` only if the downtown manifest part exists |
| `world/materials/*`, `world/meshes/*` (not `dt_*`) | none: the campus street module re-saves its shared materials when the downtown bake reuses it, so the downtown bake puts back the exact bytes of every shared file it did not create | a rebake of downtown must not change campus files |
| `shaders/facade.gdshader` | one line (stage 2): a wall whose vertex alpha is 0.75 lights no rooms at night | closed and vacant buildings stay dark (The Centennial, Landmark Office Towers, the Rockefeller Building, Erieview Tower); every other wall has alpha 1 and is unchanged |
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
- The in-game map (M) still shows the campus map only (the minimap follows the player downtown since stage 2: a streamed 2.4 km map image, `tools/downtown/build_map.gd`).
- No grass tufts on downtown lawns (the campus grass mask covers campus only).

## Stage 2: the landmarks

**Done.** Seventeen models built from photos (the sixteen asked for, counting Tower City with Terminal Tower and
the harbour with its two ships, plus the Society for Savings Building beside Key Tower), every one checked against a
real photo from the same spot. 43 more skyline buildings and the 14 fronts of East 4th Street carry their real wall
material and colour from a photo; ten buildings carry their current name where the map's is out of date.

How a landmark works: each is one streamed chunk (`world/chunks/dt_lm_<name>.scn`, loaded within 1 km), built by
`tools/downtown/landmarks/<name>.gd`. Up close the map's own shape for that building is left out; from further
away the building is drawn from the one distant-city mesh, so towers already have their simple distant model.
Photos were reference only: nothing from any photo is in the game, no Google imagery was used, signs are plain text,
no logos, no likenesses (statues and figures are dark massing).

### What was built

Labels are per feature in each research file (`research/downtown-2026-12-04-<name>.md`), with every source and the
date it was viewed. The short version:

| Landmark | Triangles | Verified from photos | Approximate | No reference |
| --- | --- | --- | --- | --- |
| Terminal Tower and the Tower City front | 4,164 | shaft, loggia, the whole crown sequence to the flagpole (708 ft spire, 771 ft tip), five-arch portico with bronze doors and clock, TOWER CITY CENTER on the frieze (photo of 2015; the name is current on the owner's site), crown lit at night | base block heights, window spacing, column counts; night colour (the real LEDs change nightly) | west link wall, roofs |
| Key Tower | 1,584 | stepped shaft on the turned grid, corner tiers with glass lanterns, red granite base, stainless pyramid, spire and red beacon (271 m apex, 289 m tip), lit crown | every tier height (±5 m), pyramid as five steps | setback roofs, three ground floors |
| 200 Public Square | 730 | bent slab stepping down to each end, glazed strips at the crease, dark slots at the top, glass atrium, pink-brown granite; "Huntington" and "CLIFFS" as plain text (photos of 2022 and 2025) | terrace and atrium heights, window spacing | the east face |
| Society for Savings Building (extra) | 744 | red sandstone, ten storeys, arched storeys, corner turrets, roof pyramid | storey heights, window pairing | north side, party wall |
| Soldiers' and Sailors' Monument | 10,486 | plan (esplanade, corner steps, the four bronze groups mid-side), granite and sandstone building with blue stained glass, banded column, figure at 38 m, globe lamps | every dimension; groups and figure are massing with no likeness | paving colour |
| Public Square | 8,060 | plaza paving, fountain oval with jets, the café pavilion (REBoL, open per a June 2026 news item), white kerbs and seat walls, hill seat steps, both statues (massing), pole lights, bus shelters | every dimension; the bollards and raised crossing on Superior (2024 works: news reports only) | bench and table positions |
| Old Stone Church | 4,222 | two-tower sandstone front, clock faces, slate spire with cross, copper roof on the west tower, three stained windows, east wall | every height (scaled from a 1965 survey photo; spire about 54 m, ±10%) | west and rear walls |
| The Arcade (outside only) | 2,649 | both street blocks from the HABS measured drawings: Euclid front with the square 1939 granite entrance and THE ARCADE in gold, Superior front with the round arch, brick middle with the long glass skylight | heights (±1 m), upper window grid | flanks against neighbours |
| Cleveland Public Library | 6,366 | Main Library (marble block, arched base, ten columns, name on the frieze, copper roof) and the Louis Stokes Wing (bronze glass oval drum, marble corner blocks, portal with the name) | storey heights, the oval's radii | the drum's foot on the garden side |
| Huntington Building, now The Centennial | 2,132 | L plan, three street fronts, giant columns on Euclid and East 9th, belts, cornice; friezes blank as in a June 2024 photo | intermediate heights, East 9th column count; **shown closed and dark at night**: the last bank branch left in December 2023 and the building is in a court sale (September 2026), but no source says outright that it is empty | rear walls, roof |
| East 4th Street | 10,621 | brick paving with its pale wavy line, 27 strings of bulbs, the two lit pylons, railings and basket posts, sign side and form for seven venues | every position (up to 6 m), patios, bollards | sign look for seven venues (name, side and order are sourced) |
| Progressive Field | 11,904 | white steel frame on a stone base, brick stair towers, upper deck and canopy, 19 light towers (61 m), scoreboard, left-field gate with footbridge, green seats and field | every other height, the plan inside the outline | walls forced by the old map box (see below) |
| Rocket Arena | 1,446 | glass wall along Huron, beige drum and white roof visor, precast walls, wine-red roof field; name current since February 2025 | all heights; where the letters sit (every photo found predates the rename) | roof plant, banner panels (left blank: the real ones show players) |
| Rock and Roll Hall of Fame | 1,485 | white tower, glass tent with white grid, drum on its column, cantilevered wing, **the 2026 expansion wing** (opened 22 Nov 2026 per two news reports), the new white-letter plaza sign | heights except the 49 m tower, the wedge roof, sign position | inside the tent (opaque backing), wedge roof colour |
| Great Lakes Science Center | 2,383 | white panel walls, bronze dome, glass atrium tower, terraces, roof pyramid frame, sign walls as plain text, solar row, **the wind turbine, parked** (not turning since 2019) | every height, window layout, turbine spot | west wall, walkway to the Mather |
| Huntington Bank Field | 5,123 | outline and field direction, upper decks on the long sides with white raking frames, orange seats, open south corners, scoreboards, glass and concrete base | every height but the 52 m top, bowl section, the name sign's place (no photo since the 2024 renaming) | two corners up close, base roofs |
| North Coast Harbor | 7,498 | Steamship William G. Mather (black hull, red deck, white cabins, black funnel), USS Cod (grey over black, sail "224"), the script sign reading "Cleveland!" (as in October 2026 photos) on its plinth, bollards and chain, lamp columns, the drawbridge to the mole | all ship dimensions, the sign's letter shapes and exact spot (±10 m), the bridge's sizes | the Mather's dock side |

**The skyline** (`data/downtown/building_refs.json`, `research/downtown-2026-12-04-skyline.md`): 43 of the most
prominent buildings now have the real wall family and colour, each from a Commons photo viewed (label
**approximate**: real material and colour, generic window grid), and 14 East 4th Street fronts are brick in the
street's real colours (west side red-brown, east side buff: **approximate**, assigned by position). Names
corrected from sources: Oswald Tower (was Ernst & Young Tower), AmTrust Financial Building (was KeyBank Center),
Huntington Convention Center of Cleveland (was Global Center for Health Innovation), The Beacon (on the 515 Garage),
Erieview Tower, Leader Building, Guardian Bank Building, Westin Cleveland, the Stokes United States Courthouse, the
Celebrezze Federal Building (OSM misspells it), IMG Center (unnamed in OSM). **Closed or vacant, shown so**: Landmark
Office Towers (vacant), Rockefeller Building (vacant), Erieview Tower (closed for conversion): each has its state in
its name on the HUD and no lit rooms at night. 19 of the top 69 buildings by size have no photo found and keep
generic walls: **no reference** (listed in the skyline research file).

### Side-by-side pairs

36 pairs: the game on the left, the real photo from about the same spot on the right. The photos are reference
only and stay on this Mac (`private/downtown/photos/<name>/pairN.*`, not in git); the joined pairs are in
`shots/downtown/pairs/` (not in git either). To remake them: `tools/downtown/shots.sh` retakes every game half
from the real bake at the cameras in `data/downtown/pairs.json` and joins them. Game time 4 Dec 2026 1 pm unless
noted; the default lens is 55°.

| Landmark | Pair | View | Game camera (x, y, z in metres) | Photo |
| --- | --- | --- | --- | --- |
| Terminal Tower | 1 | from the centre of Public Square at eye height | (-1547.7, 1.7, 316.2) looking at (-1559.3, 88.0, 462.7) | Wikimedia Commons, Cleveland Public Square (27867395276).jpg |
| Terminal Tower | 2 | the portico from the plaza in front, eye height | (-1557.5, 1.7, 401.7) looking at (-1557.5, 11.0, 439.8) | Wikimedia Commons, Terminal Tower (15852338004).jpg |
| Terminal Tower | 3 | the crown from the north-east (camera in the air: the photo is a ground telephoto) | (-1492.8, 150.0, 382.7) looking at (-1559.7, 182.0, 467.7) | Wikimedia Commons, Flanked terminal.jpg |
| East 4th Street | 1 | mid-street looking north | (-1246.9, 1.7, 378.9) looking at (-1259.75, 5, 318.2) | Wikimedia Commons, East 4th Street (48249910196).jpg |
| East 4th Street | 2 | from the north side of Euclid looking south at dusk | (-1263.2, 1.7, 296.5) looking at (-1247.6, 6, 377); 17:40 | Wikimedia Commons, East 4th St Long Exposure (15912146967).jpg |
| Cleveland Public Library | 1 | the Main Library's Superior Avenue front, eye height | (-1359, 1.7, 205) looking at (-1369, 15, 171) | Wikimedia Commons, July 2018 square-on front (see the research file) |
| Cleveland Public Library | 2 | the Main Library from the Mall, eye height | (-1507, 1.7, 109) looking at (-1406, 14, 144) | Wikimedia Commons, 2018 Mall view (see the research file) |
| Huntington Building (The Centennial) | 1 | the Euclid and East 9th corner, eye height (the photo is a taller frame) | (-975, 1.7, 272) looking at (-950, 30, 222) | Wikimedia Commons, June 2024 corner view (see the research file) |
| Huntington Building (The Centennial) | 2 | the Euclid colonnade, eye height | (-952, 1.7, 258) looking at (-928, 8.5, 228) | Wikimedia Commons, 2018 Euclid colonnade (see the research file) |
| Progressive Field | 1 | the home-plate entrance from across Ontario and Carnegie, eye height | (-816, 1.7, 928) looking at (-846, 20, 843) | Wikimedia Commons, 2021 home-plate set (see the research file) |
| Progressive Field | 2 | from the air to the north-west, as from the Terminal Tower deck (nearer and lower than the real deck) | (-1170, 115, 610) looking at (-850, 15, 735) | Wikimedia Commons, view from the Terminal Tower observation deck (see the research file) |
| Rocket Arena | 1 | from the air to the north-west, as from the Terminal Tower deck | (-1300, 130, 500) looking at (-1080, 10, 660) | Wikimedia Commons, view from the Terminal Tower observation deck, 2021 (see the research file) |
| Rocket Arena | 2 | the south-east corner at street level | (-1012, 1.7, 778) looking at (-1040, 17, 695) | Wikimedia Commons, south-east corner, 2022 (see the research file) |
| Soldiers' and Sailors' Monument | 1 | from the north corner steps, eye height | (-1473.2, 1.6, 307) looking at (-1478, 11, 330) | Wikimedia Commons, Warren LeMay, May 2023 (see the research file) |
| Soldiers' and Sailors' Monument | 2 | the north side straight on, eye height | (-1493.2, 1.6, 306.6) looking at (-1478, 10.5, 330) | Wikimedia Commons, Daderot, 2012 (see the research file) |
| Public Square | 1 | from above the Terminal Tower's north face, as from its observation deck | (-1556, 215, 436) looking at (-1535, 0, 312) | Wikimedia Commons, Cards84664, November 2022 (see the research file) |
| Public Square | 2 | the fountain from above, as from the deck | (-1538, 55, 392) looking at (-1522, 0, 341) | Wikimedia Commons, Erik Drost, June 2021 (see the research file) |
| Huntington Bank Field | 1 | the south side square-on (camera lifted to 20 m: the real viewpoint is on raised ground, the game is flat) | (-1848, 20, -116) looking at (-2032, 24, -390) | Wikimedia Commons / Erik Drost, 2021 (see the research file) |
| Huntington Bank Field | 2 | from the south-east | (-1682, 25, -228) looking at (-1990, 22, -370) | Wikimedia Commons / Erik Drost, 2016 panorama (see the research file) |
| North Coast Harbor | 1 | the script sign at Voinovich Park, eye height | (-1819.9, 1.55, -819.4) looking at (-1813.6, 1.25, -810.0) | Erik Drost (Flickr, CC BY), 1 October 2026 (see the research file) |
| North Coast Harbor | 2 | the Steamship William G. Mather from astern | (-1957.7, 12, -902.7) looking at (-1932.1, 6, -786.7) | see the research file |
| Rock and Roll Hall of Fame | 1 | from the plaza, eye height | (-1596, 1.7, -628) looking at (-1690, 16, -650); lens 75° | news photo, November 2026 (copyrighted, reference only; see the research file) |
| Rock and Roll Hall of Fame | 2 | the back, from the harbour walk to the south-west (camera over the water: the real walk is lower) | (-1757, 1.7, -603) looking at (-1708, 23, -652); lens 62° | Wikimedia Commons, 2004 (see the research file) |
| Great Lakes Science Center | 1 | the south side with the turbine and dome (a telephoto from a raised spot) | (-1748, 15, -270) looking at (-1793, 15, -540); lens 21.5° | Wikimedia Commons, 2015 (see the research file) |
| Great Lakes Science Center | 2 | the harbour side with the atrium tower (camera over the water, as from the far quay) | (-1805, 1.7, -650) looking at (-1803, 10, -560); lens 50° | Wikimedia Commons, 2015 (see the research file) |
| Key Tower | 1 | from the Terminal Tower observation deck | (-1560, 163, 455) looking at (-1554, 150, 160) | Wikimedia Commons, Key Tower 2022.png (Cards84664) |
| Key Tower | 2 | from Public Square, eye height | (-1575, 1.7, 335) looking at (-1554, 135, 160) | Wikimedia Commons (see the research file) |
| 200 Public Square | 1 | from the Terminal Tower observation deck | (-1560, 163, 455) looking at (-1375, 90, 270) | Wikimedia Commons, 200 Public Square 2022.png |
| 200 Public Square | 2 | from the west side of Public Square, eye height | (-1640, 1.7, 300) looking at (-1380, 110, 275) | Wikimedia Commons, 200 Public Square.jpg (2011) |
| Society for Savings Building | 1 | the Public Square front, eye height | (-1552, 1.7, 292) looking at (-1578, 30, 212) | Wikimedia Commons, Warren LeMay 2018 (CC0) |
| Society for Savings Building | 2 | from the west across the square, eye height | (-1650, 1.7, 285) looking at (-1585, 28, 198) | Wikimedia Commons, Society for Savings Building - Cleveland.jpg (2019) |
| Old Stone Church | 1 | the front from inside Public Square, eye height | (-1592, 1.7, 296) looking at (-1621, 24, 243) | Wikimedia Commons, Upstateherd 2019 (CC BY-SA 4.0) |
| Old Stone Church | 2 | from the south-east across Ontario, eye height | (-1578, 1.7, 256) looking at (-1621, 22, 238) | Wikimedia Commons, Pousson 2010 (CC BY-SA 2.0) |
| The Arcade | 1 | the Euclid front from across Euclid, eye height | (-1260.2, 1.7, 313.9) looking at (-1257, 21, 287) | Wikimedia Commons, Daderot 2012 (CC0) |
| The Arcade | 2 | the Superior front from the west, eye height | (-1375, 1.7, 190) looking at (-1316, 20, 186) | Wikimedia Commons, Cards84664 2022 (CC BY-SA 4.0) |
| The Arcade | 3 | the skylight from the air, as from the Terminal Tower | (-1400, 120, 370) looking at (-1268, 12, 262) | Wikimedia Commons, Erik Drost 2015 (CC BY 2.0) |

What the pairs showed, and what was done about it:

- The first full bake put Terminal Tower where one of the Public Square cameras stood (the real photo is taken from
  its deck): the camera now stands just outside the tower's north face.
- The Arcade's Euclid pair shows a tall tower to its east that the 2012 photo does not: The Beacon (2019), correct
  for 2026.
- From more than 17 m up, the map's grey footway showed through East 4th's brick paving. Landmark paving is now
  drawn with the ground shader as the top ground layer, so it covers the map's walks at any distance and takes snow
  and puddles like the rest of the ground.
- Rule-placed trees stood on Public Square's paving and the map's lamps doubled the monument's own: landmarks can
  now keep rule-placed trees and lamps off their ground (`tools/downtown/landmarks/index.json`). Mapped trees stay.
- A pure blue block beside the square was the Sherwin-Williams pavilion with OSM's colour tag "blue": named colours
  from the map are now softened, and a colour from a photo beats the map's tag (Erieview Tower is dark green, not
  the tag's black).

### Walk check after the landmarks

All five routes of `tools/downtown/walk_test.gd` pass on the final stage 2 bake (falls 0, holes 0, blocked 0):
campus to Public Square 1,708 m, Public Square to the lake 2,689 m, campus to the lake 4,398 m, Gateway 1,610 m,
lakefront 1,881 m. The first run after the landmarks went in failed three: the harbour's script sign, a lamp and the
chain stood on the mapped promenade, and an East 4th pylon stood on the Prospect pavement. Those now stand clear of
the mapped walks (the sign 1 m in from the water, with the promenade passing behind it as in the photos). The test
itself now waits for the start tile's ground before it lets the player go (a start in Public Square fell through
while the landmark chunks were still streaming in: a test start, not a place a player can reach unloaded).

### Speed

Same method as stage 1 (`tools/downtown/fps.mjs`: Chrome, the real web export served locally, 1280x720 at device
pixel ratio 2, 8 s of frames at full speed and 8 s with the CPU throttled 4x), 5 Dec 2026 01:18 to 01:31, on the
final stage 2 bake. Three landmark views were added (the ballpark, the Science Center, Superior Avenue at the
library): 19 views. Raw numbers: `docs/downtown/fps/stage2.json`, re-runs in `stage2_reruns.json`.

**All 18 downtown views hold 60 fps with every landmark in place; throttled 4x the slowest is 33 fps (Playhouse
Square, the campus map's own tiles) and the slowest new-map view is 44 (Tower City).** Pass marks: 58 and 30.

| View | fps | worst frame ms | fps at 4x CPU | worst ms at 4x | draw calls | primitives | playable s |
| --- | --- | --- | --- | --- | --- | --- | --- |
| campus_spawn (runs: 60 / 22.7, 57.4 / 32.4, 55.6 / 40.2) | 57.4 | 35.3 | 32.4 | 83.3 | 730 | 955242 | 5.88 |
| euclid_seam | 60.1 | 17.7 | 48.2 | 49.9 | 557 | 431248 | 7.62 |
| playhouse_square (runs: 57.1 / 33, 59.9 / 33.1) | 59.9 | 33.4 | 33.1 | 66.9 | 965 | 948617 | 6.64 |
| euclid_e9 (runs: 59.8 / 52, 60.1 / 51.1) | 60.1 | 17.7 | 51.1 | 49.5 | 493 | 320557 | 5.77 |
| east_4th | 60.1 | 17.7 | 51.7 | 50.8 | 598 | 662837 | 5.67 |
| public_square | 60.2 | 17.7 | 45.3 | 51 | 767 | 1698975 | 5.85 |
| public_square_north | 60.1 | 17.8 | 50.2 | 49.7 | 559 | 1286772 | 5.75 |
| tower_city | 60.1 | 17.7 | 44.2 | 34.4 | 788 | 1436732 | 5.66 |
| gateway | 60.1 | 17.7 | 49.1 | 50.4 | 559 | 613071 | 5.69 |
| mall | 60.1 | 17.6 | 45.5 | 50.3 | 735 | 1283336 | 5.48 |
| e9_lakefront | 60.1 | 17.7 | 45.1 | 50 | 787 | 947345 | 5.62 |
| rock_hall | 60.1 | 17.7 | 47.7 | 50.3 | 559 | 877422 | 5.69 |
| harbor | 60.1 | 18.6 | 56.8 | 34.9 | 294 | 440883 | 5.57 |
| voinovich | 60 | 18.7 | 59.4 | 34.9 | 200 | 297168 | 5.37 |
| stadium | 60.1 | 18.7 | 50.7 | 49.5 | 531 | 615687 | 5.63 |
| warehouse | 60.1 | 18.6 | 55.3 | 49.1 | 436 | 941205 | 5.47 |
| progressive_field | 60.1 | 18.6 | 57 | 50.5 | 280 | 564616 | 4.88 |
| science_center | 60.1 | 18.6 | 48.6 | 49.8 | 568 | 736426 | 5.72 |
| superior_library | 60.1 | 18.8 | 45.9 | 50.7 | 648 | 646680 | 5.96 |

- The machine was not quiet for this run: the desktop app's own renderer was using two to three cores throughout
  (load average 4 to 7), and the first three views were measured while this report's images were being converted.
  Those three were measured again (the table shows the second run and lists every run). Playhouse Square and Euclid
  at East 9th came back to 60. **The campus spawn, which is the baseline and not a new area, read 60, 57 and 56 in
  three runs**: its content is unchanged since stage 1 (730 draw calls, 0.95 million triangles, no downtown chunk
  within range), so the difference is the machine, but it is under the 58 mark in two runs of three and should be
  measured again on a quiet machine (stage 6 does the full table again).
- **First download: 9.27 MB brotli** (wasm 6.90, pck 2.31). Budget 25 MB. The landmark modules are bake-time tools
  and are not in the pack.
- **Streaming:** the 17 landmark chunks add 1.14 MB brotli in all and the streamed downtown minimap 0.36 MB (downtown: 193 chunks, 3.00 MB; every streamed
  chunk together: 458 files, 19.08 MB). A landmark loads within 1 km and costs nothing before that.
- **Triangles:** the 17 models total 81,600 triangles (largest: Progressive Field 11,904, East 4th 10,621, the
  monument 10,486). Public Square with the square, the monument, three towers and the church in view draws 1.70
  million triangles a frame against 1.56 million before the landmarks; trees are still the largest share.
- Tall towers' distant models: beyond 1 km each landmark is drawn from the distant-city mesh (its mapped 3D parts,
  a few dozen triangles a tower), switching to the full model as its chunk streams in.

### Screenshots (the game's own render; 4 Dec 2026)

| | |
| --- | --- |
| ![Public Square](img/s2_square_eye.jpg) Public Square from Superior Avenue: Terminal Tower, the monument's lamps, the new shelters | ![night](img/s2_square_night.jpg) The same at 9 pm |
| ![from above](img/s2_square_above.jpg) Public Square from the Terminal Tower: lawn, fountain, café, monument, Old Stone Church, 200 Public Square's atrium | ![portico](img/s2_terminal_portico.jpg) Tower City's portico |
| ![Key Tower](img/s2_key_tower.jpg) Key Tower from the Terminal Tower deck, the lake behind | ![200 Public Square](img/s2_200ps.jpg) 200 Public Square across the square |
| ![church](img/s2_church.jpg) Old Stone Church | ![monument](img/s2_monument.jpg) Soldiers' and Sailors' Monument |
| ![Arcade](img/s2_arcade.jpg) The Arcade's Euclid front, The Beacon behind | ![library](img/s2_library.jpg) Cleveland Public Library, Superior front |
| ![East 4th](img/s2_east4th_dusk.jpg) East 4th Street from Euclid at dusk | ![Centennial](img/s2_centennial.jpg) The Centennial (Huntington Building) at Euclid and East 9th |
| ![ballpark](img/s2_ballpark.jpg) Progressive Field | ![arena](img/s2_arena.jpg) Rocket Arena from the air |
| ![Rock Hall](img/s2_rock_hall.jpg) Rock and Roll Hall of Fame with its new wing and sign | ![Science Center](img/s2_science.jpg) Great Lakes Science Center, turbine and dome |
| ![stadium](img/s2_stadium.jpg) Huntington Bank Field | ![sign](img/s2_harbor_sign.jpg) The script sign at Voinovich Park |
| ![Mather](img/s2_mather.jpg) The Steamship William G. Mather, the skyline behind | ![lakefront](img/s2_lakefront_air.jpg) The lakefront from the air |

### Tests

`tools/test/all.sh` on the final stage 2 bake, 5 Dec 2026 01:15: **all 24 tests pass**. The downtown walk test: 5
routes, 0 failures (above).

### Known gaps after stage 2

- **Three landmarks stand inside the old campus map** (Progressive Field, Rocket Arena, the Huntington Building),
  whose own plain boxes this branch cannot remove without rebaking every campus chunk. Each model encloses the old
  box, which costs accuracy: the ballpark's field is a deck at 19.6 m with 20 m walls on Eagle Avenue where the real
  park is low and open, the arena's podium is 24 m all round, the Huntington Building is 1.6 m fatter per side.
  Fix at merge time: add ids 3421281, 25312465 and 4682394 to the campus bake's skip list and drop the enclosures.
- Night floodlighting of stone fronts (Old Stone Church, the monument, 200 Public Square) is not modelled; only
  windows, crowns, clock faces and lamps glow. Key Tower's crown glows cream, not the real cool white.
- Carved detail is left out everywhere (capitals, tracery, brackets); figures are massing.
- The Rock Hall's tent is not see-through (no interior); the Science Center's walls show a regular window grid where
  the real panels are mostly blank.
- Public Square's promenades are as narrow as the map draws them, and the hill is flat (the game's ground is flat).
- Collision of each model's own steps and decks was checked only where a test route crosses it (the harbour
  bridge deck, the square's kerbs); the stadium bowl and the Cod's upper hull are not solid.
- Commons was rate-limiting during the session, so some photo licences are recorded as "not checked" in the
  research files. That matters only if a photo were ever to become a texture; none is.
- Each builder ran past midnight: research files are named 2026-12-04 and record viewing on 4 and 5 Dec 2026.
