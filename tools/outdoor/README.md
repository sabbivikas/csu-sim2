# Outdoor modules: porting the three.js game's street detail to Godot

The Godot rebuild (`~/projects/csu-sim-godot`, Godot 4.7.2, GDScript, Compatibility renderer, web first) must match
everything outdoors in the current three.js game (`~/projects/csu-sim`, READ ONLY: never edit, never commit there).
Each piece of street detail is one module, `tools/outdoor/<name>.gd`, baked into the 200 m streamed tiles by
`tools/build_world.gd`.

## Contract

```gdscript
extends RefCounted
const PropKit := preload("res://tools/outdoor/prop_kit.gd")

func build(o) -> void:      # o: tools/outdoor/outdoor.gd
    ...
```

Read `tools/outdoor/outdoor.gd` (data and output API), `tools/outdoor/prop_kit.gd` (geometry helpers, seeded rng
identical to the old game's mulberry32 `rng()`), `shaders/prop.gdshader` (the shared material: colour, night glow,
snow), and `tools/outdoor/lamps.gd` (a finished module, the pattern to follow).

- Coordinates: world metres, +x east, +y up, +z south. `data/world.json` is in decimetres: always convert with
  `Geo.to_world(x, z)` / `Geo.ring(flat)` (scripts/geo.gd). Road widths `w` in world.json are metres.
  `data/streets.json` and `data/places.json` are copies of the old game's files, in the old game's local metres
  (the same frame as Godot world metres).
- Colours: write the old game's sRGB hex values (`0x2a2f33`); PropKit linearises them.
- Use the same seeds and the same placement rules as the old code, so things land in the same spots and the
  parity screenshots line up.
- Repeated objects: `o.instance(name, mesh, xform)` (one MultiMesh per tile). One-off or merged geometry:
  `o.geo(world_pos, name)` returns a PropKit for that tile. Text: `o.node(pos, Label3D)` (plain text only).
  Prefix every name with your module (`"streets_curbs"`), so meshes saved to `world/meshes/<name>.res` never clash.
  Flat markings: `o.shadows(name, false)`.
- If you need a shader of your own (trees swaying, signal lamps cycling, marquee screens), write
  `shaders/<module>_*.gdshader` and include `res://shaders/look.gdshaderinc` exactly as `shaders/prop.gdshader`
  does, so it is lit the same way (two-tone sun/shade, fog, snow, cloud shadows). Shader globals you may read:
  see `shaders/look_common.gdshaderinc` (`night`, `look_time`, `look_wind`, `look_leaf` 0 bare/1 in leaf,
  `look_dome` 1 while the Krenzler dome is up, `look_focus` camera position, `look_snow`...). Animated state (signal
  phases, flicker) must come from `look_time` in a shader: tiles are static baked scenes.
  Gotchas found so far: a `source_color` uniform set from GDScript is NOT decoded in this renderer (pass linear
  values as Vector4, not Color, for plain vec4 uniforms); `ivec2 & int` does not compile (use `& ivec2(63)`);
  Godot front faces are clockwise.
- Ground layers sit at y = 0 and are separated in depth by `shaders/ground.gdshader` (layer i pulls vertices
  toward the camera by i * 0.0008 of their distance). Markings that lie on the ground must use the same trick with a
  layer above 3 (see `shaders/lamp_pool.gdshader`, which uses 0.004) or sit a few centimetres up.

## Try it

```sh
cd ~/projects/csu-sim-godot
godot --headless --path . --script res://tools/outdoor/try.gd -- <module>      # -> res://world_try/<module>.scn
tools/shot.sh shots/tmp/<module>_<view>.png 1280x720 -- --extra=res://world_try/<module>.scn \
    --time=2026-12-02T14:00 --cam=cx,cy,cz,tx,ty,tz --fov=55
```

`tools/parity/views.json` has the parity cameras; `shots/parity/<view>_old.png` are the old game's screenshots
from those cameras (Dec 2 2026, 2 pm; `night_*` 7:30 pm; `snow_*` with snow lying). Compare your shot with the old
one by viewing both images. Several agents work in this folder at once: write only your own files, put your test
shots in `shots/tmp/` with your module's name in the file name, and never run `tools/build_world.gd` (it rewrites
the shared `world/` output). Do not edit `build_world.gd`, `outdoor.gd`, `prop_kit.gd`, `try.gd`, `look*.gdshaderinc`,
`scripts/`, or another module's files: if you need a change there, say so in your report.

## Rules (from the owner; they override the old game)

- No CSU logos, seals or wordmarks, no brand logos. Names on signs are plain text only. No real people.
- Never present a guess as real. Every piece you port gets a label in your report: verified (you viewed a photo or
  source this session, or it is recorded in `~/projects/csu-sim/research/` with a source), approximate (say which
  parts are guessed), placed by rule (generic street furniture the old game placed by a rule, not from a survey),
  or no reference. Keep the old code's comments about what is guessed.
- Where the old game invented a look with no reference, port it but label it; do not add new made-up detail.
- Budgets: web first download under 25 MB, 60 fps on a mid-range laptop and 30 fps on a phone. Keep draw calls low
  (one mesh or MultiMesh per kind per tile) and triangle counts modest.
- Do not commit. Do not touch `~/projects/csu-sim`, csusimulator.com or any deploy script.

## Report

What you ported (old file and functions), the files you wrote, counts (how many objects, triangles), build time,
anything you could not port and why (moving people and vehicles stay out: that is gameplay, a later step), the
label for each piece, and the paths of before/after test shots.
