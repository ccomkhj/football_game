# Hometown

A 3D football game where you play every match and build the club. Read [docs/DIRECTION.md](docs/DIRECTION.md) for what it is trying to be and why.

![The title screen: a packed old ground under floodlights](docs/pictures/title.jpg)

## The story

Twenty-three years ago the floodlights went out in the 71st minute of a title match. It was never finished, and the club died with it. You play that night first. Then you inherit the key to the ground.

*The Last Nineteen* is told between matches, over five divisions. It has a groundsman who never stopped cutting the grass, a treasurer who is still looking for one sock, a pirate radio station above the tumble dryers, and a goose. What you say and how you play both come back later.

| | |
| --- | --- |
| ![The launderette](docs/pictures/launderette.jpg) | ![The club, with a favour asked before a match](docs/pictures/club.jpg) |

[docs/STORY.md](docs/STORY.md) explains the whole story and how to write more of it. [docs/SCRIPT.md](docs/SCRIPT.md) has every line. Both give the ending away.

## Play

Needs Godot 4.8.

```
godot --path .
```

The match shows its keys on screen. A gamepad works too, and presses every button with A. Esc or Start pauses. In a scene, S or a click goes on, the number keys answer, and Esc skips to the next choice.

## Layout

| Folder | Job |
| --- | --- |
| `sim/` | One match, with no graphics. Same seed and commands, same match |
| `club/` | Everything that lasts between matches |
| `story/` | The story: scenes, people, and what is remembered |
| `view/` | Draws a match and reads input |
| `ui/` | Club screens |
| `tools/` | Reports and screenshots |

`sim/` never reads from `view/` or `ui/`. Keep it that way, because tests and future online play depend on it.

## Check your changes

```
tests/run.sh                 # behaviour tests
python3 tools/report.py 48   # computer matches against real football ranges
```

Run the report after any change to `sim/`. `tools/shot_lab.gd`, `tools/season_report.gd` and `tools/shots.gd` cover shooting, club economy and screenshots. After a change to the story, run `tools/script.gd` to write [docs/SCRIPT.md](docs/SCRIPT.md) again. Each file starts with its command.
