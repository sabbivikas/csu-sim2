#!/bin/sh
# Bake the world, export the web build, pack the streamed chunks, precompress, and print the sizes.
#   tools/export_web.sh            rebake everything (rewrites world/chunks), then export
#   NOBAKE=1 tools/export_web.sh   export the committed world/chunks as they are (what the tests ran on)
set -e
cd "$(dirname "$0")/.."
godot --headless --path . --import >/dev/null 2>&1 || true
if [ -z "$NOBAKE" ]; then
python3 tools/innerlink_route.py >/dev/null
godot --headless --path . --script res://tools/build_world.gd
# build_world.gd empties world/chunks, so every interior bake runs after it. class_buildings first: it writes the
# doorway joins (data/classbuildings_joins.json) that build_interiors.gd cuts into the Innerlink corridors.
godot --headless --path . --script res://tools/interiors/class_buildings.gd
godot --headless --path . --script res://tools/build_interiors.gd
for t in student_center library garages lofts housing_buildings wolstein restaurants; do godot --headless --path . --script res://tools/interiors/$t.gd; done
# Last bake step: solids, glass, shells per interior, ground, door gates (one collision world, owner 3 Dec 2026).
godot --headless --path . --script res://tools/bake_collision.gd
# Downtown and the lakefront (tools/downtown): their own tiles, after the campus bake that empties world/chunks.
python3 tools/downtown/build_data.py >/dev/null
tools/downtown/bake.sh
tools/downtown/bake_lake.sh
fi
mkdir -p build/web && rm -rf build/web/chunks
godot --headless --path . --export-release "Web" build/web/index.html
mkdir -p build/web/data && cp data/courses.json build/web/data/courses.json   # fetched after play starts (school)
godot --headless --path . --script res://tools/pack_chunks.gd -- build/web/chunks
# codex/food: stream compressed serving meshes beside the existing campus packs.
godot --headless --path . --script res://tools/food/pack_dishes.gd -- build/web/chunks
mkdir -p build/web/wardrobe # styles: fetch the geometry kit after Play
cp assets/wardrobe/pieces.json build/web/wardrobe/
cp assets/anim/clips.res build/web/wardrobe/motion.res # wardrobe2
cp assets/wardrobe2/*.wface assets/wardrobe2/*.wmesh assets/wardrobe2/*.png build/web/wardrobe/ # wardrobe2
tools/compress.sh build/web/wardrobe/pieces.json build/web/index.wasm build/web/index.js build/web/index.pck build/web/index.html build/web/chunks/*.pck build/web/data/courses.json
python3 - <<'EOF'
import os, glob
def size(pat): return sum(os.path.getsize(f) for f in glob.glob(pat))
print("first download (brotli): %.2f MB  wasm %.2f, js %.2f, pck %.2f, html %.3f" % (
    (size('build/web/index.wasm.br') + size('build/web/index.js.br') + size('build/web/index.pck.br') + size('build/web/index.html.br')) / 1e6,
    size('build/web/index.wasm.br') / 1e6, size('build/web/index.js.br') / 1e6, size('build/web/index.pck.br') / 1e6, size('build/web/index.html.br') / 1e6))
print("first download (gzip):   %.2f MB" % ((size('build/web/index.wasm.gz') + size('build/web/index.js.gz') + size('build/web/index.pck.gz') + size('build/web/index.html.gz')) / 1e6))
print("all streamed chunks: %d files, %.2f MB brotli, %.2f MB gzip, %.2f MB raw" % (
    len(glob.glob('build/web/chunks/*.pck')), size('build/web/chunks/*.pck.br') / 1e6, size('build/web/chunks/*.pck.gz') / 1e6, size('build/web/chunks/*.pck') / 1e6))
EOF
