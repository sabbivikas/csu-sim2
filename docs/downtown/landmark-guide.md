# How a downtown landmark is built

For anyone (person or agent) adding a landmark model to the downtown extension. Read all of it before starting.

## The project in one paragraph

A Godot 4.7.2 game of Cleveland State University and, on branch `downtown`, downtown Cleveland west to Public
Square and north to Lake Erie. The world is OpenStreetMap footprints extruded by rule with a procedural window
shader, streamed in 200 m tiles. World coordinates are metres: **+x east, +y up, +z south**, ground at y = 0, origin
at lat 41.5025, lon -81.6752 (campus). Public Square's centre is about (-1542, 315); Terminal Tower (-1560, 467);
Key Tower (-1560, 176); the Rock Hall (-1703, -651); the stadium (-2033, -389). The city is flat in the game.

A landmark is **one GDScript file**, `tools/downtown/landmarks/<name>.gd`, that builds the real building's shape
from simple solids in code. No textures, no imported models, no new shaders. It is saved as one streamed chunk.

## Rules that are not negotiable

1. **Research before building.** View real photos of the landmark, several angles, before writing geometry:
   Wikimedia Commons, the building's official site, news photos, Mapillary (open street-level imagery).
   **Never use Google Street View or Google Maps imagery.** Record every source you actually opened in
   `research/downtown-2026-12-04-<name>.md`: URL, what it shows, the date viewed, the licence if stated.
2. **Photos are reference only.** Save the ones you compare against in `private/downtown/photos/<name>/` (git ignores
   `private/`). Nothing from a photo goes into the game: no textures, no traced logos.
3. **No logos, no brand marks, no real people.** Real current names as plain text signs only (`lm.sign`). If a place
   is closed, vacant or renamed, show what is true now and say so in the research file.
4. **Label honestly.** In the module's header comment and the research file, list what is **verified** (a source
   you viewed shows it: say which), **approximate** (a source shows part; you filled in the rest), and
   **no reference** (generic). Set `lm.label` (2 verified, 1 approximate, 0 no reference) before the walls it
   applies to. Dimensions you did not find are approximate; say what you guessed.
5. **Stay in your own files**: your module, your research file, your photo folder, your screenshots under
   `shots/downtown/lm/`. Do not edit any other file, do not run the full bake, do not use git.
6. **Speed.** A landmark is at most about 12,000 triangles (a stadium may use 25,000). No per-seat geometry, no
   thousands of tiny boxes: suggest detail with a few big shapes and the window shader. `try.sh` prints the count.

## Tools

```sh
# What OpenStreetMap has (footprint rings in world metres, part heights, tags): anchor your model to these.
python3 tools/downtown/landmarks/osm_parts.py "Terminal Tower"
python3 tools/downtown/landmarks/osm_parts.py --near -1542,315,120        # everything within 120 m of x,z

# Build your module alone and screenshot it in the game with the real world around it (about 20 s):
tools/downtown/landmarks/try.sh <name>                                    # build only: triangles and box
tools/downtown/landmarks/try.sh <name> shots/downtown/lm/<name>_a.png  x,y,z,tx,ty,tz  [2026-12-04T13:00]
#   camera at (x,y,z) looking at (tx,ty,tz). Then open the PNG with the Read tool and compare it with your photos.
#   Night look: pass a time such as 2026-12-04T21:00.  A person's eye is y = 1.7.
```

Take each screenshot from where a reference photo was taken, look at both, fix what differs, repeat. Finish with at
least two matched pairs: `shots/downtown/lm/<name>_pair1_game.png` next to
`private/downtown/photos/<name>/pair1.jpg` (and pair2), with the camera position recorded in the research file.

The OpenStreetMap buildings your landmark replaces are already left out of the baked tiles (the lot is empty) for
the main footprints. State every OSM id you replace in the module: `const REPLACES := [333475727]` (an outline's id
also covers its parts). If something of the old shape still shows in your screenshots because its id was not
cleared yet, list the id in `REPLACES`; the final bake clears it.

Buildings inside the old campus map (east of x = -1067, e.g. Rocket Arena, the Huntington Building at 925 Euclid)
cannot be removed. Build the landmark so it **encloses** the old box: walls 0.3 m outside the old footprint, roof
above the old height (print both with `osm_parts.py`).

