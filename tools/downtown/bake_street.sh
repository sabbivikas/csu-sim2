#!/bin/sh
# Street life (downtown stage 4): the network traffic, transit and walkers use, from the map to
# scripts/downtown/street.res. Guarded like bake.sh: a script error leaves Godot running for ever.
#   tools/downtown/bake_street.sh
cd "$(dirname "$0")/../.."
python3 tools/downtown/build_street.py || { echo "STREET BAKE FAILED"; exit 1; }
log=$(mktemp)
godot --headless --path . --script res://tools/downtown/build_street.gd > "$log" 2>&1 &
pid=$!
i=0
while kill -0 $pid 2>/dev/null; do
	i=$((i + 1))
	if [ $i -gt 120 ] || grep -q "SCRIPT ERROR" "$log"; then sleep 1; kill -9 $pid 2>/dev/null; break; fi
	sleep 1
done
grep -E "^street|SCRIPT ERROR|Parse Error|res://tools/downtown|res://scripts/downtown" "$log" | head -40
if grep -qE "SCRIPT ERROR|Parse Error" "$log" || ! grep -q "^street: " "$log"; then echo "STREET BAKE FAILED"; rm -f "$log"; exit 1; fi
rm -f "$log"
