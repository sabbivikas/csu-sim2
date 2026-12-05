#!/bin/sh
# Export the tracked downtown world and the two streamed campus asset sets into build/web.
# The campus bake clears the downtown chunks. This round reuses the parent branch's baked map.
set -eu
cd "$(dirname "$0")/../.."
mkdir -p build/web/chunks build/web/wardrobe build/web/data
godot --headless --path . --export-release Web build/web/index.html
godot --headless --path . --script res://tools/pack_chunks.gd -- build/web/chunks
godot --headless --path . --script res://tools/food/pack_dishes.gd -- build/web/chunks
cp assets/wardrobe/pieces.json build/web/wardrobe/
cp data/courses.json build/web/data/
tools/compress.sh build/web/index.wasm build/web/index.js build/web/index.pck build/web/index.html build/web/chunks/*.pck build/web/data/courses.json build/web/wardrobe/pieces.json
