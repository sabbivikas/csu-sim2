#!/bin/sh
# Render one desktop screenshot with frame timings, killing Godot if it hangs (60 s).
#   tools/shot.sh shots/name.png [1600x900] -- --time=... --cam=x,y,z,tx,ty,tz ...
cd "$(dirname "$0")/.."
out=$1; shift
res=1600x900
if [ "$1" != "--" ] && [ -n "$1" ]; then res=$1; shift; fi
[ "$1" = "--" ] && shift
godot --path . --resolution "$res" -- --bench --bench-seconds=1 --shot="$out" "$@" 2>&1 | grep -E "^BENCH|SCRIPT ERROR|Parse Error" &
pid=$!
i=0
while kill -0 $pid 2>/dev/null; do
	i=$((i + 1))
	if [ $i -gt 60 ]; then pkill -f -- "--shot=$out"; echo "TIMEOUT $out"; break; fi
	sleep 1
done
