# School (parity step 8): timetable, attendance, homework, grades, SGA (3 Dec 2026)

## What was built

A port of the three.js game's `src/school.js`, with the same rules, the same save format and a panel that does
the same things:

- **Timetable.** The real Fall 2026 timetable (`data/courses.json`): 1,491 meetings, 895 courses, 230 rooms, and
  the instructor CSU lists for each section. It loads at start on desktop (13.6 ms). On the web it is fetched after
  play starts (168 KB raw, 24.6 KB brotli), so it is not part of the first download.
- **Choosing classes.** You pick Undergraduate, Master's or PhD, then a subject. The game picks lecture sections
  that do not clash: 4 for an undergraduate plus ENG 101 or MTH 181, 3 for a master's student, 2 for a PhD student
  plus their teaching, research and advisor blocks. Sections in built rooms are picked first, as before. "change"
  starts over.
- **Today and the next class.** The panel shows:
  - the class in session, or else the next one today;
  - its time, room, building and floor (floor only for built rooms);
  - the instructor and how long until it starts or ends.
  - Buttons:
    - Skip to class: jumps to 10 minutes before the class, then runs one game minute per real second.
    - Real time: goes back to the real clock.
    - Next school day: jumps to 7:30 am on the next weekday.
    - Week & grades.
  - A reminder toast 10 minutes before each class.
  - Standing in a room that has classes shows that room's timetable for today, as it would be posted on its door. The class meeting now is highlighted.
- **Attendance.** You must spend 12 s in the room. You can arrive up to 5 minutes before the start. Arriving
  more than 10 minutes after the start counts as late. A class counts as missed only if you were playing while it
  met.
  - Where the room is built, you must be inside that room. Rooms come from interior chunk meta `rooms`, or else
    from the room code in the zone text: "BH 405, floor 4…" or "Berkman Hall 201…".
  - Where the room is not built, being in or at the building counts. That is the indoor chunk or zone, or the
    named building within 12 m outdoors. For buildings that are not on the map, standing within 32 m of the street
    address counts.
- **Homework.** Each class you attend sets one homework. Spending 10 s in the library clears one homework. Any
  homework still due when the course meets again counts as missed. Places that count as the library:
  - outside the Michael Schwartz Library, as the old game allowed;
  - any interior zone whose text says Library (but not the Law Library);
  - a room with kind library or study;
  - a building with code RT, LIB or MSL;
  - anywhere a `library` feature module's `is_study_spot(p)` returns true.
- **Grades and GPA.** 60 % attendance (on time 1, late 0.7, missed 0) and 40 % homework, shown as A to F letters on
  CSU's 4.0 scale. The cut-offs are the old game's.
- **SGA senate.** Meetings are on Mondays, 7:00–8:00 pm.
  - On CSU's seven Fall 2026 dates the meeting is in the room CSU lists: SC Atrium, WH 405, SC Ballroom, BH 201,
    SC Ballroom, UR 112, SC Atrium.
  - On other Mondays the game still holds one, in the SC Ballroom, and the panel says so.
  - Sitting in counts like a class (12 s).
  - With a GPA of 2.5 or more and 4 classes attended, you become a senator.
- **Saves.** The old game's `csu.school.v2` JSON:
  - on the web, saved in localStorage under the same key, read with `JavaScriptBridge`;
  - on desktop, saved to `user://csu.school.v2.json`.
  - Old saves load, including saves made before instructor names were collected; the instructor is then looked up
    from the timetable.
- **API for crowds and teachers** (`main.features["school"]`):
  - `sessions_now(room) -> Array` returns `[{start, end, codes, title, instr, cap, room}]`. Cross-listed sections
    are merged, and `cap` is their total.
  - `rooms_in_session() -> Array` returns `[{room, building, codes, title, instr, cap, start, end, built}]`, cached
    per game minute.
  - `in_session(room) -> bool`.
  - `room_here` is the room the player is standing in.
  - `model` gives the full model: `room_schedule(room, dow)`, `sections`, `built`.
- **Keys.** J hides or shows the panel; when hidden it folds to a one-line button you can tap. K switches between
  Next class and Week & grades. Esc frees the mouse so you can click; the picker says so. The old game had no key
  for the panel, which was always shown.

