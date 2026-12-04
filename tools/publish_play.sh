#!/bin/sh
# Publish the Godot web build as the beta at csusimulator.com/play (owner's go-ahead, 3 Dec 2026).
#   tools/publish_play.sh            (run tools/export_web.sh first)
# - The engine .wasm (39.5 MB raw, over Pages' 25 MiB file cap) goes to the R2 bucket csu-sim-play, served at
#   https://cdn.csusimulator.com/play/<V>/index.wasm, stored brotli-compressed (Content-Encoding: br) and immutable:
#   each publish gets its own folder <V>, so a visitor never pairs a new page with an old engine.
# - Everything else goes to Pages, in the same project as the three.js game so saves in localStorage (csu.look,
#   csu.school.v2) are shared: the page at /play/index.html, the rest in /play/v/<V>/ (index.js, index.pck, chunks/,
#   data/), which never changes once published. Headers come from _headers in the three.js repo (the owner's file).
# - The three.js site is published as it is live now: ~/.csu-deploy holds its last upload, and its tools/deploy.sh
#   copies ~/.csu-deploy/play into every deploy. This script replaces ~/.csu-deploy/play only.
set -e
cd "$(dirname "$0")/.."
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"; for d in "$HOME"/.nvm/versions/node/*/bin; do PATH="$d:$PATH"; done
W="npx --yes wrangler@4"
V=$(date +%Y%m%d%H%M%S)
CDN="https://cdn.csusimulator.com/play/$V/index"
# DRY=<dir>: build the /play folder into <dir>/play, with the engine at <dir>/play-cdn/<V>/ in place of R2, and stop
# (nothing is uploaded). Serve <dir> to test the page as it will be published.
[ -n "$DRY" ] && CDN="/play-cdn/$V/index"
KEEP="$HOME/.csu-deploy"
STAGE=$(mktemp -d /tmp/csu-play-XXXXXX)
[ -f build/web/index.wasm.br ] && [ -f build/web/index.html ] || { echo "no web build: run tools/export_web.sh"; exit 1; }
[ -f "$KEEP/index.html" ] && [ -d "$KEEP/b" ] || { echo "no $KEEP: the three.js site must be deployed first"; exit 1; }

# 1. The /play folder: /play/index.html (no-cache) and, beside it, everything else of the build in its own version
#    folder /play/v/<V>/ that never changes once published (long-lived cache, like the three.js game's /b/<stamp>/).
#    Left out: the wasm (on R2) and the .br/.gz copies (Pages compresses text itself; the .pck chunks are
#    compressed inside already). The page starts the chunks the spawn waits for (tools/web_preload.gd) at once, in
#    parallel with the engine, and hands them to the game's first requests for them.
VD="$STAGE/play/v/$V"
mkdir -p "$VD"
rsync -a --exclude "*.wasm" --exclude "*.wasm.*" --exclude "*.br" --exclude "*.gz" --exclude "*.sha256" --exclude "index.html" build/web/ "$VD/"
cp build/web/index.html "$STAGE/play/index.html"
godot --headless --path . --script res://tools/web_preload.gd -- "$STAGE/preload.json" >/dev/null 2>&1
[ -s "$STAGE/preload.json" ] || { echo "tools/web_preload.gd wrote no list"; exit 1; }
SIZE=$(stat -f %z build/web/index.wasm)
python3 - "$STAGE/play/index.html" "$CDN" "$SIZE" "/play/v/$V/" "$STAGE/preload.json" <<'P'
import sys, re, json
p, cdn, size, vb, pre = sys.argv[1:6]
ids = json.load(open(pre))
s = open(p).read()
s, n1 = re.subn(r'"executable":"index"', '"executable":"%s","mainPack":"%sindex.pck"' % (cdn, vb), s)
s, n2 = re.subn(r'"index\.wasm":\d+', '"%s.wasm":%s' % (cdn, size), s)
s, n4 = re.subn(r'"index\.pck":', '"%sindex.pck":' % vb, s)
badge = ('<a id="csu-beta" href="/" title="Back to the classic version">Beta · Classic version</a>'
         '<style>#csu-beta{position:fixed;top:4px;left:50%;transform:translateX(-50%);z-index:10;font:12px/1.6 system-ui,'
         'sans-serif;color:#fff;background:rgba(20,24,28,.72);padding:1px 10px;border-radius:10px;text-decoration:none}'
         '#csu-beta:hover{background:rgba(20,24,28,.92)}</style>')
