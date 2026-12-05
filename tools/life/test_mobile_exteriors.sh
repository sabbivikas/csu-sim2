#!/bin/sh
# Offline, isolated native renderer at the same entrance coordinates, local times
# and headings as simulator_server.profiles(). No server or device is started.
set -eu
cd "$(dirname "$0")/../.."
profile=$(mktemp -d)
trap 'rm -rf "$profile"' EXIT
mkdir -p shots/life/mobile-exterior
python3 - <<'PY' > "$profile/gates"
import json, math
from pathlib import Path
venues = json.loads(Path('data/life/venues.json').read_text())
for row in json.loads(Path('tools/life/views.json').read_text()):
    if row['name'].endswith('_outside'):
        venue = row['name'].split('_')[0]
        x, z = venues[venue]['entrance']
        yaw = math.atan2(row['at'][0]-row['look'][0], row['at'][1]-row['look'][1])
        print(venue, f'{x},{z}', yaw, row['time'])
PY
while read -r venue pos yaw local_time; do
    log="shots/life/mobile-exterior/$venue.log"
    HOME="$profile" CFFIXED_USER_HOME="$profile" XDG_DATA_HOME="$profile/data" \
        godot --path . --single-window --resolution 1024x576 --fixed-fps 60 \
        --script tools/life/test_mobile_exterior.gd -- --phone --notitle --server=off \
        --econ-offline --weather=clear --gate-test="$venue" --at="$pos" --yaw="$yaw" \
        --time="$local_time" >"$log" 2>&1 || { tail -20 "$log"; exit 1; }
    if grep -E 'SCRIPT ERROR|^ERROR:|^FAIL ' "$log"; then exit 1; fi
    grep '^GATE ' "$log"
done < "$profile/gates"
