#!/bin/sh
# The downtown street-life check (tools/downtown/street_test.gd), headless and guarded: a script error would leave
# Godot running, so it is stopped after 120 s. Exit 0 only on "STREET TEST PASS".
#   tools/downtown/street.sh
cd "$(dirname "$0")/../.."
log=$(mktemp)
godot --headless --path . --script res://tools/downtown/street_test.gd > "$log" 2>&1 &
pid=$!
i=0
while kill -0 $pid 2>/dev/null; do
	i=$((i + 1))
	if [ $i -gt 120 ] || grep -q "SCRIPT ERROR" "$log"; then sleep 1; kill -9 $pid 2>/dev/null; break; fi
	sleep 1
done
grep -E "^TEST street|^STREET TEST|SCRIPT ERROR|Parse Error|   at: " "$log"
if grep -q "^STREET TEST PASS" "$log"; then rm -f "$log"; exit 0; fi
rm -f "$log"
echo "STREET TEST FAILED"
exit 1
