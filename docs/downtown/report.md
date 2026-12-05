# Downtown extension: report

Branch `downtown`. The world of the Cleveland State University Simulator, extended from campus west to Public Square
and Tower City and north to the Lake Erie shoreline. One section per stage, written when that stage ended.
Sources and dates: `research/downtown-2026-12-04.md` (and the `research/downtown-2026-12-0*-*.md` files it names).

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
| `data/hours.json` | three entries added at the end of `places` (stage 4), keys `dt_butcher_brewer`, `dt_cordelia`, `dt_arcade`, each with "downtown" in its notes | the game's opening-hours file is the only place a door's hours can come from; the two East 4th restaurants and the Arcade lock outside their real hours |

Not changed, though the full pipeline needs it: `tools/export_web.sh` runs the campus bake, which empties
`world/chunks`; after it, run `tools/downtown/bake.sh` and then `tools/downtown/bake_lake.sh` (or use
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

## Stage 3: the lake

**Done.** Lake Erie is real water from the quay wall to the horizon: waves that run with the wind, the sky and the
skyline mirrored in it, colour that follows the weather and the hour, rain rings, and ice in winter. The shoreline,
piers, floating docks, breakwaters and the two harbour-entrance lighthouses stand where the map puts them, and the
water lies 1.9 m below the promenade as it really does. The skyline was checked against photos from the lake,
Voinovich Park, campus, Edgewater Park and Public Square, and the worst differences were fixed.

How it works: one always-loaded chunk (`world/chunks/dt_lake.scn`, 0.16 MB, baked by `tools/downtown/build_lake.gd`)
holds the water, the land around it (the game's ground plane with the lake cut out), the quay walls, docks,
breakwaters and lighthouses. `scripts/downtown/lake.gd` swaps the land in, sets the ice, flashes the lights and
draws the mirror image. The water is one flat mesh (786 triangles); everything that moves is worked out per pixel
in `scripts/downtown/lake_water.gdshader`, in the game's flat look. No shared file was changed in this stage: the
old flat lake plate from the campus build is hidden at run time, not removed.

### What was built

Sources and the full label list are in `research/downtown-2026-12-05-lake.md`.

| Feature | What the game shows | Label |
| --- | --- | --- |
| Shoreline | The lake's edge from OpenStreetMap (788 points in the downtown box: basins, quays, the East 9th Street pier, Voinovich Park, Burke Lakefront Airport), joined to the coarse shore east of it and open to the north | verified as mapped |
| Water level | 1.9 m below the promenade, the pier and the Mather's dock | verified (USGS lidar quay heights 176.15 to 176.18 m; October 2026 mean lake level 174.23 m) |
| Waves | Four wave trains running with the live wind, higher in a stronger wind, calmer near the quay and inside the harbour, in groups of higher and lower swell; whitecaps in a strong wind | approximate |
| Reflections | The sky's colour for the hour and weather; the sun's or moon's glitter path; the distant city upside down, broken up by the waves (a second small camera under the water draws a flat-coloured copy of the far city at 1/2.5 size) | approximate |
| Weather colour | Blue offshore and greener in the harbour on a clear day, grey under cloud, rings where rain falls, cloud shadows | approximate (colours judged from the photos listed in the research file) |
| Winter ice | A sheet out from the quay and round the piers, floes beyond, pack ice over the open lake in a hard winter, snow settling on the ice and not on open water. How much: Lake Erie's long-run mean ice cover for the date (NOAA GLERL, 1973 to 2025), thinned when the live temperature is above freezing. **On the real date, 5 Dec 2026, there is none, as on the real lake** | calendar verified as a long-run mean; look approximate |
| Quay walls | Timber-faced wall under a concrete cap round the basin, plain concrete wall elsewhere, sloping rock at Voinovich Park's lake side and the airport | verified for the basin (photos of 2021); approximate elsewhere |
| Bollards and chain | Round the whole basin and the pier, left open at each gangway. No railing | verified (photos of 2009 to 2025) |
| Floating docks | The marina's docks ride 0.45 m above the water, with black pile guides and yellow ends; 14 gangways lead down to them from the quay | docks verified as mapped and in photos; gangway places approximate |
| Breakwaters | The mapped breakwater outlines west, north and east of the harbour (OpenStreetMap data of 5 Dec 2026), crest 2.5 m above the water, pale stone | lines verified as mapped; height, width and colour approximate |
| West Pierhead light | White conical tower 17.4 m tall with a green-glazed lantern and red roof, white fog-signal building with a red roof, on a rust sheet-pile pier; a red flash every 6 s at night | position and light verified (map, seamark tags); sizes approximate (photos of 2012 to 2021) |
| East Pierhead light | Small white tower with a black lantern and green board on a round rust cell; green, 3 s on, 3 s off | same |
| Small harbour lights | 10 posts with a red triangle or a green square where the map has a daymark | verified as mapped; post heights approximate; not lit |
| Falling in | The player cannot stand on the water: stepping off a quay, a pier or a dock goes in, and the game's safety net puts the player back where they left | game rule |

**The skyline.** `research/downtown-2026-12-05-skyline-views.md` lists 18 differences found against the photos.
Fixed in this stage, all in the distant-city copies (`data/downtown/massing.json`, each entry with its reason):

- **Hilton Cleveland Downtown** was one blue block 86 to 100 m across (the map has a single outline for the whole
  block at the tower's height). Now a 24 m podium with a slim slab at its east end: approximate.
- **Terminal Tower** from afar was a thin white needle. Now a cream stone shaft with its stepped crown, cone and
  flagpole, lit at night.
- **Key Tower** from afar was peach with a dark top. Now grey-beige granite in three tiers with the bright
  stainless pyramid and spire, lit at night.
- **200 Public Square** from afar was 10 m short, too slender and grey. Now the bent rose-granite slab at 201 m,
  stepping down towards each end.
- **North Point Tower** (87 m, dark blue glass) was missing: the map has the whole complex at a guessed 19 m. Now
  standing at the complex's east end: approximate (position from the street numbers).
- The stadium's distant copy is pale grey, not dark; the Justice Center's Courts Tower is taupe; the
  Sherwin-Williams tower is brighter blue; Oswald Tower is white-framed; the Celebrezze Federal Building is 128 m.

### Side-by-side pairs

Nine new pairs (game left, photo right; `tools/downtown/shots.sh lake` and `skyline` retake the game halves). The
photo halves stay in `private/downtown/photos/` and are not in git.

| Pair | View | Photo | How close |
| --- | --- | --- | --- |
| lake 1 | The harbour's main entrance from the south shore | Commons, Nyttend, 13 Jun 2015 (public domain) | Both lights, the breakwater arms and the red daymark between them are in place. The photo's hazy grey-green water is a summer day; the game's is a clear December noon |
| lake 2 | West Pierhead light, long lens | Commons, 17 Nov 2016 (CC BY 2.0) | Tower, lantern, fog-signal building and rust pier match in shape and colour. Missing: the building's roof monitor, windows, the stone berm at the pier's foot |
| lake 3 | The basin's quay and docks at dusk | Commons, Erik Drost, 17 Jun 2021 (CC BY 2.0) | Timber wall, cap, bollards, chain, low docks with yellow ends match. The restaurant behind is a plain mapped box (shops are stage 4) |
| lake 4 | The entrance in a hard winter | Commons, Erik Drost, 27 Jan 2013 (CC BY 2.0) | The lake is frozen across. The game's ice is a smooth sheet with cracks; the photo's is piled white rubble, and its lights are iced over (a storm state the game does not draw) |
| skyline 1 | From the lake, outside the breakwater | Commons, Erik Drost, 3 Sep 2022 (CC BY 2.0) | Towers within about 15 px. Key Tower, the Hilton's slab, the Terminal Tower's crown and the pale stadium now read as in the photo. The Sherwin-Williams tower is newer than the photo |
| skyline 2 | From Voinovich Park at night | Commons, NASA Glenn, 17 Feb 2021 (public domain) | Rock Hall, dock piles and towers line up; Key Tower's pyramid and the Terminal Tower's crown are lit. The game's crowns are plain white and cream, not the real changing colours; 200 Public Square's gold top band is not lit from afar |
| skyline 3 | From Rhodes Tower on campus | Commons, Cleveland84, 28 Jul 2009 (public domain) | Towers within a few px. The middle band is still too pale and too blue: Reserve Square, PNC Center and their neighbours belong to the campus map (see gaps) |
| skyline 4 | From Edgewater Park, 4 km west | Commons, Erik Drost, 24 May 2025 (CC BY 2.0) | Towers within about 10 px. The camera is outside the built map, so the foreground is bare ground; the game's haze takes more colour out at 4 km than a clear day does |
| skyline 5 | Public Square fountain, looking up | Commons, Erik Drost, 7 Jun 2025 (CC BY 2.0) | Loose match only: the photo is a fisheye |

### The checks: walking, and the water's edge

- **Walk test:** all five routes of `tools/downtown/walk_test.gd` pass on the final stage 3 bake (falls 0, holes 0,
  blocked 0): campus to Public Square 1,708 m, Public Square to the lake 2,689 m, campus to the lake 4,398 m,
  Gateway 1,610 m, lakefront 1,881 m.
- **Water's edge test** (new: `tools/downtown/water.sh`): the player walks off the harbour quay in two directions,
  off the end of the pier east of Voinovich Park, off the side of a marina dock, and west out of the park. In every
  case the player goes in and is put back on the ground or the dock they left; nowhere can they stand on something
  under the water. Then every gangway is walked from the quay down to its dock and back up without falling in.
  **19 cases, 0 failures** (5 edges, 14 gangways).
- The first run of the gangway check failed 6 of 19: ramps had been placed across solid piers at the Coast Guard
  station, one started inside a building, and one was fenced off by the park's chain. Gangways now exist only where
  one leaves solid ground and comes down over open water, and every chain stops at a gangway.

### Speed

Same method as stages 1 and 2 (`tools/downtown/fps.mjs`: Chrome, the real web export served locally, 1280x720 at
device pixel ratio 2, 8 s of frames at full speed and 8 s with the CPU throttled 4x), 5 Dec 2026 02:55 to 03:07, on
the final stage 3 bake, one run, nothing else running in this session (load average 4 to 7 from the desktop app and
other sessions). Two lake views were added (the open lake from Voinovich Park, the harbour quay facing the
Mather): 21 views. Raw numbers: `docs/downtown/fps/stage3.json`.

**All 21 views hold 60 fps with the lake, its mirror and the new skyline in place. Throttled 4x the slowest is
37.7 fps (playhouse_square, the campus map's own tiles) and the slowest new-map view is 43.7 (tower_city).** Pass marks: 58 and 30.

| View | fps | worst frame ms | fps at 4x CPU | worst ms at 4x | draw calls | primitives | playable s |
| --- | --- | --- | --- | --- | --- | --- | --- |
| campus_spawn | 60.1 | 18.8 | 38.8 | 83.6 | 730 | 970644 | 7.47 |
| euclid_seam | 60.1 | 18.7 | 46.4 | 50 | 565 | 457246 | 4.93 |
| playhouse_square | 60.1 | 18.8 | 37.7 | 50.1 | 968 | 976595 | 5.89 |
| euclid_e9 | 60.1 | 18.6 | 51.4 | 48.4 | 496 | 346555 | 4.96 |
| east_4th | 60.1 | 18.7 | 48.7 | 51.8 | 602 | 705009 | 5.09 |
| public_square | 60 | 32.2 | 45 | 50.9 | 771 | 1741147 | 5.22 |
| public_square_north | 60.1 | 18.7 | 47 | 66.7 | 562 | 1312770 | 5.28 |
| tower_city | 60.1 | 18.8 | 43.7 | 50.6 | 792 | 1478904 | 5.39 |
| gateway | 60 | 18.7 | 50.7 | 35.3 | 564 | 639659 | 5.2 |
| mall | 60.1 | 18.7 | 44.2 | 52 | 740 | 1309912 | 4.91 |
| e9_lakefront | 60.1 | 18.7 | 46.1 | 51.5 | 791 | 973769 | 5.18 |
| rock_hall | 60.1 | 18.7 | 47.6 | 48.7 | 564 | 904082 | 5.01 |
| harbor | 60.1 | 18.6 | 59.4 | 34.1 | 297 | 546184 | 4.81 |
| voinovich | 60.1 | 18.7 | 58.7 | 50 | 181 | 624616 | 4.48 |
| stadium | 60.1 | 18.7 | 50.8 | 35.3 | 537 | 696771 | 5.28 |
| warehouse | 60.1 | 18.6 | 53.3 | 35 | 440 | 967549 | 5.11 |
| progressive_field | 60.1 | 18.4 | 58.4 | 35 | 283 | 590614 | 4.53 |
| science_center | 60.1 | 18.7 | 49.9 | 35.3 | 573 | 763050 | 5.21 |
| superior_library | 60.1 | 18.7 | 48.6 | 51.8 | 651 | 672678 | 5.43 |
| lake_open | 60 | 18.7 | 54.4 | 48.6 | 358 | 426749 | 4.97 |
| harbor_mather | 60.1 | 18.7 | 50.7 | 51.1 | 498 | 596303 | 5.2 |

- The two lake views: 60 fps, and 54 and 51 at 4x. The mirror costs one more pass over the distant city (9,564
  triangles at 1/2.5 size); it is off on phones.
- **First download: 9.28 MB brotli** (wasm 6.90, pck 2.31). Budget 25 MB. The three lake shaders and `lake.gd` are
  the only additions to the first download.
- **Streaming:** the lake chunk is 0.16 MB brotli and the distant city 0.21 MB; both are always loaded, as the
  distant city already was. Downtown in all: 194 chunks, 3.39 MB; every streamed chunk together: 459 files,
  19.46 MB.
- **Triangles:** water 786, land plane 6,542, quay walls, docks, breakwaters and lighthouses 7,235, foam 346. The
  distant city is 9,564 (17 mapped parts replaced by simpler massing) plus the two lit crowns.
- Tall towers' distant models: Key Tower, 200 Public Square and the Terminal Tower's crown now have hand-made
  simple distant shapes (`data/downtown/massing.json`); every other tower is still drawn from its mapped parts.

### Screenshots (the game's own render)

| | |
| --- | --- |
| ![skyline from the lake](img/s3_day.jpg) The skyline from the lake, over the breakwater, 4 Dec 2026 1 pm | ![dusk](img/s3_dusk.jpg) The same water at dusk |
| ![night](img/s3_night.jpg) 9.30 pm: lit windows, Key Tower's pyramid and the Terminal Tower's crown mirrored in the lake | ![from campus](img/s3_campus.jpg) The skyline from Rhodes Tower on campus |
| ![Public Square](img/s3_square.jpg) Key Tower from the Public Square fountain | ![marina](img/s3_marina.jpg) The marina: floating docks, pile guides, gangways; the Mather behind |
| ![quay](img/s3_quay.jpg) The basin's timber-faced quay, bollards and chain at dusk | ![entrance](img/s3_entrance.jpg) The harbour entrance: West Pierhead light, a daymark, East Pierhead light |
| ![lighthouse](img/s3_lighthouse.jpg) West Pierhead light, long lens, late afternoon | ![rain](img/s3_rain.jpg) Rain on the open lake |
| ![snow](img/s3_snow.jpg) Snow falling on the harbour: none settles on open water | ![January](img/s3_ice_jan.jpg) 8 January of an average winter: ice at the shore, floes beyond |
| ![February](img/s3_ice_lake.jpg) 10 February of an average winter: the lake frozen across | ![marina in winter](img/s3_ice_marina.jpg) The marina iced in under snow, 10 February |

### Tests

On the final stage 3 bake, 5 Dec 2026 02:53: `tools/test/all.sh`: **all 24 tests pass**. The downtown walk test:
5 routes, 0 failures. The water's edge test: 19 cases, 0 failures.

### Shared files

None changed in this stage. Everything is in `tools/downtown/`, `scripts/downtown/`, `data/downtown/`,
`research/`, `docs/downtown/` and the downtown chunks.

### Known gaps after stage 3

- **The campus view's middle band** (skyline pair 3): Reserve Square's two towers, the block the map calls
  "Sphere", PNC Center and Bohn Tower are too pale or too blue. They are buildings of the campus map, whose chunks
  this branch does not rebake. Fix at merge time: add their tones to the campus build's `data/building_refs.json`
  (dark brown for Reserve Square and "Sphere", pale grey for PNC Center).
- **Roof shapes from afar** are still flat on One Cleveland Center (angled top), Fifth Third Center and the
  Marriott (pyramids) and the Stokes Courthouse (flared crown).
- **The mirror** shows the distant city only: no ships, no near landmark models, no lit crowns. It is off on
  phones.
- **Ice** is a smooth sheet with cracks and floes. Piled rubble ice, the shelf-ice ridge outside the breakwater
  and the iced-over lighthouses of a January gale are not drawn.
- **The breakwater** is a flat-topped band about 20 m wide (the mapped outline), not a rubble mound, and cannot be
  walked on (it is not reachable on foot). Its far east end is not in the bake.
- Not built from the research list: the black railing along the excursion boat's boarding place, brick pavers at
  the basin edge, life rings, the Coast Guard cutters. The excursion boat, the marina's summer boats and the
  seasonal harbour-mouth light belong to stage 5 (seasons).
- Riprap is a plain sloped band, not boulders. The lake has no bed: the water is one opaque surface.
- North Point Tower's footprint and the Hilton's slab are judged, not mapped (see `data/downtown/massing.json`).
- Falling in is handled by the game's safety net (the player is put back); there is no swimming or splash.

## Stage 4: shops and street life

**Done.** Downtown now has its own traffic, buses, trains and people on foot, running on the real routes and
timetables; 73 street-level fronts with the businesses' real current names, lit in their opening hours, with a room
to see through each window; and four places to walk into: the Arcade's atrium, Tower City's Skylight Concourse (and
the Terminal Tower's passage from Public Square), Butcher and the Brewer and Cordelia on East 4th Street.

Everything that moves reuses the campus systems unchanged (the traffic simulation, the vehicle models' builder,
the crowd and its people, the riders at stations, the walk-in interiors): downtown adds its own data and a few
small scripts in `scripts/downtown/`. Sources: `research/downtown-2026-12-05-streetlife.md`,
`-shops.md`, `-interiors.md` and the three `-interiors-build-*.md` notes; the index and the label list are in
`research/downtown-2026-12-04.md` under "Stage 4".

### What was built

**Street life** (`tools/downtown/bake_street.sh` bakes `scripts/downtown/street.res`: 502 road pieces, 1,333
footways, 356 signal crossings, 10 rail runs, the clock rules)

| | What | Label |
| --- | --- | --- |
| Cars | The campus traffic simulation on downtown's streets, with downtown's own hourly flow for a weekday, a Saturday and a Sunday. Round Public Square: about 105 cars at a weekday lunch, 150 at the evening rush, 21 at 3 am. One-way streets as mapped. | streets and directions **verified as mapped**; the hourly shape **approximate** (no count by street and hour is published) |
| Public Square | Superior Avenue through the Square is a bus-only roadway: no car ever takes it (checked in the street-life test at lunch, the rush and 3 am). | **verified** |
| City buses | 21 bus routes that RTA runs now, on 194 road pieces. How many buses are out, and on which routes, follows the timetable's headways by day type and hour band (7 near Public Square at a weekday lunch, 3 at 3 am). Routes the map still carries but RTA no longer runs are not driven. A plain model in RTA's colours, no lettering. | routes and headways **verified** (RTA timetable data of 20 Nov 2026); the bus's look **approximate** (one 2022 photo) |
| HealthLine | Runs Euclid Avenue from campus to Public Square on the campus bus system, every 15 minutes by day and less often overnight (every 24 minutes at 3 am), stopping at its real stations (East 2nd, East 6th, East 9th, East 14th and on into campus). Each downtown station has a raised island, a canopy, its name board and riders who wait and board. | times and platform positions **verified**; the islands' form **no reference** (plain) |
| Rapid transit | Red Line every 15 minutes; Blue and Green every 30, ending at Tower City; the Waterfront Line runs only on Browns home-game days (6 and 13 Dec 2026, 3 Jan 2027, 9:30 am to 6:15 pm), every 15 minutes. Station name boards at each stop. | **verified** (RTA, and the game-day service notices); one headway per line through the day is a simplification |
| People on foot | The campus crowd on downtown's footways. Six named places (Public Square, Euclid from East 9th to the Square, East 4th, Gateway, the lakefront, Playhouse Square) each have an hourly shape for a weekday, a Saturday and a Sunday; Mondays and Fridays are quieter in office hours; the Christmas fortnight is quieter by day. Public Square is busiest at weekday lunch (the reference level, 1.00); East 4th peaks in the evening (0.70 at 7:30 pm on a Friday). People stand in groups outside 44 open restaurants, bars and venues. Fewer walk in rain or snow. | every crowd size and hourly shape **approximate** |
| Game days and shows | 255 dated events to April 2027 (Cavaliers and Monsters at the arena, the Browns at the stadium, Playhouse Square's runs night by night, the Public Square holiday market): the streets round a venue fill before it, thin while it is on and fill again after. The stadium an hour before a Browns kick-off: 0.94, against 0.15 on an ordinary Sunday noon. | dates and start times **verified** where the research marks them; lead and clear-out times and crowd sizes **approximate**; Playhouse Square show times assumed 7:30 pm with weekend matinees |

**Shop fronts** (`tools/downtown/outdoor/dt_shops.gd` from `data/downtown/shops.json`: 79 records on Euclid Avenue,
East 4th Street, Prospect Avenue and round Public Square)

- **73 fronts built**: a bulkhead, glass, a door, a sign band and, for some restaurants, an awning, on the wall
  nearest each business's door. 46 carry the business's real current name in plain text (East 4th's names were
  already up from stage 2). No logos.
- **A room behind every window.** `scripts/downtown/shop_window.gdshader` draws a room per pixel behind the glass
  (no extra geometry): tables and chairs for a restaurant, a bar and stools, a cafe counter, shelves for a shop, a
  banking hall, a hotel lobby, a pharmacy's aisles. It is lit in the business's opening hours and dark outside
  them (hours from the research where found, else a rule by kind).
- **Closed and vacant places show as such**: a vacant unit is an empty, unlit room with FOR LEASE in the window; a
  closed business is dark with CLOSED on the door; a place not yet open has papered glass. The 4 records whose
  status could not be confirmed get a front with no name.
- Left out: Key Tower's two records (no wall within 8 m of their mapped points), and the four that are landmark
  models already (Tower City, the Arcade, the Society for Savings Building, Rebol).
- Labels: each record's name, kind and status carry their own dated evidence (48 of 79 verified, the rest
  approximate); a door's place on its wall is approximate; the front's form and what shows through the window are
  **no reference** (made by rule, copied from nothing).

**Walk-in interiors** (`tools/downtown/interiors/*.gd`; chunks `world/chunks/in_DT_*.scn`, streamed like the campus
interiors; no teleport: you walk through the door)

| Place | What can be walked | Size | Label |
| --- | --- | --- | --- |
| **The Arcade** (`in_DT_arcade`) | In from Superior or Euclid: the entrance hall, both rotundas, the hall of shops under the glass roof, both stairs, the level-2 walkways and the bridge. Levels 3 to 5 are drawn (balconies, railings, lamps, the roof's arches) but cannot be reached. Open 7 am to 7 pm, as the owner posts; locked outside that. | 68,275 triangles | **verified**: the measured length, hall width, balconies, roof arches and stairs (HABS drawings), the two named signs, the string lights, the flag, the bridge clock (dated photos). **approximate**: level heights, colours, shopfront divisions. **no reference**: the Euclid passage's stair (the real 3.7 m rise to Euclid is not in a flat world), other tenants' fronts (plain, unnamed) |
| **Tower City, the Skylight Concourse** (`in_DT_tower_city`) | Four street doors (two on Prospect, two on Huron): three levels round the vaulted court, the north stair round its marble platform, the escalator banks (as stairs), the galleries, named shop fronts from the owner's 2024 directory. The outdoors shows through the north glass wall. | 40,044 triangles (with the passage) | **verified**: three levels, the fountain gone, tenant names and unit numbers, the look from photos (columns with gold bands, coffered vault, lunettes, lanterns). **approximate**: every size and height, where each unit sits. **no reference**: the south wall's glazing, shop insides |
| **Terminal Tower passage** (same chunk) | From Public Square under the portico's middle arch: the portico hall, the lobby round the elevator core, Tower Court under its round skylight, and out of a door onto Prospect Avenue opposite the concourse. | | **approximate** layout from the owner's level maps; finishes **no reference** |
| **Butcher and the Brewer** (`in_DT_butcher_brewer`) | 2043 East 4th: the long hall with the bar, communal high tables, booths, the open kitchen and the green-tiled brewhouse at the back. | 17,860 triangles | **verified** from photos: the room's parts and finishes. **approximate**: every size. Hours 11 am to 11 pm are a rule (sources disagree) |
| **Cordelia** (`in_DT_cordelia`) | 2058 East 4th: the bar room with its wraparound bar on penny tile, the dining room with banquettes, the open kitchen and counter. Open Tuesday to Saturday 4 to 10 pm and Sunday 11 am to 3 pm, as its site says. | 16,984 triangles | **verified** from photos: each room's fittings. **approximate**: the whole layout |

How walking in works downtown: `tools/downtown/shells.gd` (new, run by `tools/downtown/bake.sh`) cuts the downtown
buildings' collision into pieces where an interior stands, with the campus collision pass's own rules, and
`scripts/downtown/downtown.gd` switches a piece off while its interior is loaded; the doorway through the wall, the
door's hours and "inside" are the campus interiors system, unchanged. The outside models were opened to match: the
middle pair of doors at each end of the Arcade, the Terminal Tower's middle portico arch, the two restaurants'
doorways and the patio rails in front of them.

### The checks

- **Street life** (`tools/downtown/street.sh`, new): the baked rules and the traffic simulation alone:
  no car on the bus-only roadway and every city bus on a bus route at lunch, the rush and 3 am; more cars at the
  rush than at night; the HealthLine's headway by hour band; the rail lines, where the Blue and Green end, and the
  Waterfront Line's dates; Public Square busiest at weekday lunch; East 4th busier in the evening; the stadium on a
  game day; every level within 0 to 1.
- **Walking in** (`tools/downtown/enter.sh`, new): the player walks through every street door of every downtown
  interior at three times (Tuesday 12:30 pm, Friday 7:30 pm, Monday 3 am). It must get in exactly when the place
  is open, be counted as inside with its feet on the floor, and walk back out; and it walks right through the
  Terminal Tower from Public Square to Prospect Avenue.
- The campus stair test and furniture check now cover the four new interiors (they read every interior chunk).

### Tests

On the final stage 4 bake and scripts, 5 Dec 2026, 06:28 to 06:40 (rerun after the traffic changes under Speed):

- `tools/test/all.sh`: **all 24 tests pass** (the stair test now walks 201 flights, 24 of them in the Arcade and
  Tower City; the furniture check covers 43 interiors, 43,661 things, 0 failures).
- Street-life test: pass. Walk-in test: 31 door walks and the Terminal Tower passage, 0 failures.
- The downtown walk test: 5 routes, 0 falls, 0 holes, 0 blocked by the map. With traffic now on the streets the
  straight-line walker was held up five times by a vehicle standing at a light (once from campus to the Square,
  once from the Square to the lake, three times from campus to the lake); the test now counts those apart from
  map faults, since a player steps round.
- The water's edge test: 19 cases, 0 failures.
- Campus checks rerun with downtown's street life in the build: the campus traffic tour and the people-density
  and crowd level-of-detail checks are unchanged (the campus crowd's "crossing" tour gives the same numbers with
  downtown switched off).

### Speed

Same method as the earlier stages (`tools/downtown/fps.mjs`: Chrome, the real web export served locally, 1280x720
at device pixel ratio 2, 8 s of frames at full speed and 8 s with the CPU throttled 4x), 5 Dec 2026 06:40 to 06:59,
on the final stage 4 build, one run, nothing else running in this session (load average 4.5 from the desktop app
and other sessions). Nine views were added: Euclid's shops at lunch, East 4th at dinner, Public Square at the
evening rush, the stadium an hour before a home game, Prospect's shops, and one indoors in each walk-in interior:
30 views. Raw numbers: `docs/downtown/fps/stage4.json`.

**All 30 views hold 60 fps with the traffic, trains, people and shop fronts in place (the slowest is Public Square
at the evening rush, 59.9). Throttled 4x the slowest is 32.9 fps (euclid_shops); every view is over 30.** Pass
marks: 58 and 30.

| View | fps | worst frame ms | fps at 4x CPU | worst ms at 4x | draw calls | primitives | playable s |
| --- | --- | --- | --- | --- | --- | --- | --- |
| campus_spawn | 60.1 | 18.8 | 35.5 | 67.1 | 733 | 979320 | 6.8 |
| euclid_seam | 60.1 | 18.8 | 34.9 | 67.6 | 631 | 605917 | 5.6 |
| playhouse_square | 60.1 | 18.8 | 36.7 | 66.8 | 604 | 493777 | 6.55 |
| euclid_e9 | 60.1 | 18.7 | 37 | 51.2 | 650 | 765260 | 5.56 |
| east_4th | 60.1 | 18.6 | 39.1 | 51.9 | 526 | 663689 | 5.44 |
| public_square | 60.1 | 18.8 | 37.3 | 51.9 | 634 | 1575483 | 5.66 |
| public_square_north | 60.1 | 18.7 | 33.2 | 50.9 | 829 | 1884899 | 5.61 |
| tower_city | 60.1 | 18.7 | 37.9 | 50.1 | 577 | 1071659 | 5.4 |
| gateway | 60.1 | 18.6 | 43.2 | 51.6 | 447 | 602832 | 5.41 |
| mall | 60.1 | 18.5 | 38.5 | 51.6 | 790 | 1643186 | 5.44 |
| e9_lakefront | 60.1 | 18.7 | 42.3 | 51.6 | 538 | 869994 | 5.37 |
| rock_hall | 60.1 | 18.5 | 43.4 | 50 | 457 | 1073852 | 5.17 |
| harbor | 60.1 | 18.7 | 44.9 | 49.3 | 436 | 634712 | 5.2 |
| voinovich | 60.1 | 18.6 | 41.3 | 49.9 | 506 | 971305 | 5.23 |
| stadium | 60.1 | 18.7 | 47.5 | 35.4 | 329 | 559179 | 5.47 |
| warehouse | 60.1 | 18.5 | 35.7 | 50.6 | 743 | 1386937 | 5.74 |
| progressive_field | 60.1 | 18.8 | 34.6 | 65.4 | 741 | 1018878 | 5.14 |
| science_center | 60.1 | 18.7 | 42.2 | 51 | 511 | 1138801 | 5.25 |
| superior_library | 60.1 | 18.5 | 35.9 | 66.5 | 688 | 1123792 | 5.81 |
| lake_open | 60.1 | 18.5 | 47.6 | 51.9 | 206 | 596574 | 4.95 |
| harbor_mather | 60.1 | 18.5 | 47.2 | 50 | 277 | 638742 | 5.2 |
| euclid_shops | 60.1 | 18.7 | 32.9 | 51.3 | 757 | 639748 | 5.96 |
| east_4th_dinner | 60.1 | 18.6 | 41.2 | 52 | 520 | 636813 | 5.66 |
| public_square_rush | 59.9 | 33.7 | 33.6 | 52 | 634 | 1620029 | 5.8 |
| stadium_game_day | 60.1 | 18.7 | 41.2 | 51.2 | 428 | 625820 | 5.78 |
| prospect_shops | 60.1 | 18.7 | 36.6 | 65.7 | 630 | 615179 | 5.69 |
| in_butcher_brewer | 60 | 18.8 | 60 | 33.7 | 41 | 23588 | 5.8 |
| in_cordelia | 60.1 | 18.5 | 60 | 32.8 | 32 | 25920 | 5.41 |
| in_arcade | 60.1 | 18.7 | 57.9 | 50.6 | 40 | 73835 | 5.56 |
| in_tower_city | 60.1 | 18.7 | 52.4 | 49.9 | 185 | 414062 | 6.81 |

- **A fault in the measuring script, found and fixed in this stage.** `fps.mjs` turned each view's `look` point
  into the game's facing with the sign the wrong way round, so until now the camera stood at the right spot but
  looked directly away from the thing named. The stage 1 to 3 tables above were measured that way (they are true
  for those spots, facing the other way) and are left as they were run. This table is the first with the camera on
  its target; the indoor shots were what gave it away. Stage 6 measures every view again.
- **What street life costs, and what was done about it.** The first run of this stage failed six views: Public
  Square at the rush held 51 fps, and at 4x five views fell under 30 (the campus spawn 21). Switching parts off in
  Chrome showed the traffic simulation was the cost (GDScript runs several times slower in the browser), so:
  - a long far-off road piece had kept downtown's traffic awake on campus; it now sleeps there (2.8 ms a frame
    to nothing, native; the campus spawn is 35.5 at 4x against 38.8 in stage 3 and 21.3 in this stage's first run);
  - the simulation steps 20 times a second instead of every frame, and vehicles are drawn carried on at their
    speed in between, so they still move every frame (1.31 ms a frame to 0.47 at the Public Square rush, native);
  - under 58 fps the streets shed cars a step at a time (down to 35% of the hour's number) and take them back
    when the frame rate holds, as the people on foot already did.
- Street life still costs frames on a slow machine: at 4x most downtown views are 5 to 12 fps under their stage 3
  figures (not a like-for-like comparison, since the camera now faces the other way), but none is under 30.
- **Indoors:** the two restaurants hold 60 even at 4x (32 to 41 draw calls); the Arcade 57.9 and Tower City 52.4
  at 4x.
- **First download: 9.62 MB brotli** (wasm 6.90, pck 2.65). Budget 25 MB. Up 0.34 MB on stage 3: the street-life
  scripts, the baked street data (`scripts/downtown/street.res`) and the shop-window shader.
- **Streaming:** downtown is 198 chunks, 4.07 MB (stage 3: 194 chunks, 3.39 MB; the shop fronts are in the tiles);
  every streamed chunk together: 467 files, 20.91 MB. The four interiors load only near their doors: the Arcade
  0.33 MB, Tower City 0.25 MB, Butcher and the Brewer 0.10 MB, Cordelia 0.08 MB.
- Vehicles, walkers and trains are each a handful of draw calls (one per vehicle model, instanced), so the
  draw-call counts are about what the buildings alone gave.

### Screenshots (the game's own render)

| | |
| --- | --- |
| ![Public Square at lunch](img/s4_square_lunch.jpg) Public Square, Tuesday 8 Dec 2026, 12:20 pm: buses on the bus-only roadway, lunch-hour walkers | ![East 2nd Street station](img/s4_station_rush.jpg) Euclid Avenue at the East 2nd Street HealthLine station, 5:10 pm: riders on the island, the evening queue at the Square |
| ![Game day](img/s4_game_day.jpg) West 3rd station before a Browns home game, Sunday 6 Dec 2026, 12:15 pm | ![East 4th at dinner](img/s4_east4th_dinner.jpg) East 4th Street, Friday 7 pm |
| ![Shop front by day](img/s4_museum.jpg) Euclid Avenue's south side towards Public Square | ![Shop front at night](img/s4_shop_night.jpg) A restaurant front at 7:30 pm: the room behind the glass is drawn in the window |
| ![Vacant unit](img/s4_vacant.jpg) A vacant unit between two open ones: FOR LEASE, lights off | ![Butcher and the Brewer's door](img/s4_butcher_door.jpg) Walking into Butcher and the Brewer from its patio |
| ![The Arcade from Euclid](img/s4_arcade_door.jpg) The Arcade's Euclid Avenue entrance, middle doors open | ![The Arcade](img/s4_arcade.jpg) The Arcade's hall of shops |
| ![The Arcade from the bridge](img/s4_arcade_bridge.jpg) The Arcade from the level-2 bridge | ![Tower City](img/s4_tower_city.jpg) Tower City's Skylight Concourse, the Terminal Tower group through the north glass |
| ![Tower Court](img/s4_tower_court.jpg) Tower Court, on the way through the Terminal Tower | ![Butcher and the Brewer](img/s4_butcher.jpg) Butcher and the Brewer |
| ![Cordelia](img/s4_cordelia.jpg) Cordelia's bar room | |

### Shared files

One, small: `data/hours.json` gained three entries at the end of `places` (`dt_butcher_brewer`, `dt_cordelia`,
`dt_arcade`), each marked "downtown" in its notes. Nothing else outside the downtown folders was edited. Generated
files outside them: `world/chunks/in_DT_*.scn`, `world/manifest_parts/dt_in_*.json` and
`world/furniture/in_DT_*.bin` (the furniture check's records, written by the campus collision pass).

`tools/bake_collision.gd` (the campus collision pass) is run by `tools/downtown/bake.sh` but not changed; it only
rewrites chunks it has not done before, which here are the four new interiors.

### Known gaps after stage 4

- **Rail:** one headway per line all day (the midday one); the Tower City platforms and the tracks under the
  concourse are not modelled, so trains pass behind the building; the HealthLine's 9-minute layover at the Public
  Square terminal is not modelled.
- **Traffic:** about 1 step in 100 a vehicle's position skips more than 0.25 m (up to 2.5 m) where a street's
  line turns sharply or a turn begins; seen in the check of the carried-on drawing, mostly on streets far from the
  camera. Whether the campus simulation shows the same at its own step rate was not checked. On a slow machine the
  streets carry fewer cars than the hour's count (the frame-rate rule above).
- **Superior Avenue's WinterLand closure** (the city shuts the roadway through the Square on winter evenings and
  buses go round) is not applied: only last season's hours were found.
- **Crowds:** downtown walkers have no benches to sit on; at eye level Public Square can look thinner than its
  count, because the walkers are shared out over every footway near the camera.
- **Shop fronts** are plain forms by rule, not portraits of each business's real front; 32 records use a rule for
  their hours; Key Tower's two ground-floor records are left out.
- **Tower City:** the concourse is never locked (its shops keep Monday to Saturday 11 am to 7 pm, Sunday noon to
  5 pm; their fronts do not follow the clock); the escalators do not move; the
  elevators are shut doors; Station Court, the rail station, the casino and the hotels are not built; the West 2nd
  and West 3rd doors (real Level 3 corridors) are not built; ten directory tenants with no clear place on the maps
  are not shown. The portico does not connect to the concourse indoors: Prospect Avenue runs between them at
  street level in the flat world, so the player crosses it in the open.
- **The Arcade:** levels 3 to 5 cannot be reached; the 44 gryphons are plain brackets; tenants other than the two
  with dated signs are unnamed; the doors stand open even when the hours gate locks them (a closed door says so
  in the prompt); from more than 20 m away the open middle doorway shows the wall behind it, not the hall.
- **The restaurants:** Butcher and the Brewer's true depth, stair, butcher shop and basement are not modelled
  (its back 16 m lies under the neighbouring building's outline); Cordelia's layout is approximate; floor planks
  run about 12 degrees off the walls in both (the kit's wood finish follows the world's axes).
- **The world is flat**, so every interior's street doors are at one level; real level changes (Euclid to
  Superior through the Arcade, Public Square down to Tower City's concourse) are not there.
- December things (the Public Square tree and rink, Tower City's tree, the Arcade's decorations) are stage 5.

## Stage 5: Christmas and seasons

**In one line:** downtown now follows the calendar. On 5 Dec 2026 Public Square has its 50 ft tree, lit trees, two
light tunnels and the skating rink with skaters; Tower City and the Arcade are decorated indoors; the Terminal
Tower's crown is red and green; Voinovich Park has its tree. In July none of that is there: the fountain plays,
the Goodtime III is at the pier and the marina has boats. Each thing appears only inside its real dates.

Research (5 Dec 2026, every source and date in the files): `research/downtown-2026-12-05-holiday.md` (the
2026-27 displays), `research/downtown-2026-12-05-seasons.md` (fountains, ships, marina, ice, leaves, events,
snow), `research/downtown-2026-12-05-harbor-seasons.md` (the Goodtime III, the marina, Voinovich Park). Build
notes with every dimension's label: `research/downtown-2026-12-05-seasons-build-{square,interiors,harbor}.md`.
Reference photos were viewed (Wikimedia Commons, the organisers' own pages, news); none is in the game or in git.
No photo dated in the 2026 season was found for the tree, so its look follows photos of 2024 and 2025.

### The dates (`scripts/downtown/seasons.gd`)

| Thing | Shown | Label |
| --- | --- | --- |
| Public Square tree, lit | from Sat 28 Nov 2026, 5:30 pm, to Tue 5 Jan 2027 | first lighting verified (the organisers' pages, news of 28 Nov); the last day approximate ("early January"; last season's removal days) |
| Lights in the Square's trees, the two tunnels | 28 Nov 2026 to 15 Feb 2027 | approximate ("into February") |
| Skating rink | Fri 27 Nov 2026 to Mon 15 Feb 2027, with its daily hours for the skaters | verified (the rink's own page); 27 Nov's hours were not listed |
| Fountain jets | 1 May to 30 Sep | approximate ("daily May to September" for 2026; the first and last day not found) |
| Tower City's tree and garland | 28 Nov to 31 Dec 2026 | verified |
| The Arcade's tree, garlands, bows | 27 Nov to 2 Jan | approximate: no 2026 source; articles of 2021 and 2023 |
| Terminal Tower crown red and green (night) | 28 Nov to 26 Dec | approximate: the usual scheme in photos of 2023 to 2025; the real colours change nightly and this December's list was not found |
| Voinovich Park tree and pier lights | 28 Nov 2026 to 4 Jan 2027 | start verified; end approximate |
| Goodtime III at the pier | 23 May to 10 Oct 2026; from 29 May 2027 | first sailings verified; the last day approximate |
| Goodtime III at its off-season berth | the rest of the year | approximate (photos of March 2016 and April 2021; none of this winter) |
| Marina boats, kayaks, pedal boats | 1 May to 31 Oct | approximate (listings) |
| Lake ice | by date and the live temperature (stage 3) | none on 5 Dec 2026: verified (the lake is 49 F, open water) |
| Leaves | 25 Apr to 4 Nov (the game's existing rule) | checked against Cleveland's usual dates: approximate, unchanged |

For a year nobody has looked up, each thing uses its usual dates (always approximate). The coloured holiday
lights outdoors are lit from dusk to 11:15 pm (the Square's shows run 5:30 to 11 pm: verified).

### What was built

| Piece | What | Labels |
| --- | --- | --- |
| The tree (`se_square_tree.gd`) | A 15.2 m cone at the middle of the big lawn's south edge, on the Ontario Street line; green lights with thin red bands, a white snowflake star, a ring of plain green fence panels | height and place verified (the 2026 site map); look approximate (photos of 2024-25; the 2026 lights change colour) |
| Lit trees and tunnels (`se_square_lights.gd`) | Light strings on all 95 mapped trees of the Square, one colour a tree; "Prancer's Path" and "Rudolph's Run", white arched tunnels over two footpaths | names verified; Prancer's Path's quadrant verified; Rudolph's Run's place no reference (from an undated aerial); colours approximate |
| The rink (`se_square_rink.gd`) | A 20.1 x 30.2 m oval on the fountain plaza, boards with a clear panel and rail, a gate, a skate-rental kiosk, the "Cheer Garden" tent | size and place verified; boards, kiosk and tent look approximate |
| Skaters (`skaters.gd`, `street_crowd.gd`) | People taken from the existing downtown crowd pool circle the ice counter-clockwise while the rink is open: up to 14 at weekends and in the holiday week, up to 6 on a weekday evening, none when it is shut; they keep clear of each other and of the player | hours verified; how many approximate (no count was published; the rink holds 150) |
| Terminal Tower crown | A red crown with a green lantern and loggia, at night, seen from across the city | approximate (above) |
| Tower City (`in_DT_tower_city`) | The 10.7 m tree on the round platform between the stairs, gift boxes, lit garland on the gallery rail | height verified; its 2026 spot no reference (a 2020 photo's); look approximate |
| The Arcade (`in_DT_arcade`) | Garland in swags with red bows on every balcony and the bridge, a 4.6 m tree in the Euclid rotunda | approximate (2021 photos, a 2023 article); which rotunda no reference |
| Voinovich Park (`se_voinovich_tree.gd`) | A 6.1 m tree with warm white lights; warm white wraps on nine lamp posts along the pier | tree and "lights along the pier" verified; what the pier lights are is a guess |
| Goodtime III (`se_harbor_goodtime*.gd`) | The 46 x 12.2 m, four-deck excursion ship: white with a blue band; at the pier's east face with its gangway in season, at the basin's north wall off season. Its ticket office stands all year (`harbor_office.gd`) | size, decks, colours, summer berth verified; winter berth approximate |
| Marina (`se_harbor_boats.gd`) | Eleven boats in the slips and one larger yacht; orange kayaks, a swan and a duck pedal boat | boat types and the 2026 rentals verified; how full approximate |
| Fountain (`se_square_fountain.gd`) | The jets, moved out of the year-round model | as stage 2 |

Not photographs: every piece is flat colour and plain text. Sponsor panels are plain; no emblem is drawn.

### Side by side

| The game | The photo it was checked against |
| --- | --- |
| ![tree and tower](img/s5_tree_tower.jpg) 15 Dec 2026, 7 pm, from the lawn looking south | https://commons.wikimedia.org/wiki/File:Winterland_Cleveland_12-2025_3.jpg (15 Dec 2025, Erik Drost, CC BY 4.0): the same view. Matches: the cone in green with red bands, the star, the fence ring, one colour a tree, the tower's red crown and green top. Differs: no snow (none has fallen this season), the real trees are wrapped more finely, no coloured wash on the ground |
| ![rink](img/s5_rink.jpg) Sat 5 Dec 2026, 7:30 pm | https://commons.wikimedia.org/wiki/File:Winterland_Cleveland_12-2025_1.jpg (10 Dec 2025, CC BY 4.0) and the organisers' aerial of Nov 2025: white boards with a green strip and clear panels, the kiosk with coloured edge lights. Differs: no projected pattern on the ice, far fewer skaters and no ring of spectators |
| ![arcade](img/s5_arcade.jpg) | https://commons.wikimedia.org/wiki/File:Cleveland_Arcade_(51761467664).jpg (14 Dec 2021, CC BY 2.0): garland swags with a red bow at each post on every level, heavier on the bridge by the clock. Differs: about half the real length of garland |

### The checks

- **Dates** (`tools/downtown/seasons.sh`, new): the tree is not there a minute before 5:30 pm on 28 Nov 2026 and
  is from that minute; gone on 6 Jan; the rink's dates and its hours on set days (shut Mondays, weekday evenings
  only, the holiday hours); the fountain, the ship and the boats in July and not in December; the indoor trees;
  the usual dates in a later year; and every seasonal piece in the baked world has dates (10 pieces).
- Looked at in the game: December night and day, and 10 July, at the Square, the harbour and both interiors
  (screenshots below). In July the tree, rink, lights, garlands and indoor trees are all absent.

### Tests

On the final stage 5 build (after the speed work below), 5 Dec 2026, 11:07 to 11:21:

- `tools/test/all.sh`: **all 24 tests pass** (stairs: 201 flights, 804 walks, 0 failed; furniture: 43,661 things
  in 43 interiors, 0 failures. The two interiors with seasonal sets are checked with the sets in place).
- The new seasons test (`tools/downtown/seasons.sh`): pass. It checks every date window on both sides of its
  first and last day, the rink's hours day by day, the rule for later years, and that each of the 10 seasonal
  pieces in the baked world has a key in `scripts/downtown/seasons.gd`.
- Street-life test: pass (26 new lines for the skaters: none when the rink is away or shut, all of them on the
  ice and inside the boards when it is open).
- Walk-in test: 31 door walks and the Terminal Tower passage, 0 failures.
- The downtown walk test: 5 routes, 0 falls, 0 holes, 0 blocked by the map (held up by a standing vehicle six
  times in all: once from campus to the Square, twice from the Square to the lake, three times from campus to
  the lake; counted apart from map faults as in stage 4). The routes cross Public Square on 5 Dec with the
  holiday set out.
- The water's edge test: 19 cases, 0 failures.

### Speed

Same method as the earlier stages (`tools/downtown/fps.mjs`: Chrome, the real web export served locally, 1280x720
at device pixel ratio 2, 8 s of frames at full speed and 8 s with the CPU throttled 4x). Five views were added:
Public Square on a December night from the south-west, the rink at night, the harbour on a December night, the
harbour in July and the Square in July: 35 views. Pass marks: 58 and 30.

**The clean run (5 Dec 2026, 10:18 to 10:40, load average 6.4 falling to 5.0): all 35 views at the mark. The
slowest is the rink at night, 59.4 fps; throttled 4x the slowest is the same view, 30.7.** That run was on the
build one fix before the final one (the fix only removes drawing: see below). The final build could not be
measured cleanly, as set out under "The final build" below; stage 6 ran the table again, also on a busy machine (see there).

**What this stage found.** The first two runs put three Public Square views 1 to 4 fps under the mark. Trying
things one at a time on the slowest of them (the north view) showed it was not the holiday set, and not street
life:

| Tried on public_square_north | fps | primitives |
| --- | --- | --- |
| as built | 56 to 58 | 1,902,000 |
| street life off | 58.5 | 1,806,000 |
| sun shadow in 2 splits instead of 4 | 60.1 | 1,307,000 |
| every street tree hidden | 60.1 | 611,000 |

Two thirds of everything drawn at the Square was street trees, and most of that was their shadows: a tree within
150 m is drawn as its full model, and the sun's shadow is drawn in four splits, so each such tree was drawn up to
five times a frame. The Square has 95 trees. It had been at the limit since stage 2 (59.9 in stage 4's table).

**What was changed** (all in `scripts/downtown/`, nothing shared):

- The strings of lights in the Square's trees (60,000 triangles) no longer cast shadows.
- Downtown's trees cast their shadows from lighter models (`scripts/downtown/tree_shadows.gd`): the full model
  only for trees within 35 m, the far model (a tenth of the triangles) from there to 150 m, each holding only the
  trees in its range. The trees look the same, and so do their shadows in before-and-after pictures of the Square
  in December and July. `?dt-tree-shadows=off` gives the old shadows, to compare.
- (The final fix.) A shadow model with no tree in range is hidden: an empty one was still being handed to the
  renderer.

The last two columns are what the renderer draws per frame, stage 4 against the final build. Over the 30 views
of stage 4 it is down 27% (Public Square 1.58 M to 0.99 M, its north view 1.88 M to 1.15 M, the Mall 1.64 M to
0.86 M), with the holiday set in place. Campus is unchanged; its trees are drawn the same costly way, which is
the main build's to decide.

| View | fps | worst frame ms | fps at 4x CPU | worst ms at 4x | draw calls | primitives, stage 4 | primitives, final build |
| --- | --- | --- | --- | --- | --- | --- | --- |
| campus_spawn | 60.1 | 18.8 | 36 | 98.4 | 733 | 979,320 | 979,260 |
| euclid_seam | 60.1 | 18.7 | 36.6 | 51.4 | 639 | 605,917 | 632,447 |
| playhouse_square | 60.1 | 18.8 | 33 | 51.9 | 607 | 493,777 | 538,589 |
| euclid_e9 | 60.1 | 18.8 | 36.9 | 50.8 | 636 | 765,260 | 709,416 |
| east_4th | 60.1 | 18.7 | 38.4 | 51.5 | 505 | 663,689 | 492,085 |
| public_square | 60.1 | 18.7 | 34.7 | 68.4 | 645 | 1,575,483 | 992,092 |
| public_square_north | 60.1 | 18.7 | 33.1 | 51.7 | 829 | 1,884,899 | 1,149,483 |
| tower_city | 60.1 | 18.7 | 36.8 | 51.1 | 576 | 1,071,659 | 690,033 |
| gateway | 60.1 | 18.7 | 41.4 | 51.1 | 440 | 602,832 | 480,700 |
| mall | 60.1 | 18.7 | 36.2 | 50 | 790 | 1,643,186 | 857,618 |
| e9_lakefront | 60.1 | 18.7 | 41.3 | 50 | 574 | 869,994 | 632,954 |
| rock_hall | 60.1 | 18.7 | 42 | 48 | 487 | 1,073,852 | 669,734 |
| harbor | 60.1 | 18.7 | 43.5 | 48.3 | 434 | 634,712 | 518,194 |
| voinovich | 60.1 | 18.7 | 40.2 | 66 | 534 | 971,305 | 731,127 |
| stadium | 60.1 | 18.6 | 44.2 | 51.1 | 325 | 559,179 | 318,917 |
| warehouse | 59.9 | 35 | 36.2 | 51.6 | 750 | 1,386,937 | 907,265 |
| progressive_field | 60.1 | 18.5 | 37.4 | 51.9 | 759 | 1,018,878 | 896,790 |
| science_center | 60.1 | 18.7 | 38.8 | 65.9 | 538 | 1,138,801 | 670,967 |
| superior_library | 60.1 | 18.7 | 33.5 | 82 | 710 | 1,123,792 | 908,540 |
| lake_open | 60.1 | 18.7 | 43.7 | 66.8 | 205 | 596,574 | 422,026 |
| harbor_mather | 60.1 | 18.8 | 45.3 | 67.7 | 256 | 638,742 | 455,646 |
| euclid_shops | 60.1 | 18.6 | 34.3 | 51.8 | 732 | 639,748 | 486,582 |
| east_4th_dinner | 60.1 | 18.7 | 37.9 | 66.6 | 500 | 636,813 | 470,281 |
| public_square_rush | 59.9 | 33.5 | 32.9 | 68.2 | 641 | 1,620,029 | 986,561 |
| stadium_game_day | 60.1 | 18.6 | 43.1 | 49.9 | 409 | 625,820 | 402,048 |
| prospect_shops | 60.1 | 18.5 | 36.6 | 66.8 | 634 | 615,179 | 612,111 |
| in_butcher_brewer | 60.1 | 18.5 | 60.1 | 33.3 | 41 | 23,588 | 23,588 |
| in_cordelia | 60.1 | 18.7 | 60 | 32 | 44 | 25,920 | 96,234 |
| in_arcade | 60 | 18.8 | 59.9 | 33 | 41 | 73,835 | 97,047 |
| in_tower_city | 60.1 | 18.7 | 52.1 | 49 | 198 | 414,062 | 500,296 |
| square_holiday_night | 59.7 | 33.3 | 36.3 | 83.3 | 693 | new view | 1,034,830 |
| rink_night | 59.4 | 35 | 30.7 | 81.9 | 809 | new view | 1,174,124 |
| harbor_winter_night | 60.1 | 18.8 | 42.7 | 65.3 | 499 | new view | 710,629 |
| harbor_summer | 60.1 | 18.5 | 44.9 | 50 | 185 | new view | 438,242 |
| square_summer | 60 | 33.3 | 32 | 66 | 811 | new view | 924,078 |

Raw numbers: `docs/downtown/fps/stage5.json`.

**The final build.** Three attempts to run the table on the final build were spoiled by the machine, not the
game, and are not used:

- 10:46: the laptop was on battery under 10%; Chrome's battery saver held every view, indoors too, at exactly
  30.1 fps.
- 11:48 and 12:16 to 13:20: the machine was busy with other work (load average 10 to 23: the system's file
  indexing, other apps and sessions; on battery again from 13:06). The open-lake view, where nothing changed and
  0.42 M triangles are drawn, ran at 45 fps; a minute before the second of these runs the same view on the same
  build ran at 60.1 and 48. Its numbers are kept in `docs/downtown/fps/stage5_busy.json` for the record.

`tools/downtown/fps_quiet.sh` was written for this: it waits for a light view to measure as it should, runs the
table, and measures again any view under a mark, marking it.

**Downloads.** First download: **9.64 MB** (wasm 6.90, pck 2.68; the limit is 25). All streamed chunks: 476
files, 22.94 MB. Downtown's chunks: 207 files, 5.79 MB (198 files and 4.07 MB after stage 4). The seasonal
pieces stream by distance like any landmark, in season or out (out of season they are hidden, not skipped):
the Square's lights 1.29 MB, its tree 0.11 MB, the rink 0.04 MB, the fountain's jets 0.02 MB, Voinovich Park's
tree and lights 0.10 MB, the marina's boats 0.05 MB, the ship at each berth 0.04 MB. The two interiors with
holiday sets grew to 0.50 MB (the Arcade) and 0.37 MB (Tower City).

### Screenshots (the game's own render)

| | |
| --- | --- |
| ![](img/s5_square_night.jpg) Public Square, Sat 5 Dec 2026, 7 pm | ![](img/s5_square_july.jpg) the same view, 10 Jul 2026 |
| ![](img/s5_tree.jpg) the tree from the lawn | ![](img/s5_tunnel.jpg) Rudolph's Run |
| ![](img/s5_square_day.jpg) 5 Dec, 1 pm: lights off by day | ![](img/s5_fountain_july.jpg) the fountain in July |
| ![](img/s5_tower_city.jpg) Tower City's tree | ![](img/s5_arcade_tree.jpg) the Arcade's tree |
| ![](img/s5_harbor_night.jpg) Voinovich Park, 5 Dec, 7 pm: the tree, the ship at its winter berth, the tower's crown on the skyline | ![](img/s5_harbor_july.jpg) the harbour, 10 Jul: boats in the slips, the ship at the pier |
| ![](img/s5_goodtime.jpg) the Goodtime III at its summer berth | |

### Shared files

None touched in this stage. `scripts/world/clock.gd`'s leaf rule was read and left as it is.

### Known gaps after stage 5

- **The show itself:** the real tree and the Square's lights change colour in a show every half hour, with
  projections on Old Stone Church, the Terminal Tower's shaft and other buildings. Here the lights hold one look
  and there are no projections.
- **Superior Avenue** is closed through the Square on winter evenings for two street-curling rinks (verified
  that they exist; this season's closure hours were not found). Not built: buses still run through.
- **Not built:** the Holiday Market's stalls and fire pits (10 Dec; its crowd is in the street-life calendar), the
  kickoff day's stage and tents, the tree standing unlit before 28 Nov, wreaths in the Terminal Tower's arches,
  Tower City's snow shows and its other holiday corners, Playhouse Square's bauble and tree (on the campus map).
- **Snow:** the game's snow follows the live weather; none has fallen this season (verified, 5 Dec), so the
  December shots are bare. Nothing seasonal was added for snow.
- **The tree lights on the Square's trees** are strips along the limbs of the game's own tree shapes: chunkier
  than real strings, they do not sway with the branches, and beyond 150 m the simpler distant trees no longer
  match them. Blue reads as cyan.
- **The rink:** no projected pattern on the ice; the tent and kiosk are crowded into the one paved corner clear
  of the footpaths. **Skaters** use the walking animation slowed down, with a lean (there is no skating
  animation); seen from more than 25 m they move in small jumps (the shared crowd redraws distant people 10 times
  a second); nobody uses the gate, and skaters in view at closing time stay until the camera looks away; a player
  standing in the middle of the ice holds up the inner lanes. Not tried: a player running through a full rink.
- **The Arcade** has about 715 m of garland and 185 bows; an article gives 1,524 m and 250. Its tree stands on
  level 2 of the Euclid rotunda (level 1 there is a closed room in this model).
- **The harbour:** the ship's emblem, flags and stern lettering are left out; the pier's railing has no gap at
  the gangway; the wraps on five street lamps are placed by today's lamp rule and would not follow a change to it.
- **Speed of the final build:** not measured on a quiet machine (see Speed). Stage 6's run was on a busy machine
  too; it is to be measured again after the merge.
- **Tree shadows:** between 35 and 150 m a tree's shadow is cast by its simpler far model, so a bare tree's
  shadow gains its smaller branches as the player comes within 35 m.
- **Other seasons' events** with dates found but nothing built: the Cleveland Marathon (15-16 May 2027), the
  Air Show (4-6 Sep 2027), the summer markets and concerts on the Square (2027 dates not announced).

## Stage 6: polish and proof

**Done.** The walk from campus to the lake was made in the real game at the real time and in the real weather,
and passes; the speed table was run again for every view, on a busy Mac, so it is to be run once more after the
merge; what was wrong in this branch's own screenshots was fixed. The closing lists (sources, verified against approximate, what is left) follow this section.

### The walk, as frame strips

`tools/downtown/walk_test.gd` walked the player from the Student Center along Euclid Avenue to Public Square and
on by the Mall and East 9th Street to the harbour and Voinovich Park, the way the keys would, with a window open
and no time or weather set: **Saturday 5 Dec 2026, 2:55 to 3:07 pm Cleveland time, live weather "Fog, 50°F",
cloud 100%, wind 5 mph from the north-north-east** (the game's own feed; the HUD in each frame shows the time and
weather). A frame was saved every 200 m, the camera looking the way the walk was going.

**Result: 4,397 m, falls 0, holes 0, blocked by the map 0** (held once for a few seconds by a vehicle standing at
a light near the Rock Hall, counted apart as in stage 4). 22 frames, in order, four to a strip:

![walk 1](img/s6_walk_1.jpg)
0 to 600 m: the Student Center, Euclid Avenue on campus, a HealthLine station.

![walk 2](img/s6_walk_2.jpg)
800 to 1,400 m: Euclid Avenue downtown (a bus passes close in the first frame), shop fronts, the 5th Street
Arcades, the Cleveland Visitors Center.

![walk 3](img/s6_walk_3.jpg)
1,600 to 2,200 m: Public Square on the real date (its trees wrapped in lights, not yet lit at 3 pm), then north
on to the Mall.

![walk 4](img/s6_walk_4.jpg)
2,400 to 3,000 m: the Mall, East 9th Street, over the lakefront tracks, the Rock Hall.

![walk 5](img/s6_walk_5.jpg)
3,200 to 3,800 m: the harbour's quay, the footbridge with the Mather beyond, round the basin.

![walk 6](img/s6_walk_6.jpg)
4,000 to 4,200 m: Voinovich Park's pier with the Goodtime III at its winter berth, and the marina's docks, empty
for the winter.

Two frames at full size:

| | |
| --- | --- |
| ![Public Square today](img/s6_square_today.jpg) Public Square, 2:59 pm: the wrapped trees, the big tree and the rink's boards behind them | ![The harbour today](img/s6_harbor_today.jpg) The harbour, 3:06 pm: the footbridge, the Goodtime III laid up for the winter |

### Found and fixed

- **Public Square was at the graphics limit** (58 to 60 fps since stage 2). Cause and fix are in stage 5's Speed
  section (tree shadows): what is drawn per frame there fell by more than a third.
- **The walk's frames looked wherever the camera was last left**, often back at the player. For strips the camera
  now turns to the way ahead (`tools/downtown/walk_test.gd`, strips only; the test's rules are unchanged).
- **A walk's window can stop drawing** when another window covers it (one run saved the same picture 20 times).
  The run above was checked: no two frames are alike.
Looked over for this stage: the 22 walk frames and the picture Chrome saves of each of the 35 speed views (the
real web build). Nothing else was wrong enough to fix. Seen and left as it is: a bus passing close fills half of
one walk frame; shop windows' shelves read as coloured blocks from across the street; in fog the open lake fades
into the fog's colour (the harbour's water does not).

### Speed

**The Mac was busy all afternoon, so this table under-reads; speed is to be measured again on a quiet machine
after the merge.** That was decided with the owner on 5 Dec rather than wait longer for a quiet spell.

Same method and the same 35 views as stage 5, on the final build, 5 Dec 2026, 14:09 to 14:55. Other work was
sharing the machine throughout (the system's file indexing, a meeting recorder, the iOS simulator, other
sessions: load average 10 to 19).

- **16 of the 35 views are at both marks (58 fps, and 30 with the CPU throttled 4x).** All 16 were measured in
  the run's first ten minutes, while a control view read as it should.
- From about 14:19 every outdoor view read 40 to 50 fps, **the open lake among them (0.42 M triangles, nothing
  but water and sky, 60.1 fps whenever the machine is quiet)**, while the light indoor views stayed at 60. That
  is the machine sharing its graphics, not the game. The 19 views caught by it were each measured three times and
  the best run kept; they are marked "best of 3" and their numbers say more about the machine than the game.
- A further attempt (15:00 to 15:40) measured three views at a time between two readings of the control view and
  kept a batch only if both readings were normal. No batch qualified in 40 minutes; it was stopped.

Why the build is believed to hold 60 fps everywhere all the same:

1. Stage 5's clean run (10:18 to 10:40 the same day) had all 35 views at the mark, on a build that drew more per
   frame than this one.
2. In this run the heaviest places that were reached before the machine got busy are at the mark: Public Square
   58.6, the Mall 60.0, Tower City 60.1, the warehouse district 60.1.
3. What the renderer draws per frame is 27% less than at stage 4, when all 30 views held 60 (the primitives
   column, which does not depend on how busy the machine is).

To measure again: `tools/downtown/export_web.sh`, serve `build/web`, then
`python3 tools/downtown/fps_paired.py <url> docs/downtown/fps/stage7.json shots/downtown/fps7` (it brackets every
batch with the control view and marks anything it could not measure cleanly).

| View | fps | worst frame ms | fps at 4x CPU | worst ms at 4x | draw calls | primitives | playable s |
| --- | --- | --- | --- | --- | --- | --- | --- |
| campus_spawn | 60.1 | 18.8 | 30.8 | 98.7 | 733 | 978300 | 6.31 |
| euclid_seam (best of 3) | 60 | 33.4 | 25.5 | 200.3 | 648 | 656443 | 6.01 |
| playhouse_square (best of 3) | 58.1 | 33.5 | 28.9 | 83.4 | 608 | 543419 | 7.78 |
| euclid_e9 | 60.1 | 17.7 | 34.9 | 51 | 648 | 746200 | 6.09 |
| east_4th | 60.1 | 17.7 | 34.5 | 50.8 | 517 | 534351 | 6.02 |
| public_square | 58.6 | 34.3 | 32.2 | 50.9 | 652 | 1011755 | 6.22 |
| public_square_north (best of 3) | 57.8 | 34.3 | 29.5 | 67.6 | 834 | 1165015 | 6.39 |
| tower_city | 60.1 | 17.7 | 33.4 | 50.9 | 590 | 738233 | 6.18 |
| gateway | 60.1 | 17.7 | 36.9 | 50.9 | 447 | 507306 | 6 |
| mall | 60 | 33.3 | 34.7 | 51.6 | 794 | 880728 | 5.8 |
| e9_lakefront | 59.5 | 34.2 | 36.3 | 66.9 | 576 | 648974 | 5.81 |
| rock_hall | 60.1 | 18.6 | 40 | 50.2 | 491 | 706210 | 5.87 |
| harbor | 60.1 | 18.7 | 41.8 | 51.4 | 445 | 570374 | 6 |
| voinovich (best of 3) | 54.2 | 35.2 | 36 | 66.9 | 541 | 744029 | 6.67 |
| stadium | 60.1 | 18.7 | 44.5 | 51.5 | 325 | 340457 | 5.96 |
| warehouse | 60.1 | 18.5 | 33.4 | 51.8 | 759 | 937597 | 6 |
| progressive_field (best of 3) | 51.1 | 35.3 | 30.2 | 68.2 | 765 | 904670 | 5.67 |
| science_center (best of 3) | 47.1 | 35.4 | 35.2 | 99.8 | 538 | 673847 | 5.66 |
| superior_library (best of 3) | 44.5 | 35.4 | 29.7 | 67 | 710 | 908600 | 6.86 |
| lake_open (best of 3) | 47.8 | 34.4 | 38.7 | 66.4 | 205 | 422986 | 5.8 |
| harbor_mather (best of 3) | 49.5 | 34.3 | 38.7 | 50.6 | 256 | 455586 | 6.01 |
| euclid_shops (best of 3) | 49.2 | 34.2 | 29.4 | 66.1 | 732 | 486582 | 6.62 |
| east_4th_dinner (best of 3) | 47.6 | 34.4 | 33.7 | 51 | 500 | 469321 | 6.21 |
| public_square_rush (best of 3) | 41.4 | 34.4 | 27.1 | 100.9 | 638 | 986181 | 6.91 |
| stadium_game_day (best of 3) | 47.3 | 34.3 | 37 | 67.7 | 409 | 402048 | 6.04 |
| prospect_shops (best of 3) | 46.1 | 34.4 | 28.8 | 67.2 | 634 | 611151 | 6.6 |
| in_butcher_brewer | 60 | 17.6 | 59.8 | 50.5 | 41 | 23588 | 6.93 |
| in_cordelia | 60.1 | 17.6 | 59.8 | 34.2 | 44 | 96234 | 5.91 |
| in_arcade | 60 | 17.7 | 59.9 | 33.3 | 41 | 97047 | 6.18 |
| in_tower_city | 60 | 17.6 | 49.4 | 49.9 | 198 | 500524 | 6.01 |
| square_holiday_night (best of 3) | 39.4 | 34.4 | 30.6 | 51 | 693 | 1033870 | 7.05 |
| rink_night (best of 3) | 40.7 | 35.2 | 29.2 | 83.4 | 819 | 1199266 | 6.9 |
| harbor_winter_night (best of 3) | 43 | 34.4 | 34.7 | 50.8 | 499 | 709609 | 6.22 |
| harbor_summer (best of 3) | 47.2 | 35.3 | 41.2 | 51.2 | 190 | 437282 | 5.44 |
| square_summer (best of 3) | 43.5 | 35.4 | 28 | 68.4 | 810 | 921328 | 6.27 |

Raw numbers: `docs/downtown/fps/stage6.json` (each re-measured view keeps its other runs). First download:
9.64 MB of the 25 MB allowed; downtown's chunks 207 files, 5.79 MB; all streamed chunks 476 files, 22.94 MB.

### Tests

On the final branch, rebased that afternoon onto the newest `main` (`2ed70a6`, which had gained the wardrobe and
polish work: one conflict, in `export_presets.cfg`, settled by keeping main's lines and adding the two downtown
exclusions to them), 5 Dec 2026, 15:44 to 15:59:

- `tools/test/all.sh`: **all 24 tests pass** (stairs: 201 flights, 804 walks, 0 failed; furniture: 45,003 things in 52 interiors, 0 failures).
- Walk-in test: 31 door walks and the Terminal Tower passage, 0 failures.
- The downtown walk test: 5 routes, 0 falls, 0 holes, 0 blocked by the map (held up by a standing vehicle four
  times in all, counted apart).
- The water's edge test: 19 cases, 0 failures. Street-life test: pass. Seasons test: pass.

The web build was not exported again after the rebase, so the download sizes above are from the build before it;
main's own additions since then are not in them.

### Shared files

None touched in this stage.

## Closing lists (all six stages)

### Sources

Every source, with the date it was viewed and what was taken from it, is in the 34 research files
(`research/downtown-2026-12-04.md` is the index; about 550 links in all). By kind:

| Kind | Used for | Where listed |
| --- | --- | --- |
| OpenStreetMap (Overpass extracts of 4 and 5 Dec 2026; ODbL, already credited in game) | every position and outline: buildings, streets, walks, rail, parks, the shoreline, piers, breakwaters, lights, mapped trees, lamps and signals | the index, stage 1; `-lake.md` |
| Official and owners' sites | current names, opening hours, the Tower City directory and maps, the Arcade's hours, the rink's hours, holiday dates, sailing dates | each landmark's file; `-shops.md`, `-interiors.md`, `-holiday.md`, `-seasons.md`, `-harbor-seasons.md` |
| RTA timetable data (20 Nov 2026) and service notices | which lines run and how often, the HealthLine's platforms, game-day Waterfront service | `-streetlife.md` |
| Wikimedia Commons and Flickr photos under CC licences, news photos, architects' photos | the look of every landmark, the skyline from five viewpoints, the lake, the interiors, the holiday set. Reference only | each file, with file name, author, date and licence |
| Measured drawings and surveys | the Arcade (HABS, 1962), heights from the sources in `-heights.md`, quay heights (USGS lidar), lake level, Lake Erie's ice record (NOAA GLERL, 1973 to 2025) | `-arcade.md`, `-interiors.md`, `-heights.md`, `-lake.md` |
| Open street-level imagery (Mapillary) | once, to confirm a fenced car park on Prospect Avenue | `-shops.md` |

**No photo is in the game.** Nothing was traced or copied into a texture, so there is no new credit to add (the
"Textures from photos" list in the index is empty). No Google Street View or Google Maps imagery was opened.
Photos viewed are kept in `private/downtown/` on this machine only, outside git. Where Commons was rate-limiting,
a photo's licence is recorded as "not checked"; that would matter only if it became a texture.

### Verified, approximate, no reference

Each stage's "What was built" table labels every item; the research files label every feature. In short:

**Verified** (a dated source shows or states it)

- Where everything stands: building outlines, streets, walks, rail, shoreline, piers, breakwaters (as mapped).
- The named form of 17 landmarks: the Terminal Tower's shaft and crown, Key Tower's tiers and pyramid, 200 Public
  Square's bent slab, the Society for Savings Building, the Soldiers' and Sailors' Monument's plan, Public
  Square's layout, Old Stone Church's front, the Arcade's two fronts and its interior's measured hall, both
  library buildings, the Huntington Building's fronts, East 4th Street's paving and lights, Progressive Field's
  frame and light towers, Rocket Arena's glass wall, the Rock Hall with its 2026 wing, the Science Center with its
  parked turbine, the stadium's decks, the harbour's two ships and script sign.
- Current names as plain text (161 named buildings, 46 shop fronts, ten names corrected from the map's), and the
  closed and vacant ones shown as such (The Centennial, Landmark Office Towers, the Rockefeller Building, Erieview
  Tower; vacant and closed shop units).
- The water level under the quay, the two pierhead lights' positions and flashes, the bollards and chain.
- Transit: which bus and rail lines run and how often, the bus-only roadway through Public Square, the
  HealthLine's stations, the Waterfront Line on game days only.
- Dates: 255 events to April 2027, the rink's season and hours, the tree lighting on 28 Nov 2026 at 5:30 pm, Tower
  City's tree to 31 Dec, the Goodtime III's 2026 and 2027 seasons.

**Approximate** (real, but sized, placed or coloured by judgement)

- Almost every height and dimension inside a landmark's verified form; window grids; column counts.
- Heights of 144 buildings from mapped levels or a sourced storey count; street widths from lane counts.
- 43 skyline buildings' wall material and colour (real, from a photo; generic window grid); 14 East 4th fronts.
- The lake's waves, colours, reflections and the look of its ice; quay walls away from the basin; breakwater
  size.
- Traffic's hourly shape, every crowd size, lead and clear-out times round events.
- Interior sizes and layouts (Tower City, the two restaurants, the Terminal Tower passage).
- Seasonal: the days the tree, lights and jets come down or go off; the usual dates used for any year after
  2026-27; the Terminal Tower's holiday colours; the Arcade's holiday weeks; the Goodtime III's winter berth; every
  seasonal piece's sizes.

**No reference** (made by rule, copied from nothing)

- Walls and windows of every building without a photo (19 of the top 69 by size among them); 236 guessed heights.
- 2,373 rule-placed trees and 534 rule-placed lamps.
- The form of each shop front and the room drawn behind its glass.
- Rear and party walls and roofs of most landmarks; shop insides at Tower City; the HealthLine islands' form.

### Speed

- Stage tables: stages 1 to 3 (each under its Speed heading; those three were measured with the camera facing
  away from each view's target, as stage 4 found and says), stage 4 (30 views, all at the mark), stage 5 (35
  views, all at the mark in its clean run: the last clean measurement), stage 6 (35 views on a busy Mac: 16 at
  both marks, the rest under-read; see its Speed section).
- **To do after the merge: measure the whole table again on a quiet machine.**
- First download: 9.64 MB of the 25 MB allowed. Downtown streams by distance in 207 chunks, 5.79 MB in all.

### Screenshots

Each stage has its own screenshot table (`docs/downtown/img/s1_*` to `s6_*`), and stages 2, 3 and 5 have
side-by-side tables against the photo each view was checked with (the photo by link, not copied).

### Shared files

The table at the top of this report is complete: eight entries, none added since stage 4.

### What is left

Each stage's "Known gaps" list stands. The ones that matter most, and what would close them:

**For the merge**

0. Measure speed again on a quiet machine (stage 6's table was taken while the Mac was busy).
1. `tools/export_web.sh` (shared, not changed here) rebakes campus and empties `world/chunks`: run
   `tools/downtown/bake.sh` and `tools/downtown/bake_lake.sh` after it, or add those two lines to it.
2. Three landmarks stand over plain boxes of the old campus map (Progressive Field, Rocket Arena, the Huntington
   Building). Add ids 3421281, 25312465 and 4682394 to the campus bake's skip list, then drop the enclosures.
3. Four campus-map buildings seen from afar are too pale or too blue (Reserve Square, "Sphere", PNC Center, Bohn
   Tower): add their tones to the campus build's `data/building_refs.json`.
4. Campus trees cast their shadows the costly way downtown's did; `scripts/downtown/tree_shadows.gd` shows the
   fix, which the main build could adopt for the campus tiles.
5. The in-game map (M) still shows campus only; the minimap follows the player downtown.

**Not built**

- The flat world: no slope down to the lake, no elevated Shoreway or bridges, no level change through the Arcade
  or down to Tower City's concourse.
- Tower City's rail station, Station Court, the casino and hotels; the Arcade's levels 3 to 5; the Rock Hall's
  inside; any interior beyond the four.
- The holiday light show's changing colours and projections, the Superior Avenue closure and curling rinks, the
  Holiday Market's stalls; summer markets, the marathon and the air show (dates found).
- Night floodlighting of stone fronts; carved detail; statues are dark massing with no likeness.
- Swimming or a splash when the player falls in; the lake has no bed.

**Simplified**

- One headway per rail line all day; trains pass behind Tower City.
- Shop fronts are plain forms by rule, 32 with hours by rule.
- Skaters use a slowed walk; distant people move in small steps.
- Ice is a smooth sheet; the breakwater is a flat band.
