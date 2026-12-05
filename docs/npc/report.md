# Campus residents

The branch adds 64 fictional named residents and 40 generated visitors to the campus. A resident can leave a house, meet a friend, wait for a light, walk into a building and occupy an actual chair. Loading the game halfway through that trip puts the resident at the corresponding point on the route.

## Cast and calendar

There are 48 students, eight campus staff who take classes and eight local residents who study part-time. The roster includes 44 undergraduate and 20 graduate learners. Twenty-two have jobs at the library desk, Student Center information desk, Viking Marketplace or Chick-fil-A. They live in 32 roommate households at Euclid Commons, The Edge, The Langston and The Lumen. Each person has two reciprocal friendships, a hometown or country, a major, a level and year, five personality traits, two habits, two interests, a goal and a worry. The generator draws appearance and temperament independently of origin, faith and gender. [Cast](../../data/npc/cast.json) · [Demographic sources and limits](../../research/npc-demographics.md)

The roster takes 21 complete Fall 2026 sections across 11 rooms, for 91 scheduled attendances each college week. Each assignment includes a section, meeting time and physical chair. Roommates Rory Batra and Vera Amani, for example, can meet on the lawn and walk to Urban Health III in BH 327. The selection uses Wednesday through Friday sections that fit modeled chairs and campus access. One real day is a college week, which puts college Monday and Tuesday in the Cleveland overnight hours. A real holiday or building closure takes precedence over a scheduled visit. [Timetable](../../data/courses.json) · [Clock](../../data/college.json) · [Hours](../../data/hours.json)

## How people decide and move

- Classes and shifts reserve chairs or work spaces first. Free intervals compete on hunger, energy, social needs, study stress and available cash. Early risers favor an 8 a.m. library visit when it is open. Night owls have later bedtimes. Exam stress raises the walking pace during finals. People with tight food budgets can bring lunch.
- Friends reserve adjacent seats when possible and roommates with a shared course can rendezvous before class. Warm weather favors the lawn. Rain and snow increase the appeal of the covered Student Center, Fenn Hall and Berkman Hall connections. A trip checks public hours before choosing an entrance.
- Outdoor routes follow the campus path network and painted crossings. Indoor approach paths come from a collision raster of the streamed building geometry. Each booked stop has an endpoint away from door thresholds, stairs and elevator openings. The Marketplace serves a FIFO line at twelve-second intervals. Elevator riders queue in arrival order along the approach. A four-second boarding wait and a vertical trip model the ride.
- Residents already seated or in line have priority. Walkers leave room for each other and the player. Nearby moving residents use Godot's NavigationAgent3D avoidance for heading and stride. The shared position calculation maintains separation during interpolation, including when walkers exchange sides at a corner. Room capacities, dining reservations and published hours limit the number of people who can gather.
- A nearby resident glances at the player, nods on a later encounter and can wave on a subsequent visit. Facing someone at close range shows their name when name tags are enabled. Encounter counts persist on that device. The read-only `nearby_person` and `person_context` hooks return an identity and encounter count for a future interaction.
- Everyone simulates the same cast, including all 40 background visitors. The initial visitor ceiling is 40 on desktop, 24 on phones and 16 on devices reporting four or fewer CPU cores or up to 4 GB of memory. After three seconds below 58 FPS, the renderer drops eight visitors, or sixteen below 45 FPS. Fifteen steady seconds at 59.5 FPS or above restore four. An explicit `crowds-walkers=N` fixes the budget. Occupancy and queues use the full roster regardless of graphics settings. The planner builds three itineraries per frame, samples the shared clock at 5 Hz, and interpolates nearby MultiMesh actors. Outdoor visualization stops at 145 m, indoor at 52 m, and per-person navigation agents at 12 m. Beyond 20 m from the player the renderer skips actors outside the padded camera frustum. Nearby actors retain the normal skeleton and interaction bodies.

## Chrome frame strips

These strips from the original PR4 export show three successive game frames at 0, 1.6 and 3.2 seconds. The capture tool searches the week's schedules for these moments and positions the camera. The resident positions, poses, routes and neighbors come from the running Web export. Times below are Cleveland local time on December 7, 2026.

| Scene | What to look for |
| --- | --- |
| [Main lawn at class change](lawn.jpg) | At 12:00, people cross the lawn paths while seated groups leave the routes open. |
| [Marketplace at lunchtime](lunch.jpg) | At 12:53, Mei Calder's serving line advances. The group waits back from the counter. |
| [Michael Schwartz Library at night](library.jpg) | At 21:46, Mika Fenwick and other readers occupy the lit study area. |
| [Friends walking to class](friends.jpg) | At 12:00, Rory and Vera follow the same route to BH 327. |
| [Rain on the Innerlink](rain.jpg) | At 11:27, Jae Brindle crosses the enclosed bridge toward coffee. The rain is a controlled game weather input. |

## Verification

The Godot week test uses semester 1, week 4, seven college days with warm, cool and wet conditions. It checks exact appointment times as well as sampling the scheduled population every 30 real seconds. Two independent planners build the week in different batch sizes.

