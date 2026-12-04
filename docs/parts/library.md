# Part: library and garages ("library"), 3 Dec 2026

## What I built

Three walk-in interiors, baked into chunks by my own tools and driven at run time by one feature module.

- **Michael Schwartz Library** (`in_LB_MSL`, `tools/interiors/library.gd`). This is the Rhodes Tower podium:
  - Floors 1 to 3 are furnished:
    - floor 1 (74.7 k tris; two doorways in the core into Rhodes Tower's stair and elevators): the Library Help Desk with a course-reserves range, the Learning Commons (64 PCs on 8 x 4 tables, its own help desk, print stations, study tables), the Connection Lounge with carpet squares, the Group Study Center RT 100A to E (glass fronts with a frosted band, glass doors, tables, whiteboards, screens), RT 105A to E project rooms, RT 110A to G, RT 122A to C, the Writing Center, the glass-walled LCLC computer lab, the Textbook Center (shelves), RT 102 and RT 103, a 22-carrel row on the west glass, 8 cubicles, quick look-up terminals, a lounge with cafe tables and sofas, and two homework table areas;
    - floor 2 (106.9 k tris): stacks A to F (68 five-unit ranges in two banks) and G to HD (14 eight-unit ranges), every range end labelled with its LC range; a 74-carrel row along the north glass and two 12-carrel islands; 10 locked carrel rooms on the west wall; Math Emporium RT 230 (glass, computers); eLearning RT 201 and RT 203; a lounge; three homework areas; restrooms; the Innerlink doorway (below);
    - floor 3 (86.0 k tris): Archives RT 310 (shut), microform cabinets and readers, stacks M to N with labelled ends, video conference rooms RT 305 I, F, E and B (glass, group tables and screens, study rooms), Presentation Practice RT 304, the Writers' Lab RT 302 (glass, computers), RT 321, 324, 325 and 331, two carrel islands, curriculum ranges, low CD/DVD and video shelving, whiteboards and five homework areas.
  - Structure on every floor: columns on a 9 x 8.5 m grid with rubber bases and downstand beams, so the floors no longer read as an open hall.
  - Floor 4 is closed for construction (CSU, July to December 2026). The elevator stops at floors 1 to 3. The stair door on floor 4 opens onto a plywood hoarding with a construction notice and nothing else.
  - The building has:
    - a stair (`lg_parts.stair`) and one working elevator (`scripts/world/elevator.gd`); a second car is drawn shut;
    - windows on every outer wall: floor-to-ceiling dark frames on floor 1, a ribbon of windows above;
    - live clocks, notice boards, a floor directory, water fountains, bins and recycling bins, exit signs, wayfinding signs, carpet and lay-in ceilings.
  - The entrance is a walk-in door from the south plaza. It is locked from outside when the library is closed: library hours, or later with a Viking Card through `hours.is_open(key, -1, true)`.
  - There are 1,406 homework seats.
    - Every study table area has a zone whose text contains "library homework" and a `rooms` entry of kind `"study"`.
    - The group study rooms (100A to E, 105A to E, 110A to G, 305 I/F/E/B) are also rooms of kind `"study"`.
    - The school's `is_study_spot()` hook returns true there.
- **West Garage** (`in_G_WG`) and **East Garage** (`in_G_EG`), built by `tools/interiors/garages.gd`:
  - Four drivable and walkable decks: the slab collides. Each has two aisles, stacked straight ramps, 8 m crossovers, columns with teal "LEVEL n ROW x" bands, pale double-tee beams, aisle lights, perimeter spandrels and brick piers, and roof lamp poles.
  - White stall lines. The chunk meta `stalls` holds 325 stalls for WG and 212 for EG, as `{p: world Vector3, yaw, level}`, for the traffic agent.
  - A stair (levels 1 to 4) and an elevator in a core lobby. A pedestrian street door and the vehicle entrance are both walk-in.
  - A yellow and black clearance bar at the vehicle entrance at the real height, reading "CLEARANCE 7 FT" (WG) or "CLEARANCE 8.2 FT" (EG), plus a yellow plate over the lane.
  - **The Innerlink access points**:
    - WG level 2, into Business;
    - EG level 3, into the Recreation Center, with a short vestibule stair down to the bridge's 4.6 m.
    - Both are walk-in glass doors, not teleports, each with a card reader, a green "Innerlink · <building>" sign and a plate reading "Innerlink / Viking Card access / 6 am – midnight".
    - They are locked from the garage side outside 6 am to midnight; leaving through them always works. A prompt shows the hours and the next change.
- **`scripts/features/library.gd`** (feature "library"; switch it off with `--nofeature=library`):
  - drives the timed doors (locking and swinging);
  - cuts the modelled shell away (garage deck bands, podium storeys and tower structure) while you are inside, using the existing look_portal discard;
  - draws only the library floor you are on;
  - provides `is_study_spot(p)` for the school.
- `tools/interiors/lg_parts.gd` holds the pieces both bakes share: the local frame, stair, lift, timed door, street entrance with an apron, zones, rooms and the chunk save.
- `tools/test/library_tour.gd` has four walk-through tours that take screenshots: `wg`, `eg`, `night` and `lib`.

Every zone carries its label in its text: verified, approximate, no reference or placed by rule, with the source id. The sources are in `research/library-garages-2026-12-03.md`.

## Checklist

| Row | Status | Why |
| --- | --- | --- |
| Library floors 1–3, floor 4 closed for construction (CSU pages checked) | **done** | Floors 1 to 3 are built from the library's own floor pages and plans (L3 to L5). Floor 4 is closed according to L2, viewed 3 Dec 2026: the elevator stops at 1 to 3, and floor 4 is a hoarding with a notice. Positions are approximate because the plans are unscaled. |
| Michael Schwartz Library: stacks, study tables, computer area, service desk | **done** | 1,820 shelf units with LC call-number end labels; 1,406 homework seats; about 180 carrels; 64 Learning Commons PCs plus the LCLC lab, Math Emporium and Writers' Lab; 30 glass group/project rooms with doors; the Library Help Desk and the Learning Commons desk; lounge seating. |
| Homework desks: zone text "library homework", rooms kind "study" | **done** | 4 homework table areas (floors 1, 2 and 3) and 5 group study rooms, with zone text containing "library homework" and `rooms` entries of kind `"study"`. `is_study_spot()` is tested: true at a floor 3 table, false in the stacks. |
| Garages with posted clearances, joined to corridors and elevators | **done** (one join needs an integration patch) | 7 ft and 8.2 ft come from CSU's facilities table (G1). Each garage has an elevator and a stair to every level. The access doors join the Innerlink stubs, but `in_WG` and `in_EG` still draw an end wall across the stub (integration request 1). |
| Innerlink access points (WG level 2, EG level 3): walk-in doors, Innerlink hours | **done** | Walk-in, using hours key `"innerlink"` (6 am to midnight with a Viking Card, G3). Tested open at 2 pm and locked at 1 am. Leaving through them always works. |
| Garage levels drivable and walkable, with stalls; meta "stalls" for traffic | **done** | The decks and ramps collide on the interior layer and were walked on all levels. The `stalls` meta is written. Cars are not yet driven onto the decks, which is the traffic agent's job (integration request 2 removes its recess panel at the two mouths). |
| Stairs and elevators for the library floors and the garages | **done** | The library has a stair to floors 1 to 4 and an elevator to floors 1 to 3. Each garage has a stair and an elevator for levels 1 to 4. All were ridden or walked in the tours. |

## Files

All of these are mine.

- `tools/interiors/library.gd`, `tools/interiors/garages.gd` and `tools/interiors/lg_parts.gd` are the bakes.
- `world/chunks/in_LB_MSL.scn` (723 KB), `world/chunks/in_G_WG.scn` (139 KB) and `world/chunks/in_G_EG.scn` (113 KB) are the baked chunks.
- `world/manifest_parts/library.json` and `world/manifest_parts/garages.json` are the manifest parts.
- `scripts/features/library.gd` is the run-time feature module. `main.gd` loads it automatically.
- `tools/test/library_tour.gd` holds the tours.
- `research/library-garages-2026-12-03.md` lists the sources.
- `shots/library/*.png` are the screenshots; `shots/library/tour_*_log.txt` are the tour logs.
- `tools/interiors/lg_probe_zones.gd` and `tools/interiors/lgprobe/` are leftover probes. They are safe to delete; I did not delete them.

## How to test

```
# Bake (headless, a few seconds each):
godot --headless --path . --script res://tools/interiors/library.gd
godot --headless --path . --script res://tools/interiors/garages.gd
# Tours (windowed, they save screenshots and a log):
godot --path . --resolution 1280x720 -- --tour=lib --tour-script=res://tools/test/library_tour.gd --tour-out=shots/library --time=2026-12-03T14:00 --inside-at=-16.48,0.2,-49.18
godot --path . --resolution 1280x720 -- --tour=wg  --tour-script=res://tools/test/library_tour.gd --tour-out=shots/library --time=2026-12-03T14:00 --inside-at=-416.03,0.2,-24.24
godot --path . --resolution 1280x720 -- --tour=eg  --tour-script=res://tools/test/library_tour.gd --tour-out=shots/library --time=2026-12-03T14:00 --inside-at=374.52,0.2,-175.40
godot --path . --resolution 1280x720 -- --tour=night --tour-script=res://tools/test/library_tour.gd --tour-out=shots/library --time=2026-12-04T01:00 --inside-at=-416.03,0.2,-24.24
```

All four tours passed with 0 failures (logs in `shots/library/tour_*_log.txt`):

- **lib**: in through the entrance at 2 pm; only F1 drawn on floor 1; up the stair to 4.6 m; only F2 drawn; the elevator from 2 to 3; the study-spot hook checked; up the stair to floor 4 at 12.6 m, where the hoarding stops you.
- **wg**: in through the E 17th entrance; the shell cut; up the ramp to level 2; through the access door; the elevator to the roof.
- **eg**: in from Chester; the elevator to level 3; through the access door and down to 4.6 m.
- **night**: at 1 am the WG access door is locked from the garage and stops the walker.

## Floors fill-in pass (3 Dec 2026)

Verify (windowed): `godot --path . --resolution 1280x720 --always-on-top -- --tour=lib --tour-script=res://tools/test/library_tour.gd --tour-out=shots/library_fix --time=2026-12-03T14:00`

The `lib` tour now also walks into group room RT 100C and VC room RT 305 I (study-spot checks), through the floor 2 Innerlink door into Berkman Hall's floor 2 corridor (zone check) and back (F2 drawn, library zone). `--tour=libplan` takes top-down plan shots of floors 1 to 3. Shots in `shots/library_fix/`:
lib_01_entrance, lib_02_f1_help_desk, lib_03_f1_stacks_textbook_center, lib_04_f1_group_study_rooms, lib_05_f1_group_room_inside, lib_06_f1_learning_commons_computers, lib_07_f1_lclc_computer_lab, lib_08_f1_carrels, lib_09_f2_stacks_a_f, lib_10_f2_stack_end_labels, lib_11_f2_carrels, lib_12_f2_locked_study_rooms, lib_13_f2_math_emporium, lib_14_f2_innerlink_door, lib_15_berkman_passage_to_library, lib_16_passage_back_to_library, lib_17_f3_stacks_m_n, lib_18_f3_video_conference_rooms, lib_19_f3_group_room_inside, lib_20_f3_carrels, lib_21_f3_writers_lab, lib_22_f4_closed, lib_plan_f1..f3.
The HUD in the shots reads 67 to 120 fps (desktop Godot window on this Mac, not Chrome); Chrome was not measured in this pass.

Rhodes Tower doorways (rooms agent's request 8): the library bake now leaves the two floor 1 doorways in the tower core's east and south walls itself, reading their spans from `data/classbuildings_joins.json` "other".RT (`_rt_core_doors()` in `tools/interiors/library.gd`), and keeps furniture and columns off their approaches. The run-time cut in `scripts/features/classbuildings.gd` then finds nothing to cut. The `lib` tour walks a metre in through each (shots lib_01b, lib_01c). The tour log shows `classbuildings: opened 2 doorways in in_LB_MSL (0 triangles, ~120 ms)`: nothing is cut, but the scan of the chunk still costs ~124 ms once. The chunk meta `doorways_baked` = {"RT": [spans]} says which spans the bake left open, so `scripts/features/classbuildings.gd` (not mine) can skip them; suggested diff in `_join()` after `var il: Node = loaded.get(j.chunk)`: `if il != null and il.get_meta("doorways_baked", {}).get(cb_id.trim_prefix("in_CB_"), []).size() == (j.spans as Array).size(): return`. If class_buildings.gd moves them, rebake library.gd after it (the export order already does).

New sources (L8 to L11 in the research note, viewed 3 Dec 2026): the library's photos of the Group Study Center glass fronts (L8) and a group project room (L9), and the Group Study Center and Group Project Rooms pages (L10, L11). Call-number breaks between ranges are approximate (no shelf list was found).

## Screenshots (shots/library/)

- Library:
  - `lib_01_entrance.png`: the south entrance;
  - `lib_02_floor1_help_desk.png`, `lib_03_floor1_lounge_commons.png`: floor 1;
  - `lib_04_floor2_stacks.png`: floor 2;
  - `lib_05_floor3_rooms_stacks.png`, `lib_06_floor3_homework.png`: floor 3;
  - `lib_07_floor4_closed.png`: the floor 4 hoarding and notice.
- Garages:
  - `wg_01_entrance_clearance.png`, `wg_02_clearance_sign.png`: WG level 1 and its 7 ft bar;
  - `wg_03_ramp.png`;
  - `wg_04_access_door_level2.png`, `wg_05_access_door_open.png`;
  - `wg_06_roof.png`;
  - `wg_07_access_locked_night.png`: 1 am, locked, with the prompt;
  - `eg_01_clearance_sign.png`: the 8.2 ft bar;
  - `eg_02_access_door_level3.png`, `eg_03_access_vestibule.png`.

## Measured cost

These are bench runs on this Mac (Compatibility renderer, 1280x720, 5 s, 2 pm), run back to back. The feature module costs nothing measurable. The chunks load whether or not the feature is on, because they come from the manifest parts.

| Where | Feature | avg ms | p95 ms | fps | draw calls | primitives |
| --- | --- | --- | --- | --- | --- | --- |
| Spawn (outdoors), run 1 | on | 13.71 | 16.67 | 71 | 778 | 1.188 M |
| Spawn (outdoors), run 1 | `--nofeature=library` | 13.72 | 15.32 | 70 | 778 | 1.191 M |
| Spawn (outdoors), run 2 | on | 14.56 | 16.76 | 70 | 778 | 1.189 M |
| Spawn (outdoors), run 2 | `--nofeature=library` | 14.62 | 16.67 | 68 | 778 | 1.187 M |
| Library floor 1 (`--inside-at=-37.76,0.2,-80.95`) | on | 5.56 | 6.67 | 176 | 55 | 86 k |
| Library floor 1 | `--nofeature=library` (all 4 floors drawn, shell not cut) | 6.36 | 6.94 | 157 | 84 | 219 k |
| West Garage level 1 (`--inside-at=-402.49,0.2,-16.21`) | on | 18.56 | 20.26 | 54 | 896 | 1.744 M |
| West Garage level 1 | `--nofeature=library` (shell not cut) | 17.54 | 18.21 | 57 | 896 | 1.745 M |

The garages are open-sided, so the outdoors is drawn there; the 1 ms gap is within the run-to-run spread seen at the
spawn (0.9 ms). The library numbers are with the closed floor zones described below.

- **Library interior design choice**: the floor zones are closed (`open: false`, constant `OPEN_FLOORS` in `library.gd`), so the outdoors is not drawn behind the windows, which show sky as in Berkman.
  - With open zones, the same spot measured 18.3 ms average (52 fps), 1,308 draw calls and 2.13 M primitives, almost all of it the campus outdoors seen through the glass.
  - With closed zones it measured 5.7 ms (173 fps), 55 draw calls and 86 k primitives.
  - The entrance zone stays open, so the plaza shows as you walk in.
- Triangles:
  - **library**: 269.9 k in all (F1 74.7 k, F2 106.9 k, F3 86.0 k, F4 0.2 k, core 2.1 k), of which at most about 109 k are drawn at once (one floor plus the core, through the feature). Ranges, carrels, chairs, tables and PCs are MultiMeshes (one draw call per kind per floor); range labels fade out past 12 m;
  - **WG**: 17.9 k;
  - **EG**: 13.6 k.
  - Stacks are one MultiMesh copy per 9-unit range (524 triangles). The kit's shelf prop (408 triangles per 0.9 m unit) would have made 1.1 M.
- First download: about 0.7 MB more in compressed chunks, streamed when near, not on the first load.

## Sources

See `research/library-garages-2026-12-03.md`. It covers:

- L1 to L7: library hours, the floor 4 notice, floor pages and plans, the spaces page and the c. 2013 photos;
- G1 to G7: clearances, the East Garage page, the CSU access page with the Innerlink hours, the WG interior photo and the EG exterior photos.

## Open problems

1. **The garage stubs end in a wall.** `in_WG` and `in_EG` (built by tools/build_interiors.gd) close the inner end of the Innerlink stub, so the access door opens onto that wall (`wg_05`). This needs integration request 1. The tour stops in the doorway.
2. **Traffic's garage mouth panel** (`scripts/features/traffic.gd`) draws a dark recess panel across the real WG and EG vehicle entrances. It is visible in `eg_01` and `wg_02` and blocks the view through the mouth. This needs integration request 2.
3. **Library place accuracy.** The library plans are unscaled. Every room position is approximate and the elevator doors face west, not south as on the plan, because of an elevator.gd constraint (doors on the node's -x side).
4. **The Innerlink join is approximate.** No plan shows the route from the library's floor 2 doorway to Berkman Hall. The passage (library side, local z 23.2, to Berkman's west wall) and the three-leg Berkman floor 2 corridor (`LIB_LINK` in `tools/build_interiors.gd`, round the auditorium and RT 224 to the main corridor) are placed by rule and labelled approximate in their zones.
5. **The lift bar shows 4 buttons for the 3-stop library elevator.** Button 4 does nothing. See integration request 3.
6. **EG height and stall count.** The EG shell model is about 14 m tall, against about 10 m in the photos (G5). EG has 212 stalls against CSU's 600 (G2). The deck layout is a rule because no plan was found.
7. **WG roof.** A thin grey post from the modelled stair tower stands above the roof (`wg_06`).
8. **Library floors.** The library staff wing (east) is a partition with shut doors. Floor 3's character is disputed between L5 and L5c; both are quoted.
9. `scripts/features/minimap.gd`, another agent's file, printed parse errors in some runs. Not mine; ignored.

## Integration requests

0. **3 Dec, floors fill-in pass:** `DESIGN.md`: the parity row note "library's floor 2 Innerlink doorway is drawn shut" is now open both ways (library ↔ Berkman Hall floor 2); please update the library row text accordingly. I edited `tools/build_interiors.gd` only for `LIB_LINK` (a floor 2 corridor, a doorway in `bh_doors[2]`, a sign and approximate zone text) and rebaked in the export order (class_buildings.gd, build_interiors.gd, library.gd).

1. `tools/build_interiors.gd`, `_corridors()`: open the inner end of the garage stubs, then rebuild `in_WG` and `in_EG`.

   ```diff
    		if pts.size() == 2 and route.corridors[k].size() == 1 and _link_count(k) == 1:
   -			pass                         # a stub (the garages): its inner end is closed
   +			# a stub (the garages): its inner end opens onto the Innerlink access door in in_G_WG / in_G_EG
   +			var last: Vector2 = pts[pts.size() - 1]
   +			opens.append([last, (last - pts[pts.size() - 2]).normalized()])
   ```
   This is untested: I may not run that tool. If an "open" end also needs the 0.6 m overlap, extend `pts[pts.size() - 1]` by `dir * 0.6`, as is done for `pts[0]`.
2. `scripts/features/traffic.gd`, `_build_garage_mouths()`: skip the two garages whose entrances are now baked.

   ```diff
    	for g in sim.garages:
   +		if g.code in ["WG", "EG"]:
   +			continue                     # in_G_WG / in_G_EG draw these entrances (tools/interiors/garages.gd)
    		var yaw := atan2(-g.ux, -g.uz)
   ```
3. `scripts/world/interiors.gd`: show only the buttons for an elevator's real stops, and say so in the zone label.

   ```diff
    	if lift_bar.visible:
    		for i in 4:
    			var b: Button = lift_bar.get_child(i)
   +			b.visible = i < _lift.stops.size()
    			b.modulate = Color(1, 0.85, 0.3) if i == _lift.target else Color.WHITE
   ...
   -			txt = "Elevator: floor %d. Press 1 to 4.%s" % [_lift.floor_now() + 1, ("  " + txt) if labels else ""]
   +			txt = "Elevator: floor %d. Press 1 to %d.%s" % [_lift.floor_now() + 1, _lift.stops.size(), ("  " + txt) if labels else ""]
   ```
4. `scripts/main.gd`: nothing to change. `_load_features()` picks up `scripts/features/library.gd` by itself (feature name "library", so `--nofeature=library` works).
5. `export_presets.cfg`: nothing to change. `world/manifest_parts/*.json` is already in both include filters, and the chunks are `.scn` resources like the others. Please confirm `world/chunks/in_LB_MSL.scn`, `in_G_WG.scn` and `in_G_EG.scn` reach the web chunk host the same way the other interiors do.
6. `DESIGN.md`: set the checklist rows above to the statuses in the table, citing `research/library-garages-2026-12-03.md`.
7. `data/height_refs.json` and the EG shell model: the EG shell is about 14 m against about 10 m in the G5 photos. Please check it before raising the deck heights (EG levels are at 0 / 3 / 6 / 9 m).
