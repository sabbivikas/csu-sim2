# Part: class buildings (Innerlink and off-Innerlink), 3 Dec 2026

## What was built

- **Research** (`research/class-buildings-2026-12-03.md`, all read or viewed 3 Dec 2026):
  - Rooms and floors: the Fall 2026 timetable (T1).
  - Room kinds: the old game's room list (T2).
  - Fixed seat counts: CSU's room capacity table (T3).
  - Building codes and years: CSU's building inventory (T4, T5).
  - Street-door hours: `data/hours.json` (H1).
  - Interior look: three architect photos of the College of Health (C1–C3) and one of Washkewicz Hall (W1).
  - No floor plan or interior photo was found for any other building. The searches are listed in the note. Everything placed by the rule is labelled "no reference".
- **Which buildings.** The checklist's "five class buildings off the Innerlink" are the old game's five:
  - College of Health (CH)
  - Theater Arts / Middough (TA)
  - Film & Media Arts / Idea Center (FM)
  - Ceramics and Manufacturing / Magnet Building (CM)
  - Julka Hall (JH)

  The task text guessed Business, Law and others. Those are the **Innerlink** buildings, and are built here too:
  - Urban (UR)
  - Business (BU)
  - Law (LAW)
  - Music and Communication (MU)
  - Science and Research (SR)
  - Fenn Hall (FH)

  Washkewicz Hall (WH) is also built, standalone. That makes 12 chunks.
- **Bake.** `tools/interiors/class_buildings.gd` is a SceneTree script that runs in about 1 s:
  `godot --headless --path . --script res://tools/interiors/class_buildings.gd [-- --only=UR,BU]`
  - Writes `world/chunks/in_CB_<KEY>.scn`, one per building.
  - Writes `world/manifest_parts/classbuildings.json`.
  - Writes `data/classbuildings_joins.json` and `data/classbuildings_layout.json`. These are for the integrator and for tests; nothing reads them at runtime.
- **Floors.**
  - Innerlink buildings: lower level −4.2 m, floor 1 at 0, floor 2 at **4.6 m** (the Innerlink floor, as in steps 3 and 3b), then +4.2 m per floor.
  - Other buildings: 4.0 m per floor.
  - Only floors with timetabled rooms are built ("built floors"). The stair still runs from the lowest floor to the top one. A landing door on a floor that is not built is drawn shut, for example Film & Media floors 2–5 and Theater floors 3–4.
- **Layout rule** (no plan exists, so all of this is "no reference"):
  - The main corridor runs along the footprint's long axis. In an Innerlink building it runs on the longest Innerlink leg instead, 3.6 m wide on long stretches.
  - Rooms are rectangles off the corridors, sized from their seats:
    - tablet chairs 0.65 m apart, rows 0.95 m apart;
    - tables of two in rows 1.5 m apart (1.8 m in labs);
    - 2.4 m in front of the first row for the board and the teacher;
    - a 1.6–1.8 m back aisle at the door. If a floor's rooms do not all fit with that aisle, the floor is placed again without it, and the door then goes in the back corner.
  - **One core per building:** a switchback stair and an elevator, side by side, off the main corridor near the street door.
  - **Street door:** at the main corridor's end nearest a named road.
- **Floor 2 of Innerlink buildings.**
  - My corridors are clipped away where the Innerlink corridor (chunk `in_<KEY>`, `tools/build_interiors.gd`) already runs, so nothing is duplicated.
  - Rooms, the stair and the elevator open onto it through doorways listed in meta `il_joins`.
  - `scripts/features/classbuildings.gd` cuts those doorways into the Innerlink chunk's walls when both chunks are loaded (meshes and collision, the same method as `sc_join.gd`):
    - UR: 1 opening; BU: 9; LAW: 5; MU: 5; SR: 8; FH: 8.
    - Each cut takes 0.6–8 ms, once per load.
  - The core prefers a place where its floor 2 landings open onto the building's own corridor. Where that is impossible (BU and MU, whose main corridor *is* the Innerlink), they open onto the Innerlink through a cut doorway.
