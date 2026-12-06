# Character movement

At 120 render frames per second, the original player alternated between idle and twice the requested walking speed. Physics had moved the capsule only every other frame. Each animation switch also captured the *finished* skeleton pose, so restarting a blend reapplied foot placement and ground-height corrections. The stairs strip shows the baseline hips sinking through the treads.

The MPFB-derived breadth profiles change the mesh across the shoulders and hips. They share the same leg joints and bind pose. The motion library served by beta build `20261205142559` has the same SHA-256 as the checked-in Mixamo library.

## Changes

- The player measures distance after collision resolution on each physics tick. The avatar, camera pivot and bike interpolate the same translation between ticks. In a 1.4 m/s walk at 120 Hz, measured body and camera speeds went from a 0–2.80 m/s alternation to 1.39998–1.40002 m/s.
- Idle, walk and run share a continuous speed-driven blend. Interrupting another animation blends from its current clip pose, before terrain and additive corrections. NPCs and remote players use the same blend logic.
- The local rider pose now runs after the base animation. Nearby local and remote riders use the same saddle, crank and grip targets, converted into the body's scaled skeleton space. Pedal phase follows distance. The front wheel steers with path curvature. Distant riders sample a baked pedal cycle.
- The new posture test drives the real player at 60 physics ticks and 120 render frames per second. It checks hip height, torso tilt against the sampled pose, knee bend, sole penetration and stance contact on three heights for each of the eight build presets. It includes the keyboard walk at 2.3 m/s.

## Player side views

Each sheet pairs the same six moments on `2e1b527` and this branch. Rows show short/slim, medium/classic and tall/broad. The stairs use a collision ramp and separate tread surfaces. The sit strip includes standing back up. These are native Godot Compatibility captures on an M4 Pro.

[Walk](walk.webp) · [Run](run.webp) · [Sprint](sprint.webp) · [Stairs](stairs.webp) · [Sit and stand](sit.webp) · [Bike](bike.webp)

To capture the same shots, run `godot --fixed-fps 120 --resolution 600x400 --script tools/movement/side_views.gd -- --out=/tmp/csu-movement` after importing the project. The harness writes individual PNGs. At the six walk moments the short profile's hips rose from 0.53–0.57 m before to 0.85–0.94 m after (skeleton coordinates).

## Verification

The final `tools/test/all.sh` run passed all 25 groups. The posture test passed all 15,360 sampled render frames. The same test failed on the baseline. The stair tour passed 804 walking and sprinting traversals across 201 flights. In the animation suite, the largest measured foot drift during a straight planted step was 1.4 cm. Starting and stopping reached 2.0 cm. Stair contacts were within 0.4 cm of the treads. Near-person animation measured 61 µs per frame on this Mac.

The side views exercise the local player. NPCs and multiplayer share the animation code, but the sheets do not show a live multiplayer session.

The separate local relay protocol suite also passed in both single-shard and zone modes.
