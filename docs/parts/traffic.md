# Traffic: cars, buses, HealthLine, signals, garages (3 Dec 2026)

## What was built

A port of the three.js game's moving traffic (`src/traffic.js`, `src/garageTraffic.js`, the traffic side of
`src/streets.js`) as a feature module, plus a bake of the street network it drives on.

- **Network bake** `tools/traffic/build_network.gd` -> `scripts/traffic/network.res` (44 KB, compressed binary
  resource; `data/*.json` is not in the web export). It holds what the old game computed at start-up, rule for
  rule: 259 drivable roads within 750 m with lanes, one-way, speed limits and links; 49 signalised junctions
  (phase offset, main-road axis) and where each road must stop for them; 161 zebra crossings at signals (for
  walkers); 8 HealthLine platforms (one per direction at E 14th, E 19th, E 24th, E 30th, with the old tidy-up); 10
  garage mouths; 460 parked-car spots (lots and kerbs, sorted by rank); 4 theatre drop-off points.
- **Simulation** `scripts/traffic/sim.gd`: 120 cars (sedan, SUV, pickup, van, truck mix as before), 3 city buses on
  Chester, 5 HealthLine buses (phone: 40 / 1 / 3). Lane following, curves at road ends, gap keeping, one-way rules,
  stop at red and yellow at the stop bar, right on red after a full stop, turn signals, brake lights, hazards at
  showtime drop-offs, braking for the player and walkers, horns. Kinematic only.
- **Signals**: cars read the same cycle the baked lamps show (`scripts/traffic/signals.gd` = the maths of
  `shaders/streets_signal.gdshader`, clocked by `sky._wind_t` = the `look_time` global), so the lamp a driver sees
  is the lamp they obey. Measured: 0 red-light runs in the night tour, 1 in about 76 stop-line crossings in the day
  tour (a vehicle already committed when the yellow ended; the old game logged these too).
- **HealthLine**: buses enter Euclid at the map edges, keep to the median lane, pull up at each platform, open the
  platform-side doors (~11 s dwell, 12.5 s stop), chime, move on. Timetable from RTA's current schedule (below).
  Bus model re-made from photos of the current fleet: navy/blue/silver articulated 18.3 m bus, no logos or text.
- **HealthLine riders** (`scripts/traffic/riders.gd`, added 3 Dec 2026): people wait on the 8 platforms, standing
  about (some on phones, some talking, some idle, facing up the street or the platform edge, not in lines) or
  sitting on the shelter benches; when a bus stands with its doors open, 0-6 get off through the three
  platform-side doors and walk along the platform and over the nearest signal crossing (waiting for the walk
  light), then along the pavement until out of sight; then everyone waiting walks to the nearest door, one at a
  time per door, and gets on. The bus waits (`hold`) for anyone still getting on, up to 22 s at the platform. New
  riders keep coming from the pavement over the crossing. Bodies are the crowds part's outdoor crowd
  (`crowd_mm.gd` MultiMesh, `wardrobe_look()` shapes, winter clothes with everyone else): no new draw calls, no
  Person nodes. Only platforms within 200 m of the camera have bodies; the rest keep a count.
- **Traffic by hour and weekday**: the old `volumeAt` curve (weekday rush peaks 7:30-8:50 and 16:00-17:50, weekend
  midday hump) and Playhouse Square showtime bumps; vehicles join and leave out of the camera's sight.
- **Garages**: cars turn into the 10 garage mouths and go down the ramp; while a garage fills (fullness rule) they
  park and leave the simulation, otherwise they come back out after 12-42 s; while garages empty, cars come out of
  the mouths. Prospect Garage takes no cars 12 am-5 am (CSU page). Near a mouth the HUD shows e.g. "Central Garage
  (CG): about 85% full (estimate by rule, not live data)". The garage mouths (dark recess, lintel, jambs) are the
  old game's shapes.
- **Parked cars**: lots and kerbs fill with the hour (old rule: 30% at night, 70% 7-9 am, 100% 9-5, 62% evening).
- **Player collision**: six AnimatableBody3D boxes (layer 1) are moved onto the nearest moving or parked vehicles
  each physics frame; no other physics.

## Checklist rows

| Row | New status | Why |
| --- | --- | --- |
| Cars, buses, HealthLine stops, traffic by hour and weekday (traffic.js, transit.js) | **done** | Cars, city buses, HealthLine buses with stops, doors and timetable, volume by hour/weekday, and riders (waiting by the hour, boarding, alighting and walking off over the crossing): built, tested (headless logs, tours, bench) and recorded (`shots/healthline_riders/`). Riders are not seen through the bus windows (the windows are opaque). |
| Garage traffic and parking fullness (garageTraffic.js) | **done** | Cars in and out of 10 garage mouths, fullness by hour per garage (rule, labelled on the HUD), Prospect closing hours; shot 04. |
| Streets ... traffic-light poles: "signal cycle with traffic" | **done** | Cars stop on red/yellow at every signalised junction in step with the baked lamps; queue shot 03. |
| Walkers wait for the light at 28 crossings | **not started (traffic side ready)** | The crowds agent owns walkers. Exposed: `crossings` (161 zebras at signals), `walk_ok(i)`, `crossing_near(p)`, `light(sig, axis)`. The old crowd made its 28 gates where its paths crossed a signalised junction; the same rule can use `signals` and `crossing_near`. |
| Ambient sound: traffic | not started (hook ready) | `sim.events` collects `{type: "horn"/"chime", x, z}` for the sound module; `volume` gives how busy it is. |

