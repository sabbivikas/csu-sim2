# Part: Berkman Hall and Innerlink realism ("realism"), 3 Dec 2026

## What I built

Berkman Hall (BH) floors 1-4, its stairs and lifts, and the Innerlink corridors and bridges are now dressed with
the shared kit (`tools/interiors/kit.gd`). The walk-in doors are kept: nothing teleports.

- **Classrooms (59 rooms plus the auditorium and BH 201/202).**
  - Each room has a door: a 0.9 m wood leaf with a frame, reveals and a narrow vision panel. The door is held open,
    so you walk in. A "BH nnn" plate is on the corridor wall.
  - Inside: a whiteboard with a frame and tray, an instructor desk, a bin by the door, a live wall clock, and chairs in rows.
  - Floors 3-4 follow photo P7 (the renovated room): white walls, an olive back wall, charcoal carpet tile, an LED
    lay-in ceiling, and grey chairs with maroon seats.
  - Floors 1-2 follow photo P8 (the older room): cream walls, brown carpet, a 2x4 troffer ceiling, and beige tablet-arm chairs.
- **Windows.**
  - `tools/berkman_layout.py` now stretches a room to the OSM footprint when its far side is within 2.3 m of it.
    25 rooms reach the outer wall: 308, 312, 313, 316-319, 323, 325-328, 421-424, 427, 429-431, 433, 435, 436, 444, 445.
  - Those rooms get a painted block outer wall with punched windows, 1.5 m wide, every 2.1 m, with a 0.9 m sill,
    dark frames and mini-blinds (from P8).
  - Corridor walls that lie on the footprint also get windows.
- **Corridors.**
  - Terrazzo floor, an LED lay-in ceiling, and painted walls with a rubber base, a wainscot and a chair rail at 0.9 m.
  - A notice board every 12 m or more, and live clocks on long walls.
  - By each core: a water fountain, two restroom doors (labelled "no reference"), exit signs, and green "Stairs
    Elevator" / "Restrooms" signs with arrows.
  - A south lounge on each floor, a widening at [66.9, 38.0]-[73.5, 45.0], with carpet, a sofa, two lounge chairs,
    a table, a bench, a bin, a recycling bin and a clock.
- **Innerlink.** Back-to-back hanging green Innerlink signs at the floor 2 junctions, and 0.35 of the way along every
  glass or concrete bridge (colour from R9, form from P1). The other buildings' Innerlink corridors get terrazzo,
  the LED ceiling, painted walls with a rail and wainscot, notice boards and bins.
- **Lobby.** P2 carpet, an LED lay-in ceiling (replacing light boxes that rendered dark), a wall finish, notice
  boards and a bin.
- **BH 201/202.** Open wood double doors.
- **Stairs.** Rubber landings, dark nosings, painted block walls, wall handrails, and a grey stair door on each floor,
  held open against the corridor wall, with an exit sign.
- **Elevators.** At each landing: a steel frame, a reveal and a call-button plate. The car is brushed steel with a
  rubber floor and handrails.
- **Contract meta on `in_BH`.**
  - `rooms`: 61 entries `{num, building, poly, y0, y1, seats, kind, floor, door}`, covering 59 classrooms,
    "BH Auditorium" (kind auditorium) and BH 201/202 (kind "lecture hall").
  - `hours_key` = "berkman" on the chunk root.
  - `hours_key` = "innerlink" on the IL2 part node and its Mesh.
  - Zones carry `hours` ("innerlink" on the Innerlink zones).
  - Every zone text says what is verified, approximate, no reference or placed by rule.
