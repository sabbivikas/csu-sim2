#!/bin/sh
# Precompress web files (gzip -9 and brotli -q 11) next to themselves, skipping any whose content is unchanged
# since the last run (the 40 MB engine wasm takes minutes at -q 11 and only changes with the Godot version).
#   tools/compress.sh build/web/index.wasm build/web/index.pck ...
for f in "$@"; do
  sum=$(shasum -a 256 "$f" | cut -d' ' -f1)
  if [ -f "$f.br" ] && [ -f "$f.gz" ] && [ "$(cat "$f.sha256" 2>/dev/null)" = "$sum" ]; then continue; fi
  gzip -9 -k -f "$f"
  brotli -f -q 11 -o "$f.br" "$f"
  echo "$sum" > "$f.sha256"
done
