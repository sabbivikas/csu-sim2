#!/bin/sh
# Side-by-side pairs for the downtown landmarks: the game's screenshot on the left, the real photo taken from about
# the same spot on the right, both 720 px high. Photos are reference only and stay local: they are read from
# private/downtown/photos/ and the pairs are written to shots/downtown/pairs/ (git ignores both folders).
#   tools/downtown/pairs.sh            every shots/downtown/lm/<name>_pairN_game.png with a matching
#                                      private/downtown/photos/<name>/pairN.(jpg|jpeg|png|webp)
# Prints one line per pair made and a list of the game shots with no photo.
cd "$(dirname "$0")/../.."
mkdir -p shots/downtown/pairs
made=0
for game in shots/downtown/lm/*_pair*_game.png; do
	[ -f "$game" ] || continue
	base=$(basename "$game" _game.png)          # <name>_pairN
	name=${base%_pair*}
	n=${base##*_pair}
	photo=""
	for ext in jpg jpeg png webp JPG; do
		[ -f "private/downtown/photos/$name/pair$n.$ext" ] && photo="private/downtown/photos/$name/pair$n.$ext"
	done
	if [ -z "$photo" ]; then echo "no photo for $game"; continue; fi
	out="shots/downtown/pairs/$base.jpg"
	ffmpeg -loglevel error -y -i "$game" -i "$photo" -filter_complex \
		"[0:v]scale=-2:720[a];[1:v]scale=-2:720[b];[a][b]hstack=inputs=2" -q:v 3 "$out" && { echo "pair $out"; made=$((made + 1)); }
done
echo "$made pairs in shots/downtown/pairs/"
