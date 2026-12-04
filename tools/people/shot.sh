#!/bin/sh
# Screenshot with only the avatar feature loaded (other modules are being edited in parallel and may not parse).
#   tools/people/shot.sh OUT.png [extra args...]
out=$1; shift
others=$(ls scripts/features | grep '\.gd$' | sed 's/\.gd$//' | grep -v '^avatar$' | paste -sd, -)
exec godot --path . --resolution 1280x720 -- --bench --bench-seconds=1.3 --time=2026-12-03T14:00 --nofeature="$others" --shot="$out" "$@"