- **Hours integration (the hours agent's requests).**
  - `scripts/world/interiors.gd` `_open()` now asks `main.features["hours"].is_open(key, -1, key == "innerlink")`,
    and falls back to the built-in Berkman hours.
  - The closed-door note uses `hours_text` and `next_change`.
  - `shaders/interior.gdshader` declares `instance uniform float hours_light` and scales emission by it. hours.gd
    finds the hook and dims through the shader, not the screen overlay: at 23:30 the light is 0.28 and the HUD is not dimmed.
- **Performance work (needed for the extra detail).**
  - The chunk is split into parts with meta `y_range`: Aud, F1, Halls, F2/IL2, F3, F4, and Core (always drawn).
    `interiors.gd` shows only the parts around the player's height.
  - Interior chunks are drawn only within 25 m of the box round their zones (`_near`). Before this, the other agents'
    SC, library and class-building interiors were all drawn while you were inside Berkman (314 draws).
  - Kit props are MultiMeshes on the interior material. The glass is one mesh per part.
- Zone labels stay hidden unless `?labels` (or `--labels`) is set.

## Checklist rows

| Row | New status | Why |
| --- | --- | --- |
| "Interiors must feel real" (owner, 3 Dec): Berkman and the Innerlink | **in progress** (Berkman and the Innerlink done) | Every item on the list is built in BH and on the Innerlink route, and tested by the tour, benches and shots. The other buildings' own floors belong to their agents. |
| Room doors (leaf, frame, vision panel, plate), walk-in kept | **done** | All 59 classrooms, BH 201/202 (double), and the stair doors. The look is no reference (house style). |
| Windows on outside walls, from the OSM footprint | **done** (approximate) | 25 rooms and the outer corridor walls. Size and spacing are by rule; the look is from P8. The view out shows sky only (see open problems). |
| Wall finishes, chair rails, carpet in classrooms, terrazzo/VCT in corridors, ceiling grid | **done** | Rooms follow P7/P8 (approximate). Corridors use house style terrazzo (no reference). |
| Notice boards, clocks, bins, water fountains near the cores | **done** (placed by rule) | Live clocks follow game time (kit_clock.gd). |
| Restroom doors, labelled "no reference" | **done** | Four doors by the two cores on every floor, with no interiors. The search snippets about a floor 4 inclusive restroom were not viewable, so nothing more is claimed. |
| Wayfinding and Innerlink signage, exit signs | **done** | Colour from R9 (approximate); text and positions no reference. |
| Benches and lounges at corridor widenings | **done** (no reference) | A south lounge on each floor. |
| Stair and elevator finishes | **done** (no reference) | |
| Contract: meta "rooms", "hours_key" | **done** | 61 rooms; hours_key berkman and innerlink. |
| Hours agent's integration requests (`_open()` via features.hours; light-dimming hook) | **done** | Verified at 23:30. Follow-up for hours.gd below (Innerlink part). |
| Doors lock, lights dim, people leave at closing (DESIGN.md) | **in progress** | Berkman: the door locks (hours.gd) and the lights dim through the shader. People: not mine. |
| Furniture kit (DESIGN.md row) | **in progress**: the kit is now used in Berkman and on the Innerlink | |

## Files

Owned and changed:

- `tools/build_interiors.gd` (backup of the earlier version: `/private/tmp/claude-501/s/566651826137/scratchpad/build_interiors.before.gd`)
- `scripts/world/interiors.gd`
- `shaders/interior.gdshader`
- `tools/berkman_layout.py`
- `data/berkman_layout.json` (regenerated)
- `research/step3c-berkman-realism-2026-12-03.md` (new)
- `docs/parts/realism.md` (this file)
- `tools/test/realism_count.gd` (new; counts geometry instances that use interior.gdshader)
- `shots/step3c/` (new)

Rebaked (output): `world/chunks/in_*.scn` (11 interior chunks). `scripts/world/elevator.gd` is unchanged.

## How to test

```sh
cd ~/projects/csu-sim-godot
python3 tools/berkman_layout.py                       # data/berkman_layout.json + shots/step3c/berkman_plan.svg
godot --headless --path . --script res://tools/build_interiors.gd   # rebake: prints tris, rooms, parts, labels
# budgets (player camera, 1280x720, 2 pm)
godot --path . --resolution 1280x720 -- --bench --bench-seconds=4 --time=2026-12-03T14:00 --inside-at=70.2,8.8,-66,3.1416 --shot=/tmp/corr3.png
godot --path . --resolution 1280x720 -- --bench --bench-seconds=4 --time=2026-12-03T14:00 --inside-at=64.3,13.0,-75.3,0 --shot=/tmp/bh405.png
# lobby 41.5,0,-85,-1.5708 and bridge 44,4.6,4.3,-1.5708 the same way
# the step 3b walk: street -> lobby -> stair -> lift -> floor 3 corridor -> BH 405
godot --path . -- --tour=bh
# night dimming, labels
godot --path . -- --inside-at=70.2,13,-104,3.1416 --time=2026-12-03T23:30 --shot=/tmp/night.png
godot --path . -- --inside-at=64.3,13.0,-75.3,0 --labels --shot=/tmp/labels.png
```

Expected results:

- The bake prints `in_BH 301172 tris ... 61 rooms, 9 parts, 148 labels`.
- The tour log ends with 13 `TOUR ok` lines.

## Screenshots (shots/step3c/)

- Before/after, player camera: `before_corr3.png` / `after_corr3.png` (floor 3 corridor), `before_bh405.png` /
  `after_bh405.png`, `before_lobby.png` / `after_lobby.png`, `before_bridge.png` / `after_bridge.png`.
- Fixed camera views: `c_corr3.png`, `c_bh405.png`, `c_windows430.png` (outer-wall windows), `c_lobby.png`,
  `c_bridge.png` (Innerlink sign on a bridge), `c_il2.png`, `c_lounge3.png`, `c_ncore3.png` (fountain, restrooms,
  exit, wayfinding), `c_stair.png`.
- Hours: `hours_bh3_2330.png` (dimmed through the shader), `hours_bh2_innerlink_2330.png`, `night_430_1930.png`.
- Other:
  - `labels_430.png` (zone label text with `--labels`);
  - `berkman_plan.svg(.png)` (the new plan);
  - `bench_spawn.png`;
  - `tour/01..08_*.png` and `tour/tour_log.txt` (13 ok, 0 fail).

## Measured cost

Desktop, Apple M1, 1280x720, 2 pm, player camera, Compatibility renderer.

| View | Before: draws / prims / avg frame | After: draws / prims / avg frame |
| --- | --- | --- |
| Floor 3 corridor (70.2, 8.8, -66, pi) | 99 / 164,323 / 3.80 ms | 139 / 118,091 / 3.94 ms |
| BH 405 (64.3, 13.0, -75.3, 0) | 61 / 155,327 / 3.81 ms | 84 / 140,341 / 3.6-4.9 ms |
| Lobby (open zone; city drawn) | 1093 / 1.44 M / 13.8 ms | 1087 / 1.24 M / 17.6 ms (machine load varied) |
| Bridge (open zone; city drawn) | 1062 / 1.20 M / 14.0 ms | 1045 / 999 k / 16.7 ms (machine load varied) |
| Floor 4 corridor / floor 2 / floor 1 | (not measured before) | 172 / 144 k; 143 / 70.6 k; 123 / 77.9 k |
| Auditorium / south lounge, floor 3 | (not measured before) | 112 / 57 k; 189 / 130 k |

- Every indoor view is under the budget of about 250 draws and 400k primitives.
- The lobby and bridge are "open" zones, so the city stays drawn there. Their counts are close to before.
- Bake: 11 chunks in about 250 ms. `in_BH`: 301,172 triangles (props included), 5,438 collision faces, 87 zones, 61 rooms.
- **Download size grew.** `world/chunks/in_BH.scn` is 769 KB raw and 647 KB brotli. In step 3b it was 165 KB raw and 47 KB brotli.
- Phone not measured.

## Sources

All sources are in `research/step3c-berkman-realism-2026-12-03.md`:

- viewed this session: P7, P8, W1;
- from earlier notes: P1, P2, P3, P6 and R9;
- search snippets, listed but not used.

## Open problems

1. **Chunk size.** `in_BH` grew from 47 KB to 647 KB brotli. The likely causes are the collision faces and the
   per-part meshes of windows, frames and finishes. Next steps:
   - drop collision for small trim;
   - share one Glass mesh;
   - quantise, or let pack_chunks compress the mesh arrays.
2. **Instance-variable error.** "Too many instances using shader instance variables (max 4096)" appeared once, in
   the lounge shot, and could not be reproduced. `realism_count.gd` counts only 80 of 2,460 geometries on
   interior.gdshader. But hours.gd calls `set_instance_shader_parameter` on every GeometryInstance3D under an `in_`
   chunk, Label3Ds included, in all loaded interior chunks. See integration request 1.
3. **Window views.** The view out of a window shows only sky, because the city is hidden while you are inside a closed zone.
4. **Deepened rooms.** Some deepened rooms are up to about 15 m deep (placed by rule).
5. **Labels.** Restrooms, wayfinding text, sign positions, fountains, lounges, corridor finishes and stair/lift
   finishes are all no reference (house style).
6. **Room plates.** The plate text is small: 7.5 cm letters, readable only up close.
7. **Lobby zone.** The lobby is still an "open" zone, so the city is drawn there (about 1,087 draws).
8. **Other buildings' corridors.** They have no room doors. Their floors belong to the other agents.
9. **Innerlink hours.** The Innerlink part of floor 2 dims at 10 pm with Berkman, not at midnight, until hours.gd
   reads the per-part `hours_key` (integration request 1).
10. **Logs.** Other agents' errors appeared in the logs: minimap.gd parse errors and a library.gd null player. They
    are not caused by this part.

## Integration requests

### 1. scripts/features/hours.gd (hours owner): per-part hours_key and fewer instance parameters

The `in_BH` part node "IL2" and its "Mesh" carry meta `hours_key` = "innerlink". The chunk root says "berkman". To
keep the Innerlink lit until midnight, and to set the instance parameter only on meshes whose shader reads it, apply
this patch in `_process`:

```gdscript
# replace the block that creates c (inside `if c.is_empty() or c.node != n:`)
			c = {"node": n, "key": _chunk_key(String(id), n), "level": -1.0, "meshes": [], "mkeys": [], "il": _has_link(n) and not n.has_meta("hours_key") and n.get_meta("entrances", []).is_empty()}
			_collect(n, c.meshes)
			c.meshes = c.meshes.filter(func(mi): return not (mi is Label3D))
			for mi in c.meshes:
				c.mkeys.append(_mesh_key(mi, n))
```

```gdscript
# replace the body of `if absf(lv - c.level) > 0.005:` (and compare a level that includes the innerlink light)
		var lil := light("innerlink", now)
		var sig := lv + lil * 0.001
		if absf(sig - c.level) > 0.00001:
			c.level = sig
			n.set_meta("hours_light", lv)
			if _hook == 1:
				for i in c.meshes.size():
					var mi = c.meshes[i]
					if is_instance_valid(mi):
						var mk: String = c.mkeys[i]
						mi.set_instance_shader_parameter("hours_light", maxf(lv, lil) if mk == "innerlink" else lv)
```

```gdscript
func _mesh_key(mi: Node, root: Node) -> String:
	var q := mi
	while q and q != root:
		if q.has_meta("hours_key"):
			return String(q.get_meta("hours_key"))
		q = q.get_parent()
	return ""
```

### 2. shaders/interior_kit.gdshader (kit owner)

To let the other buildings dim through the shader too, add after the includes:

```glsl
instance uniform float hours_light = 1.0;
```

and change the emission line to:

```glsl
EMISSION = clamp(c, 0.0, 1.0) * hours_light;
```

This is the same change already made in `shaders/interior.gdshader`.

### 3. DESIGN.md (integrator)

- Row "Furniture kit, solid furniture, Berkman auditorium (interiors.js)": append "; Berkman floors 1-4, stairs,
  lifts and the Innerlink dressed with the kit (step 3c, docs/parts/realism.md)".
- Row "Doors lock, lights dim, people leave at closing": change to "in progress: Berkman's street door locks via
  features.hours; Berkman lights dim through the interior shader (step 3c); people not started".
- Row "Innerlink: 13 buildings ...": append "; corridors and bridges dressed, green Innerlink signs on every bridge (step 3c)".
- Owner row "Interiors must feel real": "in progress: Berkman Hall and the Innerlink done (step 3c); other buildings
  by their agents".
- Under Step 3b, add a "Step 3c" section that points to `docs/parts/realism.md` and
  `research/step3c-berkman-realism-2026-12-03.md`. Copy the cost table above.
- Line 231 / 308 chunk sizes: Berkman interior chunk 647 KB brotli (769 KB raw), up from 47 KB.

### 4. tools/pack_chunks.gd / export (integrator)

No new files need exporting. `data/berkman_layout.json` is read only at bake time and by school.gd's `_seed_built`,
both of which already exist. If the chunk size matters for the web export, `in_BH.scn` should be fetched after play
starts, as it is today.

If the instance-variable error comes back, raise `rendering/limits/global_shader_variables/buffer_size` in
project.godot, or apply request 1 (which skips Label3Ds).

**3 Dec 2026:** `before_bh405`, `after_bh405`, `night_430_1930`, `labels_430` and `tour/07_*`, `tour/08_*` in `shots/step3c/` were deleted: they showed real instructor names (owner rule). Found by OCR over every screenshot.
