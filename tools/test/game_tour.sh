#!/bin/sh
# The whole game in one scripted run of the combined build (all feature modules loaded), windowed so there are
# pictures. Each stop is one Godot run (the clock differs per stop: lunch, a class, Monday evening's senate); every
# stop's tour drives the player like the keys would and prints TOUR ok / TOUR FAIL lines.
#   tools/test/game_tour.sh [out dir, default shots/game_tour]
# Stops: title screen, character editor, the campus on foot, the Innerlink and Berkman, the Student Center at lunch
# with people eating, the library, a class attended and graded, the SGA senate, a garage, apartment 301 with the TV.
# Multiplayer (two players seeing each other) is tools/test/game_tour_mp.sh: it needs the web build in a browser.
# Writes <out>/<NN>_<stop>/ (each stop's own shots and log) and <out>/summary.txt.
cd "$(dirname "$0")/../.."
OUT=${1:-shots/game_tour}
mkdir -p "$OUT"
SUM="$OUT/summary.txt"
: > "$SUM"
G="godot --path . --resolution 1280x720 --always-on-top --"

stop() {   # stop NAME ARGS...  (runs one Godot, keeps its log, counts TOUR lines)
  name=$1; shift
  mkdir -p "$OUT/$name"
  t0=$(date +%s)
  $G "$@" > "$OUT/$name/run.log" 2>&1
  code=$?
  ok=$(grep -c "TOUR ok\|TOUR  ok\|^TOUR ok" "$OUT/$name/run.log")
  fail=$(grep -c "TOUR FAIL\|FAIL " "$OUT/$name/run.log")
  errs=$(grep -c "SCRIPT ERROR\|^ERROR" "$OUT/$name/run.log")
  shots=$(ls "$OUT/$name"/*.png 2>/dev/null | wc -l | tr -d ' ')
  printf "%-22s exit %s  checks ok %3s  fail %2s  script errors %3s  shots %2s  %ss\n" "$name" "$code" "$ok" "$fail" "$errs" "$shots" "$(( $(date +%s) - t0 ))" | tee -a "$SUM"
}

# The real current Cleveland time and live Open-Meteo weather (no --time, no --weather): at least one shot per report
# shows the game as it is right now (owner, 3 Dec 2026), not pinned to 2 pm.
stop 00_now           --notitle --weather=live --bench --bench-seconds=8 --shot=$OUT/00_now/now_spawn.png
stop 00_now_rhodes    --notitle --weather=live --bench --bench-seconds=20 --cam=40,60,40,-27,95,-76 --shot=$OUT/00_now_rhodes/now_rhodes.png
stop 01_title         --title --bench --bench-seconds=4 --time=2026-12-03T14:00 --shot=$OUT/01_title/title.png
stop 02_editor        --notitle --avatar-editor --bench --bench-seconds=4 --time=2026-12-03T14:00 --shot=$OUT/02_editor/editor.png
stop 03_campus        --tour=main --tour-script=res://tools/player/player_tour.gd --tour-out=$OUT/03_campus --time=2026-12-03T14:00
stop 04_innerlink_bh  --tour=bh --tour-out=$OUT/04_innerlink_bh --time=2026-12-03T14:00
stop 05_sc_walk       --tour=all --tour-script=res://tools/test/studentcenter_tour.gd --tour-out=$OUT/05_sc_walk --time=2026-12-03T14:00
stop 06_sc_lunch      --tour=dining --tour-script=res://tools/test/crowds_tour.gd --tour-out=$OUT/06_sc_lunch --time=2026-12-02T12:15
stop 07_library       --tour=lib --tour-script=res://tools/test/library_tour.gd --tour-out=$OUT/07_library --time=2026-12-03T14:00
stop 08_class_sga     --tour=school --tour-script=res://tools/test/school_tour.gd --tour-out=$OUT/08_class_sga --school-save=off --econ-offline --econ-reset --graduation-test --time=2026-12-02T09:00
stop 09_class_crowd   --tour=class --tour-script=res://tools/test/crowds_tour.gd --tour-out=$OUT/09_class_crowd --time=2026-12-02T12:30
stop 10_garage        --tour=wg --tour-script=res://tools/test/library_tour.gd --tour-out=$OUT/10_garage --time=2026-12-03T14:00 --inside-at=-416.03,0.2,-24.24
stop 11_apartment301  --tour=day --tour-script=res://tools/test/home_tour.gd --tour-out=$OUT/11_apartment301 --time=2026-12-03T14:00
stop 12_crossing      --tour=crossing --tour-script=res://tools/test/crowds_tour.gd --tour-out=$OUT/12_crossing --time=2026-12-03T12:25
echo "done" | tee -a "$SUM"
