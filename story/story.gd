class_name Story
extends RefCounted
## What has happened in the town so far, and which scene comes next. Lives inside the club and is saved with it.
## The story reads results. It never changes them: nothing here reaches a match.

const NIGHT := {"home": 1, "away": 1, "x": -31.0, "y": 6.0, "flight": true} ## the abandoned match, if you skip it
const YEARS := 23 ## since the lights went out, when the first season starts
const REST := 2 ## matches between two small scenes
## Flags that nothing in the script reads, because you see them in the ground or in the match instead.
const SHOWN := ["goose", "stand", "switch", "line"]

const CAPTAIN := "okoro" ## in Cast.PLAYERS

var seen: Array[String] = []
var flags := {}
var trust := {"wim": 0, "comfort": 0, "juno": 0, "town": 0}
var facts: Array[String] = []
var people := {} ## captain and kid, as PlayerCard dictionaries, so they can speak after they retire
var night := NIGHT.duplicate()
var reached := League.LOWEST ## best division so far
var last := {} ## the most recent result: gf, ga, home, foe, crowd, division
var result := "" ## how the last nineteen ended: won, drew, lost
var ending := {} ## and the score: home, away
var small_at := -9 ## match number of the last small scene

# --- Which scene next ----------------------------------------------------

static func scenes() -> Array:
	return Act1.SCENES + Act2.SCENES + Act3.SCENES + Act4.SCENES + Act5.SCENES

static func find(id: String) -> Dictionary:
	for s: Dictionary in scenes() + SmallScenes.SCENES:
		if s.id == id:
			return s
	return {}

static func act_of(id: String) -> int:
	var i := 0
	for act: Array in [Act1.SCENES, Act2.SCENES, Act3.SCENES, Act4.SCENES, Act5.SCENES]:
		i += 1
		for s: Dictionary in act:
			if s.id == id:
				return i
	return 0

## The scene to play now, or {}. `moment` is "club" (you walk in), "kickoff" (before a match) or "summer" (season over).
func next(moment: String, club: Club) -> Dictionary:
	_bind(club)
	if moment == "club":
		var now := urgent(club)
		if not now.is_empty():
			return now
	for s: Dictionary in scenes():
		if s.id in seen:
			continue
		if _moment(s) == moment and _due(s, club):
			return s
		## The main scenes come strictly in order. The others wait for their moment or pass by.
		if s.has("round"):
			break
	if moment != "club" or matches(club) - small_at < REST or matches(club) < 3:
		return {}
	for s: Dictionary in SmallScenes.SCENES:
		if not s.has("now") and not s.id in seen and holds(s["if"], club):
			return s
	return {}

## A scene that answers something you have just done, such as building a stand.
func urgent(club: Club) -> Dictionary:
	if not "key" in seen: ## you have not met anybody yet
		return {}
	for s: Dictionary in SmallScenes.SCENES:
		if s.has("now") and not s.id in seen and holds(s["if"], club):
			return s
	return {}

## True once the club has climbed past the division this scene belongs to. The main scenes are never skipped: they play at the next
## visit. Others can play late too, if they say when with `late`.
func _late(s: Dictionary) -> bool:
	return (s.has("round") or s.has("late")) and reached < League.LOWEST + 1 - act_of(s.id)

func _moment(s: Dictionary) -> String:
	return "club" if _late(s) else s.get("moment", "club")

func _due(s: Dictionary, club: Club) -> bool:
	var act := act_of(s.id)
	if act > 1 and not ENDS[act - 2] in seen:
		return false
	if _late(s):
		return holds(s.get("late", ""), club)
	return club.league.division == League.LOWEST + 1 - act and club.league.round_no >= s.get("round", 0) and holds(s.get("if", ""), club)

## The last scene of each act. The next act opens once it has played.
const ENDS := ["up_one", "paid", "ask_me", "one_more", "monday"]

static func matches(club: Club) -> int:
	return (club.league.season - 1) * League.ROUNDS + club.league.round_no

func act() -> int:
	for i in range(5, 1, -1):
		if ENDS[i - 2] in seen:
			return i
	return 1

