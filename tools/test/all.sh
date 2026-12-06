#!/bin/zsh
# The whole headless test suite (overnight build, 4 Dec 2026). Prints one line per test and a total; exit 1 on any failure.
#   tools/test/all.sh            (relay protocol tests against wrangler dev are separate: cd relay && npm test)
cd "$(dirname $0)/../.."
T=${TIMEOUT:-600}
fails=0; out=$(mktemp -d)
gd() {  # name, script
  gtimeout $T godot --headless --path . --script res://$2 "${@:3}" > $out/$1.log 2>&1; local rc=$?
  local errs=$(grep -cE "SCRIPT ERROR|Parse Error" $out/$1.log)
  if [ $rc -ne 0 ] || [ $errs -gt 0 ]; then fails=$((fails+1)); echo "FAIL $1 (exit $rc, $errs script errors): $(grep -E 'FAIL|ERROR' $out/$1.log | head -3 | tr '\n' ' ')"
  else echo "ok   $1: $(grep -E 'RESULT|checks|FAILS|fails:|passed|PASS.*of|TEST|FURNITURE CHECK' $out/$1.log | tail -1)"; fi
}
tour() {  # name, tour script, --tour= value: in the combined game, headless at a fixed 60 fps
  gtimeout $T godot --headless --fixed-fps 60 --path . -- --notitle --server=off --time=2026-12-03T14:00 --tour=$3 --tour-script=res://$2 --tour-out=$out/$1 > $out/$1.log 2>&1; local rc=$?
  local errs=$(grep -cE "SCRIPT ERROR|Parse Error" $out/$1.log)
  if [ $rc -ne 0 ] || [ $errs -gt 0 ]; then fails=$((fails+1)); echo "FAIL $1 (exit $rc, $errs script errors): $(grep -E 'FAIL|ERROR' $out/$1.log | head -3 | tr '\n' ' ')"
  else echo "ok   $1: $(grep -E 'TEST' $out/$1.log | tail -1)"; fi
}
js() {  # name, command...
  local n=$1; shift
  "$@" > $out/$n.log 2>&1; local rc=$?
  if [ $rc -ne 0 ]; then fails=$((fails+1)); echo "FAIL $n (exit $rc): $(tail -3 $out/$n.log | tr '\n' ' ')"; else echo "ok   $n: $(tail -1 $out/$n.log)"; fi
}
gd geo tests/test_geo.gd
gd clock tests/test_clock.gd
gd hours tests/test_hours.gd
gd college tests/test_college.gd
gd econ_rules tests/test_econ_rules.gd
gd protocol tools/net/test_protocol.gd
gd school tools/test/school_test.gd
gd school_exam tools/test/school_exam_test.gd
gd school_flow tools/test/school_flow_test.gd
gd housing_flow tools/test/housing_flow.gd
gd furniture tools/test/furniture_check.gd       # every interior's furniture on a floor, upright, in its room, not through walls
tour stairs tools/test/stair_test.gd stairs       # every staircase up and down at walk and sprint: on the floor, upright, no bounce
gd jobs_flow scripts/jobs/test_flow.gd
gd economy_semester tools/test/economy_semester_test.gd
gd people tools/people/test_people.gd
gd npc_social tools/npc/test_social.gd
gd skin tools/people/test_skin.gd
gd player tools/player/test_player.gd
gd anim tools/anim/test_anim.gd
gd movement tools/movement/posture_test.gd --fixed-fps 120
js relay_unit sh -c "cd relay && npm run -s test:unit"
js housing_rules_js node tools/test/housing_rules.mjs
js school_rules_js node tools/test/school_rules_test.mjs
js jobs_rules_js node scripts/jobs/run_cases.mjs
js econ_parity_trace node tools/test/econ_parity.mjs 60 80 1
gd econ_parity tools/test/econ_parity.gd
echo "logs: $out"
[ $fails -eq 0 ] && echo "ALL TESTS PASS" || echo "$fails FAILED"
exit $([ $fails -eq 0 ] && echo 0 || echo 1)
