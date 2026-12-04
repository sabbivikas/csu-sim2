#!/bin/sh
# Cost of 50 other players (part "multiplayer"): starts the local relay copy, 49 bots and a second Godot client
# ("Tester A", headless, chatting every 4 s), then benches the spawn back to back without and with the net module.
#   tools/net/bench.sh [port] [extra bench args, e.g. --phone]
# Prints one line per case: draw calls, primitives, avg ms, render CPU ms, process ms. Leaves nothing running.
port=${1:-8140}; shift 2>/dev/null
dir=$(mktemp -d)
node tools/net/relay.mjs "$port" > "$dir/relay.log" 2>&1 &
relay=$!
sleep 0.5
node tools/net/bots.mjs --url=ws://127.0.0.1:$port --n=49 --chat=2 > "$dir/bots.log" 2>&1 &
bots=$!
godot --headless --path . -- --notitle --server=ws://127.0.0.1:$port --net-name="Tester A" \
  --net-chat="hello from the Godot desktop client" --net-chat-every=4 --at=-3.2,74 > "$dir/a.log" 2>&1 &
other=$!
row() {
  python3 -c "
import json,sys
lines=[l for l in open(sys.argv[2]) if l.startswith('BENCH ')]
d=json.loads(lines[-1][6:]) if lines else {}
print('%-22s draw %5s  prim %9s  avg %6.2f ms  render_cpu %5.2f ms  process %5.2f ms' % (sys.argv[1], d.get('draw_calls'), d.get('primitives'), d.get('avg_ms',0), d.get('render_cpu_ms',0), d.get('process_ms',0)))
" "$1" "$2"
}
B="godot --path . --resolution 1280x720 -- --bench --bench-seconds=5 --time=2026-12-03T14:00"
for i in 1 2; do
  $B --nofeature=net "$@" --shot=shots/multiplayer/bench_without.png > "$dir/w.log" 2>&1; row "without net $*" "$dir/w.log"
  $B --server=ws://127.0.0.1:$port --net-name="Tester B" --net-stats "$@" --shot=shots/multiplayer/bench_with50.png > "$dir/n.log" 2>&1; row "with 50 players $*" "$dir/n.log"
  grep '^NET ' "$dir/n.log" | tail -1
done
tail -2 "$dir/bots.log"
kill $other $bots $relay 2>/dev/null
rm -rf "$dir"
