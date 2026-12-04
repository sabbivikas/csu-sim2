#!/bin/zsh
# Run `godot --headless --path . --import` with a machine-wide lock: several agents importing at once corrupt .godot/.
# Usage: tools/test/import_lock.sh
cd "$(dirname $0)/../.."
L=/tmp/csu_godot_import.lock
for i in {1..600}; do mkdir $L 2>/dev/null && break; sleep 1; done
trap 'rmdir $L 2>/dev/null' EXIT
godot --headless --path . --import 2>&1 | grep -iE "error|fail" | head -20