- **Rooms**:
  - 158 rooms with 5,399 seats; each room gets exactly its seat count in chairs.
  - Every room has:
    - white walls, with an accent wall at the front: olive in new buildings, blue in CH (C2), teal in WH (W1);
    - block walls and windows with half-drawn blinds where the far wall is an outside wall;
    - carpet tile, or VCT in labs;
    - a lay-in LED ceiling (new buildings) or troffers;
    - a door with a number plate, opened 80°;
    - a whiteboard with a marker tray, an instructor's desk, a clock and a bin.
  - Each room has a zone line saying what is verified and what is not.
  - Missing: 0.

  | Chunk | Rooms | Seats | Floors built (stair) | Hours key |
  | --- | --- | --- | --- | --- |
  | UR | 12 | 434 | LL, 1, 2, 3 | urban |
  | BU | 25 | 1,036 | LL, 1, 2, 3 | business |
  | LAW | 5 | 404 | 1, 2 | law_building |
  | MU | 10 | 319 | 1, 2, 3 | music_communication |
  | SR | 26 | 824 | 1–4 | science_research |
  | FH | 16 | 452 | LL, 1, 2, 3 | fenn_hall |
  | WH | 16 | 604 | 1–4 | washkewicz |
  | CH | 8 | 291 | 1, 2, 3 | college_of_health |
  | TA | 17 | 336 | 1, 2, 5 (stair 1–5) | theater_arts |
  | FM | 10 | 295 | 1, 6 (stair 1–6) | film_media_arts (no entry yet) |
  | CM | 2 | 29 | 1 (single storey: no stair or elevator) | magnet_building (no entry yet) |
  | JH | 11 | 375 | 1, 2, 3 | julka |

- **Corridors:**
  - Terrazzo floor: dark speckled in CH (C3), polished concrete in WH (W1).
  - Lay-in ceiling.
  - Painted walls with base, chair rail and wainscot.
  - End windows where the corridor meets the outside wall.
  - Along the walls: notice boards, benches and recycle bins.
  - By the core: a water fountain and a clock (live on floor 1).
  - A hanging green sign, "<code> <building> / Stairs · Elevator", with an arrow.
  - In the floor 1 lobby: a directory sign listing each floor's room range. On the Innerlink floor it also says "Innerlink".
- **Stairs and elevators:**
  - The stair: 0.18 m risers, a mid landing, rails, and a door at each floor.
  - The elevator is `scripts/world/cb_elevator.gd`, which extends the realism agent's `elevator.gd` without editing it. It has:
    - the same car, sliding doors and timing;
    - its "player in car" and "landing near" tests made in the shaft's own frame, because these buildings are not square to the world;
    - stops only at built floors, named "LL", "1", "2", ….
