# Public Square's winter set, 2026–27: what was built

Built 5 December 2026. Three seasonal landmark modules, each shown only inside its dates in
`scripts/downtown/seasons.gd`:

| Module | Season key | Shown | Triangles |
|---|---|---|---|
| `tools/downtown/landmarks/se_square_tree.gd` | `square_tree` | 28 Nov 2026 5:30 pm – 5 Jan 2027 | 6,140 |
| `tools/downtown/landmarks/se_square_lights.gd` | `square_lights` | 28 Nov 2026 5:30 pm – 16 Feb 2027 | 60,782 |
| `tools/downtown/landmarks/se_square_rink.gd` | `square_rink` | 27 Nov 2026 – 16 Feb 2027 | 3,226 |
| Total | | | 70,148 (budget 80,000) |

Facts and their labels come from `research/downtown-2026-12-05-holiday.md` (sections 1 to 3). Labels here:
**verified** = a 2026-season source says it; **approximate** = an older season's photo, or scaled from a photo;
**no reference** = chosen here. Source short names (WL-map, WL-partner, WL-skating, ...) are the ones that file
lists. Photos were looked at only; nothing from a photo is in the game. No logos: every sponsor panel is plain.

Checked with `tools/downtown/landmarks/try.sh` only (one module at a time over the existing bake, day and night,
eye level and from above). No full bake was run, and the collision was not walked in the game.

Coordinates are world metres (+x east, +z south). "Grid east/south" means along the Square's street grid
(yaw 0.578 rad, as `public_square.gd`).

## 1. The holiday tree (`se_square_tree.gd`)

| Thing | Value | Label | Source |
|---|---|---|---|
| Place | centre (-1551.5, 297.2): the centre of the big north lawn's south edge, on the Ontario Street line, 20 m north of Superior Avenue's centre line | verified (the spot); the metres are scaled from the map | WL-map 2026 (`sitemap2026_v.jpg`) |
| Height | cone tip at 15.24 m (50 ft) | verified | WL-partner, WL-kickoff, WKYC, FOX8 |
| Shape | a regular cone with straight sides, foot diameter 7.6 m (half the height), foot 0.7 m above the ground | approximate | Commons photos 30 Nov 2024 and 15 Dec 2025 (`Winterland_Cleveland_12-2025_3.jpg`) |
| Tiers | 12, each stepping in 0.2 m under the next | no reference | low-polygon reading of "dense artificial cone" |
| Colour | dark green 0x16402a | approximate | same photos |
| Lights | 2,022 points, 11 cm squares, in rings 0.28 m apart; green 0x38e860, with every seventh ring red 0xff3324 (7 thin red bands) | approximate (Dec 2025 look); count and spacing no reference | `Winterland_Cleveland_12-2025_3.jpg` |
| Topper | a six-armed snowflake star in two upright planes, cool white 0xe2f0ff, 1.1 m across, centre at 15.86 m (top 16.4 m) | approximate; size no reference | Commons photo 15 Dec 2025 (close-up) |
| Fence | a closed ring of 16 plain panels, radius 4.5 m, 1.1 m high, dark green 0x1b4630 with a plain lighter panel 0x24583c on each, posts 0x14301f | approximate (a low ring of dark green panels); radius, panel count no reference | `Winterland_Cleveland_12-2025_3.jpg` |
| Fence lights | 12 warm white points (0xfff0cc) along the top of each panel | approximate | same photo |
| Ornaments | none | approximate | photos show none |

Solid: the cone (every tier) and the fence ring (panels and posts). Not solid: lights, star.
The fence stands 3.7 m from the nearest mapped path centre line (the north sidewalk of Superior Avenue) and 7.7 m
from the nearest mapped tree.

## 2. The lights (`se_square_lights.gd`)

### Trees

