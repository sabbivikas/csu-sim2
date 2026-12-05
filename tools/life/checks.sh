#!/bin/sh
# Local regression checks for the additive downtown activity and the proposed relay.
set -eu
cd "$(dirname "$0")/../.."
mkdir -p shots/life/tests
run() {
  test_name=$1
  shift
  log="shots/life/tests/$test_name.log"
  if "$@" >"$log" 2>&1 && ! grep -Eq 'SCRIPT ERROR|Parse Error' "$log"; then
    echo "PASS $test_name"
  else
    tail -15 "$log"
    echo "FAIL $test_name ($log)" >&2
    exit 1
  fi
}
for group in calendar schedules streets shops museum_hours arenas concourses box_office_hours mobile_streets hud_map_cache; do
  run "$group" godot --headless --fixed-fps 60 --path . --script "res://tools/life/test_$group.gd"
done
run phone_quality godot --headless --fixed-fps 60 --path . --script res://tools/life/test_phone_quality.gd -- --phone --notitle --server=off --at=-1928,-327 --time=2026-12-06T12:35
run economy tools/life/test_economy.sh
run transactions node tools/life/test_economy_transactions.mjs
run websocket node tools/life/test_economy_server.mjs --game
run museum_visit godot --headless --fixed-fps 60 --path . --script res://tools/life/test_museum_launch.gd -- --server=off --econ-offline --notitle --time=2026-12-05T12:15 --at=-1660,-656
