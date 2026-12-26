# Hometown: game direction

You take over a small-town club with one stand and a bumpy pitch. You play every match yourself. What you do on the pitch is what the club becomes.

## What "better than FC Online" means here

We will not beat EA on licences, animation budget or player likenesses, so we do not compete there. We compete on four things a small game can win.

| Pillar | FC Online today | Hometown |
| --- | --- | --- |
| Response | EA forum posts on FC 26 and FC 27 report late turns and late passes | A command acts on the next simulation tick. A command given just before the ball arrives is kept and played first time |
| Fairness | Players suspect hidden help for one side | One rule set for both teams. No comeback boost. A test plays mirrored teams and fails on bias |
| Progress | Collect player cards, then gamble on upgrades | Players grow from what they did in the match. Nothing is sold and no upgrade is a gamble |
| Belonging | The squad is a card collection | One club, one ground, eighteen people with a story, and a town that remembers. You see it grow from the pitch |

Evidence is thin on FC Online itself. The complaints we found are mostly about the console games, and they are player opinions. Test these claims with real FC Online players before spending on them.

## The loop

1. Play a league match, about six minutes.
2. Players improve in the skills they used. Passing teams become better passers.
3. Gate money comes in. Attendance depends on fans, results and stadium size.
4. Spend it on one of four facilities.
5. Walk out for the next match and see the change.

## The story

[STORY.md](STORY.md) runs from the first division to the last. It has three rules that keep it out of the way of the football.

- It reads results and never changes them. No match is scripted, no team is helped, and the two special matches use the same simulation as the rest.
- It never blocks. You can skip any scene, lose any match and go down a division, and the story still reaches its end.
- It stays short. At most one scene plays between two matches, and most take under a minute.

## Each facility must change a match

If an upgrade is only a number in a menu, it does not ship.

| Facility | What it changes on the pitch |
| --- | --- |
| Stadium | Stands and crowd get bigger around you. More gate money |
| Pitch | The ball rolls faster and truer, for both teams |
| Training ground | Match actions turn into more growth |
| Academy | Each season brings local teenagers with higher potential |

## Story must reach the pitch

A chapter is a scene, then a quest, then a reward. The quest is always something you do in a match, and only starters make progress, so caring about a person changes your line-up. The third chapter unlocks a trait, and a trait must change the simulation, for example a cold finisher really is more accurate. If a story only pays in text, it does not ship.

The main plot is about the ground, because the ground is what the money goes into. Rent makes the villain felt at every home match.

## Look

Believable people in a warm, slightly painted town. Real motion capture, readable silhouettes, television graphics. Story scenes play in your own ground, so the place you build is the set.

## Not doing

- Card packs, upgrade gambling, paid players.
- Real player names or club badges, which need licences.
- A transfer market in the first slice. The academy comes first because it makes the club yours.

## Order of work

1. The full climb, offline, with its story: this repository today.
2. Feel test with FC Online players. Change the match until they prefer it.
3. Substitutions, transfers, staff.
4. Online matches between clubs. The simulation is separate from the graphics and seeded, so a server can run it.