- **Street door:**
  - A walk-in vestibule with rubber flooring, glass double doors, an exit sign and an apron outside. It is cut through the OSM outline, or through the shell for buildings with a model.
  - Its entrance meta carries `hours` (the building's key in `data/hours.json`) and `card: true`. See integration request 2 for why the card flag matters.
- **Meta on each chunk root:**
  - `zones` and `entrances`; `doors: []`.
  - `rooms`: every room, as `{num, building, floor, poly, y0, y1, seats, kind, door_out, door_in}`.
  - `hours_key`, `floor_y`, `building`.
  - `cb`: the layout, for tests.
  - `il_joins`.
- **Runtime module** `scripts/features/classbuildings.gd`. It does two things:
  1. **Floor culling.** Each chunk has one node per floor ("FLL", "F1", …) plus "Core" (the stair and shafts, always drawn). Every 0.2 s it draws only the floors within −4.7 m … +4.5 m of the player's feet. Outside, it uses y = 0.
  2. **Innerlink doorways.** It cuts the joins described above.
- **Labels.** Every built thing carries a label:
  - **verified:** room numbers, floors and street-door hours; the seat counts of LB 202, UR 241 and UR 254;
  - **approximate:** other seats (the section cap), room kinds, room sizes, floor heights, and the CH and WH finishes;
  - **no reference:** where rooms, corridors, stairs, elevators and doors are; furniture;
  - **house style:** other finishes, from `research/interior-style-2026-12-03.md`.

## Checklist rows

| Row | Status | Note |
| --- | --- | --- |
| Five class buildings off the Innerlink | **done** (rooms verified; layout no reference) | CH, TA, FM, CM, JH built and toured: walked in from the pavement, into a classroom, up the stair, elevator to the top stop. CM is one storey (no stair or elevator). Washkewicz is built too |
| 228 real rooms with real seat counts, corridors and room signs | **in progress** | The Fall 2026 timetable (T1) lists 230 rooms; T2 and T3 add UR 254 and LB 202. Built: 158 here plus 60 in Berkman (step 3b) = **218**, each with a numbered door sign, its seats and a rooms-meta entry. Not built (14): RT (5, Rhodes Tower: the library's building), PE (6, no OSM outline) and HS (3, Health Sciences: no OSM outline). Seats: 3 verified (T3), the rest the largest Fall 2026 section cap (approximate, as the old game) |
| Elevators with cabs and sliding doors, plus stairs, in each building | **done** for the 11 multi-storey buildings here | `cb_elevator.gd` (composes `elevator.gd`). Tour: stair to the next floor and elevator to the top stop pass in all 11. The HUD shows numbered buttons, not floor names (request 3) |
| Each Innerlink building's ground floor, and stairs/elevators up to the Innerlink corridor at 4.6 m (join `in_<KEY>`, no duplicate) | **done, by runtime cut** | UR, BU, LAW, MU, SR, FH: floor 1 (and LL) built; stair and elevator reach 4.6 m. Floor 2 corridors are clipped where `in_<KEY>` runs. Doorways are cut at runtime. BU and MU stairs and elevators exit through the cut onto the Innerlink, and the tour walks them. A baked opening needs request 1 |
| A street door per building: walk-in, real hours from `data/hours.json` | **done** (hours verified; door place no reference) | 12 doors, each walked through from the pavement. FM and CM have no `hours.json` entry, so they count as open (request 5). Card-only buildings are locked for students until request 2 lands, so the tours run with `--nofeature=hours` |
| Rooms meta for every room | **done** | 158 entries across the 12 chunks |
| Screenshots: a corridor and a classroom per building | **done** | `shots/classbuildings/<KEY>_corridor.png`, `<KEY>_classroom_<num>.png` and `_wide.png` for all 12, plus stair, elevator and top-floor shots |

## Files

New, mine:
- `tools/interiors/class_buildings.gd`: the bake.
- `world/chunks/in_CB_{UR,BU,LAW,MU,SR,FH,WH,CH,TA,FM,CM,JH}.scn`: baked output.
- `world/manifest_parts/classbuildings.json`.
- `scripts/world/cb_elevator.gd`.
- `scripts/features/classbuildings.gd`.
- `tools/test/classbuildings_tour.gd`.
- `data/classbuildings_joins.json` and `data/classbuildings_layout.json`: baked output, for the integrator and for tests.
- `research/class-buildings-2026-12-03.md`.
- `docs/parts/classbuildings.md`.
- `shots/classbuildings/*`.

No shared file was edited.

## How to test

1. Bake:
   `godot --headless --path . --script res://tools/interiors/class_buildings.gd`
   It prints, per chunk, rooms, seats, floors, triangles and size. Expect "158 rooms placed, 0 missing".
2. Tour, walked with `player.drive`. Run it with the command below. The logged run used one process per building, with a watchdog: see `shots/classbuildings/tour_log.txt`, which shows 102 checks, 0 failed.
   ```
   godot --path . --resolution 1280x720 -- --tour=all --tour-script=res://tools/test/classbuildings_tour.gd \
         --tour-out=shots/classbuildings --time=2026-12-03T14:00 --nofeature=hours,library,school
   ```
   - It visits all buildings, or a subset with `--tour=UR,CH`.
   - Run it with `hours` off until request 2 lands. `library` and `school` are off only because their per-frame "previously freed instance" errors flood the log and once stalled a long run; they are not part of this module.
   - Per building, it checks:
     - on the pavement; in through the street door;
     - in the largest floor 1 classroom, whose zone names it;
     - the stair landing; the mid landing; the next floor up;
     - the elevator landing; in the car; the elevator to the top stop.
   - Buildings with no floor 1 classroom (LAW, MU, TA, FM) get placed in their largest room for the classroom shots.
   - The results go to `shots/classbuildings/tour_log.txt`.
3. By hand: walk from the Innerlink (floor 2) into a Business room, for example. You can also take the Music and Communication stair from Euclid up to the Innerlink.

## Screenshots (`shots/classbuildings/`)

- For each of the 12 buildings, a corridor and a classroom:
  - `<KEY>_corridor.png`: floor 1, from just inside the street door, looking down the main corridor.
  - `<KEY>_classroom_<num>.png`: the player in the room.
  - `<KEY>_classroom_<num>_wide.png`: from the back corner, looking at the board.
- For the 11 multi-storey ones, also `<KEY>_stair.png`, `<KEY>_elevator_riding.png` and `<KEY>_top_floor.png`.
- `bench*.png`: the bench runs below.

## Measured cost

- **Bench conditions:** Apple M1, Compatibility renderer, 1280×720, 3 Dec 2026, 2 pm. Bench command: `godot --path . --resolution 1280x720 -- --bench --bench-seconds=5 --time=2026-12-03T14:00 --shot=shots/classbuildings/<name>.png [...]`.
- **Chunks:**
  - 12 streamed interior chunks, 2.32 MB in all. They range from 39 KB (CM) to 342 KB (SR); the next largest are BU at 292 KB and WH at 259 KB.
  - 6k to 127k triangles each.
  - 9 to 43 geometry instances each (MultiMesh for chairs, tables and props) and 9 to 65 labels.
  - None of them is in the first download: they stream like every interior, within 250 m + r. They are hidden while the player is outside.
- **Bake:** about 0.9 s for all 12.
- **Bench results:**

  | Bench | fps | avg ms | p95 ms | draw calls | primitives |
  | --- | --- | --- | --- | --- | --- |
  | Spawn, all on (`bench.png`) | 66 | 14.67 | 16.67 | 778 | 1,188,831 |
  | Spawn, `--nofeature=classbuildings` (`bench_nofeature.png`) | 68 | 14.50 | 16.67 | 778 | 1,188,891 |
  | Spawn, without the class-building manifest part (chunks not loaded at all; shot not kept) | 70 | 14.52 | 17.34 | 778 | 1,188,831 |
  | Inside Business, floor 1 corridor (`--inside-at=-352.4,0,32.5,1.97`, `bench_inside_BU.png`) | 222 | 4.37 | 4.55 | 81 | 102,843 |
  | Same spot, `--nofeature=classbuildings` (every floor drawn, `bench_inside_BU_nofeature.png`) | 204 | 4.82 | 4.76 | 98 | 155,183 |

  - At spawn, the 7 class-building chunks that stream in cost no draw calls or primitives, because interiors are hidden outside. The fps difference is noise: the spawn view is capped near 60–70 fps by the outdoor scene either way.
  - Inside, the floor culling in `classbuildings.gd` saves 17 draw calls and 34% of primitives in Business.
- **Runtime:**
  - Floor culling: a 0.2 s tick over the loaded class-building chunks.
  - The Innerlink doorway cut: 0.6–8 ms, once, when an Innerlink building chunk and its class-building chunk are both loaded. The tour logs show UR 0.6 ms, MU 3.6, LAW 5.2, SR 5.3, FH 6.4 and BU 8.2.

## Sources

All sources are in `research/class-buildings-2026-12-03.md`, each with its URL or file and the date viewed (3 Dec 2026):
- Timetable and room data: T1–T5.
- Hours: H1.
- College of Health photos: C1–C3 (pcparch.com).
- Washkewicz photos: W1–W2 (ArchDaily).
- House style: E1–E3, P7, P8.

## Open problems

1. **No plans.** No floor plan or interior photo was found for UR, BU, LAW, MU, SR, FH, JH, TA, FM or CM. All their layouts come from the rule and are labelled "no reference". Room positions will not match the real buildings.
2. **Seats.** Seats are the largest Fall 2026 section cap, not a chair count; only 3 are verified. A room with no Fall 2026 section and no capacity-table entry is not built.
3. **Rooms not built.** RT (5), PE (6) and HS (3) need a decision; see the research note. SR and the Science Building share one OSM outline, so they are one chunk.
4. **Innerlink doorways are cut at runtime.** The Innerlink corridor's notice boards and bins, placed by `build_interiors.gd`, can stand in a cut doorway. The walls' wainscot and rail are clipped with the wall. Request 1 bakes the openings and removes both issues.
5. **Elevator HUD.** It says "floor N" from the stop index and labels its buttons 1–4. BU's stops are LL, 1, 2, 3; FM's are 1 and 6; TA's are 1, 2 and 5. So the labels are wrong in those buildings, although the right stop is reached (request 3).
6. **Card-only buildings.** UR, BU, MU, TA and CH are locked to students with the hours module on, because `interiors._open` ignores the entrance's `card` flag (request 2).
7. **Floor heights and core position.** Neither has a source.
8. **Instructor names.** The classroom HUD (`school.gd`, not this module) shows instructor names from the timetable. That may conflict with the owner rule "no real people's names". Flagged for the school owner.
9. **Camera.** The third-person camera clips the player in narrow stair shafts (`<KEY>_stair.png`). This is a framing issue only.
10. **Flat lecture rooms.** Lecture halls (LB 241: 150 seats; SR 151: 130) are flat, with no tiered floor. There is no reference either way.
11. **Shader instance limit.** At spawn the log prints "Too many instances using shader instance variables" (the `hours_light` instance uniform of `shaders/interior.gdshader`, limit 4096). The error is not new: without this part's chunks it appears 146 times in a 5 s bench. With them it appears 187 times. See request 7.
12. **Long tours stall.** A single process touring all 12 buildings stalled twice: physics frames stopped, the process stayed busy, and the log was flooded by other modules' errors. One process per building, with a 240 s watchdog, never stalled. The tour also no longer waits for `frame_post_draw`, which a hidden macOS window never sends.

## Integration requests

1. **`tools/build_interiors.gd` `_corridors`: bake the class-building doorways**, then rebake `in_UR`, `in_BU`, `in_LAW`, `in_MU`, `in_SR` and `in_FH`. Once that is in, the runtime cut in `scripts/features/classbuildings.gd` finds no wall triangles and does nothing. It can also be deleted.
   ```gdscript
   # in _corridors(k), first line after `var info: Dictionary = route.buildings[k]`:
   +	var cb_joins := _cb_joins(k)
   # inside `for i in poly.size():` (lines 320-327 today):
   -			_wall(a, b, Y, Y + CEIL, Kit.WALL_PAINT)
   +			var cut := _cb_cuts(cb_joins, a, b)
   +			_wall(a, b, Y, Y + CEIL, Kit.WALL_PAINT, cut)
   			var u := (b - a).normalized()
   			var inner := m + Vector2(-u.y, u.x) * 0.2
   			if not Geometry2D.is_point_in_polygon(inner, poly):
   				inner = m - Vector2(-u.y, u.x) * 0.2
   -			K.wall_finish(a, b, Y, inner, {"rail": 0.9, "wainscot": WAINSCOT})
   +			K.wall_finish(a, b, Y, inner, {"rail": 0.9, "wainscot": WAINSCOT, "skip": cut.map(func(o): return [o[0], o[1]])})
   			var L := a.distance_to(b)
   -			if L > 7.0:
   +			if L > 7.0 and cut.is_empty():         # no notice board or bin in a doorway

   # new helpers at file level:
   ## Doorways the class buildings (tools/interiors/class_buildings.gd) open onto this corridor on floor 2:
   ## data/classbuildings_joins.json "joins"[k] = [[ax, az, bx, bz, height], ...] on the corridor's wall lines.
   func _cb_joins(k: String) -> Array:
   	if not FileAccess.file_exists("res://data/classbuildings_joins.json"):
   		return []
   	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/classbuildings_joins.json"))
   	return d.get("joins", {}).get(k, []) if d is Dictionary else []

   ## The joins on wall a->b as _wall() openings [t0, t1, y0, y1].
   func _cb_cuts(joins: Array, a: Vector2, b: Vector2) -> Array:
   	var L := a.distance_to(b)
   	var u := (b - a) / L
   	var n := Vector2(-u.y, u.x)
   	var out := []
   	for j in joins:
   		var p := Vector2(j[0], j[1])
   		var q := Vector2(j[2], j[3])
   		if absf((p - a).dot(n)) > 0.15 or absf((q - a).dot(n)) > 0.15:
   			continue
   		var t0 := clampf(minf((p - a).dot(u), (q - a).dot(u)), 0.0, L)
   		var t1 := clampf(maxf((p - a).dot(u), (q - a).dot(u)), 0.0, L)
   		if t1 - t0 > 0.3:
   			out.append([t0, t1, Y - 0.1, Y + float(j[4])])
   	return out
   ```
   Bake order: run `tools/interiors/class_buildings.gd` first, because it writes the joins file. A join with height 3.0 is a whole corridor bay, where the class building's own corridor meets the Innerlink.
2. **`scripts/world/interiors.gd` `_open`: let students in through card-access doors.** Every class-building street door has `"card": true`. CSU students have card access, and `hours.gd` already returns "card" for those hours.
   ```gdscript
   -		return k == "" or h.is_open(k, -1.0, k == "innerlink")
   +		return k == "" or h.is_open(k, -1.0, k == "innerlink" or bool(d.get("card", false)))
   ```
3. **`scripts/world/interiors.gd` lift HUD: use the elevator's stop names.** `elevator.gd` has `names`, and `cb_elevator.gd` sets them to "LL", "1", "2", ….
   ```gdscript
   # in _process, where the bar is shown:
   	if lift_bar.visible:
   		for i in 4:
   			var b: Button = lift_bar.get_child(i)
   +			b.visible = i < _lift.stops.size()
   +			if b.visible:
   +				b.text = " %s " % _lift.names[i]
   			b.modulate = Color(1, 0.85, 0.3) if i == _lift.target else Color.WHITE
   # and the zone text:
   -			txt = "Elevator: floor %d. Press 1 to 4.%s" % [_lift.floor_now() + 1, ...]
   +			txt = "Elevator: floor %s. Press 1 to %d.%s" % [_lift.names[_lift.floor_now()], _lift.stops.size(), ...]
   ```
   No class-building elevator has more than 4 stops, so the 4 buttons are enough.
4. **Export and packing: no change needed.**
   - `tools/pack_chunks.gd` packs every chunk in the merged manifest, `in_CB_*` included.
   - `export_presets.cfg` already includes `world/manifest_parts/*.json`.
   - `scripts/world/cb_elevator.gd` and `scripts/features/classbuildings.gd` are ordinary scripts.
   - Nothing at runtime reads `data/classbuildings_*.json`. `data/*` is excluded from the web export, and that is fine.
5. **`data/hours.json` (hours agent):** add `film_media_arts` and `magnet_building`. Today they log "no entry (treated as open)". I found no source for their door hours; see the research note.
6. **`DESIGN.md`:** update the parity rows as in the table above.
7. **`project.godot`:** raise `rendering/limits/global_shader_variables/buffer_size`. It is 4096 today; for example 16384. With every interior streamed near spawn, the `hours_light` instance uniforms overflow it (open problem 11). The other fix is for `hours.gd` to set the light on a per-chunk material instead of per instance.

## Update 3 Dec 2026: Rhodes Tower, Physical Education, Health Sciences

The 14 remaining timetabled rooms are built: PE 6 rooms (129 seats, LL/1/2), HS 3 (65 seats, LL/1), RT 4 (131 seats, floors 9/13/14/15; RT 230 already in the library chunk). Sources: `research/class-buildings-rt-pe-hs-2026-12-03.md`. None of the three joins the Innerlink. Rhodes Tower is entered from library floor 1 through the tower core: `data/classbuildings_joins.json` lists that join under `"other"` (chunk `in_LB_MSL`), and `scripts/features/classbuildings.gd` cuts the doorways at run time (about 135 ms, once).

Count: `--tour=count` in `tools/test/cb_rooms_tour.gd` loads every interior chunk and matches the room numbers in their `rooms` meta to `courses.json` (plus UR 254 and LB 202): **232 of 232**. Seats match the largest section cap for 228; the 4 others are rooms not built here (BH 134, 201, 202 from CSU's room table; RT 230 in the library chunk).

Integration requests:

8. **`library.gd` / library bake:** cut the two tower-core doorways (stairs, elevator) into `in_LB_MSL` at bake time from the joins file's `"other"` entries, so the run-time cut can go.
9. **Outdoor massing for HS (taken by the coordinator in `tools/build_world.gd`):** HS has no OSM outline. `data/classbuildings_layout.json` `buildings.HS` has `outline` (about 46 x 17 m, read off the campus map, approximate) and `shell` `{"h": 4.5, "replaces": [353120089]}`. The unnamed 8.5 x 7.6 m OSM way lies inside the outline.
10. **`scripts/crowds/indoor.gd`:** seat detection skips names containing "table". I renamed the multimesh to `Kit_chair_writing_arm`, but the filter should be:
   ```gdscript
   if ln.contains("bin") or ln.contains("desk") or (ln.contains("table") and not ln.contains("chair")):
   ```
11. **`DESIGN.md`:** timetabled rooms built: 232 of 232.
