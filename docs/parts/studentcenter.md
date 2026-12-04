# Part: Student Center interior (step 4), 3 Dec 2026

## What was built

- **Research** (`research/student-center-2026-12-03.md`), all viewed 3 Dec 2026:
  - Plans: CSU's three Student Center floor plans (SC-P1..P3) and the architects' 2010 level plans on ArchDaily (SC-P4).
  - Ten ArchDaily photo groups (SC-F1..F10).
  - Text sources: the Cleveland Stater dining story (SC-T1, 22 Nov 2023), the Center for Campus Engagement page (SC-T2, "SC 343") and the SGA page (SC-T3, which gives no room).
  - The hours agent's S1–S19 for dining and the Innerlink.
  - Nine conflicts and gaps are listed in the note, not resolved by guessing.
  - Not modelled: the floor seal, the LED ticker, the ballroom mural and all lettering on the building (owner rule).
- **Bake** (`tools/interiors/student_center.gd`, SceneTree script) produces chunk `in_SC_hall` → `world/chunks/in_SC_hall.scn` and `world/manifest_parts/studentcenter.json`. Run it with:
  `godot --headless --path . -s tools/interiors/student_center.gd` (about 0.1 s).
  - **Building frame.** Local (a, b) is the corridor frame of `data/innerlink_route.json`, with its origin at the Innerlink's west end (−50.7, 7.3). The building is about 7.2° off north.
  - **Floors.**
    - Levels: 0, 4.6 m (the Innerlink level, step 3) and 9.2 m.
    - Ceilings: 4.4, 7.6 and 12.6 m.
    - Atrium roof: 15.0 m. The modelled shell's roof is at 15.9 m.
  - **Floor 1:**
    - The atrium: a wood floor; round black ottomans; lime and white café furniture along the south curve, following the photos.
    - The double-height glass band along Euclid.
    - The plan's Book Store, which has plain shelves and no store name.
    - The closed east band: Pub, which is shut (S19), Conference Services, Print Shop and Mobile Campus.
    - Lounges, toilets and the core.
  - **Floor 2 (the Innerlink level):**
    - Viking Marketplace, built in the plan's Board Dining area:
      - four serving stations, each with a counter, sneeze guard, heat lamps and a menu board with no logo
      - a swipe stand, tray stacks and a tray return
      - drinks, a water fountain and 112 seats
    - Viking Express, built in the plan's Convenience Store room.
    - Retail Dining, with Starbucks and Chick-fil-A counters as plain-name boards.
    - SGA, a floor 2 lounge, the galleries around the atrium void with balustrades and wood caps, and the core.
  - **Floor 3:** Meeting Rooms, the Ballroom (maroon banquet chairs and a plain wall), SC 343 (Center for Campus Engagement), Student Organizations, the lounge (stone fireplace, lime sofas) and the terrace glass.
  - **Atrium:** clerestory windows, a white roof with round skylights, and the oval elevator pair. The elevators are built square, and their glass shafts run floors 1–3.
  - **Stair:** a switchback stair in the core, floors 1–3. Its door is on the core's east wall.
  - **Euclid entrance:** a walk-in vestibule through the modelled shell's south wall.
    - Its entrance meta uses the `"innerlink"` hours (6 am to midnight; card access goes through `hours.gd`).
    - Signs read "Innerlink: floor 2, by the elevators" and "Open 6 am to midnight".
  - **Kit fittings** throughout: doors, interior windows, wall finishes (wainscot, rail and base), notice boards, live clocks, bins, water fountains, exit signs, wall signs, carpet tile, VCT, rubber, terrazzo and lay-in LED ceilings.
  - **Meta** on the chunk root:
    - `zones`: 25, each with its status label in the text
    - `entrances`: the Euclid door
    - `rooms`: 13, including SGA and the three lounges
    - `hours_key`: `student_center`
    - `dining`: 4 places
    - `loose`: 5 bodies
    - `join`: the corridor wall line
- **`scripts/features/dining.gd`** opens and shuts the four dining places from `data/hours.json` through `hours.gd`. It is checked once a second, so `--time` and `?time` move it too.
  - **When closed:** roll-down shutters come down over the counters, and gates block the Marketplace entry and the Viking Express front (their collision switches on).
  - **Menu boards** show the meal period now ("Lunch until 4 pm") or "Closed: opens at 7:30 am".
  - **Near a counter** (same floor, within 7 m), a HUD line shows the same state.
  - **API:** `serving(key)` for crowds.
  - **Debug:** `--dining-debug`.
