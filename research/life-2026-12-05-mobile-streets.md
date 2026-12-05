# Mobile street traffic, 5 December 2026

The street systems select the same tier as the rest of downtown using the game's phone detector, including touch iPads in desktop mode. Native tests can select it with `--phone`.

| Game state | Mobile street behavior |
| --- | --- |
| Walking downtown | Moving vehicle range is 195 m, previously 280 m. Parked range is 130 m, previously 180 m. Each vehicle gets a padded frustum test before entering the model’s instance buffer. Empty model batches are hidden. Occupied parking spots remain in the collision list around the player, including those behind the camera. |
| Distant traffic | The normal 50 ms vehicle step applies within 40 m of the player. The target interval is 100 ms for distant traffic in view and 200 ms when all moving vehicles are out of view and outside that near radius. A camera move or turn refreshes the view. Parked batches rebuild on movement, rotation or occupancy change. |
| HealthLine platforms | Platforms within 35 m of the player keep their ordinary rider behavior in any camera direction. A potentially visible platform within the existing 230 m activation/hysteresis envelope also keeps riders active. When all platforms are distant and out of view, the existing virtual queue logic advances twice per second. Riders relinquish boarding holds when their platform deactivates. |
| Rapid transit | The presentation radius is 260 m. Near trains retain frame-by-frame positions and collision. Distant visible trains sample the timetable about every 75 ms, unseen trains up to every 250 ms. A rendered car uses its absolute-clock position, including station dwell, tunnels and event-day Waterfront service. Nearby physical cars remain available to road traffic and player collisions behind the camera. |
| Isolated stadium or Rock Hall | The arena camera excludes exterior layer 1. Rock Hall loads a separate walkable room above the plaza with the ordinary camera mask. Either state puts away the downtown walkers, rail presentation and street collision proxies. Road service continues in coarse steps so the HealthLine departure clock and virtual riders advance. Ordinary interiors with a street view keep exterior activity. |
| Campus vehicles while downtown | Campus traffic builds bounds from its own road vertices, garage mouths, active parking inventory and platforms, then adds its 280 m draw distance and 24 m of clearance. When both player and camera are outside, or the camera excludes the street layer, campus traffic advances on a 200 ms interval and skips instance submissions and collision scans. A detached camera leaves campus collision active when the player is in reach. |

Road selection, weekday service bands, departure rules, rail timetables, caps and the downtown walker budget retain their existing owners. Elapsed simulation time feeds the coarser steps. Discrete events such as a bus opening its doors can be observed one step later at a lower update rate.

## Headless measurements

The following comparison used Godot 4.7.2, the baked campus and downtown networks, the mobile fleets and actual rider and rail components. The harness ran the three components' process and physics callbacks directly at 30 display steps and 60 physics steps per simulated second. Each row is the median of six alternating-order paired runs against the three traffic scripts at `6344612`, after 90 warm-up frames and over 450 measured frames. The clock fixture was December 6 at 17:15 Cleveland time.

| Camera fixture | Previous CPU µs/frame | Updated CPU µs/frame | Downtown vehicle instances in visible batches, before → after | Active downtown platforms, before → after |
| --- | ---: | ---: | ---: | ---: |
| Rocket gate, (-1181, 2, 614), yaw -2.05 | 414 | 78 | 67 → 0 | 0 → 0 |
| Same fixture, isolated arena camera mask | 497 | 60 | 67 → 0 | 0 → 0 |
| East 6th HealthLine platform, 12 m south, facing north | 623 | 284 | 29 → 0 | 2 → 2 |
| Gateway street, (-1000, 2, 420), facing west | 572 | 291 | 98 → 26 | 4 → 4 |

Instance counts include parked cars. They count what the street script places in visible MultiMesh batches before the renderer applies camera layers or depth. In the isolated-camera baseline the engine already excluded the street layer, while the scripts still populated the batches. These CPU timings cover traffic, rider and rail callbacks on the Mac. End-to-end simulator FPS and GPU draw calls require the rebuilt Safari export.

## Regression checks

Run `godot --headless --path . -s tools/life/test_mobile_streets.gd` from the project root. It exercises the actual baked networks, a camera turn, a car behind the player, a scheduled train, a nearby rider platform, venue isolation, a window view and campus wake-up with a detached camera. The 120-frame hidden fixture took nine downtown fleet steps and advanced the bus clock by 1.95 seconds. The remaining fraction stays in the step accumulator.

The existing downtown street test, the 209 event-street assertions and the full-scene phone-quality startup test also passed.
