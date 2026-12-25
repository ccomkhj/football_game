class_name Club
extends RefCounted
## Everything that lasts between matches. All changes go through the methods here.
const SAVE_VERSION := 1
const TICKET := 11
const SQUAD_SHAPE := {"GK": 2, "DF": 6, "MF": 5, "FW": 5}

var name := ""
var shirt := "c8102e"
var cash := 15000
var fans := 450
var levels := {"stadium": 1, "pitch": 1, "training": 1, "academy": 1}
var squad: Array[PlayerCard] = []
var lineup: Array[int] = [] ## player ids by formation slot
var league: League
var prospects: Array[PlayerCard] = [] ## waiting for a choice at the end of a season
var next_id := 1
var history: Array[Dictionary] = []
var story := Story.new()

static func found(club_name: String, shirt_hex: String) -> Club:
	assert(club_name.strip_edges() != "")
	var c := Club.new()
	c.name = club_name.strip_edges()
	c.shirt = shirt_hex
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(c.name)
	for role: String in SQUAD_SHAPE:
		for i in SQUAD_SHAPE[role]:
			c.squad.append(c._new_player(rng, role, rng.randf_range(44.0, 52.0), rng.randi_range(18, 31), rng.randi_range(54, 72)))
	c.league = League.start(1, League.LOWEST, c.name, c.shirt)
	## One of the outfield players was a ball boy on the night the lights went out, so somebody has to be old enough.
	c.squad[4].age = 29
	c.pick_best()
	if not c.squad[4].id in c.lineup:
		c.set_slot(2, c.squad[4].id)
	return c

func _new_player(rng: RandomNumberGenerator, role: String, level: float, age: int, potential: int) -> PlayerCard:
	var p := PlayerCard.new()
	p.id = next_id
	next_id += 1
	p.name = Names.person(rng)
	p.age = age
	p.role = role
	p.skin = rng.randi() % 5
	p.hair = rng.randi() % 5
	fill_attrs(p, rng, level)
	p.potential = maxi(potential, p.overall())
	var used := squad.map(func(q: PlayerCard) -> int: return q.number)
	while p.number in used:
		p.number += 1
	return p

static func fill_attrs(p: PlayerCard, rng: RandomNumberGenerator, level: float) -> void:
	for key in PlayerCard.ATTRS:
		var matters: bool = PlayerCard.WEIGHTS[p.role].has(key)
		p.attrs[key] = clampf(level + rng.randf_range(-6.0, 6.0) - (0.0 if matters else 12.0), 5.0, 99.0)
	p.attrs.keeping = clampf(level + rng.randf_range(-3.0, 3.0), 5.0, 99.0) if p.role == "GK" else 8.0

func player(id: int) -> PlayerCard:
	for p in squad:
		if p.id == id:
			return p
	return null

# --- Line-up ------------------------------------------------------------

func pick_best() -> void:
	var pool := squad.duplicate()
	pool.sort_custom(func(a: PlayerCard, b: PlayerCard) -> bool: return a.overall() > b.overall())
	lineup.clear()
	for slot: Array in TeamSheet.FORMATION:
		for p: PlayerCard in pool:
			if p.role == slot[0]:
				lineup.append(p.id)
				pool.erase(p)
				break
	assert(lineup.size() == 11, "the squad must cover every slot")

## Put a player in a slot. If they already start, the two swap.
func set_slot(slot: int, id: int) -> bool:
	var p := player(id)
	if p == null or p.role != TeamSheet.FORMATION[slot][0]:
		return false
	var old := lineup.find(id)
	if old >= 0:
		lineup[old] = lineup[slot]
	lineup[slot] = id
	return true

func sheet() -> TeamSheet:
	var s := TeamSheet.new()
	s.name = name
	s.shirt = Color(shirt)
	s.shorts = Color.WHITE if s.shirt.get_luminance() < 0.6 else Color("20242c")
	for id in lineup:
		s.cards.append(player(id))
	return s

## What the story has done to your ground. Goes to Stadium.build.
func look(at_night := false) -> Dictionary:
	var names := {"osei": "The Osei Stand", "eight": "The Eight Hundred", "both": "The Osei and Rook Stand"}
	return {"night": at_night, "lamps": story.over(), "goose": true, "stand_name": names.get(story.flags.get("stand", ""), ""),
		"board": [story.night.home, story.night.away, 71] if not story.over() else [story.ending.home, story.ending.away, 90]}

func rating() -> int:
	var total := 0
	for id in lineup:
		total += player(id).overall()
	return roundi(total / 11.0)

func opponent_sheet(index: int) -> TeamSheet:
	return _sheet_of(league.clubs[index], league.division)

