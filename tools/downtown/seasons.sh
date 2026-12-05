#!/bin/sh
# The downtown seasons check (tools/downtown/seasons_test.gd), headless and guarded: a script error would leave
# Godot running, so it is stopped after 120 s. Exit 0 only on "SEASONS TEST PASS".
#   tools/downtown/seasons.sh
cd "$(dirname "$0")/../.."
log=$(mktemp)
godot --headless --path . --script res://tools/downtown/seasons_test.gd > "$log" 2>&1 &
pid=$!
i=0
while kill -0 $pid 2>/dev/null; do
	i=$((i + 1))
	if [ $i -gt 120 ] || grep -q "SCRIPT ERROR" "$log"; then sleep 1; kill -9 $pid 2>/dev/null; break; fi
	sleep 1
done
grep -E "^TEST seasons|^SEASONS TEST|SCRIPT ERROR|Parse Error|   at: " "$log"
if grep -q "^SEASONS TEST PASS" "$log"; then rm -f "$log"; exit 0; fi
rm -f "$log"
echo "SEASONS TEST FAILED"
exit 1
