#!/bin/sh
# Retake the game half of every downtown side-by-side pair from the real bake (data/downtown/pairs.json), then join
# each with its photo (tools/downtown/pairs.sh). One game run per shot, no HUD.
#   tools/downtown/shots.sh [name]      all pairs, or one landmark's
cd "$(dirname "$0")/../.."
python3 - "$1" <<'PY' > /tmp/csu-dt-pairs.txt
import json, sys
only = sys.argv[1] if len(sys.argv) > 1 else ""
for p in json.load(open("data/downtown/pairs.json"))["pairs"]:
    if only and p["name"] != only:
        continue
    print(p["name"], p["n"], p["cam"], p.get("time", "2026-12-04T13:00"), p.get("fov", 55))
PY
while read -r name n cam time fov; do
	out="shots/downtown/lm/${name}_pair${n}_game.png"
	tools/shot.sh "$out" 1280x720 -- --server=off --nohud --time=$time --cam=$cam --fov=$fov > /dev/null 2>&1 < /dev/null
	[ -s "$out" ] && echo "shot $out" || echo "FAILED $out"
done < /tmp/csu-dt-pairs.txt
tools/downtown/pairs.sh | tail -1
