class_name League
extends RefCounted
## One season in one division: eight clubs, everyone plays everyone home and away.
const SIZE := 8
const ROUNDS := 14
const LOWEST := 5
## Average player level in divisions 1 to 5.
const LEVEL := {1: 82.0, 2: 74.0, 3: 66.0, 4: 58.0, 5: 50.0}
## Kingsmere have a team in every other division. They are always the strongest club in it, and always the last match of the season.
const RIVAL := {1: "Kingsmere", 3: "Kingsmere II", 5: "Kingsmere III"}
const RIVAL_SHIRT := "1b2f6b"
const RIVAL_AT := 6

var season := 1
var division := LOWEST
var round_no := 0 ## rounds already played
var clubs: Array[Dictionary] = [] ## index 0 is the player's club

static func start(season_no: int, div: int, club_name: String, shirt: String) -> League:
	var l := League.new()
	l.season = season_no
	l.division = div
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s/%d/%d" % [club_name, season_no, div])
	var towns := Names.TOWNS.duplicate()
	towns.erase("Kingsmere")
	l.clubs.append(_entry(club_name, shirt, 0.0))
	while l.clubs.size() < SIZE:
		if l.clubs.size() == RIVAL_AT and RIVAL.has(div):
			l.clubs.append(rival(div))
			continue
		var town: String = towns.pop_at(rng.randi() % towns.size())
		if club_name.begins_with(town):
			continue
		var rank := l.clubs.size() - 1
		if RIVAL.has(div) and rank == SIZE - 2:
			rank = RIVAL_AT - 1
		var spread := lerpf(-4.0, 4.5, rank / float(SIZE - 2))
		l.clubs.append(_entry(town + " " + Names.SUFFIX[rng.randi() % Names.SUFFIX.size()],
			Names.KITS[rng.randi() % Names.KITS.size()], LEVEL[div] + spread))
	return l

## Kingsmere's team in a division, before a ball is kicked.
static func rival(div: int) -> Dictionary:
	return _entry(RIVAL[div], RIVAL_SHIRT, LEVEL[div] + 4.5)

static func _entry(name: String, shirt: String, level: float) -> Dictionary:
	return {"name": name, "shirt": shirt, "level": level, "p": 0, "w": 0, "d": 0, "l": 0, "gf": 0, "ga": 0, "pts": 0, "form": []}

## Pairs [home, away] for a round, by the circle method.
func fixtures(r: int) -> Array:
	var ring: Array[int] = []
	for i in SIZE - 1:
		ring.append((i + r) % (SIZE - 1) + 1)
	ring.push_front(0)
	var out := []
	for i in SIZE / 2:
		var pair := [ring[i], ring[SIZE - 1 - i]]
		if r % 2 == 1: ## the return round is 7 later, so its sides swap
			pair.reverse()
		out.append(pair)
	return out

static func kit_of(c: Dictionary) -> Kit:
	var main := Color(c.shirt)
	var kind := absi(hash(c.name)) % Kit.Pattern.size() as Kit.Pattern
	return Kit.make(main, Color("f4f4f4") if main.get_luminance() < 0.45 else Color("1a2130"), kind, "")

func my_fixture() -> Array:
	for f: Array in fixtures(round_no):
		if 0 in f:
			return f
	assert(false, "every round has a match for the player's club")
	return []

func finished() -> bool:
	return round_no >= ROUNDS

## Record the player's score, play the other matches, move to the next round.
func play_round(my_goals: int, their_goals: int) -> void:
	assert(not finished())
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s/%d/%d" % [clubs[0].name, season, round_no])
	for f: Array in fixtures(round_no):
		if 0 in f:
			_record(0, f[1] if f[0] == 0 else f[0], my_goals, their_goals)
			continue
		var gap: float = (clubs[f[0]].level - clubs[f[1]].level) / 12.0
		_record(f[0], f[1], _poisson(rng, 1.3 * exp(gap * 0.6)), _poisson(rng, 1.1 * exp(-gap * 0.6)))
	round_no += 1

func _record(a: int, b: int, ga: int, gb: int) -> void:
	for side: Array in [[a, ga, gb], [b, gb, ga]]:
		var c := clubs[side[0]]
		var kind := "w" if side[1] > side[2] else ("d" if side[1] == side[2] else "l")
		c.p += 1
		c[kind] += 1
		c.gf += side[1]
		c.ga += side[2]
		c.pts += {"w": 3, "d": 1, "l": 0}[kind]
		c.form.append(kind.to_upper())
		if c.form.size() > 5:
			c.form.pop_front()

static func _poisson(rng: RandomNumberGenerator, mean: float) -> int:
	var limit := exp(-mean)
	var k := 0
	var prod := rng.randf()
	while prod > limit:
		k += 1
		prod *= rng.randf()
	return k

func table() -> Array[Dictionary]:
	var rows := clubs.duplicate()
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.pts != b.pts: return a.pts > b.pts
		if a.gf - a.ga != b.gf - b.ga: return a.gf - a.ga > b.gf - b.ga
		if a.gf != b.gf: return a.gf > b.gf
		return a.name < b.name)
	return rows

func position() -> int:
	return table().find(clubs[0]) + 1

func next_division() -> int:
	var at := position()
	if at <= 2:
		return maxi(1, division - 1)
	if at >= SIZE - 1:
		return mini(LOWEST, division + 1)
	return division

func to_dict() -> Dictionary:
	return {"season": season, "division": division, "round_no": round_no, "clubs": clubs}

static func from_dict(d: Dictionary) -> League:
	var l := League.new()
	l.season = int(d.season)
	l.division = int(d.division)
	l.round_no = int(d.round_no)
	for c: Dictionary in d.clubs:
		for key: String in ["p", "w", "d", "l", "gf", "ga", "pts"]:
			c[key] = int(c[key])
		l.clubs.append(c)
	return l
