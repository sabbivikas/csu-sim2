# Part: interior furnishing kit ("kit"), 3 Dec 2026

## What I built

A shared furnishing kit that every interior bake tool can use, the CSU interior house style it follows, two new
shaders, a live wall-clock script and a demo room with screenshots.

- `tools/interiors/kit.gd` (extends RefCounted, uses PropKit): doors (frame, wood or glass leaf, open or shut,
  narrow vision panel, number plate as a Label3D), windows (frame, mullions, transom, see-through glass, reveal,
  sill, mini-blinds), walls with openings, wall finishes (rubber base, chair rail, wainscot), floors (carpet tile,
  VCT, terrazzo, stud rubber, wood strip, plain), ceilings (2x2 lay-in with LED panels, 2x2 plain, 2x4 with
  troffers), notice boards, clocks (static or live), wayfinding signs (green, white text, arrows, wall or hanging),
  exit signs, water fountains, and 12 MultiMesh props (classroom, tablet-arm and lounge chairs, sofa, three tables,
  instructor desk, bench, two bins, library shelf). `attach(root)` adds meshes, MultiMeshes, labels, clocks and a
  layer-4 collision body.
- `shaders/interior_kit.gdshader`: a superset of `shaders/interior.gdshader` (UV.y < 2 looks the same) with 11
  procedural world-aligned finishes; LED panels in the ceiling pattern glow, so ceilings need no light geometry.
- `shaders/interior_glass.gdshader`: transparent glass for windows, vision panels and glass doors.
- `scripts/world/kit_clock.gd`: turns a baked clock's hands to the game time (Clock), every 15 s while visible.
- `tools/interiors/kit_demo.gd`: a sample classroom and corridor (not a real place). It writes
  `world/chunks/in_kitdemo.scn`, which is not in the manifest, and with `--shots` it saves `shots/kit/*.png`.
- `research/interior-style-2026-12-03.md`: the house style, each item marked "from photo" or "house style".
- `tools/interiors/README.md`: the full API.

## Checklist

| Row | New status | Why |
| --- | --- | --- |
| Furniture kit, solid furniture, Berkman auditorium (interiors.js): the "furniture kit" part | **done** (the kit) | Built, baked headless and windowed, screenshotted, API documented. The rest of that row (dressing real buildings with it) belongs to the building agents. |
| "Interiors must feel real" (owner, 3 Dec): doors, windows, wall finishes, notice boards, clocks, bins, fountains, signage, carpet and tile | **in progress** | All the pieces exist and are tested in the demo room. No real building uses them yet. |

## API (summary; full text in tools/interiors/README.md)

```gdscript
const Kit := preload("res://tools/interiors/kit.gd")
var K := Kit.new()                                   # or Kit.new(your_prop_kit); mesh it with Kit.material()
Kit.on_wall(a, b, t, y, face_point_or_sign) -> Transform3D   # +x along the wall, +z into the room, 4 mm off the wall
Kit.opening(t, w, y0, h) -> [t0, t1, ya, yb]
K.wall(a, b, y0, y1, colour, openings, collide, finish)
K.wall_finish(a, b, y, side, {base, rail, wainscot, skip})
K.flooring(poly, y, "carpet"|"vct"|"terrazzo"|"rubber"|"wood"|"plain", colour, collide, contrast)
K.ceiling(poly, y, "lay_in_led"|"lay_in"|"troffer"|"plain", colour)
K.door(at, {w, h, double, open, swing_in, hinge, vision, glass_door, leaf, frame, number}) -> Label3D
K.window(at, w, {sill, h, mullions, transom, blinds, frame, reveal, depth, ledge})
K.notice_board(at, {w, h, y, papers, seed});  K.clock(at, {y, r, live, hour, minute})
K.wall_sign(at, lines, {y, w, h, hang, arrow}) -> [Label3D];  K.exit_sign(at, {y, hang});  K.water_fountain(at)
K.place(name, xf, collide);  K.rows(name, at, nx, nz, dx, dz);  Kit.prop_mesh(name)
K.box(at, p0, p1, colour, finish, glow, collide);  K.panel(...);  K.text(at, p, s, height, colour)
K.attach(root, own_mesh, collide);  K.meshes();  K.tris()
Colours: Kit.WALL_WHITE, WALL_PAINT, WALL_BLOCK, ACCENT_OLIVE, ACCENT_CHERRY, CARPET_CHARCOAL, CARPET_BROWN,
CARPET_LOBBY, CARPET_SC, TERRAZZO, VCT, CONCRETE, WOOD_FLOOR, RUBBER_FLOOR, DOOR_WOOD, SIGN_GREEN, ... (each one is
commented with its photo or "H" for house style). Finishes: Kit.FINISH.
```