s, n3 = re.subn(r'<body>', '<body>' + badge, s, count=1)
s, n5 = re.subn(r'(src|href)="index\.', r'\1="%sindex.' % vb, s)
# Before index.js: name the version folder for the game (streamer.gd, school.gd) and fetch the spawn's chunks now.
# The game's own fetch() of one of them gets the response already under way instead of a second request.
pre_js = ('<script>window.CSU_BASE=new URL(%s,location.href).href;(function(){var pre=new Map(),f=window.fetch.bind(window);'
          '%s.forEach(function(id){var u=CSU_BASE+"chunks/"+id+".pck";pre.set(u,f(u,{priority:"low"}));});'
          'window.fetch=function(u,i){var k=null;if(typeof u==="string"&&(!i||!i.method||i.method==="GET")){try{k=new URL(u,location.href).href;}catch(e){}}'
          'if(k&&pre.has(k)){var r=pre.get(k);pre.delete(k);'
          'return r.then(function(x){return x.ok?x.arrayBuffer().then(function(b){return new Response(b,{status:x.status,headers:x.headers});}):f(u,i);},'
          'function(){return f(u,i);});}return f(u,i);};})();</script>') % (json.dumps(vb), json.dumps(ids))
# (The game copies a response into the engine one stream piece per frame; a body already downloaded is handed over
# as one piece, or a 0.8 MB chunk took ~200 frames of the loading screen, measured 3 Dec 2026.)
# (Godot's HTTPRequest writes the port into the URL, https://host:443/...; new URL() drops a default port, so the
# lookup above compares the same form as the keys.)
s, n6 = re.subn(r'(<script src="%sindex\.js"></script>)' % re.escape(vb), lambda m: pre_js + m.group(1), s, count=1)
if (n1, n2, n3, n4, n6) != (1, 1, 1, 1, 1) or n5 != 4:
    sys.exit("index.html patch failed %s" % [n1, n2, n3, n4, n5, n6])
s = s.replace('<title>', '<title>Beta – ', 1) if '<title>' in s else s
open(p, 'w').write(s)
P
for f in index.js index.pck; do [ -f "$VD/$f" ] || { echo "missing $f"; exit 1; }; done
find "$STAGE/play" -type f -size +25M | grep . && { echo "a file over 25 MiB is left for Pages"; exit 1; }

if [ -n "$DRY" ]; then
  rm -rf "$DRY/play" "$DRY/play-cdn"; mkdir -p "$DRY/play-cdn/$V"; cp -R "$STAGE/play" "$DRY/play"
  cp build/web/index.wasm build/web/index.audio.worklet.js build/web/index.audio.position.worklet.js "$DRY/play-cdn/$V/"
  rm -rf "$STAGE"; echo "dry run: $DRY/play (version $V)"; exit 0
fi

# 2. The engine on R2, then check it is served right before any page points at it.
$W r2 object put "csu-sim-play/play/$V/index.wasm" --file build/web/index.wasm.br --remote \
  --content-type application/wasm --content-encoding br --cache-control "public, max-age=31536000, immutable"
# The engine also loads its audio worklets from next to the wasm (loadPath + ".audio*.worklet.js").
for w in audio.worklet.js audio.position.worklet.js; do
  $W r2 object put "csu-sim-play/play/$V/index.$w" --file "build/web/index.$w" --remote \
    --content-type "text/javascript; charset=utf-8" --cache-control "public, max-age=31536000, immutable"
done
H=$(curl -s -o /dev/null -D - -H "Accept-Encoding: br, gzip" -H "Origin: https://csusimulator.com" "$CDN.wasm")
echo "$H" | grep -q "^HTTP/[0-9.]* 200" || { echo "CDN does not serve $CDN.wasm:"; echo "$H"; exit 1; }
echo "$H" | grep -qi "^content-type: application/wasm" || { echo "CDN content-type wrong:"; echo "$H"; exit 1; }
echo "$H" | grep -qi "^access-control-allow-origin" || { echo "CDN sends no CORS header:"; echo "$H"; exit 1; }

# 3. Pages: the live three.js site as it is (~/.csu-deploy and the repo's _headers, read only) plus the new /play.
rm -rf "$KEEP/play"; cp -R "$STAGE/play" "$KEEP/play"
D="$STAGE/site"; mkdir -p "$D"
cp -R "$KEEP/index.html" "$KEEP/b" "$KEEP/play" "$D/"
[ -f "$HOME/projects/csu-sim/_headers" ] && cp "$HOME/projects/csu-sim/_headers" "$D/"
(cd "$D" && $W pages deploy . --project-name csusimulator --branch main --commit-dirty=true)
rm -rf "$STAGE"
echo "published /play version $V (wasm $CDN.wasm)"
