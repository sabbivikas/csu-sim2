# Crowds: outdoor walkers, crossings, classrooms, teachers, dining (3 Dec 2026)

## What was built

This is a feature module (`scripts/features/crowds.gd`) with two simulations. It uses the avatar part's massed
bodies (`scripts/people/crowd_mm.gd`, one MultiMesh per body shape, skinned in the shader). There are no physics
bodies. People are simulated only near the player.

- **Outdoor** (`scripts/crowds/outdoor.gd`, a port of the old `src/crowd.js`):
  - **Pool:** 200 walkers on desktop and 110 on phone (`crowds-walkers=N`) walk the baked campus footpath graph.
    The share of them out at once follows the old `busyAt` table and rises at class change. Walkers more than
    175 m from the player are moved, out of sight, to within 140 m. Walkers more than 70 m away update every
    other frame.
  - **Still people:** groups of 2 to 4 stand at the 43 building entrances and 17 shop doors (fuller at class
    change). Others sit on the 90 rule-placed benches and the 70 lawn spots. There is no lawn sitting from
    November to March, and half as many people on benches.
  - **Crossings:** walkers wait at the 34 signal-crossing gates for the light and cross on the walk phase. About
    1 in 30 crosses against the light, as in the old game. `traffic_people()` gives the traffic module the walkers
    who are in the road, so cars brake for them.
  - **Indoors:** when the player is inside and the outdoors is hidden (`interiors.outdoor_on == false`), the
    outdoor crowd is hidden and paused.
- **Nav bake** (`tools/crowds/build_nav.gd` -> `scripts/crowds/nav.res`, 9.7 KB):
  - The bake holds 189 footpaths (13.9 km), the 34 crossing gates, 60 door stands, 90 benches and 70 lawn spots.
  - It is baked from the same outdoor tools the world bake uses (`tools/outdoor/outdoor.gd`, `furniture.gd`).
  - A bake is needed because `data/*.json` is not in the web export.
- **Indoor** (`scripts/crowds/indoor.gd`): one site per loaded interior chunk (`in_*`). Each floor gets a 0.5 m
  walk grid (`AStarGrid2D`). Its cells are probed with physics rays (mask 4), spread over physics frames, and
  paths are straightened by line of sight.
  - **Seats:** read from the chunk's instanced chairs (`Kit_*` / `Seats*` MultiMeshes). Each seat faces away from
    the chair back. Seats are matched to the chunk's `rooms` meta.
  - **Classes:** every room with a meeting now or starting within 10 minutes (the timetable model's
    `rooms_in_session`) fills to 70% to 95% of the section's enrolment cap, up to the room's seats, along
    `Rules.seat_fill`: nobody 10+ minutes before, about a third at 6 minutes, 90% at the start, latecomers in the
    first 5 minutes, everyone up at the end (a wave: most leave within half a minute). Students arriving in view
    walk in from the corridor through the door to their seat. By seat (`Rules.class_anim`): 38% write, 22% type on
    a laptop, 27% listen (hands resting, head to the front), 8% read, 5% look at a phone. A few raise a hand for
    3 to 5 s (`Rules.hands_up`: at most 1 in 15 at once, about 0.5% on average), only once the class has started.
  - **Teachers:** every class in session has a teacher at the front (a full `person.gd` character). The teacher
    paces the front, writes on the board, points and talks.
  - **Dining** (Student Center floor 2):
    - Students queue at each open place. The head of the queue walks to a free seat with a tray, or empty-handed
      in the tray-less Marketplace and at Viking Express. They sit and eat (`sit_eat`), then leave after 2 to
      8 minutes.
    - Diners fill to 75% of the seats times the hour's meal curve while the place is serving. When it closes,
      the place empties and its queue disperses.
  - **Lounges, library and halls:** Student Center lounges, the library's study floors and rooms (`study`,
    `reading`, `computers`) and hall seats fill all day by `Rules.lounge_level` (a little fuller while classes
    meet: people with a gap), while the building is open. They read, type, write or look at a phone.
  - **Corridors:** up to one walker per 16 m² of corridor at a full class change, a fifth of that while classes
    meet (`Rules.corridor_level`, from the timetable's class change), scaled by `Rules.day_scale` (the hour, and
    0.4 at weekends). The first time a floor comes in range it is peopled at once; after that new walkers start
    out of sight. Walkers keep a little to one side of the grid path (re-picked per path) and vary their pace.
  - **Closing:** when a building is closed (`hours.state()`), corridor walkers head for the entrances and leave,
    seated people (classes, lounges, library) get up over a minute or two and walk to the entrances, and no one
    new comes in or sits down. When a dining place stops serving (`dining.serving(key)`), its queue breaks up and
    walks away one by one and its diners get up and leave over a few minutes.
  - **Out of sight only:** seats fill and empty only when out of the player's sight. A seated person in view
    stands up and walks out through the room's door instead of vanishing.
