#!/bin/sh
# Rebuild assets/players. Usage: tools/bake/run.sh <download folder>, laid out as CREDITS.md describes.
cd "$(dirname "$0")/../.." || exit 1
python3 tools/bake/bake.py "$1/mhsrc" "$1/sys" "$1/cmu/bvh" assets/players && godot --headless --path . --import
