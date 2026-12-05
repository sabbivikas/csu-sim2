#!/bin/sh
# Run the downtown walk-in test (tools/downtown/enter_test.gd), headless and guarded (stopped after 300 s or on a
# script error). Exit 0 only if every door passes.
#   tools/downtown/enter.sh
cd "$(dirname "$0")/../.."
log=$(mktemp)
godot --headless --fixed-fps 60 --path . -- --notitle --server=off --time=2026-12-04T19:00 \
	--tour=doors --tour-script=res://tools/downtown/enter_test.gd > "$log" 2>&1 &
pid=$!
i=0
while kill -0 $pid 2>/dev/null; do
	i=$((i + 1))
	if [ $i -gt 300 ] || grep -q "SCRIPT ERROR" "$log"; then sleep 1; kill -9 $pid 2>/dev/null; echo "KILLED"; break; fi
	sleep 1
done
grep -E "^TEST|SCRIPT ERROR|   at: " "$log"
grep -q "^TEST downtown doors DONE doors [0-9]* fails 0" "$log"; rc=$?
rm -f "$log"
exit $rc
