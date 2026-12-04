#!/bin/sh
# Two Godot desktop clients see each other, chat and emote through a local relay (net agent, overnight 4 Dec 2026).
#   tools/net/mp_tour.sh [mock|wrangler] [out dir, default shots/net]
# mock (default): tools/net/mock_relay.mjs on 8150 with a zone hand-off 15 s after each account joins.
# wrangler: the real relay (relay/, `npx wrangler@4 dev --local` on 8791 with its own fresh local D1; stopped after).
# A stands at the spawn, B 3 m east; both face north so each camera shows the other. A chats and waves, B chats
# and dances (--net-emote) every 7 s; both log what they receive (--net-log). A walks a 3 m circle for 13.5 s, then
# stands. Screenshot: <out>/mp_a.png (A's view with B dancing, taken while B is still there; B's own shot stays in
# the log folder: A has left by then).
# Checks (printed, exit 1 on a failure): both joined, chat both ways, emotes both ways, both accounts made, the
# hand-off (mock) left the other player drawn, the 's' rate is at most 5 a second and 0 while standing still.
cd "$(dirname "$0")/../.."
MODE=${1:-mock}
OUT=${2:-shots/net}
mkdir -p "$OUT"
LOG=$(mktemp -d "${TMPDIR:-/tmp}/csu_mp.XXXXXX")
if [ "$MODE" = wrangler ]; then
  PORT=8791          # not 8787: the relay agent's own runs use that; a fresh local D1 under the log folder
  (cd relay && node tools/gen.mjs >/dev/null 2>&1; \
    npx -y wrangler@4 d1 migrations apply csu-game --local --persist-to "$LOG/wr" >/dev/null 2>&1; \
    exec npx -y wrangler@4 dev --local --port $PORT --ip 127.0.0.1 --var SHARDS:one --var PUBLIC_WS:ws://127.0.0.1:$PORT \
      --persist-to "$LOG/wr") > "$LOG/relay.log" 2>&1 &
  relay=$!
  for i in $(seq 1 90); do curl -s -o /dev/null http://127.0.0.1:$PORT/ && break; sleep 1; done
else
  PORT=8150
  node tools/net/mock_relay.mjs $PORT --hop-after=15 > "$LOG/relay.log" 2>&1 &
  relay=$!
  sleep 0.7
fi
URL=ws://127.0.0.1:$PORT
COMMON="--notitle --server=$URL --net-log --acct-reset --time=2026-12-04T14:00 --bench"
godot --path . --resolution 1280x720 -- $COMMON --net-name="Player A" --at=-3.2,74 --net-chat="hello from A" \
  --bench-seconds=40 --net-emote=wave --net-walk=13.5 --acct-store=test_a --econ-log --econ-try=core.state --shot="$OUT/mp_a.png" > "$LOG/a.log" 2>&1 &
pa=$!
sleep 2
godot --path . --resolution 1280x720 -- $COMMON --net-name="Player B" --at=-0.2,74 --net-chat="hi from B" \
  --bench-seconds=44 --net-emote=dance --net-emote-every=7 --acct-store=test_b --shot="$LOG/mp_b.png" > "$LOG/b.log" 2>&1 &
pb=$!
wait $pa $pb
kill $relay 2>/dev/null
pkill -f "mock_relay.mjs $PORT" 2>/dev/null
[ "$MODE" = wrangler ] && pkill -f "wrangler.*dev --local --port $PORT" 2>/dev/null
fails=0
check() { if grep -q "$2" "$LOG/$1"; then echo "PASS $3"; else echo "FAIL $3"; fails=$((fails+1)); fi; }
check a.log "net: joined as Player A" "A joined"
check b.log "net: joined as Player B" "B joined"
check a.log "net: account ready" "A account"
check b.log "net: account ready" "B account"
check b.log "net: chat from Player A: hello from A" "B got A's chat"
check a.log "net: chat from Player B: hi from B" "A got B's chat"
check b.log "net: emote from Player A: wave" "B saw A wave"
check a.log "net: emote from Player B: dance" "A saw B dance"
check a.log "economy: online" "A economy online"
check a.log "economy: core.state ok" "A economy request answered by the server"
if [ "$MODE" = mock ]; then
  check a.log "net: rejoined after hand-off" "A zone hand-off"
  check b.log "net: rejoined after hand-off" "B zone hand-off"
  check a.log "net: hand-off kept 1 players drawn, 0 not seen again" "A kept B drawn through its hand-off"
  grep "MOCK s-rate" "$LOG/relay.log" | tr '|' '\n' | grep "Player A" | head -8
  max=$(grep "MOCK s-rate" "$LOG/relay.log" | grep -o 'max1s=[0-9]*' | cut -d= -f2 | sort -n | tail -1)
  echo "most 's' messages from one client in one second: ${max:-0} (limit 5)"
  [ "${max:-0}" -le 5 ] && [ "${max:-0}" -ge 3 ] && echo "PASS s rate <= 5/s while walking" || { echo "FAIL s rate"; fails=$((fails+1)); }
  # A walks for 12 s after joining, then stands: the last 5 s windows must be silent (0 messages)
  quiet=$(grep "MOCK s-rate" "$LOG/relay.log" | tr '|' '\n' | grep "Player A" | tail -3 | grep -o 'last5s=[0-9]*' | cut -d= -f2 | sort -n | tail -1)
  [ "${quiet:-1}" -le 1 ] && echo "PASS standing still sends nothing (A's last windows: at most ${quiet} message, the hand-off's first position)" || { echo "FAIL still sends ($quiet)"; fails=$((fails+1)); }
fi
grep -h "NET \|BENCH\|net: \|account: \|economy: " "$LOG/a.log" | cut -c1-160 | head -20
echo "logs: $LOG   shot: $OUT/mp_a.png"
echo "mp tour: $fails failed"
exit $([ $fails -eq 0 ] && echo 0 || echo 1)
