# Seasonal decorations inside Tower City and The Arcade: build note (5 Dec 2026)

Facts and labels come from `research/downtown-2026-12-05-holiday.md` sections 5 and 6. Photos were looked at for
reference only (the Arcade: `private/downtown/photos/holiday/arcade_v.jpg`, 14 Dec 2021, CC BY 2.0; Tower City: the
research note's photo descriptions, no local photo). Nothing from a photo is in the game: flat colours, no logos.

## How it is put together

- Each interior has one node named `Season_<key>` that is a direct child of the chunk's root, in the chunk's frame.
  `scripts/downtown/downtown.gd` shows it, and switches its collision shapes on, only inside the key's dates
  (`scripts/downtown/seasons.gd`).
- Under it: `SeasonMesh` (one MeshInstance3D, one surface, the kit's material `world/materials/interior_kit.tres`:
  one draw call) and `SeasonSolid` (one StaticBody3D, layer 4, with ready-made shapes).
- Lights glow the way the lamps and the Arcade's string-light bulbs do: vertex UV.x = 2.0, colour `#ffe2a8`
  (the shader then shows the colour at full strength). The interior shader has no night, so they glow at all hours.
- The mesh carries no "solid" data (PropKit `collide = false`), and the shapes are cylinders and boxes, not
  triangle meshes. `tools/bake_collision.gd` therefore adds nothing for it and does not move its shapes.
- `tools/interiors/lg_parts.gd` `save()` puts everything under `Frame`, and it is a shared file. So each script
  saves the chunk as before, loads it again, adds the Season node under the root and saves once more
  (`_season_save`, the way `tools/bake_collision.gd` rewrites chunks). Checked: the rest of the chunk is unchanged
  (Tower City 40,044 triangles under `Frame` before and after; all nodes owned by the root; `kit_rec` kept).
- Code: `_seasonal()`, `_season_save()` and the `s_*` helpers at the end of each script. The helpers are the same
  text in both files (only those two scripts could be edited).

## Tower City: `Season_tower_city_tree`

Dates: 28 Nov to 31 Dec 2026. **verified**. 16,340 triangles, 1 draw call, 9 collision shapes.

| Thing | Where and how big | Colours | Label |
|---|---|---|---|
| Tree | On the round platform, local (-1.5, 1.2, 106.6), world (-1569.59, 1.2, 573.85). 10.7 m from the platform top to the starburst's tip (world y 11.9). Lowest branches 4.5 m across, 0.7 m over the platform. 11 saw-tooth tiers of 16 sides, on a short trunk and a round stand. | greens `#1d4a2b`, `#163d24`, undersides `#0f2c1a` | Height **verified** (35 ft). Place **no reference** for 2026: the platform between the two curved stairs, as in the photo of 30 Dec 2020 (**approximate**). Look **approximate**. |
| Lights | 640 glowing points (octahedra, 5.5 cm) spread evenly over the tree | `#ffe2a8`, glow | **approximate** (warm white lights in every photo) |
| Balls | 150, radius 13 to 15 cm | gold `#d2a63c`, silver-white `#dfe3e6`, red `#b3202a` | **approximate** (gold and white balls, red and gold balls: undated photos) |
| Topper | A silver ball with 20 thin spikes 0.4 to 0.75 m long | `#dfe3e6`, spikes `#eef2f6` glowing | **approximate** (silver starburst: 2020 photo) |
| Gift boxes | Six, 0.7 to 1.1 m, on the platform 2.75 to 2.9 m from the centre, most on the atrium's side | red `#b3202a`, ribbon `#f4f1ea` | **approximate** (oversized red boxes with white ribbon: undated photo) |
| Garland | Along the Level 2 railing on the void's side (y 6.04): west and east sides, 45.6 m each; north edge either side of the stair, 10.1 m each; south edge either side of the escalators, 7.9 m each. 127 m, 50 swags of about 2.5 m sagging 0.23 m, tube 0.2 m thick, 7 glowing points a swag (350). | greens `#24552f`, `#1c4726`; lights `#ffe2a8` | **approximate** (lit garland on the balcony rail: undated photo) |

Collision: three cylinders for the tree (radius 2.25, 1.4, 0.7 m, platform top to 11.2 m) and a box for each gift.
Checked with rays: hit at 2.25 m from the axis; nothing when the shapes are off. Garlands have no collision.

Triangles: tree body 564, lights 5,120, balls 5,400, topper 96, gifts 360, garland 4,800.

The platform top is 7.2 m across, so a 4.5 m tree fits with room for the gifts. Nothing was shrunk.

## The Arcade: `Season_arcade_holiday`

Dates: the usual weeks, 27 Nov to 2 Jan. **approximate** (no 2026 source). 23,212 triangles, 1 draw call, 2 shapes.

| Thing | Where and how big | Colours | Label |
|---|---|---|---|
| Garland, level 2 | On the well side of every railing, top of the rail (y 5.5): round the north stair's well, along both walkways to the bridge, on to the grand stair, across and along its sides to its head. 52 swags (one a bay, 4.73 m, sagging 0.3 m; shorter round the stair well and at the ends), tube 0.18 m thick, 9 glowing points a swag. About 160 m with the bridge. | greens `#24552f`, `#1c4726`; lights `#ffe2a8` | **approximate** (photo of 14 Dec 2021) |
| Garland, bridge | Heavier (0.26 m thick) on the outer side of both rails. North rail: two swags each side of the clock. South rail: four swags. | same | **approximate** (same photo: heavier garland either side of the clock) |
| Garland, levels 3, 4, 5 | Round the whole well on each level (y 10.0, 14.4, 18.3): 42 swags a level, one a bay and one a 30 degree step round each end. 176 m, 189 m, 189 m. Tube 0.16 m thick, three-sided, 6 glowing points a swag. | same | **approximate** (same photo: every balcony level) |
| Bows | One at every swag point: 59 on level 2 and the bridge (0.4 m; 0.56 m on the bridge), 126 on levels 3 to 5 (0.46 m). 185 in all. | red `#b3202a`, tails `#8f1820` | **approximate** (the article of 2023 says 250 bows; the brief: one a bay post) |
| Tree | Middle of the Euclid rotunda's round floor on level 2: local u 0, q 91.2, y 4.5; world (-1261.40, 4.50, 260.01). 4.6 m to the top of the spray (world y 9.1). Lowest branches 2.5 m across. 8 tiers of 12 sides. | greens as Tower City | Height **approximate** (15 ft, article). Which rotunda: **no reference**. |
| Tree lights | 260 glowing points (4 cm) | `#ffe2a8`, glow | **approximate** (photo of 27 Nov 2021) |
| Ornaments | 76: gold balls (radius 8.5 cm) and upright finials (10 cm wide, 24 cm tall) | gold `#c9a035`, silver `#d9dde0`, champagne `#e6d3a8` | **approximate** (same photo) |
| Topper | A spray of 16 thin branches, 0.5 to 0.82 m, leaning out up to 46 degrees, silver and gold in turn. No star. | `#d9dde0`, `#c9a035` | **approximate** (same photo) |

Glowing points in all: 468 on level 2, 756 on levels 3 to 5, 260 on the tree.

Collision: two cylinders for the tree (radius 1.2 m to 2.4 m over the floor, then 0.6 m to 4.6 m). Checked with
rays as above. Garlands and bows have no collision.

Triangles: level 2 and bridge garland with lights 6,240, their bows 944, levels 3 to 5 garland with lights 9,828,
their bows 1,008, tree 5,192.

The warm string lights across the well were already there (`_lights`) and are left as they are, all year.

### Where the tree stands, and why

The brief asked for the Euclid-end rotunda floor on level 1 if there is clear floor, else the Superior end.

- Level 1 under the Euclid rotunda is a closed room with a 4.2 m ceiling. A 4.6 m tree cannot stand there, and the
  2021 photo shows the tree's top against the glass roof.
- The Superior rotunda's level-1 floor holds the 1930 stair. The only clear spot there is a strip 2 m deep between
  the stair's bowed landing and the hall of shops.
- The Euclid rotunda's own round floor is on level 2 in this model (as in the building, where Euclid Avenue meets
  level 2). It is clear, 10 m across, open to the glass roof, and it is the Euclid end the brief preferred.