## The module

```gdscript
extends RefCounted
## <Name>: what it is, where. Sources: research/downtown-2026-12-04-<name>.md
## Verified: ...   Approximate: ...   No reference: ...
const LM := preload("res://tools/downtown/landmarks/lm.gd")
const REPLACES := [123456789]


func build(lm: LM) -> void:
	lm.label = 1
	var base: PackedVector2Array = lm.rect(-1560.0, 467.0, 30.0, 30.0, 0.07)   # centre x, z, width, depth, yaw
	lm.wall(base, 0.0, 60.0, "limestone", 0xcfc4a8, {"parapet": false})
	...
```

`tools/downtown/landmarks/_demo.gd` is a complete small example; `lm.gd`'s header documents every call. Summary:

- `lm.wall(ring, y0, y1, family, colour, opts)`: an extruded band of wall around `ring` (a `PackedVector2Array` of
  (x, z) corners) from height y0 to y1, drawn by the game's facade shader: a regular window grid (lit rooms at
  night), brick courses or stone joints, snow and haze. `family` picks the wall kind and default grid: `limestone`,
  `concrete`, `precast`, `panel` (stone/concrete looks), `redBrick`, `tanBrick`, `curtain` (all glass), `garage`
  (open decks), `shed` (blank wall, no windows). `colour` is 0xRRGGBB. `opts`: `floor_h` (storey height m), `bay`
  (window spacing m), `glass` (0..1, window share of a bay; 0 = blank wall), `roof` (colour of a flat roof at y1,
  or -1 for none), `floor` (true adds an underside at y0, for overhangs), `parapet` (false when another band
  continues above), `storefront` (true: shop glass on the ground floor), `solid` (false: no collision), `open`
  (true: `ring` is an open line of wall, not a closed loop). Stack bands for setbacks.
- `lm.prop`: a PropKit (`tools/outdoor/prop_kit.gd`): `add_box(centre, half_sizes, colour, basis)`,
  `add_aabb(p0, p1, colour)`, `add_cyl(a, b, r0, r1, colour, sides)`, `add_cone(base, tip, r, colour, sides)`,
  `add_sphere(centre, r, colour, glow, nosnow, seg, rings, scale)`, `add_quad(a, b, c, d, colour)`,
  `add_tri(a, b, c, colour)`. Opaque, one flat colour per shape (0xRRGGBB). A `glow` argument of 1.0 makes a shape
  light up at night (lamps, lit signs, a floodlit crown). Boxes and posts big enough to bump into are solid.
  Sloped roofs, pyramids, domes, spires, columns, cornices, statues (as simple massing) all come from these.
- `lm.glass`: the same kit, drawn as see-through glass (atrium roofs, glass pyramids, canopies). Solid.
- `lm.flat`: the same kit for paving, lawns and painted lines: no shadow, never solid; drawn with the ground shader as the top ground layer, so it covers the map's own walks and takes snow and puddles. Keep it at y >= 0.04 so it
  sits above the map's own ground.
- `lm.sign(text, pos, yaw, height, colour)`: plain text facing `yaw` (0 faces south towards +z, PI/2 faces east).
- Helpers: `lm.rect(cx, cz, w, d, yaw)`, `lm.circle(cx, cz, r, sides)`, `lm.inset(ring, metres)`.

GDScript notes: `lm.rect/circle/inset` return `PackedVector2Array`, so write the type
(`var r: PackedVector2Array = lm.rect(...)`). Colours for PropKit and `lm.wall` are ints like `0xcfc4a8`.
A wall ring may be wound either way. Everything is in world metres: no local transforms.

## What good looks like

From 300 m the silhouette is unmistakable; from the street the base has the right openings, colours and
proportions; at night the crown or sign glows if the real one is lit. The player can walk up to it and around it
and is stopped by its walls, never falls through, and never walks through a wall that looks solid. Doors are shut
(interiors come in a later stage). When a detail cannot be seen in any source you viewed, leave it plain rather
than invent it.

## What to hand back

Your final message: the files written; `REPLACES`; triangle count; what is verified, approximate, no reference;
the sources (count and the main ones); the two pair file names with their camera positions; anything wrong or
unfinished, plainly.