- **Fix, 3 Dec 2026 (afternoon): the panel folds away once a timetable is chosen.** The panel stayed open over the
  view during play. Now, after the subject is picked (and at start when a save or `school-pick` already has a
  timetable), it folds to the one-line "Classes" tab at the top left (it shows the next class, e.g. "Classes · J ·
  PSY 220 9:10 AM BH 405", or "Classes · Undergraduate · J"). One tap or click on it, or J, opens it; "Hide · J" or
  J folds it again. "change" opens the picker unfolded. The tab is restyled in `school.gd` (dark, white text, so it
  reads over a bright sky), and the reopened panel shrinks to its contents (it kept the picker's height before).
  The first-time choice ("Who are you at CSU?") is unchanged. Tour checks: collapsed after choosing, one tap
  reopens, J folds and opens (`shots/small_fix/school/02c_collapsed_after_choice.png`, `02d_reopened_by_tap.png`).

## Checklist rows (School)

| Row | New status | Why |
| --- | --- | --- |
| Fall 2026 timetable: 895 courses, 1,491 meetings, rooms, instructors as CSU lists them | done | All parsed; checked by `school_test.gd` (counts, ACT 221-1 room/days/instructor, BH 405 Wednesday). Source: CampusNet, collected 2 Dec 2026 by the old project; not re-opened today (see research note) |
| Choosing classes, today's schedule, next class | done | Picker, timetable without clashes, next class, skip/real/next day; the tour and screenshots 01–03 and 02b check them |
| Attendance (12 s in the room; on time, late, missed) | done | Unit tests cover on time, late, missed and the wrong room. The tour walks into BH 405 at 12:20 and is marked present for CHM 151 after 12 s |
| Homework: one per class attended, done in the library | done (outside the library, plus any library interior once built) | Tested: homework done after 10 s, and missed at the next class. There is no library interior yet (another agent's task); the old game's "at the library" rule works today |
| Grades (60 % attendance, 40 % homework) and GPA | done | Unit tests: 100 % A; late 82 % B-; after a miss 70 % C; GPA 3.35 |
| SGA senate Tuesday 6:30 pm; senator at 2.5 GPA | done, changed to **Monday 7:00 pm** | CSU's Fall 2026 page lists Mondays at 7:00 PM. The old game's Tuesday 6:30 pm was its own choice. 2.5 GPA comes from CSU's election rules. Tested: senate attended in the tour, senator in the unit test. The row's text should change (integration request) |
| Old progress loads (`csu.school.v2`) | done (desktop file and web localStorage code). On the web, the old save is only seen once the build is served from csusimulator.com | An old-format save loads (unit test and `--school-state=res://tools/test/school_old_save.json`) |

Labels: the timetable is as CSU listed it (verified against S1, collected 2 Dec 2026). The senate dates and rooms
on the list are verified (S2). The meeting end, 8 pm, is approximate (S3). The weekly meetings off the list and
every score are game rules. The panel says which senate meeting is CSU's and which is the game's.

## Files

- `scripts/features/school.gd`: the feature. It finds where the player is, runs the clock (skip and real time),
  saves, draws the panel and provides the API.
- `scripts/school/model.gd`: the rules. Pure logic, no nodes.
- `scripts/school/ui.gd`: the panel, the toasts and the folded button (Controls on `main._hud_layer`, scaled by
  `main._hud_scale`).
- `tools/test/school_test.gd`: headless unit test, 43 checks.
- `tools/test/school_tour.gd`: windowed walk-through with screenshots, 10 checks.
- `tools/test/school_old_save.json`: an old-format save.
- `research/school-2026-12-03.md`: sources.
- `data/courses.json`: already copied.

## How to test

```
godot --headless --path . --script res://tools/test/school_test.gd --quit-after 200      # SCHOOL TEST 43 checks, 0 failed
godot --path . --resolution 1280x720 -- --tour=school --tour-script=res://tools/test/school_tour.gd \
  --tour-out=shots/school --school-save=off --time=2026-12-02T09:00 --nofeature=avatar,hours,traffic,weather
godot --path . -- --school-pick=undergrad,PSY --time=2026-12-02T09:00        # play with a timetable (not saved)
godot --path . -- --school-state=res://tools/test/school_old_save.json      # start from an old save
```

Switches:

- `school-pick=LEVEL,SUBJ`
- `school-state=PATH`
- `school-week`
- `school-save=off` (the first two also never save)

The tour uses `--nofeature` for the other modules because, while it ran, `hours.gd` (another agent's file, being
edited) had a parse error. That error stopped `_load_features` before school was set up. A broken feature script
blocks every feature after it in name order: see the integration requests.

## Screenshots (`shots/school/`, desktop 1280×720)

| File | What it shows |
| --- | --- |
| `01_level_picker` | The level picker |
| `02_subject_picker` | The subject picker |
| `02b_skipped_to_class` | After Skip to class |
| `03_next_class_in_room` | Inside BH 405 at 12:20: next class CHM 151, floor 4 (instructor names are no longer shown), and the room's Wednesday timetable |
| `04_attended_toast` | The attended toast |
| `05_week_and_grades` | Week & grades |
| `06_homework_done` | Homework done outside the Michael Schwartz Library |
| `07_senate_next` | Before the senate: Monday 6:58 pm, the game's weekly meeting noted |
| `08_senate_attended` | After the senate |
| `09_folded` | The folded panel |
| `phone_portrait` | 450×900 with `--phone` |

`tour_log.txt` is the tour's output.

## Measured cost

Desktop at the spawn, 2 pm, `--bench-seconds=5`, back to back. The other features were off.

| | draw calls | primitives | avg ms (runs 1 / 2) |
| --- | --- | --- | --- |
| with school | 665 | 815,122 | 16.96 / 13.87 |
| without | 657 | 814,382 | 14.08 / 12.71 |

- **Panel.** It costs +8 draw calls and +740 primitives (text).
- **Frame times.** The ms figures are noise on a shared machine (load average 5–8). `--prof` shows "school 0.00 ms"
  per frame.
- **CPU work.** The model runs 4 times a second, and the panel is checked twice a second. It is rebuilt only when
  its content changes.
- **Location.** Polygon tests run only when the player has moved 0.3 m, or once a second.
- **Allocations.** None per frame; small strings are built at 2–4 Hz.
- **First download.** +0: the scripts only. The course list is fetched after play starts on the web.

## Sources

`research/school-2026-12-03.md`:

- S1: `courses.json` / CampusNet.
- S2: the SGA Fall 2026 senate dates page.
- S3: the 2025 senate minutes.
- S4: the SGA election rules (GPA).
- S5: a 2024 news item.
- S6: the old `school.js`.

## Open problems

- **Timetable not re-checked.** It was not checked against CampusNet today. CampusNet is a search form, and a
  public search did not reach Fall 2026 sections.
- **Senator GPA.** CSU's rules say 2.5 to run and 2.0 to stay in office. The game asks 2.5 to become a senator and
  never removes one.
- **Rooms in other buildings.** Only Berkman's rooms are built, so in other buildings, being in the building
  counts. The Student Center atrium and ballroom (the senate) count by building until the Student Center agent adds
  `rooms` meta (`num: "SC Ballroom"` and `num: "SC Atrium"` would make them exact).
- **No library interior yet.** The library agent can export `is_study_spot(p)` or tag rooms with kind "library" or
  "study".
- **Web saves.** On the web the old save is read only from the same site address (csusimulator.com). The web fetch
  and save were not exercised in a browser this session: there was no export (forbidden).
- **Picker over a captured mouse.** The picker needs a free mouse (Esc) on desktop. Touch works directly.
- **Term not enforced.** Classes run on any date, as in the old game. The Fall 2026 term dates are not enforced.

## Integration requests

1. **Web: serve the course list** (`tools/export_web.sh`, and `tools/deploy.sh` must upload `build/web/data/`).
   After the `--export-release` line, add:
   ```sh
   mkdir -p build/web/data && cp data/courses.json build/web/data/courses.json
   ```
   Then add `build/web/data/courses.json` to the `tools/compress.sh` line. The feature fetches
   `<page dir>/data/courses.json` after play starts.
2. **macOS export: ship the course list** (`export_presets.cfg`, preset.1). Exclude wins over include, so `data/*`
   must not cover these two files:
   ```
   include_filter="world/manifest.json, world/manifest_parts/*.json, data/courses.json, data/berkman_layout.json"
   exclude_filter="shots/*, research/*, tests/*, tools/*, world_try/*, models/*, data/world.json, data/setting.json, data/streets.json, data/innerlink.json, data/innerlink_route.json, data/building_labels.json, data/building_refs.json, data/campus_refs.json, data/height_refs.json, data/osm_building_tags.json, data/places.json"
   ```
   Leave preset.0 (Web) as it is, so the list stays out of the first download.
3. **`scripts/main.gd` `_load_features()`: one broken feature should not stop the others.** Load each script, and
   skip it with a warning if it fails:
   ```gdscript
   var scr = load("res://scripts/features/%s.gd" % n)
   if scr == null or not scr.can_instantiate():
       push_warning("feature %s did not load" % n)
       continue
   var node: Node = scr.new()
   ```
4. **`DESIGN.md`, School table:**
   - Set the seven rows as in the table above.
   - Rename the SGA row to "SGA senate: Mondays 7:00 pm on CSU's Fall 2026 dates and rooms (weekly in the game);
     senator at 2.5 GPA".
   - Add `research/school-2026-12-03.md` to the research index.
   - Add to the switches list: `--school-pick`, `--school-state`, `--school-week`, `--school-save=off`, and keys J/K.
5. **Crowds and teachers.** For the agents doing them, no patch: call `main.features["school"].rooms_in_session()`
   and `sessions_now(room)` (see the API above).

**3 Dec 2026:** `02b_skipped_to_class`, `03_next_class_in_room`, `04_attended_toast`, `05_week_and_grades` and `phone_portrait` in `shots/school/` were deleted: taken before the change, they showed real instructor names (owner rule). Found by OCR over every screenshot. Current versions: `shots/game_tour_final/08_class_sga/`.