| Check | Result |
| --- | --- |
| Fall 2026 catalog, housing, jobs and relationships | 64 unique fictional profiles, 91 meeting assignments. All room and section matches passed. |
| Attendance | All 91 attendances were in the assigned chair at least one college minute early and still in that chair at the start after applying personal space. All 22 workers reached their selected catalog shift. |
| Stationary occupancy | 1,370 public stops and 211 long signal waits checked. Zero threshold violations, restricted stair or lift stops, closed-area samples or sampled overlaps. The week included 538 counter queue stops, 1,360 lift waits and 307 trips using the Innerlink. |
| Motion between snapshots | 4,320 rendered-position samples at 60 frames per second across six 12-second scenes. Zero capsule overlaps. Minimum horizontal separation was 0.736 m for people at the same height. |
| Shared world | Two isolated Chrome profiles connected to the local mock relay, with different camera positions and visible background limits of 40 and zero. All 64 named positions, activities and destinations matched at three shared clock samples. |
| Rebase unit checks | The adaptive visitor budget, people system, 22-bone skinning and animation suites passed on the main skeleton. The week simulation passed 435,028 checks. |
| Original PR4 regression suite | The earlier build passed 21 headless suites, including 4,800 client/server economy parity steps, and 84 old-save browser checks. |
| Rebased outdoor collision | The normal player sprinted at two walkers from eight directions each. All 16 approaches passed. The closest center-to-center separation was 0.573 m. |
| Original PR4 player collision | 96 diner, 77 seated, 40 roommate and 25 outdoor walker approaches passed. Geometry prevented 19 seated and 16 roommate approaches. Seven further walker approaches ended when the person left the outdoor scene. |

## Peak class-change performance

The fixture finder scanned six-second intervals for the highest number of class-bound walkers within the 145 m outdoor range of a class-bound resident, breaking ties on total walkers. The measured scene had 18 class-bound walkers among 25 moving outdoors in range. Across the separate week-wide census, up to 83 were moving outdoors at the same time across the whole map.

The local Godot 4.7.2 Web release ran in Chrome 158.0.8127.108 on an Apple M4 Pro at 1280 × 720 with hardware rendering. Each run held the civil clock at the same class-change instant for an 18-second warmup, then advanced it for 12 seconds. Browser FPS uses animation-frame timestamps. Game minimum is the lowest of the one-second engine readings. [Raw measurements](benchmark.json)

| Chrome CPU setting | Browser FPS | Browser p95 frame | Game FPS, final / minimum | Game p95 frame | Visitor budget |
| --- | ---: | ---: | ---: | ---: | ---: |
| [Normal](peak-1x.jpg) | 60.08 | 16.7 ms | 60 / 60 | 18.0 ms | 36 |
| [4× slowdown](peak-4x.jpg) | 51.29 | 33.4 ms | 50 / 49 | 25.5 ms | 0 |

Both clients simulated 64 named residents and 40 visitors. This camera kept eight or nine named actors and zero unnamed visitors in the render list at the one-second sampling points, so these timings cannot isolate the FPS effect of reducing the visitor count. Each run ended with 87 streamed chunks and 877 scene draw calls. CPU throttling models a slower processor on this Mac. It does not measure physical phone performance.

## Integration and limits

| Shared file | Marked npc change |
| --- | --- |
| `scripts/features/crowds.gd` | Select the scheduled population and chair-aware indoor adapter. Document the visible background setting. |
| `scripts/features/traffic.gd` | Synchronize vehicle and lamp phases with walkers using the absolute clock. |
| `shaders/streets_signal.gdshader` | Accept the shared cycle for the displayed street lamps. |
| `export_presets.cfg` | Include both NPC JSON resources in the Web and macOS exports. |
| `tools/test/physics_test.gd` | Stop following a person once they leave the scene. The old probe kept sprinting into the last known position after their collision body had gone. Record departures separately and preserve any observed overlap. |
| `tools/test/web_saves/run.sh` | Copy the school model's existing transitive dependencies and college data into its isolated fixture. Without them the harness could not load the model. |

The timetable sample favors sections with a single weekly meeting. Apartments and Rec Center workouts are simulated privately. Elevator riders follow a modeled ride independent of the player-operated cab. Old classroom extras, teachers, housing roommates and diners at other service counters still use the game's existing systems. Week and frame separation measurements cover the new population. The player collision tour also exercises existing actors.

The two-client check uses a local relay and a controlled civil clock and weather. Local player and camera positions are excluded from the shared spacing calculation. The performance figures cover this desktop and camera. Physical phones and the hosted beta were outside this run.

## Reproduction

Run these from the repository root with Godot 4.7.2. The repository's normal world bake and Web export templates supply the streamed geometry. Geometry generation uses NumPy, SciPy, Shapely and Pillow. A clean checkout can use the checked-in NPC JSON directly.

```sh
python3 tools/npc/validate.py
godot --headless --script tools/npc/test_density.gd
godot --headless --script tools/npc/week.gd
godot --headless --script tools/npc/scenes.gd -- /tmp/npc-scenes.json
godot --headless --script tools/npc/motion.gd -- /tmp/npc-scenes.json
tools/test/all.sh
sh tools/test/web_saves/run.sh
```

To rebuild the timetable assignments and routes after the campus model changes:

```sh
godot --headless --script tools/npc/read_geometry.gd -- /tmp/npc-geometry.json
python3 tools/npc/bake_routes.py /tmp/npc-geometry.json
python3 tools/npc/cast.py
python3 tools/npc/validate.py
```

To repeat the browser evidence, serve a local Web release export with its chunks and course catalog. With Playwright and Google Chrome installed, pass the loopback URL of that server to the runner. The multiplayer comparison starts its own disposable local relay.

```sh
node tools/npc/chrome.mjs http://127.0.0.1:8060/ /tmp/npc-scenes.json /tmp/npc-frames all
python3 tools/npc/strips.py /tmp/npc-frames /tmp/npc-strips
```