## Labels

| Thing | Label | Notes |
| --- | --- | --- |
| Road network, lanes, one-way, links | verified (layout, OSM), approximate (lane positions) | world.json roads; lane offsets by the old rule |
| Signal positions | verified (OSM signal nodes) | streets.json `sig` |
| Signal cycle (46 s, offsets) | placed by rule | the old game's cycle, not Cleveland's timing plans |
| HealthLine station names and positions | verified | OSM stops (streets.json), names match Wikipedia's station list (research H5) |
| HealthLine timetable | verified | RTA timetable effective 31 Mar 2024, viewed 3 Dec 2026 (H7); RTA's own about page disagrees (H6), recorded |
| HealthLine bus look | approximate | colours, layout and doors from photos H1-H2; proportions by eye; no marks or text |
| Cars, vans, trucks, city buses | no reference | generic box vehicles from the old game, no brands |
| Traffic volume by hour and weekday | placed by rule | old `volumeAt`; no traffic counts used |
| HealthLine rider numbers (arriving per minute, getting off per bus) | placed by rule | `riders.gd` header: campus busy curve and class change (crowds `rules.gd`) plus weekday rush; about 1.2 a minute at a weekday class change, 0.15 late at night, at most 18 a platform; no ridership counts used |
| Parked cars (lots, kerbs, fullness by hour) | placed by rule | old rule; lot outlines verified (OSM) |
| Garage mouth positions | approximate | street from CSU pages (G2-G5) or the old list; spot on the street by the old rule |
| Garage fullness by hour | placed by rule | stated on the HUD; no occupancy data found |
| Garage hours | verified (PG, SG); no reference (others) | G5, G4; other garages treated as always open |

## Files

- `scripts/features/traffic.gd` (feature module, API, drawing, colliders, HUD line)
- `scripts/traffic/riders.gd` (HealthLine riders), `scripts/traffic/sim.gd` (simulation), `scripts/traffic/signals.gd` (signal phase), `scripts/traffic/vehicles.gd`
  (models), `scripts/traffic/vehicle.gdshader` (look-lit vehicles, lamps from instance data, headlights from
  `night`/`look_wet`), `scripts/traffic/network.res` (baked network)
- `tools/traffic/build_network.gd` (bake), `tools/traffic/tour.gd` (screenshots and checks),
  `tools/traffic/probe_colors.gd` (renderer probe, see open problems)
- `research/traffic-2026-12-03.md`, `docs/parts/traffic.md`, `shots/traffic/*`

No `world/manifest_parts/traffic.json`: nothing is streamed; everything is built at start-up from the 44 KB network.

## How to test

```sh
cd ~/projects/csu-sim-godot
godot --headless --path . --script res://tools/traffic/build_network.gd           # rebake (prints counts)
godot --headless --path . --quit-after 2400 -- --traffic-log --time=2026-12-03T08:00 --bus-at=2
godot --path . --resolution 1280x720 -- --tour=traffic --tour-script=res://tools/traffic/tour.gd \
    --tour-out=shots/traffic --time=2026-12-03T08:05 --bus-at=1
```

HealthLine riders (one platform, the one the first bus reaches; shots of waiting, alighting, boarding, walking away;
prints `TOUR riders ...` checks and `TOUR riders PASS`):

```sh
godot --path . --resolution 1280x720 -- --tour=riders --tour-script=res://tools/traffic/tour.gd \
    --tour-out=shots/healthline_riders --time=2026-12-02T08:45 --bus-at=1 --tour-tag=0845
godot --path . --resolution 1280x720 -- --tour=riders --tour-script=res://tools/traffic/tour.gd \
    --tour-out=shots/healthline_riders --time=2026-12-02T12:20 --bus-at=1 --tour-tag=1220
```

