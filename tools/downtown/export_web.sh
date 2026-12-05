#!/bin/sh
# The web build of this checkout as it stands, for the downtown speed checks: no campus rebake (tools/export_web.sh
# does that and rewrites every shared chunk), only the downtown bake, the export, the chunk packs and compression.
#   tools/downtown/export_web.sh
set -e
cd "$(dirname "$0")/../.."
python3 tools/downtown/build_data.py >/dev/null
godot --headless --path . --script res://tools/downtown/build_downtown.gd | grep -E "^downtown" || true
mkdir -p build/web && rm -rf build/web/chunks
godot --headless --path . --export-release "Web" build/web/index.html >/dev/null 2>&1
mkdir -p build/web/data && cp data/courses.json build/web/data/courses.json
godot --headless --path . --script res://tools/pack_chunks.gd -- build/web/chunks | tail -1
tools/compress.sh build/web/index.wasm build/web/index.js build/web/index.pck build/web/index.html build/web/chunks/*.pck build/web/data/courses.json
python3 - <<'PY'
import os, glob
def size(pat): return sum(os.path.getsize(f) for f in glob.glob(pat))
first = size('build/web/index.wasm.br') + size('build/web/index.js.br') + size('build/web/index.pck.br') + size('build/web/index.html.br')
print("first download (brotli): %.2f MB  (wasm %.2f, pck %.2f)" % (first / 1e6, size('build/web/index.wasm.br') / 1e6, size('build/web/index.pck.br') / 1e6))
print("all streamed chunks: %d files, %.2f MB brotli" % (len(glob.glob('build/web/chunks/*.pck')), size('build/web/chunks/*.pck.br') / 1e6))
print("downtown chunks: %d files, %.2f MB brotli" % (len(glob.glob('build/web/chunks/dt_*.pck')), size('build/web/chunks/dt_*.pck.br') / 1e6))
PY
