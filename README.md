# Hometown

**The mill closed. The bank closed. The football ground is still here.**

[![Watch the trailer](media/trailer.webp)](media/trailer.mp4)

**[▶ Watch the trailer with sound](media/trailer.mp4)** (one minute, filmed in the game)

Hometown is a 3D football game with a story. You take over a small-town club with one old stand and a bumpy pitch. You play every match yourself, and you get to know the eighteen people who play for you.

If you want to see where this goes, **[star the repository](https://github.com/ccomkhj/football_game)**. It is how other people find it.

| | |
| --- | --- |
| ![A shot flies past a diving keeper under floodlights](media/night.jpg) | ![A player asks you to help with a hard choice](media/story.jpg) |
| ![A player's profile, with attributes, training and a quest](media/squad.jpg) | ![A match in the snow](media/snow.jpg) |

## What is in it

- **Eighteen players with a life.** A postman who is captain, a baker, a medical student, a teenager the scouts come for. Each has three chapters, choices and quests you finish on the pitch.
- **Players who grow from what they do.** Passers become better passers. Finish someone's story and they unlock a trait that changes how they play.
- **A town to save.** Harlow Vane owns the ground and wants flats. Climb five divisions and buy it back, part by part.
- **A ground that grows around you.** From one stand to a two-tier arena, in sun, dusk, rain, snow and under lights.
- **Fast, fair football.** Your command acts on the next simulation tick. Both teams follow the same rules, with no hidden help.
- **Nothing to buy inside.** No card packs and no paid upgrades.

## The story

Twenty-three years ago the floodlights went out in the 71st minute of a title match. It was never finished, and the club died with it. You play that night first. Then you inherit the key to the ground.

*The Last Nineteen* is told between matches, over five divisions. It has a groundsman who never stopped cutting the grass, a treasurer who is still looking for one sock, a pirate radio station above the tumble dryers, and a goose. What you say and how you play both come back later. Your own floodlights stay dark until you have earned them.

[docs/STORY.md](docs/STORY.md) explains the whole story and how to write more of it. [docs/SCRIPT.md](docs/SCRIPT.md) has every line. Both give the ending away.

## Play

Needs [Godot 4.8](https://godotengine.org/download).

```
git clone https://github.com/ccomkhj/football_game.git
cd football_game
godot --headless --path . --import
godot --path .
```

| | With the ball | Without it | Gamepad |
| --- | --- | --- | --- |
| Arrows | Run | Run | Left stick |
| E | Sprint | Sprint | Right trigger |
| C | Close control | Stay goal side | Left trigger |
| S | Pass | Change player | A |
| D | Shoot | Tackle | B |
| A | Lob | Slide | X |
| W | Through ball | | Y |

Hold a pass or shot for more power. Esc or Start pauses. In a scene, S, A or a click goes on, and Esc skips a main scene to its next choice.

## Work on it

Read [docs/DIRECTION.md](docs/DIRECTION.md) for what the game is trying to be and why.

| Folder | Job |
| --- | --- |
| `sim/` | One match, with no graphics. Same seed and commands, same match |
| `club/` | Everything that lasts between matches |
| `story/` | The main story, the fight for the ground, the people and their quests |
| `view/` | Draws a match and reads input |
| `ui/` | Club and story screens |
| `assets/` | Models, movement, sound and type. [CREDITS.md](CREDITS.md) says where they come from |
| `tools/` | Reports, screenshots, the trailer, releases |

`sim/` never reads from `view/` or `ui/`. Keep it that way, because tests and future online play depend on it.

```
tests/run.sh                 # behaviour tests, and two seasons through the real screens
python3 tools/report.py 48   # computer matches against real football ranges
tools/release.sh             # test, then build for macOS, Windows and Linux
tools/trailer.sh <folder>    # film the trailer again
```

Run the report after any change to `sim/`. After a change to the story, run `tools/script.gd` to write [docs/SCRIPT.md](docs/SCRIPT.md) again. The other tools start with a comment that shows their command.
