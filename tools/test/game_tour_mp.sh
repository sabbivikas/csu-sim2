#!/bin/sh
# Multiplayer stop of the game tour: two players see each other through the local copy of the old relay.
#   tools/test/game_tour_mp.sh [out dir, default shots/game_tour]
# Starts tools/net/relay.mjs on 8140 and player A (desktop build, windowed) at the spawn; A takes its screenshot after
# 45 s. Meanwhile open player B in a browser on the web build (tools/serve_web.py 8060):
#   http://localhost:8060/?server=ws://127.0.0.1:8140&net-name=Player%20B&at=-0.2,74&notitle
# B stands 3 m east of A; both face north, so each third-person camera shows the other. Leaves nothing running.
cd "$(dirname "$0")/../.."
OUT=${1:-shots/game_tour}/13_multiplayer
mkdir -p "$OUT"
node tools/net/relay.mjs 8140 > "$OUT/relay.log" 2>&1 &
relay=$!
sleep 0.5
godot --path . --resolution 1280x720 --always-on-top -- --notitle --server=ws://127.0.0.1:8140 --net-name="Player A" --at=-3.2,74 \
  --bench --bench-seconds=45 --time=2026-12-03T14:00 --shot="$OUT/player_a_desktop.png" > "$OUT/player_a.log" 2>&1
kill $relay 2>/dev/null
grep -i "net:\|join\|BENCH" "$OUT/player_a.log" | cut -c1-200
