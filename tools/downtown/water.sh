#!/bin/sh
# Run the water's edge test (tools/downtown/water_test.gd), headless and guarded (stopped after 600 s or on a script
# error). Exit 0 only if every case passes.
#   tools/downtown/water.sh
cd "$(dirname "$0")/../.."
log=$(mktemp)
godot --headless --fixed-fps 60 --path . -- --notitle --server=off --time=2026-12-04T13:00 \
	--tour=edge --tour-script=res://tools/downtown/water_test.gd > "$log" 2>&1 &
pid=$!
i=0
while kill -0 $pid 2>/dev/null; do
	i=$((i + 1))
	if [ $i -gt 600 ] || grep -q "SCRIPT ERROR" "$log"; then sleep 1; kill -9 $pid 2>/dev/null; echo "KILLED"; break; fi
	sleep 1
done
grep -E "^TEST|SCRIPT ERROR" "$log"
grep -q "^TEST water edge DONE cases [0-9]* fails 0" "$log"; rc=$?
rm -f "$log"
exit $rc
