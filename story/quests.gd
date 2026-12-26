class_name Quests
## Each player's chapter, quest and progress. The state lives on the player card, the words live in Cast.
const WORDS := {
	"goal": ["Score %d goal%s", "goals"], "assist": ["Set up %d goal%s", "assists"], "pass": ["Complete %d pass%s", "passes"], "tackle": ["Win %d tackle%s", "tackles"],
	"save": ["Make %d save%s", "saves"], "shot": ["Take %d shot%s", "shots"], "carry": ["Run %d m with the ball", "m carried"], "run": ["Sprint %d m", "m sprinted"],
	"win": ["Start in %d win%s", "wins"], "clean": ["Keep %d clean sheet%s", "clean sheets"],
}

static func arc(p: PlayerCard) -> Array:
	if p.story == "":
		return []
	if p.story.begins_with("new:"):
		return Cast.NEWCOMERS[int(p.story.get_slice(":", 1))].arc
	return Cast.find(p.story).arc

static func about(p: PlayerCard) -> Dictionary:
	if p.story.begins_with("new:"):
		return Cast.NEWCOMERS[int(p.story.get_slice(":", 1))]
	return Cast.find(p.story) if p.story != "" else {"job": "", "bio": "", "trait": "", "opens": 0}

## Give a player who joined later one of the newcomer stories for their role.
static func assign(p: PlayerCard, taken: Array) -> void:
	var fit: Array[int] = []
	for i in Cast.NEWCOMERS.size():
		if p.role in Cast.NEWCOMERS[i].roles:
			fit.append(i)
	fit.sort_custom(func(a: int, b: int) -> bool:
		var ca := taken.count("new:%d" % a)
		var cb := taken.count("new:%d" % b)
		return ca < cb if ca != cb else a < b)
	p.story = "new:%d" % fit[0]

static func finished(p: PlayerCard) -> bool:
	return p.step >= arc(p).size()

static func chapter(p: PlayerCard) -> Dictionary:
	return {} if finished(p) else arc(p)[p.step]

## A scene is waiting to be read. Its quest starts once it has been.
static func waiting(p: PlayerCard, matches: int) -> bool:
	return not finished(p) and not p.told and matches >= int(about(p).get("opens", 0))

static func active(p: PlayerCard) -> bool:
	return not finished(p) and p.told

static func text(q: Array) -> String:
	var many := "" if q[1] == 1 else ("es" if q[0] == "pass" else "s")
	var line: String = WORDS[q[0]][0]
	line = line % q[1] if line.count("%") == 1 else line % [q[1], many]
	return line + (" in one match" if q[2] == "match" else "")

## What one match added to a quest. `tally` is the player's own count, `result` the score.
static func amount(q: Array, tally: Dictionary, gf: int, ga: int) -> float:
	match q[0]:
		"win": return 1.0 if gf > ga else 0.0
		"clean": return 1.0 if ga == 0 else 0.0
		_: return float(tally[q[0]])

## Progress including a match still being played, for the match screen.
static func live(p: PlayerCard, tally: Dictionary) -> float:
	var q: Array = chapter(p).quest
	var now := 0.0 if q[0] in ["win", "clean"] else amount(q, tally, 0, 0)
	return now if q[2] == "match" else p.progress + now

## Add a match. Returns what to show if the quest was completed, otherwise nothing.
static func apply(p: PlayerCard, tally: Dictionary, gf: int, ga: int) -> Dictionary:
	if not active(p):
		return {}
	var c := chapter(p)
	var got := amount(c.quest, tally, gf, ga)
	p.progress = maxf(p.progress, got) if c.quest[2] == "match" else p.progress + got
	if p.progress < c.quest[1]:
		return {}
	var out := {"id": p.id, "name": p.name, "title": c.title, "end": c.end, "reward": c.reward, "trait": ""}
	p.step += 1
	p.progress = 0.0
	p.told = false
	if finished(p):
		out["trait"] = about(p).trait
		if not out["trait"] in p.traits:
			p.traits.append(out["trait"])
	return out

## Attributes go to the player. Returns the part meant for the club: cash and fans.
static func grant(p: PlayerCard, reward: Dictionary) -> Dictionary:
	var club := {"cash": 0, "fans": 0}
	for key: String in reward:
		if club.has(key):
			club[key] += reward[key]
		elif key == "potential":
			p.potential = mini(99, p.potential + reward[key])
		else:
			assert(p.attrs.has(key), "unknown reward " + key)
			p.attrs[key] = clampf(p.attrs[key] + reward[key], 1.0, 99.0)
	p.potential = maxi(p.potential, p.overall())
	return club

static func reward_text(reward: Dictionary) -> String:
	var parts: Array[String] = []
	for key: String in reward:
		var v: int = reward[key]
		parts.append(UiKit.money(v) if key == "cash" else "%+d %s" % [v, key])
	return ",  ".join(parts)
