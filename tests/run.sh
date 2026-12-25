#!/bin/sh
# Run every test group at the same time. Fails if any group fails or logs a script error.
cd "$(dirname "$0")/.." || exit 1
tmp=$(mktemp -d)
for g in response rules club human story night radio flow; do
  (godot --headless --path . -s tests/run.gd -- $g >"$tmp/$g" 2>&1; echo $? >"$tmp/$g.code") &
done
wait
bad=0
for g in response rules club human story night radio flow; do
  grep -vE "^Godot|^$" "$tmp/$g"
  [ "$(cat "$tmp/$g.code")" = 0 ] || bad=1
  grep -q "SCRIPT ERROR" "$tmp/$g" && bad=1
done
rm -r "$tmp"
[ $bad = 0 ] && echo "all passed" || echo "FAILED"
exit $bad