| Thing | Value | Label | Source |
|---|---|---|---|
| Which trees | the 95 mapped trees (`data/downtown/world.json` "trees") within 125 m of (-1542, 315); none is within 6 m of the holiday tree or inside the rink, so all 95 are lit | approximate ("every tree on the Square and along its kerbs") | Commons photos 2023–25; aerial Nov 2025 (`aerial_nov25_v.jpg`) |
| Amount | "half a million additional lights" | verified (the claim); the model has about 28,000 light strips and points | WL-kickoff, WKYC, FOX8 |
| Look | trunk and branches tightly wrapped: a spiral band up the trunk (12 cm wide, 0.45 m a turn), dashes of string along boughs (44 x 9 cm, 2.6 a metre), branches (36 x 7 cm, 1.15 a metre) and thicker twigs (30 x 5 cm, 0.6 a metre); 250 points over each spruce | approximate | `Winterland_Cleveland_12-2025_3.jpg` |
| Colours | one per tree: warm white 0xffe0a0 (11 trees), cool white 0xe4f0ff (10), green 0x3ee868 (14), blue 0x3f7dff (16), purple-pink 0xe45cf2 (17), red 0xff3b30 (14), amber 0xffa326 (13) | approximate (the set of colours); which tree has which: no reference (a hash of the tree's position) | photos 2023–25; undated aerial on the 2026 kickoff page |

The game's own trees are bare from December to March and were not changed. To put the lights on the real limbs the
module builds the same eight tree shapes with `tools/outdoor/flora.gd`'s own functions and seeds, and repeats its
random draws per mapped tree (kind, size, spin). 83 of the 95 trees are leafy kinds, 12 are spruces.

### Light tunnels

| Thing | Value | Label | Source |
|---|---|---|---|
| Names | "Prancer's Path", "Rudolph's Run" | verified | WL-partner |
| Prancer's Path, place | over the mapped footpath along the east edge of the lawn's north-east lobe, from (-1526.1, 285.6) to (-1522.9, 258.2) | verified ("along the northeastern quadrant of the lawn"); the exact path no reference | WL-partner |
| Rudolph's Run, place | over the mapped footpath along the lawn's south-west edge, from (-1579.9, 315.9) to (-1609.5, 306.1) | approximate (an undated aerial shows a tunnel on the lawn's south-west side); 2026 place no reference | "Lighting-ceremony.png" on the 2026 kickoff page |
| Lengths | Prancer's Path 27.6 m (24 arches), Rudolph's Run 31.2 m (27 arches) | "Prancer's is slightly shorter": verified; the metres: no reference | WL-partner |
| Arches | 3.5 m wide, 3.0 m high, every 1.2 m, 8 cm tubes; 7 light strings from arch to arch; cool white 0xeaf3ff | approximate (white arched tunnels); sizes no reference | aerial Nov 2025 |
| Picture frames | Prancer's Path only: 6 lit frames (1.4 x 1.2 m on two legs, gold 0xffd98a), on one side then the other | "staggered, sparkling picture frames": verified; their look: no reference | WL-partner |
| Name boards | a dark green board (2.7 x 0.5 m) with the name in plain text over each end | no reference | — |

Nothing in this module is solid: people walk through the tunnels (seen in the try shots). Arch feet stand 0.55 m
or more from the Square's kerbs and 1.0 m or more from its light poles.

## 3. The rink (`se_square_rink.gd`)

| Thing | Value | Label | Source |
|---|---|---|---|
| Shape, size | an oval, 30.18 x 20.12 m (99 x 66 ft), long axis along the grid's east-west | verified | WL-skating; WL-map |
| Place | centre (-1521.76, 340.45): the fountain's centre (`public_square.gd` WATER_C) moved 1.0 m east in the grid | verified (on the fountain plaza, between the cafe and the monument); the shift: see below | WL-map, WL-skating |
| Ice | pale blue-white 0xcfe4f1, with a faint glow in its own colour | approximate (lit blue or teal at night) | `Winterland_Cleveland_12-2025_1.jpg`; aerial Nov 2025 |
| Barrier | 44 panels of 1.77 m: a white board 0xf2f3f1 to 0.56 m, a green kick strip 0x1f7a48 to 0.17 m, a clear panel to 1.04 m, a white rail to 1.10 m, white posts | approximate | `Winterland_Cleveland_12-2025_1.jpg` |
| Gate | a 2.5 m opening at the west tip, (-1534.4, 348.7), between two green posts | no reference | — |
| Apron | a pale grey ring 1.4 m wide round the boards, flat | no reference (it hides the edge of the dry fountain, see faults) | — |
| Skate-rental kiosk | (-1539.25, 343.0): a flat-roofed hut 2.2 x 3.0 m, 2.5 m high, dark blue-grey 0x39424a, roof slab 2.9 x 3.7 m, pink lights 0xff4f9c along the roof edge, a lit serving window on the south end, plain-text signs "Skate Rental" | exists, on this plaza: verified; small flat-roofed kiosk with coloured edge lights just west of the rink: approximate; size, colours, exact place: no reference | WL-skating; aerial Nov 2025 |
| Tent ("Cheer Garden") | (-1540.0, 351.5): a white marquee 3.5 x 6.0 m, eaves 2.3 m, ridge 3.45 m, a 1.8 m door towards the gate; a counter, two standing tables and a heater inside; a plain-text sign | a heated tent beside the rink selling drinks, and its name: verified; look, size and place: no reference (white marquees: approximate, aerial Nov 2025) | WL-partner |

Why these places: the mapped footpaths ring the fountain closely, and nothing solid may stand within 2 m of a path
centre line. With the oval centred on WATER_C the big spruce south of it would hang over the boards; 1.0 m further
east it clears them. Distances as built:

| | nearest path centre line | nearest mapped tree | nearest bench of the Square |
|---|---|---|---|
| Rink boards | 2.56 m | 3.45 m | 1.85 m |
| Kiosk (walls / roof edge) | 2.72 m / 2.27 m | 2.81 m | 1.06 m |
| Tent | 2.74 m | 3.23 m | 1.71 m |

Kiosk to boards 1.9 m; tent to boards 4.3 m; kiosk to tent 3.3 m; cafe to rink 17 m. All three stand inside
`public_square.gd`'s PLAZA outline. No limb of a nearby tree passes through the tent, the kiosk or the boards
(checked against the tree shapes).

Solid: boards, kick strip, rail, clear panels, posts, the kiosk, the tent's walls, counter and heater. Not solid:
the ice (the player walks in through the gate on the ground), the tent's roof, lights.

## Skaters (`scripts/downtown/skaters.gd`)

People on the ice while the rink is open. They are walkers of downtown's own pool (`street_crowd.gd`, which is a
`scripts/crowds/outdoor.gd`), drawn by the shared crowd: no new people, no new draw calls, and nothing in
`scripts/crowds/` or `scripts/npc/` was changed. `--dt-skaters=off` leaves them out; `--dt-skaters=N` puts N on
the ice whatever the day, hour and frame-rate cap (N up to 40; about 30 find room).

### Labels

| Thing | Value | Label |
|---|---|---|
| When | exactly while `Seasons.rink_open()` is true: the rink's dates and opening hours | verified (WL-skating; 27 Nov's hours taken as a Saturday's, see `seasons.gd`) |
| Room on the ice | up to 150 skaters fit the real rink; the game never puts more than 14 there | verified (the 150); the 14 is a choice |
| How many | 0 when shut; 6 on a weekday (Tue to Fri, and holidays that fall on a weekday); 14 on a Saturday or Sunday and from 21 to 31 December; half of that at the opening minute, all of it from half an hour on; thinning over the last 45 minutes to 4 in 10; then times the pool's frame-rate cap (0.15 to 1) | approximate: no count was published, the numbers are a rule |
| Direction | counter-clockwise seen from above | no reference (the usual rule at public rinks) |
| Lanes | ovals of the rink's shape, 2.5 to 8 m inside the boards on the short axis (3.75 to 12 m on the long one) | no reference |
| Speeds | 2.5 to 5 m/s each; one in four is slow (2.5 to 2.9 m/s) and keeps 2.5 to 3 m from the boards; nobody turns harder than 4.5 m/s2, so the inner lanes are slower | no reference |
| Look | the pool's walkers as they are (winter clothes from the shared crowd), feet at y 0.105; the walking animation at a third of the real speed, leaning forward (2 degrees per m/s) and into the turn (up to 13 degrees) | no skating animation exists: the walk stands in for it |

By day and hour (before the frame-rate cap):

| Day | open | at opening | +15 min | from +30 min | 30 min before closing | 15 min before | last minute |
|---|---|---|---|---|---|---|---|
| Sat (5 Dec 2026) | 12:00 to 22:00 | 7 | 11 | 14 | 11 | 8 | 6 |
| Sun | 12:00 to 20:00 | 7 | 11 | 14 | 11 | 8 | 6 |
| Mon | shut | 0 | | | | | |
| Tue to Fri | 17:00 to 22:00 | 3 | 5 | 6 | 5 | 4 | 2 |
| 21 to 31 Dec (24 and 31 Dec 12:00 to 16:00, 25 Dec 15:00 to 21:00, the others 12:00 to 22:00) | | 7 | 11 | 14 | 11 | 8 | 6 |
| Fri 27 Nov 2026 (opening day), Mon 18 Jan and Mon 15 Feb 2027 (holidays) | as `seasons.gd` | 3 | 5 | 6 | 5 | 4 | 2 |
| Any day with no rink (10 Jul 2026) | | 0 | | | | | |

### How it works

- **Taking a walker.** `outdoor.gd`'s `_walk()` leaves alone every walker whose `rank` is above the share that is
  out at this hour (it parks it once, while `on` is set). A skater is a pool walker given rank 2.0 and `on =
  false`: the walking code skips it, and `skaters.gd` writes its place, heading and stride to the shared crowd
  with the same two calls `_walk()` uses (`set_xform`, `set_speed`). Walkers are taken from the end of the pool,
  the last to be out on the streets, so the streets lose nobody unless they are nearly full; one that is walking
  in view is never taken.
- **Handing back.** The walker gets its own rank back and is parked. If its rank is out at this hour, `_walk()`
  puts it on a footway out of sight on its next pass by its own `_relocate()`.
- **When.** Four times a second: the camera within 250 m of the rink's centre (270 m to leave), the number
  wanted from the clock (looked up every 5 s) times the pool's cap. When the camera has just come near, or the
  pool has just woken or come back outdoors, the ice is filled at once (nobody can have been watching: people are
  not drawn beyond 150 m). After that a skater joins only at a spot off screen (one every 2 s) and leaves only
  while off screen, so nobody appears or vanishes in view. When the camera goes further than 270 m, or the pool
  is put away (asleep, or indoors with the outdoors hidden), all are handed back at once.
- **Moving.** Each skater has an angle round the oval and a lane (the oval scaled by `s`). Others are compared in
  those terms: the angle says who is ahead, the lane who is beside (lanes less than 0.9 m apart count as one; a
  skater changing lanes takes up every lane on its way). Behind a slower one it slows to follow 1.1 m back, and
  moves one lane (1.4 m) inwards, or outwards, to pass when that lane is free; 4 s later it goes back towards its
  own lane, a lane at a time, when that side is free.
- **The player on the ice** is treated the same way: a skater whose lane passes within 1 m slows down behind and
  moves over to go by 1.3 m to the side (as near as 1.5 m to the boards if it must), or stops 1.3 m short when
  there is no way round. No step ever ends within 0.8 m of the player. Close to the player the shared crowd's
  own capsules (`scripts/crowds/bodies.gd`) make the skaters solid, as they do every walker.
- **Cost.** Plain arithmetic on packed arrays; no physics queries, no allocation per frame (joining and leaving
  read the camera's frustum, four times a second at most). Beyond 175 m the skaters are stepped every fourth
  frame. Measured on the desktop build, Public Square, Sat 5 Dec 2026 7:30 pm, 20 s (`--prof`): `dt_crowd` 0.52
  to 0.59 ms a frame with skaters, 0.48 to 0.55 ms with `--dt-skaters=off`; with the cap pinned and exactly 14
  skaters (`--dt-walkers=170 --dt-skaters=14`) 0.68 to 0.70 ms against 0.64 to 0.67 ms: about 0.03 to 0.04 ms a
  frame.

### Checks

`tools/downtown/street.sh` (26 skater lines): the numbers by day and hour, and that some skate exactly while
`rink_open()` is true, every quarter hour from 20 Nov 2026 to 20 Feb 2027; the oval is `se_square_rink.gd`'s;
14 skaters moved for 90 s with a player standing on the ice: all lanes inside the band, all counter-clockwise
(the slowest made 4.1 laps), fastest 5.0 m/s, never closer than 0.76 m to each other or 1.04 m to the player;
and with a stand-in pool and camera: 14 taken at once from the end of the pool, written at y 0.105, nobody
leaving or joining while watched, one joining every 2 s while the camera looks away, every walker's own rank
back afterwards. Outside the test, 40 random arrangements of 6 to 24 skaters for 5 minutes each. With a player
standing still (30 of them): never closer than 0.80 m to the player; with 6 or 14 skaters never closer than
0.73 m to each other, nobody stopped for longer than 17 s, and stopped 0.2 % of the time. With a stand-in
player walking across the ice (10 of them; it walks through skaters, which the real player's capsule cannot):
skaters as near as 0.55 m to each other, stopped 0.8 % of the time, the longest stop 5 s.

### Known faults

1. **Not skating.** The figures walk in slow motion while they glide; there are no skates on their feet, no
   crossovers, nobody falls, stands at the boards or skates as a pair.
2. **Steps at a distance.** The shared crowd redraws people further than 25 m from the camera ten times a second
   (`crowd_mm.gd`, its far tier). A walker moves 13 cm between redraws, a skater up to 50 cm: from across the
   Square the skaters move in small jumps. Nearer than 25 m they move every frame. Curing it means a change in
   the shared crowd (not made).
3. **Closing time while watched.** At the minute the rink shuts, the skaters still in view stay on the ice until
   the camera looks away or is 155 m off (so that nobody vanishes in view). The same at opening: nobody comes on
   while the whole rink is watched. Nobody walks on or off through the gate.
4. **A player standing in the innermost lanes** (within about 3 m of the middle) holds up the skaters of those
   lanes: there the lanes are only a few metres round, and the skaters behind queue for up to about 15 s, three
   or four close together, before they find a way round. With 24 forced skaters two came within 0.51 m of each
   other in such a queue.
5. **The tightest lanes.** The innermost lane (8 m inside the boards) is an oval of only 6.2 x 4.1 m; a skater
   there goes round in about 7 s at 2.5 m/s, which reads as circling on the spot. Passing "inwards first" also
   sends faster skaters towards these lanes for a while.
6. **No check that the rink's chunk is loaded.** The skaters follow the clock and the oval's numbers, not the
   chunk `dt_lm_se_square_rink`: in a build without it they skate over the fountain plaza.
7. A skater taken from the pool that was walking out of sight leaves a follower of its group walking alone.
8. Not tried: a phone (the pool is 90 walkers there; the same 14 skate), the web build, a real player walking
   or running through a full rink (only standing on it, and the stand-in above).

## Left out, and why

- **Street curling** on Superior Avenue (two 30 ft rinks, verified): it stands on the roadway, where the game's
  traffic runs, and this season's closure timetable was not found.
- **Holiday Market tents and fire pits** (10 Dec 2026 only) and the **kickoff-day layout** (stage, fire pits,
  trackless train, food trucks, info tent, Santa's marquee: 28 Nov 2026 only): one-day things; the season keys
  cover whole seasons.
- **Projections on buildings, searchlights, the Illuminate CLE show** and the lights changing colour with it:
  moving, timed light on other landmarks' walls; the tree and the trees' lights have fixed colours instead.
- **The moving light patterns on the ice**: a fixed faint glow instead.
- **The tree standing unlit** from mid November: the key `square_tree` starts at the first lighting, so the
  tree appears lit at 5:30 pm on 28 Nov.
- **Spectators, staff, people in the tent and at the kiosk**: no people are part of a landmark module (the
  skaters are the street crowd's: see "Skaters" above).
- **Sponsor panels** on the boards and the tree's fence: plain.
- **Patriotic Santa, wreaths on the monument, storefront windows, Terminal Tower's colours**: other modules or
  no reference.

## Known faults

1. Lights glow by day as well as by night (tree, trees, tunnels, kiosk edge): a prop face glows in its own colour
   only with a glow value above 1, and that is not tied to the night. The tent's cloth and the kiosk's window use
   the night-only warm glow.
2. The ice is drawn twice: flat on the ground layer, and as a faintly glowing sheet 3 cm above it. From above
   about 8 m only the flat one shows (the ground shader pulls flat layers towards the camera), so the glow is
   seen from eye level only. The player's feet are about 10 cm under the sheet when walking on the rink.
3. The mapped fountain outline is turned about 16 degrees from the grid, so the oval does not match it; the grey
   apron covers the difference. In the try shots the fountain's summer jets still show (old bake).
4. The tent is small (3.5 x 6 m) and stands with the kiosk and one of the Square's benches in the wedge west of
   the gate, because that is the only paved room the mapped paths leave. The real tent is probably larger.
5. "375 linear feet" of boards (WL-skating) does not fit a 66 x 99 ft oval, whose edge is about 80 m (262 ft);
   the model follows the oval (77.7 m of boards plus the gate).
6. One of the Square's own light poles stands 0.9 m outside the tree's fence, and a lawn kerb runs under the fence.
7. Tree lights follow the near tree shapes; beyond 150 m the game draws simpler trees, so the strips no longer sit
   exactly on limbs (not noticeable at that distance). They do not sway with the branches in wind. If
   `flora.gd` changes the order of its random draws, `_mapped_trees()` must follow.
8. Prancer's Path: the arches follow the path's centre line for walkers, which is not the middle of the drawn
   paving; the west feet stand about 0.3 m on the lawn. Its picture frames narrow the way to about 2.2 m (not
   solid).
9. The blue trees read as light blue to cyan once they glow.
10. Not tested: a full bake, walking into the fence, boards, kiosk and tent, and the modules seen together (try.sh
    shows one at a time).

## Screenshots

`shots/downtown/s5/`: `sq_tree_day.png`, `sq_tree_night_above.png`, `sq_lights_night.png`,
`sq_lights_night_above.png`, `sq_rink_day.png`, `sq_rink_night_above.png` (5 Dec 2026, 1 pm and 7 pm);
`skaters_sat_evening.png`, `skaters_close.png` (Sat 5 Dec 2026, 7:30 pm: 14 skaters).
