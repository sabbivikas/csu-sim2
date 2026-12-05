#!/bin/sh
# The lake bake (world/chunks/dt_lake.scn), guarded like bake.sh: a script error leaves Godot running for ever, so
# this stops it after 180 s and fails loudly on any script error. Run after tools/downtown/bake.sh.
#   tools/downtown/bake_lake.sh
cd "$(dirname "$0")/../.."
log=$(mktemp)
godot --headless --path . --script res://tools/downtown/build_lake.gd > "$log" 2>&1 &
pid=$!
i=0
while kill -0 $pid 2>/dev/null; do
	i=$((i + 1))
	if [ $i -gt 180 ] || grep -q "SCRIPT ERROR" "$log"; then sleep 1; kill -9 $pid 2>/dev/null; break; fi
	sleep 1
done
grep -E "^lake|SCRIPT ERROR|Parse Error|res://tools/downtown|res://scripts/downtown" "$log" | head -40
if grep -qE "SCRIPT ERROR|Parse Error|LAKE BAKE FAILED" "$log" || ! grep -q "^lake: " "$log"; then echo "LAKE BAKE FAILED"; rm -f "$log"; exit 1; fi
rm -f "$log"
