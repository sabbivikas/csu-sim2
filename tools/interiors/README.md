# Interior furnishing kit (tools/interiors/kit.gd)

Shared by every interior bake tool. It adds geometry to a PropKit (tools/outdoor/prop_kit.gd), collects collision
triangles, Label3Ds and MultiMesh copies, and puts them into your chunk root with `attach()`. Look and sources:
`research/interior-style-2026-12-03.md`. Worked example: `tools/interiors/kit_demo.gd` (shots in `shots/kit/`).

```gdscript
const Kit := preload("res://tools/interiors/kit.gd")

var K := Kit.new()                 # or Kit.new(my_prop_kit) to add into your own PropKit (then mesh it with Kit.material())
var room := PackedVector2Array([Vector2(0, 0), Vector2(9, 0), Vector2(9, 7), Vector2(0, 7)])
var mid := Vector2(4.5, 3.5)       # things on walls face this point
K.flooring(room, y, "carpet", Kit.CARPET_CHARCOAL)
K.ceiling(room, y + 3.0, "lay_in_led")
K.wall(Vector2(0, 0), Vector2(9, 0), y, y + 3.0, Kit.WALL_WHITE, [Kit.opening(7.5, 0.91, y, 2.13)])
K.door(Kit.on_wall(Vector2(0, 0), Vector2(9, 0), 7.5, y, Vector2(4.5, -1.5)), {"number": "BH 405", "swing_in": true})
K.window(Kit.on_wall(Vector2(0, 7), Vector2(9, 7), 2.0, y, mid), 2.0, {"blinds": 0.25})   # cut Kit.opening(2.0, 2.0, y + 0.9, 1.5) first
K.place("chair_class", Transform3D(Basis(Vector3.UP, PI), Vector3(3, y, 2)))
K.attach(root)                     # before PackedScene.pack(root)
```

## Frames

- `Kit.on_wall(a, b, t, y, side) -> Transform3D`: a frame on wall a->b (2D x/z), t metres from a, floor height y.
  `side` is a Vector2 point the thing should face (the room's centre is simplest) or +1/-1. Local +x runs along the
  wall (your right as you face it), +y up, +z out into the room. Origin is 4 mm off the wall so nothing z-fights.
- `Kit.opening(t, w, y0, h) -> Array`: `[t0, t1, ya, yb]` for `wall()` openings (and for build_interiors-style walls).
- Free-standing props face local +z, origin on the floor at their centre (shelf: back at z 0).

## Walls, floors, ceilings

| Call | What |
| --- | --- |
| `wall(a, b, y0, y1, colour, openings := [], collide := true, finish := 1.0)` | double-sided wall with holes; `finish` e.g. `Kit.FINISH.block`, `Kit.FINISH.wood_panel` |
| `wall_finish(a, b, y, side, opts)` | rubber base (`base` 0.10), chair rail (`rail` height, 0 none), `wainscot` colour below it, `skip` [[t0, t1]] for doorways |
| `flooring(poly, y, finish, colour, collide := true, contrast := -1)` | finishes: `carpet`, `vct`, `terrazzo`, `rubber`, `wood`, `plain` |
| `ceiling(poly, y, finish, colour)` | `lay_in_led` (2x2 + LED panels), `lay_in`, `troffer` (2x4 + troffers), `plain` |
| `box(at, p0, p1, colour, finish, glow, collide)` / `panel(at, x0, y0, x1, y1, z, colour, finish, glow, back)` | raw pieces in an `at` frame |
| `text(at, p, s, height, colour) -> Label3D` | a label (kept in `K.labels`) |

Patterns come from `shaders/interior_kit.gdshader` (procedural, world-aligned, no textures): UV.y = pattern id +
contrast. It is a superset of `shaders/interior.gdshader`: UV.y < 2 renders exactly as before, so a building tool can
switch its whole interior mesh to `Kit.material()`.

## Doors and windows

- `door(at, opts) -> Label3D or null`: frame + leaf (+ number plate). `w` 0.91, `h` 2.13, `double`, `open` degrees,
  `swing_in` (swing to -z instead of +z), `hinge` "left"/"right", `vision` (narrow panel, default on), `glass_door`,
  `leaf`, `frame` colours, `number` (plate text: put the plate on the corridor side by facing `at` there). A shut
  leaf collides; an open one does not. Cut the opening yourself with `Kit.opening(t, w, y, h)`.
- `window(at, w, opts)`: frame, mullions, glass (see-through, `shaders/interior_glass.gdshader`), reveal, sill ledge,
  mini-blinds. `sill` 0.9, `h` 1.5, `mullions` 1, `transom`, `blinds` 0..1, `frame`, `reveal`, `depth`. Cut
  `Kit.opening(t, w, y + sill, h)`.

## On walls

- `notice_board(at, {w, h, y, papers, seed})`, `clock(at, {y, r, live, hour, minute})` (`live`: hands follow the game
  clock through `scripts/world/kit_clock.gd`, checked every 15 s while visible), `wall_sign(at, lines, {y, w, h, hang,
  arrow})` (green, white text, `hang` = from the ceiling, readable both ways; returns its Label3Ds),
  `exit_sign(at, {y, hang})`, `water_fountain(at)`.

## Props (MultiMesh)

`place(name, xf, collide = null)` collects copies; `attach()` makes one MultiMeshInstance3D per prop
(`scripts/world/instances.gd`, works from a headless bake). `rows(name, at, nx, nz, dx, dz)` places a grid.
`Kit.prop_mesh(name)` gives the mesh if you want your own instancing. Names: `chair_class`, `chair_tablet`,
`chair_lounge`, `sofa`, `table`, `table_team`, `table_round`, `desk_instructor`, `bench`, `bin`, `bin_recycle`,
`shelf`. Default collision (box around the mesh): tables, desks, benches, bins, shelves, sofas; chairs none.

Triangles per copy (measured): chair_class 96, chair_tablet 96, chair_lounge 60, sofa 60, table 60, table_team 72,
table_round 92, desk_instructor 24, bench 72, bin 80, bin_recycle 80, shelf 408 (books included).

## Output

- `attach(root, own_mesh := true, collide := true)`: adds `KitMesh`, `KitGlass`, `Kit_<prop>` MultiMeshes, labels,
  live clocks and `KitCollision` (layer 4) under root with owners set. Pass `own_mesh = false` when you built `K.k`
  into your own mesh, `collide = false` when you merge `K.faces` into your own collision.
- `meshes() -> [opaque, glass or null]`, `tris() -> int`, fields `k`, `g`, `faces`, `labels`, `nodes`, `multi`.
- Materials are shared files: `world/materials/interior_kit.tres`, `world/materials/interior_glass.tres`.

## Labels

The kit does not label anything: the calling tool writes zone meta text saying what is verified / approximate / no
reference. Kit pieces in the "from photo" rows of the style note are a verified *look* only for the space the photo
shows; elsewhere say "CSU house style (approximate)".
