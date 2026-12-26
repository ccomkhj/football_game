#!/bin/sh
# Test, then build the game for macOS, Windows and Linux into build/. Needs the Godot 4.8 export templates.
cd "$(dirname "$0")/.." || exit 1
tests/run.sh || exit 1
mkdir -p build/Hometown-windows build/Hometown-linux
touch build/.gdignore
for p in macOS Windows Linux; do
  godot --headless --path . --export-release $p || exit 1
done
ls -lh build/*.zip build/*/Hometown*