- **Looks:** each person's look is `wardrobe_look(seed)` with a stable seed (walker index, or site, room and
  seat), so the same person looks the same every time.
  - Outdoors, winter clothes follow the avatar part's winter test (November to March, or deep snow), checked every
    5 s: about 5 in 6 wear a coat (puffer, parka or long coat), the rest a warm top and a scarf.
  - Indoors, coats and hats come off, except for about a quarter who keep the coat on in the cold months.
- **Outdoor walkers:** fewer at night and at weekends (`Rules.day_scale`); each drifts slowly across the path
  (0.35 m) on top of their own side offset; about 1 in 4 walk with the walker before them, a step behind or beside
  (groups); speeds vary 1.1 to 1.6 m/s.
  - All 24 + 24 body shapes are built at setup (165 ms) so no meshes are built while chunks stream.
- **Clock rules** (`scripts/crowds/rules.gd`): `busy_at`, `meal`, and `class_change`. `class_change` is computed
  from the Fall 2026 timetable; CSU's classes do not change at ten to the hour (research note T1 to T3).
  - Everything reads the game clock, so `--time=` / `?time=` drives it. `crowds-hour=H` forces an hour for
    testing.

## Checklist rows

| Row | New status | Why |
| --- | --- | --- |
| People: Outdoor crowd by the clock: walking, groups at doors, sitting; fuller at class change (crowd.js) | **done** | Walkers, door groups, benches and lawns as in crowd.js, by the old busy table. Class change comes from the real timetable, with the old rule as fallback. Measured: 196 walkers and 44 to 62 standing or sitting on Euclid at 12:25 (class change 1.0); 13 walkers at 23:30 (busy 0.08). Labels: paths **verified** (OSM); benches **placed by rule**; numbers **placed by rule**. |
| People: Walkers wait for the light at 28 crossings | **done** (34 crossings) | Uses `traffic.walk_ok(i)` for each of the 34 gates (all 34 matched), with a fixed 70 s / 22 s cycle without traffic. Measured: 3 waiting together at one kerb after 49 s (`crossing_waiting.png`). The row's "28" should read 34 (research note, last section). |
| People: Indoor walkers, seated students | **done** | Corridor walkers in every loaded interior, by the hour. Students in every room in session, from `school.rooms_in_session()` and the rooms meta. Measured: 209 seated, 18 corridor walkers across Berkman at 11:10; BH 401 (PSY 482, cap 60) had 42 seated. |
| People: Teacher at the front of every class in session | **done** | One teacher per room in session (7 in Berkman at 11:10). Generated looks only: no instructor is modelled. |
| People: Varied faces, ...; winter clothes in winter | **in progress** (crowd side done) | The crowd uses the avatar part's wardrobe with a stable seed per person and winter clothes outdoors in winter. The looks themselves are the avatar part's row. |
| Dining: Students queue, carry trays, sit and eat | **done** | Queues at each open place, carriers to free seats, `sit_eat`, leaving after a while. Measured at 12:00: 77 seated in the Marketplace and 27 in the retail area; queues of 5, 6, 1 and 2; 3 carriers. The Marketplace has no trays (D3, **approximate**). |
| Dining: Busier at meal times, empty when closed | **done** | Fill = seats × 0.75 × meal curve while serving. The meal curve is **placed by rule** (no reference). At 21:00 the Marketplace is closed, empty and shuttered (`dining_night.png`). |
| Hours: Doors lock, lights dim, people leave at closing | **in progress** (people part done) | Corridor walkers head out through the entrances and leave when the building's hours say closed. Seats empty and no new people come in. Doors and lights are the hours part's. |

## Files

- `scripts/features/crowds.gd`: the feature module (setup, ticks, `traffic_people()`, `counts()`, args)
- `scripts/crowds/outdoor.gd`: the outdoor crowd
- `scripts/crowds/indoor.gd`: indoor sites, nav grids, seats, classes, teachers, dining, corridors
- `scripts/crowds/rules.gd`: clock rules
- `scripts/crowds/crowd.gd`: no longer used (the row fix of integration request 1 landed in `crowd_mm.gd`;
  `crowds.gd` now uses `crowd_mm.gd` directly). It can be deleted.
