#!/bin/sh
# Run the downtown walk test (tools/downtown/walk_test.gd) for the routes named, or all five, headless and guarded
# (a script error would leave Godot running: stopped after 400 s a route). Prints each route's TEST lines.
#   tools/downtown/walk.sh [route ...]
cd "$(dirname "$0")/../.."
[ $# -eq 0 ] && set -- campus_to_square square_to_lake campus_to_lake gateway lakefront
out=${WALK_OUT:-shots/downtown/walk}
mkdir -p "$out"
fail=0
for r in "$@"; do
	log=$(mktemp)
	godot --headless --fixed-fps 60 --path . -- --notitle --server=off --time=2026-12-04T13:00 \
		--tour="$r" --tour-script=res://tools/downtown/walk_test.gd --tour-out="$out" > "$log" 2>&1 &
	pid=$!
	i=0
	while kill -0 $pid 2>/dev/null; do
		i=$((i + 1))
		if [ $i -gt 400 ] || grep -q "SCRIPT ERROR" "$log"; then sleep 1; kill -9 $pid 2>/dev/null; echo "KILLED $r"; fail=1; break; fi
		sleep 1
	done
	grep -E "^TEST|SAFETY NET|SCRIPT ERROR|   at: " "$log" | tail -12
	grep -q "^TEST.*PASS" "$log" || fail=1
	rm -f "$log"
done
exit $fail