- **`scripts/features/sc_physics.gd`** handles five loose RigidBody3D props, in the atrium only: chairs, ottomans and bins.
  - **Frozen by default.** They wake only when the player is inside, on floor 1 and within 14 m. They freeze again and return to their starting place at 30 m, outdoors or upstairs.
  - **Layers.** They sit on collision layer value 16. While they are awake, the player's mask takes that layer too.
  - **Pushing.** Each slide collision becomes an impulse at hip height, scaled by walking speed and mass, as the old `src/physics.js` did.
  - **API:** `moved()` for tests.
  - **Debug:** `--loose-debug`.
- **`scripts/features/sc_join.gd`** opens the Innerlink corridor chunk `in_SC` (owned by `build_interiors.gd`) into the Student Center's floor 2.
  - It works without duplicating the corridor.
  - **When it runs:** once both chunks are loaded.
  - **What it cuts:** every triangle of `in_SC`'s meshes and collision that lies on the corridor's south wall line (taken from `in_SC_hall` meta `join`, local a 27.2–66.5, y 4.55–7.7). Each triangle is clipped to the parts outside the opening, and the wall finish and rail go with it.
  - **Cost:** 94 triangles in about 2 ms, once.
  - **The baked files are not touched.** This is a stand-in until `build_interiors.gd` leaves the opening itself (integration request 1).
- **`tools/test/studentcenter_tour.gd`**: the tour, described under "How to test".