func _sheet_of(c: Dictionary, division: int) -> TeamSheet:
	var s := TeamSheet.new()
	s.name = c.name
	s.shirt = Color(c.shirt)
	if _too_close(s.shirt, Color(shirt)):
		s.shirt = Color("f4f4f4") if Color(shirt).get_luminance() < 0.5 else Color("1c2a4a")
	s.shorts = Color("20242c") if s.shirt.get_luminance() > 0.5 else Color.WHITE
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s/%d" % [c.name, league.season])
	for i in 11:
		var p := PlayerCard.new()
		p.id = -1 - i
		p.name = Names.person(rng)
		p.number = i + 1
		p.role = TeamSheet.FORMATION[i][0]
		p.skin = rng.randi() % 5
		p.hair = rng.randi() % 5
		fill_attrs(p, rng, c.level)
		s.cards.append(p)
	_add_old_friend(s, division)
	return s

## Kingsmere's first team, for the last nineteen minutes. You can play them again from any division.
func rival_sheet() -> TeamSheet:
	return _sheet_of(League.rival(1), 1)

## If you let your first academy player go to Kingsmere, that is who you meet there: the same person, a little better every season.
func _add_old_friend(s: TeamSheet, division: int) -> void:
	if not story.flags.has("sold_kid") or s.name != League.RIVAL[1] or division != 1:
		return
	var kid := story.card("kid")
	for i in range(10, -1, -1):
		if s.cards[i].role == kid.role:
			kid.number = s.cards[i].number
			kid.attrs = s.cards[i].attrs
			s.cards[i] = kid
			return

## A player leaves the club. The academy covers the gap if the squad would be short. The rest of your eleven stays as you picked it.
func release(id: int) -> void:
	var gone := player(id)
	squad.erase(gone)
	if squad.filter(func(q: PlayerCard) -> bool: return q.role == gone.role).size() < SQUAD_SHAPE[gone.role]:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%s/release/%d" % [name, id])
		squad.append(_new_player(rng, gone.role, 40.0 + levels.academy * 4.0, 18, Facilities.potential_floor(levels.academy)))
	var slot := lineup.find(id)
	if slot < 0:
		return
	var spare := squad.filter(func(q: PlayerCard) -> bool: return q.role == gone.role and not q.id in lineup)
	spare.sort_custom(func(a: PlayerCard, b: PlayerCard) -> bool: return a.overall() > b.overall())
	lineup[slot] = spare[0].id

static func _too_close(a: Color, b: Color) -> bool:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length() < 0.55

# --- Money --------------------------------------------------------------

func upgrade_cost(kind: String) -> int:
	var level: int = levels[kind]
	return -1 if level >= Facilities.MAX_LEVEL else Facilities.INFO[kind].cost[level - 1]

func upgrade(kind: String) -> bool:
	var cost := upgrade_cost(kind)
	if cost < 0 or cost > cash:
		return false
	cash -= cost
	levels[kind] += 1
	return true

func attendance() -> int:
	var form: Array = league.clubs[0].form
	var mood := 0.85 + 0.06 * form.count("W") - 0.04 * form.count("L")
	return mini(Facilities.CAPACITY[levels.stadium - 1], int(fans * mood))

func wages() -> int:
	var total := 0.0
	for p in squad:
		total += pow(p.overall() / 10.0, 2.6)
	return int(total * 3.0)

# --- After a match ------------------------------------------------------

## Apply one finished match. `result` names its season and round, so applying it twice does nothing.
func apply_result(result: Dictionary) -> Dictionary:
	if result.season != league.season or result.round != league.round_no or league.finished():
		return {}
	var home: bool = league.my_fixture()[0] == 0
	var report := {"gate": 0, "prize": 0, "wages": wages(), "crowd": 0, "fans": fans, "growth": []}
	if home:
		report.crowd = attendance()
		report.gate = report.crowd * TICKET
	var tier := 1.0 + 0.8 * (League.LOWEST - league.division)
	var won: bool = result.gf > result.ga
	var drew: bool = result.gf == result.ga
	report.prize = int((6500 if won else (3000 if drew else 1500)) * tier)
	cash += report.gate + report.prize - report.wages
	fans = maxi(200, int(fans * (1.07 if won else (1.015 if drew else 0.985))) + mini(result.gf, 5) * 8)
	report.fans = fans - report.fans
	for id in lineup:
		report.growth.append_array(_grow(player(id), result.tallies[id]))
	report.growth.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.gain > b.gain)
	league.play_round(result.gf, result.ga)
	if league.finished():
		_scout()
	return report

