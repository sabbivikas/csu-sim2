#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
mkdir -p .godot
profile=$(mktemp -d "$PWD/.godot/life-checkout.XXXXXX")
trap 'rm -rf "$profile"' EXIT
HOME="$profile" CFFIXED_USER_HOME="$profile" XDG_DATA_HOME="$profile/data" CSU_LIFE_TEST_PROFILE="$profile" \
  godot --headless --path . --log-file "$profile/test.log" -s tools/life/test_economy.gd
