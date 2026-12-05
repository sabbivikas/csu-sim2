# The Arcade atrium: build note (5 Dec 2026)

One walk-in interior, built by `tools/downtown/interiors/arcade.gd` from section 1 of
`research/downtown-2026-12-05-interiors.md` and the "arcade" entry of `data/downtown/interiors.json`.
Photos and HABS sheets were looked at only; nothing here is a photo or a texture (kit boxes, flat colours,
the kit's finishes).

    godot --headless --path . --script res://tools/downtown/interiors/arcade.gd

| Chunk | Triangles (MultiMesh copies included) | File |
|---|---|---|
| `in_DT_arcade` | 68,275 | 380,747 bytes (before the collision bake) |

Manifest part: `world/manifest_parts/dt_in_arcade.json` (the chunk, and the two doors' world positions).
Screenshots: `shots/downtown/in/arcade/` (8).

## Frame, doors, zones

The exterior model's frame (`tools/downtown/landmarks/arcade.gd`): world = W0 + E p + A q, W0 (-1338.3, 202.0),
the arcade's axis at p = 31, q south. North rotunda centre q 20.2, Euclid rotunda centre q 91.2 (71.0 m apart).

| Door | World x, y, z | Notes |
|---|---|---|
| Superior Avenue | -1310.65, 0, 186.07 | at the back of the exterior's arch recess, 0.8 m east of the axis, 2.5 m inside the street-face point of the research (-1312.7, 184.6) |
| Euclid Avenue | -1257.42, 0, 284.11 | at the back of the exterior's square recess, 2.7 m inside the street-face point (-1257.2, 286.8) |

Each doorway is 6 m wide with three pairs of oak doors, the middle pair standing open. Hours are not enforced
(entrance hours ""): `data/hours.json` has no "arcade" key and timed doors are only driven for campus chunks.

Three zones, all closed (the outdoor world is hidden inside; the exterior has a roof deck at 22 m):
the atrium (19 m wide, q 10.85 to 100.55, y -0.5 to 31.5), the Superior entrance hall (10.4 m wide, q 2.4 to 14.2,
to 9 m) and the Euclid passage (7 m wide, from the rotunda to the door, to 9 m).

## The flat world

Level 1 is y = 0 from door to door and both street doors are at y = 0 (owner's decision). The real 3.66 m rise to
Euclid Avenue does not exist: approximate. So that you still arrive from Euclid at balcony height, the Euclid
passage has a stair of 28 risers in four flights (invented: no reference).

## What can be walked

Levels 1 and 2: the entrance hall, the north rotunda, the 1930 stair (two side flights of 14 risers to the bowed
landing, the middle flight back up to the gallery over the entrance), the hall of shops, the walkways and the
bridge of level 2, the grand stair (four flights of 7 risers), the passages each side of it, the room under the
Euclid rotunda, the rotunda, the passage and its stair. Levels 3, 4 and 5 (hotel floors) are drawn to be seen
from below and have no collision.

## Verified, approximate, no reference

- Verified (HABS OH-2119 data pages and drawings of 1962; photos of 2022-11-05 and 2026-05-31): the 71.0 m
  length; the 7.6 m hall; levels 4 and 5 balconies 1.5 m wide; roof arches of 15.19 m span and 7.0 m rise, the
  louvre monitor 6.1 m by 3.05 m, 30.5 m to its top; the form of both stairs; the passage each side of the grand
  stair; the two signs US POSTAL SERVICE (west) and FITNESS CENTER (east); string lights across the well; the
  flag on the axis; cafe tables on level 2; a clock on the bridge.
- Approximate: level heights (4.5, 9.0, 13.4, 17.3, eaves 20.4); widths of levels 2 and 3; the 15 bays (4.73 m,
  so that 15 make 71.0 m); the bridge's place and width; the stairs' places along the axis; rotunda radii; all
  colours; the divisions of shopfronts and room fronts; lamps; which bay carries the two signs (second from the
  north); the doors' places (set on the exterior model's recesses); the Euclid passage's turn (24.8 degrees here,
  aimed at the exterior's doorway; 23 measured); the hotel lobby's doors (east wall of the entrance hall).
- No reference: under the north stair's landing; the entrance hall's walls and the gallery over it; the fitting
  out of the room under the Euclid rotunda; the Euclid passage's walls, ceiling and stair; where any other tenant
  is (their shopfronts are plain and unnamed); which units are vacant.
- Not built: December decorations (dated 2012 and 2021 only); the 44 gryphons (a plain bracket each); banquet
  tables; a way up to levels 3 to 5.

## Tests and frame rate

- `tools/test/stair_test.gd` (STAIRS_ONLY=in_DT_arcade): 12 flights, 48 walks, 0 failed, every tread covered.
  Landings are non-solid blocks under flat floors, because the collision bake turns a solid block's riser face
  into a 10 cm wall box that stands 5 cm proud at the head of the flight below (it failed 7 flights that way after
  the first collision bake; a scratch check of the wall boxes the bake would make now finds none on a walking line).
- `tools/test/furniture_check.gd`: 1,692 things, 0 failures (run on a copy of the chunk's record).
- Bench, 1280 x 720, native, standing inside: 206 to 238 frames a second (p95 6 to 8 ms), 24 to 35 draw calls,
  about 75,000 to 142,000 primitives. With a fixed camera: 137 to 237.

## For the main session

- The chunk was rebuilt after the collision bake of 04:40, so `tools/bake_collision.gd` must run again.
- The exterior model's own collision crosses the atrium (the Superior block's rear wall at q 18.4 and 18.6, a wall
  at q 3.2 behind the Superior arch, the Euclid block's rear wall and the middle range's skew wall across the
  passage, the recess backs at both doors). The stair test passes with the exterior as it was rewritten at 04:40.
- Hours: a "arcade" key in `data/hours.json` (7 am to 7 pm daily) and a door driver for `in_DT_` chunks, if the
  doors are to lock.
