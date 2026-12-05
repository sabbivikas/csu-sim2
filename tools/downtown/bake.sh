#!/bin/sh
# The downtown bake (tiles, landmarks, distant city), guarded: a script error leaves Godot running for ever, so this
# stops it after 120 s and fails loudly on any script error. Exit 0 only on a clean bake. Ends with the collision
# pass over the walk-in interiors and the shells step (see below).
#   tools/downtown/bake.sh
cd "$(dirname "$0")/../.."
log=$(mktemp)
godot --headless --path . --script res://tools/downtown/build_downtown.gd > "$log" 2>&1 &
pid=$!
i=0
while kill -0 $pid 2>/dev/null; do
	i=$((i + 1))
	if [ $i -gt 120 ] || grep -q "SCRIPT ERROR" "$log"; then sleep 1; kill -9 $pid 2>/dev/null; break; fi
	sleep 1
done
grep -E "^downtown|^landmark|dt_flora|SCRIPT ERROR|Parse Error|   at: |res://tools/downtown" "$log" | head -40
if grep -qE "SCRIPT ERROR|Parse Error" "$log" || ! grep -q "^downtown: " "$log"; then echo "DOWNTOWN BAKE FAILED"; rm -f "$log"; exit 1; fi
rm -f "$log"
# Walk-in interiors (stage 4: world/chunks/in_DT_*.scn, baked by tools/downtown/interiors/*.gd). The campus
# collision pass does any of them it has not done yet (solids, boxed walls, door gates, furniture records; it leaves
# every chunk it has already done alone), then the fresh downtown tiles and landmarks are opened where an interior
# stands (tools/downtown/shells.gd).
if ls world/chunks/in_DT_*.scn >/dev/null 2>&1; then
	log=$(mktemp)
	for script in tools/bake_collision.gd tools/downtown/shells.gd; do
		godot --headless --path . --script res://$script > "$log" 2>&1 &
		pid=$!
		i=0
		while kill -0 $pid 2>/dev/null; do
			i=$((i + 1))
			if [ $i -gt 240 ] || grep -q "SCRIPT ERROR" "$log"; then sleep 1; kill -9 $pid 2>/dev/null; break; fi
			sleep 1
		done
		grep -E "^collision pass|^dt shells: [0-9]|FAILED|SCRIPT ERROR|Parse Error|   at: " "$log" | head -12
		if grep -qE "SCRIPT ERROR|Parse Error|FAILED" "$log" || ! grep -qE "^collision pass|^dt shells: [0-9]" "$log"; then echo "DOWNTOWN SHELLS FAILED ($script)"; rm -f "$log"; exit 1; fi
	done
	rm -f "$log"
fi
