#!/bin/sh
# Build one downtown landmark on its own (world_try/dt_lm_<name>.scn) and, with camera arguments, screenshot it in
# the game with the world around it. Stops Godot if a script error leaves it hanging (40 s).
#   tools/downtown/landmarks/try.sh <name>                         build only: prints triangles and the box
#   tools/downtown/landmarks/try.sh <name> <shot.png> x,y,z,tx,ty,tz [YYYY-MM-DDTHH:MM]
#       camera at (x,y,z) looking at (tx,ty,tz), world metres, y up; default time 2026-12-04T13:00
cd "$(dirname "$0")/../../.."
name=$1
# At most 3 of these run at once on this machine (several builders share it; each run loads the whole game).
# Waits its turn; a slot older than 4 minutes is taken over.
locks=/tmp/csu-dt-try-locks; mkdir -p $locks
slot=""
while [ -z "$slot" ]; do
	for i in 1 2 3; do
		if mkdir "$locks/$i" 2>/dev/null; then slot="$locks/$i"; break; fi
		if [ -n "$(find "$locks/$i" -maxdepth 0 -mmin +4 2>/dev/null)" ]; then rmdir "$locks/$i" 2>/dev/null; fi
	done
	[ -z "$slot" ] && sleep 2
done
trap 'rmdir "$slot" 2>/dev/null' EXIT INT TERM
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
if [ -z "$2" ]; then exit 0; fi
grep -q . "world_try/dt_lm_$name.scn" 2>/dev/null || exit 1
tools/shot.sh "$2" 1280x720 -- --server=off --nohud --extra=res://world_try/dt_lm_$name.scn --time=${4:-2026-12-04T13:00} --cam=$3
