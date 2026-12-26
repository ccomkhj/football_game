#!/bin/sh
# Run every test group at the same time. Fails if any group fails or logs a script error.
cd "$(dirname "$0")/.." || exit 1
tmp=$(mktemp -d)
groups="response rules club story script human night radio game"
for g in $groups; do
  (godot --headless --path . -s tests/run.gd -- $g >"$tmp/$g" 2>&1; echo $? >"$tmp/$g.code") &
done
(godot --headless --path . -s tests/flow.gd >"$tmp/flow" 2>&1; echo $? >"$tmp/flow.code") &
wait
bad=0
for g in $groups flow; do
  grep -vE "^Godot|^$|material|leaked at exit|cleanup \(|still in use|clear \(" "$tmp/$g"
  [ "$(cat "$tmp/$g.code")" = 0 ] || bad=1
  grep -q "SCRIPT ERROR" "$tmp/$g" && bad=1
done
rm -r "$tmp"
[ $bad = 0 ] && echo "all passed" || echo "FAILED"
exit $bad
