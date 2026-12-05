#!/usr/bin/env bash
# polish: give the purchase tour a dedicated offline save and use the current imported assets.
set -eu
project=$(cd "$(dirname "$0")/../.." && pwd)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
sed 's/^config\/name="CSU Simulator"$/config\/name="CSU Dining Walk QA"/' "$project/project.godot" > "$scratch/project.godot"
# Protect the normal game's wallet even if the project title changes.
grep -qx 'config/name="CSU Dining Walk QA"' "$scratch/project.godot" || exit 1
for resource in .godot assets data models scenes scripts shaders tools world; do
  ln -s "$project/$resource" "$scratch/$resource"
done
"${GODOT:-godot}" --headless --fixed-fps 60 --path "$scratch" -- --server=off --econ-offline --econ-reset --notitle --time=2026-12-02T18:00 --tour=polish --tour-script=res://tools/polish/restaurant_walk.gd
