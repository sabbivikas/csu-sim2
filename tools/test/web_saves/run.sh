#!/bin/sh
# Old saves in a real browser: export a tiny web build of the save code, serve it, and check in headless Chromium
# that saves written by the three.js game (csu.look, csu.school.v2, csu.settings, csu.run, csu.home) load, and
# that what this build writes back still reads in the three.js game.
#   tools/test/web_saves/run.sh            needs godot 4.7 + web export templates, node with playwright
# The real site shares these keys because /play is served from the same origin as the three.js game
# (tools/publish_play.sh); here both "games" are this one localhost origin.
set -e
cd "$(dirname "$0")/../../.."
ROOT=$(pwd)
P=$(mktemp -d /tmp/csu-web-saves-XXXXXX)
trap 'kill $SRV 2>/dev/null; rm -rf "$P"' EXIT
# wardrobe2: include the current inventory and custom-dye codec in this isolated harness.
for f in scripts/wardrobe2/inventory.gd scripts/wardrobe2/colour.gd scripts/wardrobe/catalog.gd scripts/wardrobe/wire.gd scripts/ui/common.gd scripts/ui/keys.gd scripts/people/look.gd scripts/school/model.gd \
		scripts/school/exams.gd scripts/econ/school_rules.gd scripts/world/college.gd data/college.json \
		scripts/features/settings.gd scripts/world/clock.gd scripts/geo.gd tools/test/web_saves/harness.gd; do
	mkdir -p "$P/$(dirname $f)" && cp "$f" "$P/$f"
done
cat > "$P/project.godot" <<'CFG'
config_version=5

[application]
config/name="web_saves"
run/main_scene="res://harness.tscn"

[rendering]
renderer/rendering_method="gl_compatibility"
CFG
cat > "$P/harness.tscn" <<'TSCN'
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://tools/test/web_saves/harness.gd" id="1"]

[node name="Harness" type="Node"]
script = ExtResource("1")
TSCN
cat > "$P/export_presets.cfg" <<'CFG'
[preset.0]

name="Web"
platform="Web"
runnable=true
export_filter="all_resources"
include_filter="data/college.json"
export_path="build/index.html"

[preset.0.options]

variant/extensions_support=false
variant/thread_support=false
vram_texture_compression/for_desktop=true
vram_texture_compression/for_mobile=false
html/canvas_resize_policy=2
CFG
godot --headless --path "$P" --import >/dev/null 2>&1 || true
mkdir -p "$P/build"
godot --headless --path "$P" --export-debug "Web" "$P/build/index.html" >"$P/export.log" 2>&1 || { cat "$P/export.log"; exit 1; }
[ -f "$P/build/index.pck" ] || { cat "$P/export.log"; exit 1; }
PORT=${PORT:-8071}
python3 -m http.server "$PORT" --bind 127.0.0.1 --directory "$P/build" >/dev/null 2>&1 &
SRV=$!
sleep 1
node "$ROOT/tools/test/web_saves/run.mjs" "http://127.0.0.1:$PORT/index.html"
