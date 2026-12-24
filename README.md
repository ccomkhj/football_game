# Hometown

A 3D football game where you play every match and build the club. Read [docs/DIRECTION.md](docs/DIRECTION.md) for what it is trying to be and why.

## Play

Needs Godot 4.8.

```
godot --path .
```

The match shows its keys on screen. A gamepad works too. Esc pauses.

## Layout

| Folder | Job |
| --- | --- |
| `sim/` | One match, with no graphics. Same seed and commands, same match |
| `club/` | Everything that lasts between matches |
| `view/` | Draws a match and reads input |
| `ui/` | Club screens |
| `tools/` | Reports and screenshots |

`sim/` never reads from `view/` or `ui/`. Keep it that way, because tests and future online play depend on it.

## Check your changes

```
tests/run.sh                 # behaviour tests
python3 tools/report.py 48   # computer matches against real football ranges
```

Run the report after any change to `sim/`. `tools/shot_lab.gd`, `tools/season_report.gd` and `tools/shots.gd` cover shooting, club economy and screenshots. Each file starts with its command.