## The last nineteen minutes are over. `score` has home and away goals for the whole match.
func settle(score: Dictionary) -> void:
	ending = score
	result = "won" if score.home > score.away else ("lost" if score.home < score.away else "drew")

func over() -> bool:
	return result != ""

func finish(id: String, club: Club) -> void:
	if not id in seen:
		seen.append(id)
	if act_of(id) == 0:
		small_at = matches(club)

# --- What a scene can ask ------------------------------------------------

## Tests joined by spaces must all hold. `!` in front turns one round.
func holds(tests: String, club: Club) -> bool:
	for t in tests.split(" ", false):
		var want := not t.begins_with("!")
		if _one(t.trim_prefix("!"), club) != want:
			return false
	return true

func _one(t: String, club: Club) -> bool:
	for op: String in [">=", "="]:
		if op in t:
			var part := t.split(op)
			var have: Variant = _value(part[0], club)
			if op == ">=":
				return int(have) >= int(part[1])
			return str(have) == part[1]
	match t:
		"won": return not last.is_empty() and last.gf > last.ga
		"drew": return not last.is_empty() and last.gf == last.ga
		"lost": return not last.is_empty() and last.gf < last.ga
		"was_home": return last.get("home", false)
		"home": return not club.league.finished() and club.league.my_fixture()[0] == 0
		"finished": return club.league.finished()
		"up": return club.league.finished() and club.league.next_division() < club.league.division
		"kingsmere_next": return not club.league.finished() and foe(club).begins_with("Kingsmere")
		"kingsmere_last": return str(last.get("foe", "")).begins_with("Kingsmere")
		"captain_plays": return people.has("captain") and club.player(int(people.captain.id)) != null
		"kid_here": return people.has("kid") and club.player(int(people.kid.id)) != null
		"relegated": return not club.history.is_empty() and int(club.history.back().division) < club.league.division
		"champions": return club.history.any(func(h: Dictionary) -> bool: return int(h.division) == 1 and int(h.position) == 1)
		"over": return over()
		"flight": return night.flight
	if t.begins_with("seen:"):
		return t.trim_prefix("seen:") in seen
	return str(flags.get(t, "")) != ""

func _value(key: String, club: Club) -> Variant:
	if club.levels.has(key):
		return club.levels[key]
	if trust.has(key):
		return trust[key]
	match key:
		"gf", "ga": return last.get(key, 0)
		"lead": return last.get("gf", 0) - last.get("ga", 0)
		"behind": return last.get("ga", 0) - last.get("gf", 0)
		"division": return club.league.division
		"season": return club.league.season
		"round": return club.league.round_no
		"position": return club.league.position()
		"losing": return _streak(club, "L")
		"winning": return _streak(club, "W")
		"stay": return _stay(club)
		"result": return result
	return flags.get(key, "")

static func _streak(club: Club, kind: String) -> int:
	var form: Array = club.league.clubs[0].form.duplicate()
	var n := 0
	while not form.is_empty() and form.pop_back() == kind:
		n += 1
	return n

## Seasons in a row in this division, counting this one.
static func _stay(club: Club) -> int:
	var n := 1
	for i in range(club.history.size() - 1, -1, -1):
		if int(club.history[i].division) != club.league.division:
			break
		n += 1
	return n

static func foe(club: Club) -> String:
	var f := club.league.my_fixture()
	return club.league.clubs[f[1] if f[0] == 0 else f[0]].name

# --- What a scene can do -------------------------------------------------

## Do one effect. Returns a short note for the screen, or "".
func apply(words: Array, club: Club) -> String:
	match words[0]:
		"cash":
			club.cash = maxi(0, club.cash + int(words[1]))
			return "%s%s" % ["+" if int(words[1]) > 0 else "", UiKit.money(int(words[1]))]
		"fans":
			club.fans = maxi(200, club.fans + int(words[1]))
			return "%+d fans" % int(words[1])
		"trust":
			trust[words[1]] = clampi(trust[words[1]] + int(words[2]), -1, 9)
			var who: String = "The town" if words[1] == "town" else str(Cast.PEOPLE[words[1]].name).split(" ")[0]
			return "%s %s" % [who, "will remember that kindly" if int(words[2]) > 0 else "will remember that"]
		"flag":
			flags[words[1]] = words[2]
		"fact":
			if not words[1] in facts:
				facts.append(words[1])
				return "New in the notebook: " + Facts.ALL[words[1]].title
		"sell_kid":
			club.release(int(people.kid.id))
		_:
			assert(false, "no effect called " + str(words[0]))
	return ""

