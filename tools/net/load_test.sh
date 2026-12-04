#!/bin/sh
# LOCAL load test of the Cloudflare relay (overnight build, 4 Dec 2026): starts `wrangler dev` (relay/) with a
# fresh local D1 and runs tools/net/bots300.mjs against it. Never against the live relay.
#   tools/net/load_test.sh [one|zones] [bots=300] [seconds=150] [port=8797]
set -e
MODE=${1:-one}; N=${2:-300}; SECS=${3:-150}; PORT=${4:-8797}
ROOT=$(cd "$(dirname "$0")/../.." && pwd); cd "$ROOT/relay"
DIR=.wrangler/load-$MODE; rm -rf "$DIR"; mkdir -p "$ROOT/shots/relay"
node tools/gen.mjs
npx -y wrangler@4 d1 migrations apply csu-game --local --persist-to "$DIR" >/dev/null
LOG="$ROOT/shots/relay/wrangler-$MODE.log"
npx -y wrangler@4 dev --port "$PORT" --persist-to "$DIR" --var "SHARDS:$MODE" --var STATS:on --var "PUBLIC_WS:ws://127.0.0.1:$PORT" \
  --var MAX_PER_IP:2000 --var ACCT_PER_IP:2000 --var ACCT_PER_HOUR:5000 --var MAX_CLIENTS:2000 > "$LOG" 2>&1 &
WP=$!
trap 'kill $WP 2>/dev/null; pkill -P $WP 2>/dev/null; true' EXIT
for i in $(seq 1 60); do grep -q "Ready on" "$LOG" && break; sleep 1; done
node "$ROOT/tools/net/bots300.mjs" --url="ws://127.0.0.1:$PORT" --n="$N" --seconds="$SECS" --json="$ROOT/shots/relay/load-$MODE.json"
