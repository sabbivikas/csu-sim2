# North Coast Harbor: the seasonal pieces as built (5 December 2026)

What was built from `research/downtown-2026-12-05-harbor-seasons.md` (the facts, photo list and labels are
there; this note says what the game now holds and where it departs from them). Four landmark modules in
`tools/downtown/landmarks/`, each shown and solid only inside its dates in `scripts/downtown/seasons.gd`.

Frame: metres, +x east, +y up, +z south; the quay is y 0, the water y -1.9 (`lake_shape.gd` WATER_Y), the
floating docks y -1.45. Labels: **verified** (a dated photo or the operator's own page), **approximate**
(scaled or placed by judgement), **no reference** (invented, plain).

| Module | Season key | Shown | Triangles | Nodes |
|---|---|---|---|---|
| `se_harbor_goodtime.gd` | harbor_goodtime | 23 May to 10 Oct | 4,368 | 7 (one mesh, six text labels) |
| `se_harbor_goodtime_winter.gd` | harbor_goodtime_winter | 11 Oct to 22 May | 3,842 | 3 (one mesh, two labels) |
| `se_harbor_boats.gd` | harbor_boats | 1 May to 31 Oct | 3,663 | 1 |
| `se_voinovich_tree.gd` | voinovich_tree | 28 Nov 2026 to 4 Jan 2027 | 6,662 | 1 |
| Total | | | **18,535** (budget 45,000) | |

The two ship modules are never shown together, so the most on screen at once is 8,031 (summer) or 10,504
(early winter). No per-light nodes anywhere: every bulb is a face of the one mesh.

## 1. Goodtime III at its summer berth (`se_harbor_goodtime.gd`)

**The ship** (`ship(lm, stern, dir, opts)`: stern point on the centre line, heading, options `lit` and `moor`).

- Size 46.0 x 12.2 m: **verified** (151 x 40 ft, operator's page). Draft: **no reference**; the hull goes 0.9 m
  under the water line so that no gap shows in a swell.
- Hull: ten stations along the length, five bands up the side. White (0xf2f2ee) with one broad royal-blue band
  (0x1b4fa8) at main-deck window level, red-orange boot-top (0xc63f27) at the water line with a thin black
  line over it: **verified** (photos G1, G2, G4). Raked stem, square transom: **verified**. The plan and flare:
  **approximate**.
- Four decks: main deck enclosed in the hull (16 dark windows a side); second deck open-sided aft with blue
  rail cloths, white posts and raked braces, and an enclosed lounge forward with raked windows; third deck
  with light-blue seat rows (0x9cc4e4) and a small house; sun deck with a red canopy (0xc7332b) aft of the mast;
  pilot house with a visor roof; one raked mast, radar bar, jackstaff, stern staff; no funnel: layout
  **verified**, every height **approximate** (scaled from photo G1: second deck 4.0 m, third 7.0 m, sun deck
  9.4 m, pilot-house roof 10 m, mast top 15 m above the water).
- String lights from the jackstaff to the mast to the stern: **verified** (G1, G9). A yellow cable with small
  bulbs that glow warm at night only.
- "GOODTIME III" in dark blue on both bows, set to the slope of the plating: **verified** as lettering, plain
  text here.
- Two mooring lines to the quay's bollards: **approximate**.
- The foredeck is drawn at second-deck level behind the bulwark. The research says "on the main deck"; with
  the approximate heights this is where a flat deck fits behind the bow's bulwark. **approximate**.
- Solid: the hull only (the player cannot walk through it or onto it). Nothing above the hull's sides is.

**Where.** East face of the East 9th Street pier, port side to the quay, bow north: **verified** (photo of
Aug 2019, the aerial, the harbor district's page). Along the pier: **approximate**.

- Stern (centre of the transom) at (-1688.26, -866.04); bow at (-1714.15, -904.07); heading (-0.5627, -0.8267),
  that is, along the pier's east face towards the lake.
- The stern is 60 m along the face from its south corner (-1660.0, -812.7), 3 m north of the ticket office; the
  bow is 106 m along, about 12 m north of the south side of Nuevo (research: "about level" with it).
- 0.8 m of water between the quay and the ship's side.

**The railing gap.** The task said to use the gap `harbor.gd` leaves for the excursion boat. There is none:
`_basin_edge` runs bollards and chain along the whole east face (0.6 m in, about every 3 m). `harbor.gd` was
not edited. Instead the boarding stage is a steel platform 2.4 m long and 0.62 m high set between two bollards
so that it covers the chain between them, with a ramp up to it from the south along the chain's landward
side. From the stage an aluminium gangway with handrails slants down and forward to a door in the port side
12.35 m from the stern (the stage is about 69 m along the face). Form and place: **approximate** (no clear
photo of the gangway); the door's place: **no reference**. Stage, ramp and gangway are solid.

**The ticket office.** Single-storey blue-and-white modular building with a blue gable roof, long axis along
the pier, on the pier's east edge just south of the stern: **verified** (2025 photo). Built on the
mapped building outline 925753252 (corners (-1697.3, -856.0), (-1688.4, -842.2), (-1685.1, -844.3),
(-1693.9, -858.1); 16.4 x 3.9 m; centre about (-1691.2, -850.2)), taken to be the office: **approximate**.
Walls blue (0x1b4fa8) over a grey skirt with a white band under the eaves, roof 0x2458a6, dark windows along
the east and west sides, a door and a ticket window in the north end with a small porch, white rails and
steps: **approximate**. Signs in plain text: "GOODTIME III" on both gables, "TICKETS" on the north end and the
east side. Solid.

The module declares `const REPLACES := [925753252]` so the bake removes the plain grey block the map makes of
that outline. Until that bake the grey block (10.3 m tall) and the office stand in the same place; see the
faults.

**Left out on purpose:** the circled "G" emblem at the stem (a brand mark), the web-address banner, flags, the
name boards on the pilot-house deck, the stern lettering, people.

## 2. Goodtime III at its winter berth (`se_harbor_goodtime_winter.gd`)

The same `ship()` with `lit` false (cabin windows dark; the string lights are kept, as in the March 2016
photo), no office, no gangway, two mooring lines.

- Inner basin's north wall (south edge of Voinovich Park), bow east, port side to the wall, stern near the
  script sign: **verified** as the berth (district page; photos of 16 Mar 2016 and 10 Apr 2021). That it lies
  there this winter: **approximate** (no photo of winter 2026-27).
- Stern at (-1804.23, -807.33); bow at (-1766.02, -832.94); heading (0.8307, -0.5566).
- The stern is 40 m along the wall from the bridge corner (-1841.3, -790.8); the sign's middle is at 33.7 m, so
  the sign keeps its view across the basin. 0.8 m of water between wall and ship. **approximate**.

## 3. The marina in season (`se_harbor_boats.gd`)

Twelve boats in 53 mapped slips, at the south end: **approximate** (an ordinary summer day; the count changes
daily). The mix, mostly white motor cruisers, a few sailboats, an occasional dark hull, a larger yacht on an
outer dock: **verified** (photos of 2019 to 2024). Every boat's form is plain and made by rule; none copies a
real boat. Lengths, kinds, bow in or out, bottom paint and the three dark hulls come from a fixed hash, so the
marina is the same every run.

- A-dock (the middle spine and its fingers 2 to 4) and the dock along the south wall: six boats, 8.2 to 13.2 m,
  one of them a sailboat with a bare mast and a blue sail cover.
- East dock (fingers B1 to B3 beside the pier): three boats about 9 m, one a sailboat.
- West dock (fingers C4, C5): two cruisers, 10.8 and 13.0 m.
- The yacht, 20.4 m, on the outer (west) side of the west dock's spine towards its south end, bow north:
  centre about (-1779.5, -743.3).
- Three kinds of cruiser: express (open cockpit, raked windscreen), flybridge, hardtop. Each has a hull, deck,
  cabin, dark windscreen and a bow rail.
- Each boat lies in open water beside a finger, 0.35 m off it and 0.8 m off the spine, clear of docks and gangways (checked from above:
  `hb_marina.png`).
- Solid: hulls, decks and cabins. Masts, rails and kayaks are not.

**Rentals (2026):** orange sit-on-top kayaks on a rack, one white swan pedal boat with a black face and an
orange-red bill, one yellow duck pedal boat with a brown deck: **verified** (photos of summer and 1 Oct 2026).

- Rack (its two posts solid): eight kayaks 3.2 m long, two on each of four tiers, about (-1737.2, -763.9), on the north edge of the marina
  office's platform at its west end. The rack's form and the count: **no reference**. The real rack is on the
  south dock beside the gangway; the map has the office's platform as a fixed deck at street level, and the
  rack sits there, off the walking line. **approximate**.
- Swan about (-1736.4, -774.5), duck about (-1738.3, -773.2): stern to the south side of A-dock's finger 4,
  facing south-east towards the office, clear of the gangway onto the spine. Each 2.5 x 1.5 m, the swan 1.7 m
  to its head: **approximate**.

**Left out on purpose:** boat names and registration numbers, makers' marks, flags, people, the marina's work
boat.

## 4. Voinovich Park's holiday lights (`se_voinovich_tree.gd`)

- The tree: 6.1 m (20 ft): **verified** (the season's pages, read 5 Dec 2026). A green cone (0x1a4a2c) in nine
  tiers on a short stand, base radius 1.5 m, covered in warm-white points (0xffc76a) with a ring of 72 lights on
  the ground round its foot, no topper, no ornaments: **approximate** (one photo of 13 Dec 2025, last season).
  About 1,100 light points: **no reference**.
- At (-1819.9, -830.7): the south edge of the lawn, 6 m east and 20 m north of the script sign, 0.65 m north of
  the mapped walk's edge. **approximate**.
- The tree stops the player (the stand and the nine tiers are solid).
- "Lights along E. 9th Street Pier": **verified** that they exist, **approximate** what they are. Here, spiral
  wraps of warm-white points up to 3.6 m on the four white lamp columns of the park's promenade
  ((-1820.26, -805.56), (-1806.97, -814.47), (-1783.71, -830.05), (-1760.45, -845.64)) and up to 4.0 m on the
  five street lamps of East 9th Street on the pier ((-1571.96, -659.81), (-1599.33, -682.41),
  (-1609.74, -716.35), (-1637.10, -738.95), (-1647.51, -772.89)).
- The 2025 photo shows a wrapped tree trunk. Trees were not wrapped here: the game's rule-placed trees lean and
  differ one from the next, so a wrap built apart from them would not sit on the bark.
- In the game the points light only from 15:00 to 23:15 and at night (`downtown.gd` LIT_KEYS holds
  "voinovich_tree"). In `try.sh` previews they glow all day.

**The script sign.** `harbor.gd` `_script` already draws "Cleveland!". Left as it is.

## Known faults

1. **Office and grey block overlap until the next full bake.** `REPLACES := [925753252]` takes effect only when
   the downtown build runs. Until then the 10.3 m grey block hides the office (visible in `hb_goodtime_gangway.png`
   with the porch poking out). `hb_office_preview.png` shows the office moved 26 m south for the picture only
   (the module's `office_shift`, zero in the saved file).
2. **The office is seasonal.** It is part of the summer module, so from 11 Oct to 22 May the spot is empty once
   the bake removes the block. The real building probably stands all year. Moving `_office()` into `harbor.gd`
   would fix it; that file was outside this task.
3. **No chain gap at the gangway.** The stage covers the chain; a gap in `harbor.gd`'s east-face chain between
   the bollards at about 68 and 71 m along the face would be neater.
4. **Street-lamp places are copied numbers.** The five E 9th lamps are placed by `dt_lamps.gd`'s rule; the wraps
   use that rule's result on 5 Dec 2026. If the rule or the map data changes, the wraps will hang in the air
   beside the moved lamps.
5. **The berth along the pier is a judgement.** The bow is about 12 m north of the south side of Nuevo, not
   exactly level with it.
6. **Collision is hull-only on the ship and whole-boat on the small craft.** The player cannot board anything.
   Collision was not walked in the game: `try.sh` previews do not load it (the bake saves it).
7. **Nothing was tested in a baked world.** Every check was a `try.sh` build and screenshot; the season dates,
   the 15:00 to 23:15 lighting rule and `REPLACES` act only after the lead's bake.

## Screenshots (`shots/downtown/s5/`, not in git)

| File | Shows | Time |
|---|---|---|
| `hb_goodtime_berth.png` | the ship from the pier north of the bow, name on the bow, office beyond | 10 Jul 2026 13:00 |
| `hb_goodtime_gangway.png` | stage, ramp and gangway; office inside the mapped grey block | 10 Jul 2026 13:00 |
| `hb_office_preview.png` | the ticket office, moved 26 m south for the picture | 10 Jul 2026 13:00 |
| `hb_marina.png` | the basin from above: twelve boats in slips, the ship at the pier | 10 Jul 2026 13:00 |
| `hb_rentals.png` | swan, duck and the kayak rack by the marina office | 10 Jul 2026 13:00 |
| `hb_winter_night.png` | the tree, the wrapped lamp columns, the sign and the ship at its winter berth | 5 Dec 2026 19:00 |

Reference photos (viewing only, nothing from them is in the game): `private/downtown/photos/harbor_seasons/`.