## How to test

```sh
godot --headless --path . --script res://tools/interiors/kit_demo.gd                                  # prints KITDEMO counts
godot --path . --resolution 1280x720 --script res://tools/interiors/kit_demo.gd -- --shots            # shots/kit/*.png
godot --headless --path . --quit-after 300                                                            # game smoke test: no errors
```

## Screenshots

`shots/kit/room.png` (classroom: carpet tile, LED lay-in ceiling, olive accent wall, team tables, maroon chairs,
shelf, door with vision panel, exit sign), `shots/kit/windows.png` (block outside wall, three windows with blinds,
whiteboard, live clock), `shots/kit/corridor.png` (terrazzo, wainscot and chair rail, number plate, notice boards,
water fountain with bottle filler, bench, bin, hanging green sign, glass double doors), `shots/kit/door.png` (door,
plate, wall sign with arrow).

## Measured cost

The kit adds nothing at runtime unless a building uses it (no feature module, nothing in the first download apart
from `scripts/world/kit_clock.gd`, under 1 KB). The demo room (9 x 7 m classroom plus a 9 x 3 m corridor, fully
dressed): 4,417 triangles with 24 MultiMesh copies (opaque 1,837, glass 12), 200 collision triangles, 9 labels;
about 20 draw calls (1 opaque, 1 glass, 7 MultiMeshes, 9 labels, 2 clock hands); 28.8 KB compressed .scn. Bake time
20 ms. Per-prop triangles are listed in the README (chairs 96, tables 60 to 92, shelf 408). I did not run the
spawn bench: the kit changes nothing at the spawn.

## Sources

`research/interior-style-2026-12-03.md`: P7 and P8 (csuohio.edu Berkman classroom photos), E1 to E3 (ArchDaily,
Washkewicz College of Engineering), S1 to S4 (ArchDaily, Student Center), all viewed 3 Dec 2026, plus the step 3
agent's notes (P1, P2, P3, P6, R9).

## Open problems

- No photo of a CSU classroom corridor, room plate, water fountain, notice board or bin was found: those are house
  style. Neither was any photo of the library (Rhodes Tower) interior, so the shelf is house style too.
- The R9 sign manual's room-sign pages were not read (the PDF downloads rather than displays). The plate design is
  house style. Trying to open the PDF raised a save dialog in the browser pane; I did nothing with it.
- Live clocks use one `_process` each (cheap: a timer check). Hundreds of clocks across chunks would still be
  hundreds of callbacks, so building tools should use `live` only for clocks players will see up close.
- Wall patterns (block, wood panel) line up on walls along x or z; on diagonal walls they stretch slightly.
- Glass is drawn unsorted against other glass (depth_draw_never). That is fine for single panes; stacked glass may
  sort wrong.

## Integration requests

1. Keep the demo chunk out of exports. It is not in any manifest part, but if `export_presets.cfg` packs
   `world/chunks/*`, add an exclude filter: `exclude_filter="world/chunks/in_kitdemo.scn"` (append with a comma
   if a filter exists). Alternatively delete the file before exporting. It only exists for screenshots.
2. Optional: `tools/build_interiors.gd` can switch its material from `shaders/interior.gdshader` to
   `Kit.material()` with no visual change (UV.y = 1.0 stays plain) to use kit pieces in the Innerlink and Berkman
   chunks. Patch: replace `mat.shader = load("res://shaders/interior.gdshader")` with
   `mat = preload("res://tools/interiors/kit.gd").material()` and drop the `ResourceSaver.save(mat, ...interior.tres)`
   pair. That file belongs to its owner, so I left it alone.
3. DESIGN.md parity row "Furniture kit, solid furniture, Berkman auditorium": change "furniture kit not started" to
   "furniture kit done (tools/interiors/kit.gd, docs/parts/kit.md)".