func after_match(club: Club, info: Dictionary) -> void:
	last = info
	reached = mini(reached, club.league.division)

## Give the captain and the first academy player their names.
func _bind(club: Club) -> void:
	reached = mini(reached, club.league.division)
	if not people.has("captain"):
		people.captain = _who_was_there(club).to_dict()
	if not people.has("kid"):
		for p in club.squad:
			if p.homegrown and p.story.begins_with("new:") and p.id != int(people.captain.id):
				people.kid = p.to_dict()
				break

## Your captain was a ball boy on the night. In a save so old that he has retired, the oldest outfield player takes his place.
func _who_was_there(club: Club) -> PlayerCard:
	var best: PlayerCard
	for p in club.squad:
		if p.story == CAPTAIN:
			return p
		if p.role != "GK" and (best == null or p.age > best.age):
			best = p
	return best

func card(who: String) -> PlayerCard:
	return PlayerCard.from_dict(people[who])

func name_of(who: String) -> String:
	return people[who].name if people.has(who) else Cast.PEOPLE[who].name

func fill_in(text: String, club: Club) -> String:
	var years := YEARS + club.league.season - 1
	var words := {"club": club.name, "years": spell(years), "Years": spell(years).left(1).to_upper() + spell(years).substr(1), "score": "%d-%d" % [night.home, night.away],
		"home_goals": str(night.home), "away_goals": str(night.away), "crowd": UiKit.commas(last.get("crowd", 0)),
		"foe": last.get("foe", ""), "gf": str(last.get("gf", 0)), "ga": str(last.get("ga", 0)), "fans": UiKit.commas(club.fans)}
	for who: String in ["captain", "kid"]:
		if people.has(who):
			words[who] = str(people[who].name).split(" ")[0]
			words[who + "_full"] = people[who].name
	words.captain_then = spell(clampi(int(people.captain.age) - YEARS, 5, 9)) if people.has("captain") else "six"
	words.score_end = "%d-%d" % [ending.home, ending.away] if not ending.is_empty() else words.score
	if not club.league.finished():
		words.next_foe = foe(club)
	if flags.has("line"):
		words.line = Song.LAST[flags.line]
	return text.format(words)

static func spell(n: int) -> String:
	const TEENS := ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen",
		"fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
	const TENS := ["", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"]
	if n < 20:
		return TEENS[n]
	if n > 99:
		return str(n)
	return TENS[n / 10] + ("-" + TEENS[n % 10] if n % 10 > 0 else "")

# --- Saving --------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"seen": seen.duplicate(), "flags": flags.duplicate(), "trust": trust.duplicate(), "facts": facts.duplicate(), "people": people.duplicate(true),
		"night": night.duplicate(), "reached": reached, "last": last.duplicate(), "result": result, "ending": ending.duplicate(), "small_at": small_at}

## Saves from before the story existed have no entry, and start it from the first scene.
static func from_dict(d: Dictionary) -> Story:
	var s := Story.new()
	if d.is_empty():
		return s
	s.seen.assign(d.seen)
	s.facts.assign(d.facts)
	s.flags = d.flags
	for who: String in s.trust:
		s.trust[who] = int(d.trust.get(who, 0))
	for who: String in d.people:
		s.people[who] = PlayerCard.from_dict(d.people[who]).to_dict()
	s.night = {"home": int(d.night.home), "away": int(d.night.away), "x": float(d.night.x), "y": float(d.night.y), "flight": d.night.flight}
	s.reached = int(d.reached)
	s.last = d.last
	for key: String in ["gf", "ga", "crowd", "division"]:
		if s.last.has(key):
			s.last[key] = int(s.last[key])
	s.result = d.result
	for key: String in d.ending:
		s.ending[key] = int(d.ending[key])
	s.small_at = int(d.small_at)
	return s