So the tree stands on level 2 in the Euclid rotunda. This departs from the words "on level 1". To move it, change
`base` in `_seasonal()` in `tools/downtown/interiors/arcade.gd` (the Superior-end spot would be
`v3(0, 0, 25.4)`), and rebuild.

## Left out

- Tower City: the snow shows, Bruce the Spruce's Forest (Tower Court), Holiday Headquarters (portico), WinterLand:
  events, not asked for. Icicle lights on the rails, teal and navy ornaments, white snowflakes, silver boxes with
  gold ribbon (2020 photo): the brief chose the look of the undated photos. Garland on the Level 3 railing: the
  brief asked for the lower gallery only. Bows on the garland: no reference.
- The Arcade: garland on the two short rails of the gallery's tongue at the head of the north stair, and on the
  stairs' sloping handrails: small pieces, not in the photo. Wreaths: no reference. Two swags a bay on the upper
  levels as the 2021 photo shows: the brief asked for one bow a bay post.

## Known faults

- The Arcade's garland is about 715 m and has 185 bows. The article says more than 5,000 ft (1,524 m) and 250 bows.
- The Arcade, level 2 beside the grand stair: the garland (u 2.61) crosses the top of the stair's sloping handrail
  (u 2.6) in the last metre before the stair's head.
- The Arcade, round the north stair's well: each swag is a straight chord of the curved rail, so its middle stands
  up to 0.1 m off the rail.
- Tower City: the garland touches the corner columns at the north and south gallery edges.
- The lights do not twinkle and do not dim by day (the interior shader has no night).
- Trees are stylised: saw-tooth tiers, flat colours.
- Chunk files grew: Tower City 279 KB to 437 KB, the Arcade 381 KB to 610 KB (PropKit meshes are not indexed).
- Both chunks were rebuilt, so they no longer carry the collision pass. `tools/bake_collision.gd` and the steps
  after it must be run again by whoever owns the bake (not run here, as told).
- `world/manifest_parts/dt_in_tower_city.json`: only its "about" text changed (tree_spot is now built).

## Checks run

- `godot --headless --path . --script res://tools/downtown/interiors/tower_city.gd` and `.../arcade.gd`: no errors.
- `tools/downtown/seasons.sh`: SEASONS TEST PASS (2 seasonal pieces in the baked world, both with dates).
- A headless load of both chunks: the Season node is a direct child of the root, every node under it is owned by
  the root, the mesh has no "solid" data, the shapes stop a ray and stop nothing when disabled.
- Screenshots at 2026-12-05T18:30 (shown) and 2026-07-10T13:00 (hidden) in both interiors. July shots deleted.

Kept in `shots/downtown/s5/`: `tc_tree.png`, `tc_tree_from_level2.png`, `arc_garlands_bridge.png`,
`arc_tree_euclid_rotunda.png`.