- `tools/people/day_tour.gd`: day-rhythm and closing screenshots
- `scripts/crowds/nav.res`: the baked outdoor nav
- `tools/crowds/build_nav.gd`: the nav bake
- `tools/test/crowds_tour.gd`: screenshots and counts
- `research/crowds-2026-12-03.md`: sources and rules
- `shots/crowds/*.png`

## How to test

```
# rebake the outdoor nav (only when the outdoor tools change)
godot --headless --path . --script res://tools/crowds/build_nav.gd

# screenshots (one scene per run; prints CROWDTOUR count lines)
godot --path . --resolution 1280x720 -- --nohud --tour-script=res://tools/test/crowds_tour.gd --tour-out=shots/crowds --tour=euclid   --time=2026-12-03T12:25
godot --path . --resolution 1280x720 -- --nohud --tour-script=res://tools/test/crowds_tour.gd --tour-out=shots/crowds --tour=night    --time=2026-12-03T23:30
godot --path . --resolution 1280x720 -- --nohud --tour-script=res://tools/test/crowds_tour.gd --tour-out=shots/crowds --tour=crossing --time=2026-12-03T12:25
godot --path . --resolution 1280x720 -- --nohud --tour-script=res://tools/test/crowds_tour.gd --tour-out=shots/crowds --tour=class    --time=2026-12-03T11:10
godot --path . --resolution 1280x720 -- --nohud --tour-script=res://tools/test/crowds_tour.gd --tour-out=shots/crowds --tour=dining   --time=2026-12-03T12:00 --tour-tag=noon
godot --path . --resolution 1280x720 -- --nohud --tour-script=res://tools/test/crowds_tour.gd --tour-out=shots/crowds --tour=dining   --time=2026-12-03T21:00 --tour-tag=night

# live counts on the HUD and a "CROWDS {json}" print every 2 s
godot --path . -- --crowds-debug --time=2026-12-03T12:25

# cost: with and without the module
godot --path . --resolution 1280x720 -- --bench --bench-seconds=5 --time=2026-12-03T12:25 --prof
godot --path . --resolution 1280x720 -- --bench --bench-seconds=5 --time=2026-12-03T12:25 --prof --nofeature=crowds
```

Turn it off with `crowds=off` (web `?crowds=off`) or `--nofeature=crowds`.

## Screenshots (`shots/crowds/`)

- `euclid_class_change.png`: Euclid Avenue by the Student Center at 12:25, a class change; 196 walkers.
- `crossing_waiting.png`: walkers waiting at a signal crossing for the walk light.
- `class_in_session.png`: Berkman 401 during PSY 482, students seated, teacher at the board.
- `class_from_front.png`: an older view of the same kind of class from the front.
- `dining_noon.png`: the Viking Marketplace at noon (queues, diners, carriers).
- `dining_night.png`: the Marketplace at 21:00, closed and empty.
- `euclid_night.png`: Euclid at 23:30, nearly empty.
- `bench_on.png`, `bench_off.png`: the bench view with and without the module.

## Measured cost

Machine: the owner's Mac, Compatibility renderer, 1280×720, shadows on. Spawn point (-3.2, 0, 66.5) at 12:25 on a
weekday (class change, busy 0.98). Bench runs were 5 s each, back to back.

| Run | avg ms | fps | p95 ms | draw calls | primitives | crowds CPU (`--prof`) |
| --- | --- | --- | --- | --- | --- | --- |
| desktop, crowds on (2 runs) | 13.9 / 16.3 | 71 / 62 | 15.2 / 19.0 | 756 | 1.20 M | 0.66 ms process, 0.00 ms nav |
| desktop, `--nofeature=crowds` (2 runs) | 11.9 / 11.8 | 82 / 87 | 13.9 / 12.5 | 711 | 0.91 M | n/a |
| phone (`--phone`), crowds on | 10.96 | 95 | 12.5 | 536 | 0.63 M | 0.42 ms |
| phone, `--nofeature=crowds` | 10.69 | 91 | 11.9 | 503 | 0.51 M | n/a |

- **Draw calls:** the crowd adds 33 to 45 draw calls (its own counter shows 31 to 39 for about 245 drawn people)
  and 285 k triangles on desktop.
- **Phone:** it adds 33 draw calls and 126 k triangles.
- **CPU:** the crowd's own cost is 0.4 to 0.7 ms a frame.
- **Desktop frame time:** it grew by 2 to 4 ms, more than the CPU cost. The rest is drawing about 245 skinned
  people with shadows. Phone mode (no crowd shadows, 120 m view) costs about 0.3 ms.
- **Start-up:** building the body shapes adds about 165 ms to the first frame (the first frame went from about
  1.04 s to about 1.38 s in these runs).