`--noriders` turns the riders off. `--traffic-log` prints a TRAFFIC line every 5 s (active vehicles by kind, parked shown, stop-line crossings, red
runs, right-on-red, bus log, garage in/out). `--bus-at=S` sends the first HealthLine each way after S seconds
(otherwise the timetable's first bus is 40-650 s away). `--notraffic-shadows` turns vehicle shadows off.
`?nofeature=traffic` removes it all. While other agents' modules are broken the tour needs
`--nofeature=hours,school,avatar,weather` (see integration request 1).

## Screenshots

- `shots/traffic/01_euclid_rush_hour.png` (8:05 am Thursday, Euclid from above E 21st)
- `shots/traffic/02_healthline_at_station.png` (a bus at the East 14th Street platform, doors open)
- `shots/traffic/03_red_light_queue.png` (four cars queued at the signal at (-40, 107))
- `shots/traffic/04_garage_entrance.png` (a car going down into a garage mouth)
- `shots/traffic/night/*` the same at 6:10 pm (headlights, tail lights)
- `shots/traffic/probe_colors.png` (renderer probe)
- `shots/healthline_riders/{0845,1220}_01_waiting.png`, `_02_alighting.png`, `_03_boarding.png`,
  `_04_walking_away.png` (East 14th Street, Wed 2 Dec 2026 at 8:45 am and 12:20 pm)

## Measured cost

Desktop, spawn, 2 pm, 1280x720, back to back with and without the module (others skipped):

| | avg ms | p95 ms | draw calls | primitives |
| --- | --- | --- | --- | --- |
| without traffic | 8.50-8.59 | 9.09 | 657 | 814,378 |
| with traffic | 9.68-9.78 | 10.0-10.2 | 694 (+37) | ~877,000 (+62k) |

Riders (spawn, 12:20 weekday, 20 s bench, other Godot runs contending): 16.6 ms avg before, 16.6-17.8 ms after,
15.6 ms with `--noriders` in the same session; draw calls 741-750 either way (riders share the crowd's shapes);
traffic_sim with riders 0.55-0.60 ms vs 0.60-0.79 ms without (noise: riders cost under 0.05 ms). Two platforms
(East 19th) are within 200 m of the spawn, so they are simulated there.

CPU (`--prof`): traffic_sim 0.48 ms, traffic_draw 0.17 ms per frame. Vehicles more than 320 m (Manhattan) from the
camera step every other frame. Draw: 7 moving + 2 parked MultiMeshes + 1 garage-mouth mesh; moving vehicles cast
shadows on desktop (parked ones do not); drawn within 450 m (phone 280 m), parked within 320 m (phone 200 m).
First download: +44 KB (`network.res`) plus the scripts. Setup: 10-20 ms. Phone: 44 vehicles, 140 parked spots,
no vehicle shadows. Web timing not measured (no export run, as instructed): GDScript in wasm is slower, so expect
the 0.65 ms of CPU to be 2-3 ms there; the far-vehicle half rate is the first knob to turn further.

## Sources

`research/traffic-2026-12-03.md` (HealthLine photos H1-H4, Wikipedia H5, RTA H6-H7, CSU parking pages G1-G6).

## Open problems

- Riders are not seen inside the buses (opaque windows; see-through glass would need the vehicle shader and an
  interior). Riders who get off are not handed to the campus crowd (`outdoor.gd` has no API to adopt a walker):
  they walk off along the pavement and are removed out of sight.
- Walkers do not yet wait at crossings (crowds agent; API above). Traffic brakes for walkers only if crowds
  provides `traffic_people()`.
- Cars sink 1.8 m into the ground at the garage mouths (the old game's ramp trick); no garage interior. The garage
  agent's buildings may place real entrances elsewhere: then `sim.garages` should come from their data.
- One red-light run per ~80 crossings (committed on yellow), as in the old game.
- In this renderer a MultiMesh multiplies the vertex COLOR by instance data even without `use_colors`; vehicle part
  colours therefore travel in UV2/UV.y (probe `tools/traffic/probe_colors.gd`). Worth knowing for other MultiMesh
  users.
- Garage hours other than Prospect and South were not found; those garages are treated as always open.

## Integration requests

1. `scripts/main.gd` `_load_features()`: one module that fails to parse (today `scripts/features/hours.gd`) makes
   `load(...).new()` throw, which aborts the loop, so every later module (traffic included) is never added.
   Patch:
   ```gdscript
   	for n in names:
   		if n in skip:
   			continue
   		var scr = load("res://scripts/features/%s.gd" % n)
   		if scr == null or not scr.can_instantiate():
   			push_error("feature %s failed to load: skipped" % n)
   			continue
   		var node: Node = scr.new()
   ```
2. `DESIGN.md` parity checklist: "Cars, buses, HealthLine stops, traffic by hour and weekday" -> in progress (riders
   left); "Garage traffic and parking fullness" -> done; "Streets ... (signal cycle with traffic: not started)" ->
   done (signal cycle with traffic: done, cars stop on red in step with the lamps). Add to Content: "Traffic
   (vehicles, HealthLine, garages): see docs/parts/traffic.md" with the labels table above.
3. Crowds (owner of walkers): add `func traffic_people() -> PackedVector2Array` returning the x, z of visible walkers
   within ~150 m of the camera, and use `traffic.walk_ok(i)` / `crossing_near()` at signalised crossings.
4. Sound (ambient): drain `main.features["traffic"].sim.events` each frame (`horn`, `chime`) and use `volume`.