## What a player did in the match decides which attributes grow.
func _grow(p: PlayerCard, t: Dictionary) -> Array:
	var earned := {
		"passing": t.pass * 0.07 + t.assist * 0.3,
		"shooting": t.shot * 0.13 + t.goal * 0.4,
		"dribbling": t.carry / 260.0,
		"defending": t.tackle * 0.22,
		"keeping": t.save * 0.16,
		"pace": t.run / 1400.0,
		"physical": 0.08,
	}
	var youth := 1.4 if p.age <= 20 else (1.0 if p.age <= 27 else (0.5 if p.age <= 30 else 0.15))
	var room := clampf((p.potential - p.overall()) / 12.0, 0.04, 1.0)
	var out := []
	for key: String in earned:
		if key == "keeping" and p.role != "GK":
			continue
		var gain := minf(1.6, earned[key] * youth * room * Facilities.growth(levels.training))
		gain = minf(gain, 99.0 - p.attrs[key])
		p.attrs[key] += gain
		if gain >= 0.05:
			out.append({"id": p.id, "name": p.name, "attr": key, "gain": gain, "now": p.attrs[key]})
	return out

# --- Between seasons ----------------------------------------------------

func _scout() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s/youth/%d" % [name, league.season])
	var roles := ["DF", "MF", "FW", "GK", "MF", "FW", "DF"]
	prospects.clear()
	for i in 3:
		var role: String = roles[rng.randi() % roles.size()]
		var top := Facilities.potential_floor(levels.academy) + rng.randi_range(0, 14)
		var level: float = 40.0 + levels.academy * 3.5 + rng.randf_range(-3.0, 3.0)
		var p := _new_player(rng, role, level, rng.randi_range(16, 18), top)
		p.homegrown = true
		prospects.append(p)

## Sign one prospect and start the next season.
func finish_season(chosen: int) -> Dictionary:
	assert(league.finished() and prospects.size() == 3)
	var old := league
	var summary := {"season": old.season, "division": old.division, "position": old.position(),
		"next": old.next_division(), "signed": prospects[chosen].name, "retired": []}
	_sign(prospects[chosen])
	prospects.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s/summer/%d" % [name, old.season])
	for p: PlayerCard in squad.duplicate():
		p.age += 1
		if p.age >= 31:
			p.attrs.pace = maxf(5.0, p.attrs.pace - rng.randf_range(0.5, 2.0))
		if p.age >= 35:
			squad.erase(p)
			summary.retired.append(p.name)
			var peers := squad.filter(func(q: PlayerCard) -> bool: return q.role == p.role).size()
			if peers < SQUAD_SHAPE[p.role]:
				var kid := _new_player(rng, p.role, 40.0 + levels.academy * 4.0, 18, Facilities.potential_floor(levels.academy))
				kid.homegrown = true
				squad.append(kid)
	history.append({"season": old.season, "division": old.division, "position": old.position()})
	cash += {1: 30000, 2: 18000, 3: 9000}.get(old.position(), 0) * (1 + League.LOWEST - old.division)
	league = League.start(old.season + 1, summary.next, name, shirt)
	pick_best()
	return summary

func _sign(p: PlayerCard) -> void:
	var used := squad.map(func(q: PlayerCard) -> int: return q.number)
	p.number = 1
	while p.number in used:
		p.number += 1
	squad.append(p)

# --- Saving -------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"version": SAVE_VERSION, "story": story.to_dict(), "name": name, "shirt": shirt, "cash": cash, "fans": fans, "levels": levels.duplicate(),
		"squad": squad.map(func(p: PlayerCard) -> Dictionary: return p.to_dict()),
		"prospects": prospects.map(func(p: PlayerCard) -> Dictionary: return p.to_dict()),
		"lineup": lineup.duplicate(), "league": league.to_dict(), "next_id": next_id, "history": history}

static func from_dict(d: Dictionary) -> Club:
	assert(int(d.version) == SAVE_VERSION, "save file is from another version")
	var c := Club.new()
	c.name = d.name
	c.shirt = d.shirt
	c.cash = int(d.cash)
	c.fans = int(d.fans)
	c.next_id = int(d.next_id)
	for key: String in c.levels:
		c.levels[key] = int(d.levels[key])
	for p: Dictionary in d.squad:
		c.squad.append(PlayerCard.from_dict(p))
	for p: Dictionary in d.prospects:
		c.prospects.append(PlayerCard.from_dict(p))
	for id: float in d.lineup:
		c.lineup.append(int(id))
	c.league = League.from_dict(d.league)
	for h: Dictionary in d.history:
		c.history.append({"season": int(h.season), "division": int(h.division), "position": int(h.position)})
	c.story = Story.from_dict(d.get("story", {}))
	return c

func save(path := "user://club.json") -> void:
	## Write beside the save, then swap, so a crash cannot leave half a file.
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	assert(f != null, "cannot write the save file")
	f.store_string(JSON.stringify(to_dict()))
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path))

static func load_from(path := "user://club.json") -> Club:
	if not FileAccess.file_exists(path):
		return null
	return from_dict(JSON.parse_string(FileAccess.get_file_as_string(path)))