- **Indoors** (class tour, Berkman at 11:10): 388 people drawn in 70 crowd draw calls (209 seated, 18 walkers,
  plus the outdoor crowd before it hides). Nav grids are built over several physics frames (up to 1,500 rays a
  frame on desktop and 700 on phone).
- **Budget:** the task's budget of 150 to 250 outdoor people near the player holds. At class change about 196
  walkers and 62 still people are simulated, and about 245 are drawn.

## Sources

`research/crowds-2026-12-03.md` covers the CSU dining page, the Cleveland Stater article on the Marketplace
expansion, the AASHE STARS trayless note, CSU time grids, the timetable count, the old game's rules, and every
choice made with no reference.

## Labels

- **Verified:**
  - footpaths and crossings (OSM via the outdoor bake)
  - which rooms are in session, and their caps (the Fall 2026 timetable)
  - Marketplace on SC floor 2 (D1)
- **Approximate:** the tray-less Marketplace (D3, snippet only).
- **Placed by rule:**
  - all crowd counts
  - the busy and meal curves, attendance, how long diners stay
  - the winter sitting rule, coats off indoors
  - the teacher's behaviour
  - the queue shapes
  - the crossing fallback cycle
- **No real people:** every person is a generated look. No instructor names are shown by this part.

## Open problems

- **Desktop frame cost:** crowd rendering costs 2 to 4 ms on desktop with shadows. If that is too much, use a
  shorter shadow distance for the crowd (`out_crowd.shadow_distance`, now the crowd_mm default) or the phone
  view distance.
- **Shader instance variables:** "Too many instances using shader instance variables" (limit 4096) is printed
  many times at the bench spawn. It is printed **with and without** this module (152 lines with
  `--nofeature=crowds`), so it is not caused by the crowds. It is another module's `instance uniform` use.
- **Headless bench:** `--bench` with `--headless` stops at `main.gd:426` (`save_png` on a null image, since there
  is no viewport texture headless). This is not this part's code. The crowd itself ran headless with no errors
  (196 walkers, 62 still, 3 waiting).
- **Raised arms (fixed 3 Dec 2026):** seated poses are now their own (anim.gd `SEAT`): hands on the desk or lap;
  only `sit_raise` lifts a hand, and only for the few `Rules.hands_up` picks. Checked by `test_people.gd`.
- **Arrivals in view** need a free path from a corridor cell out of sight to the door; when the walker cap is
  reached (`max_walkers` + 12), seats in view wait for the next tick.
- **Seat fit:** seats are read from chair instances. Rooms whose chairs are part of a single baked mesh, and not
  instanced, get no seated students. Raked lecture halls (e.g. BH 201) are filled, but their stepped floors were
  not checked by eye.
- **Dining rule gaps:**
  - The meal curve and the dining fill have no reference.
  - The Marketplace floor-area conflict (D2) belongs to the Student Center part.
- **Gate count:** the walker gates cover 34 of 161 signal crossings, the ones on the crowd's footpaths. Crossings
  off those paths have no walkers.
- **Transit:** HealthLine riders (boarding and alighting) are not built. They need a link from the traffic module's
  bus stop events.

## Day and closing (second pass, 3 Dec 2026)

Owner's requests: students arrive in the last minutes before class and leave in a wave; corridors busy at class
change, quiet during class; lounges and the library used between classes; fewer people at night and at weekends;
no walking in lines; people walk out at closing. All rules are **placed by rule** (no reference): the timetable
(verified) says when, the curves say how many.

Headless checks (`tools/people/test_people.gd`, `_day_checks`): seat fill at 15, 10, 8, 6, 3, 1, 0, -3, -10
minutes before a class: 0, 0, 0.09, 0.32, 0.71, 0.87, 0.90, 0.96, 1.0; corridors on Wed 2 Dec 12:20 (class change
0.93) 0.93 against 12:45 0.20; night (23:30) 0.08 and Saturday noon 0.40 of a weekday noon.

Screenshots (`shots/people_fix/`, `tools/people/day_tour.gd`, Wed 2 Dec 2026):

```
godot --path . --resolution 1280x720 -- --tour-script=res://tools/people/day_tour.gd --tour-out=shots/people_fix --tour=room --time=2026-12-02T12:24
#   --tour=room (12:17, 12:24 [--tour-later], 13:16), --tour=corridor (12:20, 12:45),
#   --tour=seats [--tour-room="in_LB_MSL|MSL study floor 1"] (12:45), --tour=closing (19:59)
```

