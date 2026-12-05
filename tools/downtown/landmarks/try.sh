#!/bin/sh
# Build one downtown landmark on its own (world_try/dt_lm_<name>.scn) and, with camera arguments, screenshot it in
# the game with the world around it. Stops Godot if a script error leaves it hanging (40 s).
#   tools/downtown/landmarks/try.sh <name>                         build only: prints triangles and the box
#   tools/downtown/landmarks/try.sh <name> <shot.png> x,y,z,tx,ty,tz [YYYY-MM-DDTHH:MM]
#       camera at (x,y,z) looking at (tx,ty,tz), world metres, y up; default time 2026-12-04T13:00
cd "$(dirname "$0")/../../.."
name=$1
log=$(mktemp)
godot --headless --path . --script res://tools/downtown/landmarks/try.gd -- "$name" > "$log" 2>&1 &
pid=$!
i=0
while kill -0 $pid 2>/dev/null; do
	i=$((i + 1))
	if [ $i -gt 40 ]; then kill $pid; echo "TIMEOUT (a script error?)"; break; fi
	sleep 1
done
grep -E "^built|SCRIPT ERROR|Parse Error|at: " "$log" | head -12
rm -f "$log"
[ -z "$2" ] && exit 0
grep -q . "world_try/dt_lm_$name.scn" 2>/dev/null || exit 1
tools/shot.sh "$2" 1280x720 -- --server=off --extra=res://world_try/dt_lm_$name.scn --time=${4:-2026-12-04T13:00} --cam=$3
