# Regenerating the restaurant rooms

Run these commands from the project root in an isolated checkout with Godot 4.7.2. The first command replaces the restaurant scenes with raw geometry and writes their manifests. The second adds collision to the walls and furnishings, creates the after-hours street gates and writes the matching furniture records. Package the scenes only after both commands finish.

```sh
godot --headless --path . --script res://tools/interiors/restaurants.gd
godot --headless --path . --script res://tools/bake_collision.gd
tools/polish/test_restaurant_walk.sh
```

For a changed footprint, start with the full world build sequence in `tools/export_web.sh` so the collision pass receives fresh outdoor building shells. That script runs the restaurant bake before the collision pass and packs chunks afterward. A décor-only change can reuse the existing outdoor shells. A change to the indoor register positions regenerates the counter manifest and the room scenes together.

The walk uses a dedicated local Godot profile with a fresh offline wallet. It checks the nine entrances, kitchen hours, gates, staff stations, indoor food display, actual indoor purchase and legacy outdoor pickup.