- `room_1217.png` (empty: the 12:30 class's students are not here yet), `room_1224.png` / `room_1224_later.png`
  (filling; one walking in), `room_1316.png` (in session).
- `corridor_1220.png` against `corridor_1245.png`.
- `seats_sc_cafe_atrium_1245.png`, `seats_msl_study_floor_1_1245.png` (between classes).
- `market_1959_open.png`, `market_2000_closing.png`, `market_2001_emptying.png`, `market_2003_closed.png` (closes at 20:00; seated 25, 24, 11, 5).
- `class_in_session.png`, `class_from_front.png` (12:30), `dining_now.png` (12:15), `crossing_waiting.png` (12:25):
  the crowds tour after the seated-pose and clothing fixes.

## Integration requests

1. **Fix the crowd animation row encoding**
   - Owner: avatar part / integrator. Files: `scripts/people/crowd_mm.gd`, `shaders/people_crowd.gdshader`.
   - **Problem:** the shader reads `INSTANCE_CUSTOM.r` as a row of the bone texture, which is `anims × 32` rows
     high, but `crowd_mm.gd` writes `row * 64 + frame`. Every animation after `idle` then lands on the wrong pose
     or off the texture: people stand instead of sitting, walkers look like runners, and some are invisible.
   - Patch:
     ```diff
     --- a/scripts/people/crowd_mm.gd
     +++ b/scripts/people/crowd_mm.gd
     @@ -278 +278 @@
     -			buf[o + 12] = float(row * 64 + frame)
     +			buf[o + 12] = float(row * FRAMES + frame)
     --- a/shaders/people_crowd.gdshader
     +++ b/shaders/people_crowd.gdshader
     @@ -7 +7 @@
     -//   r = animation row * 64 + frame (0..31)
     +//   r = animation row * 32 + frame (0..31)   (texture row; FRAMES = 32 in crowd_mm.gd)
     ```
   - After it lands, delete `scripts/crowds/crowd.gd` and in `scripts/features/crowds.gd` change
     `const Crowd := preload("res://scripts/crowds/crowd.gd")` to
     `const Crowd := preload("res://scripts/people/crowd_mm.gd")`. Or use `main.features["avatar"].make_crowd()`,
     then set `winter = false` on the indoor crowd.

2. **DESIGN.md parity checklist**
   - In the People section:
     ```diff
     -| Outdoor crowd by the clock: walking, groups at doors, sitting; fuller at class change (crowd.js) | not started |
     -| Walkers wait for the light at 28 crossings | not started |
     -| Indoor walkers, seated students | not started |
     -| Teacher at the front of every class in session | not started |
     +| Outdoor crowd by the clock: walking, groups at doors, sitting; fuller at class change (crowd.js) | done: crowds part (docs/parts/crowds.md); class change from the Fall 2026 timetable |
     +| Walkers wait for the light at 34 crossings | done: traffic.walk_ok per crossing (34 gates on the crowd's paths; the old note said 28) |
     +| Indoor walkers, seated students | done: corridor walkers in every loaded interior; seated students in every room in session |
     +| Teacher at the front of every class in session | done |
     ```
   - In the Dining section:
     ```diff
     -| Students queue, carry trays, sit and eat | not started |
     -| Busier at meal times, empty when closed | not started |
     +| Students queue, carry trays, sit and eat | done: crowds part; tray-less in the Marketplace (approximate, research/crowds-2026-12-03.md D3) |
     +| Busier at meal times, empty when closed | done: meal curve placed by rule (no reference) |
     ```
   - In the Hours section:
     ```diff
     -| Doors lock, lights dim, people leave at closing | in progress: Berkman's street door locks outside its posted hours (step 3); lights and people not started |
     +| Doors lock, lights dim, people leave at closing | in progress: Berkman's street door locks outside its posted hours (step 3); people leave at closing (crowds part); lights not started |
     ```
   - In the Content table, add a row before "Everything else in the task list":
     ```diff
     +| People (outdoor and indoor crowds, teachers, diners) | placed by rule | generated looks, no real people; where they walk is verified (OSM paths, the timetable's rooms), how many is a rule (research/crowds-2026-12-03.md) |
     ```

3. **Traffic.** No patch is needed. The traffic module already calls `main.features["crowds"].traffic_people()`,
   and the crowd reads `traffic.walk_ok(i)` and `traffic.crossings` lazily on its first tick. That covers the
   feature load order (crowds sets up before traffic).

4. **Web export.** No patch is needed. `scripts/crowds/nav.res` is a resource under `scripts/` and is exported with
   the scripts. Nothing reads `data/*.json` at run time; the indoor part reads only chunk meta and the school,
   hours and dining modules.