- **Fix, 3 Dec 2026 (afternoon): the Marketplace ceiling is closed.** The hall's ceiling was at 7.6 m and faced
  down only, so a camera above it (the crowds tour's dining eye is 3.4 m over the floor, 8.0 m) saw the floor-3
  furniture through the one-sided floor-3 slab (`shots/game_tour_final/06_sc_lunch/dining_now.png`). Now
  (`_marketplace()`, constant `HALL_CEIL`):
  - the hall's ceiling is at 8.8 m, just under the floor-3 slab (9.2 m): a lay-in LED ceiling facing down and a solid
    top facing up (closed from either side), with downlights;
  - a bulkhead (white wall, double-sided) runs from the floor-2 ceiling (7.6 m) up to it on every inner edge of the
    hall (north wall, the east edge at a = 22, the south curve over the double-height band), so no gap shows where
    the 7.6 m concourse ceiling meets the taller hall;
  - the kitchen walls go up to 8.8 m; the floor-2 concourse ceiling no longer covers the hall;
  - the hall is taller than before (4.2 m clear): house style, as the rest of the hall.
  Checked from six eyes (crowds tour `dining_now`, SC tour `dining`, `dining_up` looking straight up, `dining_up_south`,
  and `dining_high_ne`/`dining_high_sw` at 8.0 m): `shots/small_fix/sc/` and `shots/small_fix/dining/`. The SC tour
  checks each of the four new views for floor-3 maroon in the upper half of the picture (0.00–0.01 %).

## Checklist rows

| Row | Status | Note |
| --- | --- | --- |
| Student Center atrium (baked) with loose things to push (physics.js) | **done** (look: verified from SC-F1..F4; outline and size: approximate, plans) | Pushed a chair 0.38 m in the tour; bodies frozen when far |
| SC floors 2–3: dining hall, SGA, retail, lounge (campusRooms.js) | **done** (places: verified where a source names them, otherwise approximate and labelled) | Rooms meta for SGA, Viking Marketplace, Viking Express, Retail Dining, three lounges, SC 343, Ballroom, Meeting Rooms, Student Organizations, Book Store, Cafe Atrium. SGA's room today: no reference (built where SC-P2 puts it) |
| Viking Marketplace and retail food spots open at real hours | **done** (hours: verified, `data/hours.json`; counters, boards, trays: house style, no photo of the hall) | Tour: all four serving at 2 pm Thursday, all shut at 3 am Friday; HUD "Lunch until 4 pm" / "Closed: opens at 7:30 am". Starbucks and Chick-fil-A floors were not found, so their counters sit in the plan's retail dining area (labelled) |
| Euclid entrance as a walk-in Innerlink access point with Innerlink hours | **done** (access point: verified, R1/S1; its place: approximate, SC-P4) | Walked in from the pavement in the tour; the door uses `hours: "innerlink"`, and `interiors._open` already passes `card` for it |
| Stairs and elevators floors 1–3 and the Innerlink level (4.6 m) | **done** (positions approximate; the switchback form has no reference) | Tour: elevator 1→2 and 2→3; stair 2→mid landing (2.3 m)→1 |
| Join the existing in_SC corridor without duplicating it | **done, by runtime cut** (`sc_join.gd`) | Walked from SC floor 2 into the corridor; screenshot `join_from_corridor.png`. A baked opening needs integration request 1 |
| Rooms meta for SGA and the lounges | **done** | 13 rooms; the zone text carries each label |
| A few pushable RigidBody3D in the atrium only, asleep when far | **done** | 5 bodies, frozen unless the player is inside on floor 1 within 14 m |

## Files

- `tools/interiors/student_center.gd` (bake)
- `world/chunks/in_SC_hall.scn` (baked output)
- `world/manifest_parts/studentcenter.json`
- `scripts/features/dining.gd`
- `scripts/features/sc_physics.gd`
- `scripts/features/sc_join.gd`
- `tools/test/studentcenter_tour.gd`
- `research/student-center-2026-12-03.md`
- `docs/parts/studentcenter.md`
- `shots/studentcenter/*.png`
- `shots/studentcenter/tour_log.txt`

## How to test

```
godot --headless --path . -s tools/interiors/student_center.gd            # bake (prints counts)
godot --headless --path . --quit-after 300                                  # smoke: prints "sc_join: opened ... (94 triangles"
godot --path . --resolution 1280x720 -- --tour=all --tour-script=res://tools/test/studentcenter_tour.gd \
      --tour-out=shots/studentcenter --time=2026-12-03T14:00                 # 31 checks, last run: 0 failed
godot --path . --resolution 1280x720 -- --bench --bench-seconds=5 --time=2026-12-03T14:00 \
      --inside-at=-14.5,0,45,3.0 --shot=shots/studentcenter/bench.png [--nofeature=dining,sc_physics,sc_join]
```

The tour walks these steps:

1. From the Euclid pavement in through the door, and into the atrium.
2. Pushes a loose chair.
3. Takes the elevator to floor 2 and walks north into the Innerlink corridor through the join.
4. Takes room shots.
5. Checks dining open at 2 pm and shut at 3 am, with `Clock.set_local`.
6. Takes the elevator to floor 3.
7. Goes down the core stair from floor 2 to floor 1.

`--tour=walls` lists any loaded mesh still on the join line. That was used to debug the join.

## Screenshots (`shots/studentcenter/`)

| Area | Shots |
| --- | --- |
| Euclid entrance | `entrance_outside.png`, `entrance.png` |
| Atrium | `atrium.png`, `atrium_from_floor2.png`, `atrium_pushed.png` |
| Dining | `dining.png` (Viking Marketplace stations and seating), `dining_counter_open.png` / `dining_counter_closed.png` (shutter and HUD at 2 pm / 3 am), `viking_express.png`, `retail.png` |
| SGA and floor 2 | `sga.png`, `lounge2.png` |
| Join | `join_from_sc.png`, `join_from_corridor.png` |
| Floor 3 | `floor3_lift.png`, `sc343.png`, `lounge3.png`, `ballroom.png` |
| Stair | `stair.png` |
| Bench | `bench.png`, `bench_without.png` |

## Measured cost

- **Chunk:** `in_SC_hall.scn` is 454 KB.
  - 92.4k triangles, 19 MultiMesh kinds, 3,745 collision faces, 60 labels.
  - It streams as an interior chunk. It is not part of the first view unless the player spawns near the Student Center.
- **Bench**, Apple M1, Compatibility renderer, 1280×720, standing in the atrium at 2 pm:
  - With the three modules: 90 fps, 11.16 ms average, 11.7 ms p95, 699 draw calls, 844k primitives.
  - With `--nofeature=dining,sc_physics,sc_join`: 89 fps, 11.17 ms average, 12.1 ms p95.
  - The modules cost nothing measurable.
- **Physics:** 0.55 ms either way. The loose bodies are frozen unless the player is next to them.
- **Join:** a one-time cut of about 2 ms when `in_SC` loads.
- **Dining:** a 1 Hz tick.

## Sources

All sources are in `research/student-center-2026-12-03.md`, each with its URL and the date viewed (3 Dec 2026):
- Plans: SC-P1..P4.
- Photos: SC-F1..F10.
- Text: SC-T1..T3.
- Hours: S1, S3, S4, S8 and S19 from `research/hours-2026-12-03.md`.

## Open problems

1. **The join is cut at runtime** (`sc_join.gd`). The corridor's notice board and bin that `build_interiors.gd` places on that wall stand in the opening. A bake-time opening (request 1) would replace both.
2. **Elevator HUD:** it shows 4 buttons and "Press 1 to 4", but the Student Center elevators have 3 stops (request 2). Pressing 4 does nothing, because `elevator.gd` ignores stops out of range.
3. **Chunk size:** the chunk is 454 KB, much bigger than Berkman's 165 KB. Most of it is the 112 Marketplace seats and the floor 3 furniture as MultiMesh, and the labels. It can be trimmed if the first-download budget gets tight.
4. **Thin rooms:** some rooms are sparse (SC 343, Student Organizations, Meeting Rooms). No photo of their insides was found, so each has desks, notice boards and a clock only.
5. **Weak shots:** `atrium.png` is taken from a low camera, and `lounge2.png`'s eye stands outside the lounge polygon, so its zone text is the floor 2 concourse. Both are framing issues, not geometry.
6. **Unresolved facts** (research note, conflicts 1–9):
   - how much of floor 2 the dining hall fills
   - which floors Starbucks and Chick-fil-A are on
   - SGA's room today
   - the floor 3 height (9.2 m is assumed)

## Integration requests

1. **`tools/build_interiors.gd`** (`_corridors`): leave the Student Center's south wall open on floor 2 between local a 27.2 and 66.5. That is world (−23.03, 9.26) → (16.64, 9.76), the `join.segs` meta of `in_SC_hall`. Skip the notice boards and bins on that run. The patch splits the wall where it crosses that span:
   ```gdscript
   # in _corridors(k), inside `for i in poly.size():` just before `_wall(a, b, Y, Y + CEIL, Kit.WALL_PAINT)`:
   			if k == "SC" and _sc_open(a, b):
   				continue
   # new helper at file level:
   ## The Student Center's floor 2 opens off the corridor here (tools/interiors/student_center.gd meta "join").
   const SC_JOIN := [Vector2(-23.03492, 9.255884), Vector2(16.64286, 9.759271)]
   func _sc_open(a: Vector2, b: Vector2) -> bool:
   	var u: Vector2 = (SC_JOIN[1] - SC_JOIN[0]).normalized()
   	for p in [a, b]:
   		if absf((p - SC_JOIN[0]).cross(u)) > 0.1:
   			return false
   	var t0 := (a - SC_JOIN[0]).dot(u)
   	var t1 := (b - SC_JOIN[0]).dot(u)
   	return minf(t0, t1) > -0.5 and maxf(t0, t1) < SC_JOIN[0].distance_to(SC_JOIN[1]) + 0.5
   ```
   If the corridor's south wall is one long edge that runs past the span, split it at the span's ends instead, as `Kit.opening` does. After a re-bake, `sc_join.gd` finds nothing to cut. It prints "0 triangles" and can be deleted.
2. **`scripts/world/interiors.gd`:** show only as many lift buttons as the car has stops (the SC elevators have 3):
   ```gdscript
   	if lift_bar.visible:
   		for i in 4:
   			var b: Button = lift_bar.get_child(i)
   			b.visible = i < _lift.stops.size()
   			b.modulate = Color(1, 0.85, 0.3) if i == _lift.target else Color.WHITE
   ...
   			txt = "Elevator: floor %d. Press 1 to %d.%s" % [_lift.floor_now() + 1, _lift.stops.size(), ("  " + txt) if labels else ""]
   ```
3. **`DESIGN.md` checklist rows.** Set these rows to the statuses in the table above:
   - "Student Center atrium (baked) with loose things to push"
   - "Student Center floors 2 and 3: dining hall, SGA, retail, lounge"
   - The Innerlink row: the Euclid access point is now a walk-in door, `in_SC_hall`; the garages' doors are still step 6.
   - "Innerlink open 6 am–midnight; ... three access points": Euclid done.

   In the step table, step 4 is built, except for "people leave", which belongs to the crowds module and can read `dining.serving(key)`.
4. **`export_presets.cfg` / `tools/pack_chunks.gd`:** no change. The runtime modules preload nothing from `tools/`. The chunk is listed through `world/manifest_parts/studentcenter.json`, which `manifest.gd` already reads.
