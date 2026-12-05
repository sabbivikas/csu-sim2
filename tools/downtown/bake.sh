#!/bin/sh
# The downtown bake (tiles, landmarks, distant city), guarded: a script error leaves Godot running for ever, so this
# stops it after 120 s and fails loudly on any script error. Exit 0 only on a clean bake.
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
