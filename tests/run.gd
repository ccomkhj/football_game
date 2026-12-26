extends SceneTree
## Behaviour tests. godot --headless --path . -s tests/run.gd -- <group>
## Groups: response, rules, club, story, script, human, night, radio, game. tests/run.sh runs them all in parallel.
var failed := 0

func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	failed += 0 if ok else 1

func _init() -> void:
	var group: String = OS.get_cmdline_user_args()[0]
	print(group)
	if group in ["night", "game"]:
		await process_frame ## needs a running scene
	await call("_" + group)
	quit(1 if failed > 0 else 0)

func _in_play(seed_value: int, human := true) -> MatchSim:
	var m := MatchSim.new(MakeTeam.even("H", 65), MakeTeam.even("A", 65, 100), seed_value)
	while m.phase != MatchSim.Phase.PLAY or m.owner == null or m.owner.team != 0 or m.owner.keeper:
		m.tick()
	if human:
		m.commands[0] = Command.new()
		m.controlled[0] = m.owner
	return m

func _response() -> void:
	for act: Command.Act in [Command.Act.PASS, Command.Act.THROUGH, Command.Act.LOB, Command.Act.SHOOT]:
		var m := _in_play(3)
		m.commands[0].act = act
		m.commands[0].power = 0.5
		m.commands[0].move = Vector2.RIGHT
		m.tick()
		check(m.owner == null and m.ball.vel.length() > 5.0, "%s leaves the foot on the next tick" % Command.Act.keys()[act])

	var m := _in_play(3)
	var p := m.owner
	for q in m.players:
		if q != p:
			q.pos = Vector2(-40 + q.idx, 30)
	p.vel = Vector2.ZERO
	p.pos = Vector2.ZERO
	m.commands[0].move = Vector2.DOWN
	m.tick()
	check(p.vel.y > 0.2, "a standing player starts moving on the next tick")
	for i in 20:
		m.tick()
	check(p.vel.y > 3.5, "and is near full running speed after a third of a second")
	m.commands[0].move = Vector2.UP
	var n := 0
	while p.vel.y > 0.0 and n < 60:
		m.tick()
		n += 1
	check(n <= 20, "a full reverse with the ball takes %d ticks, 20 allowed" % n)

	m = _in_play(3)
	p = m.owner
	m.owner = null
	m.ball.pos = Vector3(p.pos.x + 3.0, 0.11, p.pos.y)
	m.ball.vel = Vector3(-14, 0, 0)
	m.last_touch = m.players[2]
	m.commands[0].act = Command.Act.SHOOT
	m.commands[0].power = 0.6
	m.controlled[0] = p
	var before: int = m.stats[0].shots
	for i in 20:
		m.tick()
	check(m.stats[0].shots == before + 1, "a shot asked for before the ball arrives is taken first time")

func _rules() -> void:
	var a := MatchSim.new(MakeTeam.even("H", 65), MakeTeam.even("A", 65, 100), 11, 60.0)
	var b := MatchSim.new(MakeTeam.even("H", 65), MakeTeam.even("A", 65, 100), 11, 60.0)
	var same := true
	while a.phase != MatchSim.Phase.FULL_TIME:
		a.tick()
		b.tick()
		same = same and a.ball.pos == b.ball.pos
	check(same and b.phase == MatchSim.Phase.FULL_TIME, "the same seed plays the same match")

	var m := _in_play(5, false)
	var shot := func(at: Vector3) -> void:
		m.owner = null
		m.last_touch = m.players[9]
		m.phase = MatchSim.Phase.PLAY
		for q in m.players:
			q.pos = Vector2(-30, -20 + q.idx)
		m.ball.pos = Vector3(48, 0.5, 0)
		m.ball.vel = Ball.launch(m.ball.pos, at, 25.0)
		for i in 20:
			m.tick()
			if m.phase != MatchSim.Phase.PLAY:
				break
	shot.call(Vector3(52.5, 1.0, 2.0))
	check(m.phase == MatchSim.Phase.GOAL and m.score[0] == 1, "a ball under the bar is a goal")
	shot.call(Vector3(52.5, 4.0, 2.0))
	check(m.phase == MatchSim.Phase.RESTART and m.restart == MatchSim.Restart.GOAL_KICK and m.score[0] == 1, "a ball over the bar is a goal kick")
	shot.call(Vector3(52.5, 1.0, 3.66 + 0.06))
	check(m.score[0] == 1, "a ball against the post stays out")

	var long_goals := 0
	for i in 40:
		m = MatchSim.new(MakeTeam.even("H", 50), MakeTeam.even("A", 50, 100), i + 1)
		m.phase = MatchSim.Phase.PLAY
		for q in m.players:
			if not q.keeper:
				q.pos = Vector2(-40 + q.slot, 30)
		m.players[9].pos = Vector2(27.5, 0)
		m.ball.pos = Vector3(28.2, 0.11, 0)
		m.owner = m.players[9]
		m.last_touch = m.owner
		m.kick(m.owner, Command.Act.SHOOT, Vector2.RIGHT.rotated(0.3 * (i % 3 - 1)), 0.55)
		for t in 150:
			m.tick()
			if m.phase != MatchSim.Phase.PLAY or m.owner != null:
				break
		long_goals += m.score[0]
	check(long_goals <= 10, "keepers stop most shots from 25 m, %d of 40 went in" % long_goals)

	m = _in_play(7)
	var striker := m.players[9]
	for q in m.players:
		if q.team == 1 and not q.keeper:
			q.pos = Vector2(10, 8 + q.slot * 2)
	striker.pos = Vector2(30, 0)
	m.owner.pos = Vector2(0, 0)
	m.ball.pos = Vector3(0.6, 0.11, 0)
	m.play_to(m.owner, striker, Vector2(30, 0), false)
	for i in 180:
		m.tick()
		if m.stats[0].offsides > 0:
			break
	check(m.stats[0].offsides == 1 and m.restart_team == 1, "a pass to a player beyond the last defender is offside")

func _play(c: Club, gf: int, ga: int) -> Dictionary:
	var tallies := {}
	for id in c.lineup:
		tallies[id] = {"pass": 8, "shot": 1, "goal": 0, "assist": 0, "carry": 60.0, "tackle": 1, "save": 0, "run": 200.0}
	return {"season": c.league.season, "round": c.league.round_no, "gf": gf, "ga": ga, "tallies": tallies}

func _club() -> void:
	var c := Club.found("Test Town", "c8102e")
	check(c.sheet().cards.size() == 11, "a new club can field eleven")
	var seen := {}
	for r in League.ROUNDS:
		var busy := {}
		for f: Array in c.league.fixtures(r):
			busy[f[0]] = true
			busy[f[1]] = true
			seen["%d-%d" % f] = true
		if busy.size() != League.SIZE:
			check(false, "round %d uses every club once" % r)
	check(seen.size() == 56, "every pair meets home and away, got %d of 56" % seen.size())

	var result := _play(c, 2, 0)
	c.apply_result(result)
	var after := JSON.stringify(c.to_dict())
	check(c.apply_result(result).is_empty() and JSON.stringify(c.to_dict()) == after, "applying a match twice changes nothing")

	var path := "user://test_club.json"
	c.save(path)
	check(JSON.stringify(Club.load_from(path).to_dict()) == after, "saving and loading keeps everything")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

	var passer := Club.found("Test Town", "c8102e")
	var id := passer.lineup[6]
	var was: Dictionary = passer.player(id).attrs.duplicate()
	var busy_match := _play(passer, 0, 0)
	busy_match.tallies[id].pass = 25
	busy_match.tallies[id].tackle = 0
	passer.apply_result(busy_match)
	var now: Dictionary = passer.player(id).attrs
	check(now.passing > was.passing and now.defending == was.defending, "a player improves at what they did and nothing else")

	var poor := Club.found("Test Town", "c8102e")
	poor.cash = 0
	check(not poor.upgrade("pitch") and poor.levels.pitch == 1, "no upgrade without the money")

	for season in 25:
		while not c.league.finished():
			c.apply_result(_play(c, 1 if c.league.round_no % 3 else 3, 1))
		c.finish_season(season % 3)
	check(c.lineup.size() == 11 and c.league.season == 26, "the club can still field a team after 25 seasons, squad %d" % c.squad.size())

func _story() -> void:
	var looks := {}
	var numbers := {}
	for who in Cast.PLAYERS:
		looks[who.look] = true
		numbers[who.number] = true
		check(who.arc.size() == 3 and Cast.TRAITS.has(who.trait), "%s has three chapters and a trait" % who.name)
	check(looks.size() == 18 and numbers.size() == 18, "every founding player has their own face and number")
	var card := PlayerCard.new()
	for key in PlayerCard.ATTRS:
		card.attrs[key] = 50.0
	for who: Dictionary in Cast.PLAYERS + Cast.NEWCOMERS:
		for c: Dictionary in who.arc:
			Quests.text(c.quest)
			Quests.amount(c.quest, SimPlayer.new().tally, 0, 0)
			Quests.grant(card, c.reward)
			for option: Array in c.get("choice", []):
				Quests.grant(card, option[1])
			if c.quest[0] == "save":
				check(who.get("role", "GK") == "GK", "only keepers are asked for saves")
	check(true, "every quest and reward can be read")

	var c := Club.found("Test Town", "c8102e")
	check(Plot.next(c).id == "keys", "the story opens with the keys")
	c.see_beat("keys")
	var before := c.fans
	check(Plot.next(c).is_empty(), "the next beat waits for later in the season")
	var leo: PlayerCard = c.squad.filter(func(p: PlayerCard) -> bool: return p.story == "adeyemi")[0]
	check(leo in c.visitors(), "Leo wants to talk at the start")
	c.apply_result(_play(c, 3, 0))
	check(leo.progress == 0.0, "a quest does not count before its scene is read")
	c.see_chapter(leo.id)
	var result := _play(c, 3, 0)
	result.tallies[leo.id].goal = 1
	c.apply_result(result)
	check(leo.progress == 1.0 and leo.step == 0, "a quest adds up across matches")
	check(JSON.stringify(Club.from_dict(JSON.parse_string(JSON.stringify(c.to_dict()))).to_dict()) == JSON.stringify(c.to_dict()), "story progress survives saving")
	result = _play(c, 3, 0)
	result.tallies[leo.id].goal = 1
	var was: float = leo.attrs.shooting
	var report := c.apply_result(result)
	check(leo.step == 1 and report.quests.size() == 1 and leo.attrs.shooting >= was + 3.0, "finishing a quest gives its reward and opens the next chapter")
	c.see_chapter(leo.id, 0)
	for i in 2:
		if not leo.told:
			c.see_chapter(leo.id)
		result = _play(c, 5, 0)
		result.tallies[leo.id].goal = 5
		c.apply_result(result)
	check(leo.has("finisher") and Quests.finished(leo), "the last chapter unlocks the trait")
	check(c.fans > before, "winning brings people back")

	while not Plot.next(c).is_empty():
		var b := Plot.next(c)
		c.see_beat(b.id, 1 if b.has("choice") else -1)
	c.cash = 0
	check(not c.buy_part(), "the ground cannot be bought without money")
	c.cash = 1000000
	for i in 4:
		check(c.buy_part(), "part %d of the ground can be bought" % (i + 1))
	check(c.part_cost() == -1 and Plot.rent(c.parts_paid) == 0, "with every part bought the rent is over")
	check(c.set_focus(leo.id, "pace") and c.focus.size() == 1, "a player can be given a training focus")
	var speed: float = leo.attrs.pace
	c.lineup = c.lineup.duplicate()
	result = _play(c, 1, 0)
	c.apply_result(result)
	check(leo.attrs.pace > speed, "and gets better at it")
	check(not c.set_focus(c.squad[0].id, "juggling"), "a focus must be a real attribute")

	## A trait has to change matches, not only the menu.
	var hits := [0, 0]
	for plan in 2:
		for i in 300:
			var m := MatchSim.new(MakeTeam.even("H", 55), MakeTeam.even("A", 55, 100), i + 1)
			m.phase = MatchSim.Phase.PLAY
			for q in m.players:
				if q.idx != 9:
					q.pos = Vector2(-40 + q.slot, 30)
			var s := m.players[9]
			if plan == 1:
				s.card.traits.append("finisher")
			s.pos = Vector2(38, 0)
			m.ball.pos = Vector3(38.7, 0.11, 0)
			m.owner = s
			m.last_touch = s
			m.shoot(s, Vector3(52.5, 0.8, 2.9), 0.6, false)
			for t in 60:
				m.tick()
				if m.phase != MatchSim.Phase.PLAY:
					break
			hits[plan] += m.score[0]
	check(hits[1] > hits[0] + 15, "a cold finisher scores more from the same spot, %d against %d of 300" % [hits[1], hits[0]])

	var left := [0.0, 0.0]
	for plan in 2:
		var lost := 0.0
		var ran := 0.0
		for i in 8:
			var home := MakeTeam.even("H", 55)
			if plan == 1:
				home.cards[2].traits.append("leader")
			var m := MatchSim.new(home, MakeTeam.even("A", 55, 100), i + 1)
			var before_tick := {}
			for t in 6000:
				for q in m.team(0):
					before_tick[q.idx] = q.stamina
				m.tick()
				for q in m.team(0):
					lost += maxf(0.0, before_tick[q.idx] - q.stamina)
			for q in m.team(0):
				ran += q.tally.run
		left[plan] = lost / ran * 1000.0
	check(left[1] < left[0] * 0.9, "a captain's voice tires the eleven less, %.3f against %.3f per km" % [left[1], left[0]])

	var was_level := Settings.level
	for level in 3:
		Settings.level = level
		var total := 0.0
		for i in range(1, 8):
			for card_ in c.opponent_sheet(i).cards:
				total += card_.overall() - c.foe_level(i)
		check(absf(total / 77.0) < 1.5, "the strength shown for opponents is the real one on %s" % Settings.LEVELS[level])
	Settings.level = was_level
	var twins := 0
	for i in 300:
		var names := League.start(i, 1, "Riverside FC", "c8102e").clubs.filter(func(q: Dictionary) -> bool: return q.name.begins_with("Kingsmere"))
		twins += int(names.size() != 1)
	check(twins == 0, "division one always has exactly one Kingsmere club")

## A simple scripted person: runs at goal, passes under pressure, shoots when close, chases and tackles.
func _person(m: MatchSim) -> void:
	var c := m.commands[0]
	var p := m.controlled[0]
	c.move = Vector2.ZERO
	c.sprint = false
	if p == null or m.tick_no % 6 != 0 and c.act == Command.Act.NONE and m.phase == MatchSim.Phase.PLAY and m.owner != p:
		if p != null and m.owner != null:
			c.move = (m.ball.flat() - p.pos).limit_length(1.0)
			c.sprint = true
		return
	var goal := m.goal_of(1)
	if m.phase == MatchSim.Phase.RESTART:
		if m.restart_team == 0 and m.taker_ready():
			c.move = Vector2(m.dir[0], 0.3).normalized()
			c.act = Command.Act.PASS
			c.power = 0.3
	elif m.owner == p:
		c.move = (goal - p.pos).normalized()
		c.sprint = m.pressure(p) < 0.2
		if p.pos.distance_to(goal) < 19.0:
			c.move = Vector2(m.dir[0], 0.6 if m.tick_no % 2 else -0.6).normalized()
			c.act = Command.Act.SHOOT
			c.power = 0.55
		elif m.pressure(p) > 0.5 and m.owner_since > 0.3:
			c.act = Command.Act.PASS
			c.power = 0.3
	elif m.owner != null and m.owner.team == 1:
		var d := m.ball.flat() - p.pos
		c.move = d.limit_length(1.0)
		c.sprint = true
		if d.length() < 1.6:
			c.act = Command.Act.TACKLE
		elif d.length() > 14.0:
			c.act = Command.Act.SWITCH

func _human() -> void:
	var goals := [0, 0]
	var passes := 0
	var done := 0
	var shots := 0
	for s in 4:
		var m := MatchSim.new(MakeTeam.even("H", 55), MakeTeam.even("A", 50, 100), 40 + s, 90.0)
		m.commands[0] = Command.new()
		var n := 0
		while m.phase != MatchSim.Phase.FULL_TIME and n < 40000:
			_person(m)
			m.tick()
			n += 1
		done += 1 if m.phase == MatchSim.Phase.FULL_TIME else 0
		for t in 2:
			goals[t] += m.score[t]
		passes += m.stats[0].completed
		shots += m.stats[0].shots
	print("  a scripted person scored %d, conceded %d, completed %d passes, took %d shots in four half-length matches" % [goals[0], goals[1], passes, shots])
	check(done == 4, "every match with a human reaches full time")
	check(passes > 40, "a human can string passes together")
	check(shots >= 8, "a human can create shots")

# --- Story ----------------------------------------------------------------

## Read a scene to its end, always picking the option `pick` chooses. Returns every line shown.
func _read(c: Club, scene: Dictionary, pick: Callable) -> Array[String]:
	var play := Screenplay.new(c, scene.text)
	var lines: Array[String] = []
	while true:
		var step := play.next()
		match step.type:
			"end": break
			"ask": play.choose(pick.call(step.options.size()))
			"line", "note": lines.append(step.text)
	c.story.finish(scene.id, c)
	return lines

func _visit(c: Club, moment: String, pick: Callable, log: Array[String], lines: Array[String]) -> void:
	var scene := c.story.next(moment, c)
	while not scene.is_empty():
		log.append(scene.id)
		lines.append_array(_read(c, scene, pick))
		scene = Story.find(scene["then"]) if scene.has("then") else {}

## Play whole seasons without the matches. `score` gives [goals for, goals against] for each round.
func _career(c: Club, seasons: int, pick: Callable, score: Callable, log: Array[String], lines: Array[String]) -> void:
	for n in seasons:
		_visit(c, "club", pick, log, lines)
		while not c.league.finished():
			_visit(c, "kickoff", pick, log, lines)
			var home: bool = c.league.my_fixture()[0] == 0
			var got: Array = score.call(c)
			var foe := Story.foe(c)
			var r := _play(c, got[0], got[1])
			var report := c.apply_result(r)
			c.story.after_match(c, {"gf": got[0], "ga": got[1], "home": home, "foe": foe, "crowd": report.crowd})
			if not c.league.finished():
				_visit(c, "club", pick, log, lines)
		_visit(c, "summer", pick, log, lines)
		if "eve" in c.story.seen and not c.story.over():
			c.story.settle({"home": 2, "away": 1})
			_visit(c, "whistle", pick, log, lines)
			_visit(c, "whistle", pick, log, lines)
		c.finish_season(0)

func _script() -> void:
	## What is written.
	var ids := {}
	var set_flags := {}
	var used_flags := {}
	var facts := {}
	for s: Dictionary in Story.scenes() + SmallScenes.SCENES:
		if ids.has(s.id):
			check(false, "scene id %s is used once" % s.id)
		ids[s.id] = true
		for who: String in s.cast:
			if not Cast.PEOPLE.has(who):
				check(false, "%s has a face for %s" % [s.id, who])
		var words: Array[String] = [s.get("if", "")]
		_scan(Screenplay.parse(s.text), s, set_flags, facts, words)
		if _ends_on_a_note(Screenplay.parse(s.text)):
			check(false, "%s: nobody sees a note that slides in as the scene closes" % s.id)
		for w in " ".join(words).split(" ", false):
			used_flags[w.trim_prefix("!").split("=")[0].trim_suffix(">")] = true
		if not StoryStage.SETS.has(s["set"]):
			check(false, "%s has a place called %s" % [s.id, s["set"]])
	check(facts.size() == Facts.ALL.size(), "every fact in the notebook is found in some scene, %d of %d" % [facts.size(), Facts.ALL.size()])
	var forgotten := set_flags.keys().filter(func(f: String) -> bool: return not used_flags.has(f) and not f in Story.SHOWN)
	check(forgotten.is_empty(), "every choice comes back later %s" % str(forgotten))

	## The quickest way through: five promotions.
	var win := func(c: Club) -> Array: return [2, 0]
	for option in 3:
		var pick := func(n: int) -> int: return mini(option, n - 1)
		var c := Club.found("Test Town", "c8102e")
		var log: Array[String] = []
		var lines: Array[String] = []
		_career(c, 5, pick, win, log, lines)
		var main := log.filter(func(id: String) -> bool: return Story.act_of(id) > 0)
		var order := Story.scenes().map(func(s: Dictionary) -> String: return s.id)
		order = order.filter(func(id: String) -> bool: return id in main)
		var must := Story.scenes().filter(func(s: Dictionary) -> bool: return s.has("round"))
		check(must.all(func(s: Dictionary) -> bool: return s.id in main), "option %d: five promotions play every main scene, %d of %d%s" % [option + 1,
			must.filter(func(s: Dictionary) -> bool: return s.id in main).size(), must.size(), str(must.filter(func(s: Dictionary) -> bool: return not s.id in main).map(func(s: Dictionary) -> String: return s.id))])
		check(main == order, "in the order they are written")
		check(not lines.any(func(l: String) -> bool: return "{" in l or "}" in l), "with every name filled in")
		check(c.story.facts.size() == Facts.ALL.size(), "and the whole notebook filled")
		var path := "user://test_story_%d.json" % option
		c.save(path)
		check(JSON.stringify(Club.load_from(path).to_dict()) == JSON.stringify(c.to_dict()), "and saving keeps the story")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

	## Slower ways through.
	var first := func(_n: int) -> int: return 0
	var up_and_down := func(c: Club) -> Array:
		var win_it: bool = (c.league.season % 3) != 1
		return [3, 0] if win_it else ([1, 1] if c.league.round_no % 2 else [0, 1])
	var c := Club.found("Slow Town", "0b3d91")
	var log: Array[String] = []
	var lines: Array[String] = []
	_career(c, 12, first, up_and_down, log, lines)
	check("monday" in log, "a club that sometimes stands still or goes down still reaches the end")
	check(log.size() == c.story.seen.size(), "and no scene plays twice")
	check(log.filter(func(id: String) -> bool: return Story.act_of(id) == 0).size() >= 10, "with small scenes on the way: %d" % log.filter(func(id: String) -> bool: return Story.act_of(id) == 0).size())

	c = Club.found("Old Save", "c8102e")
	for i in 3:
		while not c.league.finished():
			c.apply_result(_play(c, 3, 0))
		c.finish_season(0)
	var d := c.to_dict()
	d.erase("story")
	c = Club.from_dict(JSON.parse_string(JSON.stringify(d)))
	log.clear()
	_career(c, 4, first, win, log, lines)
	check(log[0] == "key" and "monday" in log, "a save from before the story starts it from the beginning and can finish it")

	c = Club.found("Test Town", "c8102e")
	c.story.flags.sold_kid = "yes"
	c.squad[17].story = "new:0"
	c.story.next("club", c)
	var kid := c.squad[17].id
	c.release(kid)
	check(c.player(kid) == null and c.lineup.size() == 11, "a player who leaves is replaced")
	c.league = League.start(9, 1, c.name, c.shirt)
	check(c.opponent_sheet(League.RIVAL_AT).cards.any(func(p: PlayerCard) -> bool: return p.id == kid), "and turns up in Kingsmere's first team")

	c = Club.found("Test Town", "c8102e")
	c.set_slot(2, c.squad.filter(func(p: PlayerCard) -> bool: return p.role == "DF" and not p.id in c.lineup)[0].id)
	var picked := c.lineup.duplicate()
	c.release(c.squad.filter(func(p: PlayerCard) -> bool: return not p.id in c.lineup)[0].id)
	check(c.lineup == picked, "when somebody leaves from the bench, your eleven stays")
	c.release(picked[4])
	check(range(11).all(func(i: int) -> bool: return (c.lineup[i] == picked[i]) != (i == 4)), "and when a starter leaves, only that place changes")

	## A long save from before the story: the captain who was there has retired.
	c = Club.found("Test Town", "c8102e")
	check(c.story._who_was_there(c).name == "Samuel Okoro" and int(c.story._who_was_there(c).age) - Story.YEARS in range(5, 10), "the captain was a child on the night")
	c.release(c.squad.filter(func(p: PlayerCard) -> bool: return p.story == Story.CAPTAIN)[0].id)
	c.squad[16].story = "new:0"
	c.levels.stadium = 3
	check(c.story.next("club", c).id == "key", "you meet Wim before he talks about the stand")
	check(int(c.story.people.captain.id) != int(c.story.people.kid.id), "the captain and the academy player are two people")

	## The second plot stays out of the way of the first.
	c = Club.found("Test Town", "c8102e")
	var busy := Act1.SCENES.filter(func(s: Dictionary) -> bool: return s.has("round")).map(func(s: Dictionary) -> int: return s.round)
	var clash := Plot.BEATS.filter(func(b: Dictionary) -> bool: return b.when.get("season", 0) == 1 and b.when.round > 0 and b.when.round in busy)
	check(clash.is_empty(), "no first-season visit has a scene from both plots after the first")
	for b: Dictionary in Plot.BEATS:
		for l: Array in Plot.told(b, c).scene:
			if "{" in l[1] or not Cast.PEOPLE.has(l[0]) or not ResourceLoader.exists("res://assets/portraits/%s.png" % l[0]):
				check(false, "%s: %s can be shown" % [b.id, l])
	check(range(40).all(func(i: int) -> bool:
		c.league.season = i + 1
		return c.weather() != "night"), "nobody plays under your lights before they work")

	## Past Division 3 before the story began: the letter from Kingsmere still comes.
	c.league = League.start(9, 2, c.name, c.shirt)
	log.clear()
	_career(c, 3, first, win, log, lines)
	check("offer" in log, "the choice about the academy player is not lost: %s" % str(log.slice(0, 40)))

## True if any way through these steps ends on something shown in the corner.
func _ends_on_a_note(steps: Array) -> bool:
	for i in range(steps.size() - 1, -1, -1):
		var s: Dictionary = steps[i]
		match s.type:
			"line": return false
			"ask": return s.options.any(func(o: Dictionary) -> bool: return _ends_on_a_note(o.steps))
			"if": return _ends_on_a_note(s.steps) or _ends_on_a_note(s.other)
			"do":
				if s.words[0] in ["cash", "fans", "trust", "fact"]:
					return true
	return false

func _scan(steps: Array, scene: Dictionary, set_flags: Dictionary, facts: Dictionary, words: Array[String]) -> void:
	for s: Dictionary in steps:
		match s.type:
			"line":
				if s.text.length() > 330:
					check(false, "%s: a line fits the box: %s" % [scene.id, s.text])
				if s.who != "" and s.who != "you" and not s.who in scene.cast:
					check(false, "%s: %s speaks but is not there" % [scene.id, s.who])
				var cut: int = s.text.find(": ")
				if s.who == "" and cut > 0 and cut < 9 and not " " in s.text.left(cut):
					check(false, "%s: who is speaking? %s" % [scene.id, s.text])
			"ask":
				if s.options.size() < 2:
					check(false, "%s: a choice has at least two options" % scene.id)
				for o: Dictionary in s.options:
					_scan(o.steps, scene, set_flags, facts, words)
			"if":
				words.append(s.test)
				_scan(s.steps, scene, set_flags, facts, words)
				_scan(s.other, scene, set_flags, facts, words)
			"do":
				if s.words[0] == "flag":
					set_flags[s.words[1]] = true
				if s.words[0] == "fact":
					facts[s.words[1]] = true

## Step a view and its story by hand until `stop` says so. Returns the seconds it took.
func _run(v: MatchView, night: LastNight, stop: Callable, most: float) -> float:
	for i in int(most * 60.0):
		if stop.call():
			return i / 60.0
		v._physics_process(1.0 / 60.0)
		night._physics_process(1.0 / 60.0)
		v.angle = -1
		v.replay_done = true
	return INF

func _night() -> void:
	## The opening, played by the computer.
	var v := MatchView.new()
	v.autoplay = true
	v.skip_intro = true
	root.add_child(v)
	v.set_physics_process(false)
	v.setup(LastNight.opening_match(), 0, {"stadium": 1, "pitch": 1, "training": 1, "academy": 1}, 1.0, "night", {"packed": true})
	var night := LastNight.new(v)
	v.add_child(night)
	night.set_physics_process(false)
	check(v.sim.score == [1, 1] and int(v.sim.clock) == 64, "the last night starts at one-all with 64 minutes gone")
	var took := _run(v, night, func() -> bool: return night.dark >= 0.0, 240.0)
	check(took > 30.0 and took < 150.0, "the lights go out after %d seconds" % int(took))
	check(int(v.sim.clock) == 71 and v.paused, "in the 71st minute, and nothing moves after that")
	check(v.stadium.beams.all(func(b: Light3D) -> bool: return not b.visible), "every lamp is out")
	var got := []
	night.over.connect(func(n: Dictionary) -> void: got.append(n))
	_run(v, night, func() -> bool: return not got.is_empty(), 20.0)
	check(got.size() > 0 and got[0].keys() == Story.NIGHT.keys(), "the night is handed on with its score and the spot")
	v.free()

	## The ending, from what the opening left behind.
	var c := Club.found("Tallow Lane", "f2b705")
	c.story.night = {"home": 2, "away": 1, "x": 49.0, "y": -3.0, "flight": true}
	var m := MatchSim.new(c.sheet(), LastNight.opening_match().sheets[1], 5, 630.0)
	m.resume(71.0, [2, 1], Vector2(49.0, -3.0), 0)
	check(m.score == [2, 1] and m.half == 2 and int(m.clock) == 71, "a match can be picked up where it stopped")
	check(not m.in_box(m.ball.flat(), 1), "a free kick from inside the box comes back to the edge")
	check(m.players.all(func(p: SimPlayer) -> bool: return absf(p.pos.x) <= Pitch.HALF_L + 1.0 and absf(p.pos.y) <= Pitch.HALF_W + 1.0), "everybody starts on the pitch")
	v = MatchView.new()
	v.autoplay = true
	v.skip_intro = true
	root.add_child(v)
	v.set_physics_process(false)
	v.setup(m, 0, {"stadium": 4, "pitch": 4, "training": 1, "academy": 1}, 1.0, "night", {"packed": true})
	night = LastNight.new(v, true)
	night.last_line = Song.LAST.home
	night.switch_words = "lift"
	night.years = "twenty-seven"
	v.add_child(night)
	night.set_physics_process(false)
	check(v.paused and v.stadium.beams.all(func(b: Light3D) -> bool: return not b.visible), "it starts in the dark")
	var places := {}
	for f in v.figures:
		places[f.position.snapped(Vector3.ONE * 0.1)] = true
	check(places.size() > 18, "with everybody in their place")
	_run(v, night, func() -> bool: return night.lift < 7.0, 20.0)
	var s_key := InputEventKey.new()
	s_key.physical_keycode = KEY_S
	s_key.pressed = true
	night._unhandled_input(s_key)
	_run(v, night, func() -> bool: return v.hud.caption == "lift", 0.5)
	check(v.hud.caption == "lift", "S goes on to who lifts the switch")
	_run(v, night, func() -> bool: return not v.paused, 20.0)
	check(v.stadium.beams.any(func(b: Light3D) -> bool: return b.visible), "then somebody lifts the switch")
	took = _run(v, night, func() -> bool: return v.over, 480.0)
	check(took > 200.0 and took < 420.0, "nineteen minutes last %d seconds" % int(took))
	check(night.jumped and night.said.has("stand"), "the song gets to its last line and the stand holds")
	v.free()

func _radio() -> void:
	var words := {"us": "Riverside", "them": "Kingsmere", "colour": "red"}
	var bad := []
	var seen := {}
	for moment: String in Radio.LINES:
		for l: String in Radio.LINES[moment]:
			var said := l.format(words).format({"scorer": "Bram"})
			if "{" in said or said.length() > 150 or seen.has(l):
				bad.append(l)
			seen[l] = true
	check(bad.is_empty(), "%d radio lines are filled in, short and different: %s" % [seen.size(), bad])
	var r := Radio.new(4, words)
	var heard := {}
	for i in Radio.LINES.post.size():
		heard[r.line("post")] = true
	check(heard.size() == Radio.LINES.post.size() and r.line("post") == "", "Juno never repeats a line in one match")
	var a := Radio.new(9, words)
	var b := Radio.new(9, words)
	check(range(4).all(func(_i: int) -> bool: return a.line("kickoff") == b.line("kickoff")), "the same match gets the same words")

	## Every favour can be judged after a match, and can go either way. Matches are played until each has.
	var c := Club.found("Riverside FC", "c8102e")
	var won := {}
	var lost := {}
	for i in 16:
		if won.size() == Favours.ALL.size() and lost.size() == Favours.ALL.size():
			break
		var m := MatchSim.new(MakeTeam.even("H", 66), MakeTeam.even("A", 60, 100), i, 180.0)
		while m.phase != MatchSim.Phase.FULL_TIME:
			m.tick()
		for f: Dictionary in Favours.ALL:
			for side in 2:
				(won if Favours.did(f.id, m, side) else lost)[f.id] = true
		var cash := c.cash
		var fans := c.fans
		for f: Dictionary in Favours.ALL:
			if f.who != "kid" and f.who != "captain":
				Favours.settle(c, f, m, 0)
		check(c.cash >= cash and c.fans >= fans, "favours never cost you anything")
	check(won.size() == Favours.ALL.size() and lost.size() == Favours.ALL.size(), "every favour can be done and can be missed: %s / %s" % [
		Favours.ALL.filter(func(f: Dictionary) -> bool: return not won.has(f.id)).map(func(f: Dictionary) -> String: return f.id),
		Favours.ALL.filter(func(f: Dictionary) -> bool: return not lost.has(f.id)).map(func(f: Dictionary) -> String: return f.id)])
	check(Favours.ALL.all(func(f: Dictionary) -> bool: return Cast.PEOPLE.has(f.who) and (f.after == "" or not Story.find(f.after).is_empty())), "favours come from people you have met")

## Press the first button on a screen whose text starts with `text`.
func _press(n: Node, text: String) -> bool:
	if n is Button and n.text.begins_with(text) and not n.is_queued_for_deletion():
		n.pressed.emit()
		return true
	for c in n.get_children():
		if not c.is_queued_for_deletion() and _press(c, text):
			return true
	return false

## Play the real game, screen by screen, until `stop`. Returns what was on the way, or "stuck" at the end.
func _drive(main: Node, stop: Callable, pick: int) -> Array[String]:
	var log: Array[String] = []
	for turn in 400:
		await process_frame
		if stop.call():
			return log
		var screen: Control = null
		for n in main.ui.get_children():
			if not n.is_queued_for_deletion():
				screen = n
		if screen is StoryScreen:
			for k in 60:
				if screen.ended:
					break
				screen.reveal = 1e6
				screen._process(0.0)
				screen._next()
				if screen.list.get_child_count() > 0 and not screen.ended:
					(screen.list.get_child(0) as Button).pressed.emit()
			log.append("beat")
			screen.done.emit(screen.choice)
		elif screen is StoryScene:
			log.append(screen.scene.id)
			screen._close_card()
			var n := 0
			while not screen.over and n < 300:
				n += 1
				if screen.play.asked.is_empty():
					screen.advance()
				else:
					screen.asked_at = -1000
					screen._choose(mini(pick, screen.play.asked.size() - 1))
		elif screen is Hub:
			log.append("hub")
			screen.play_pressed.emit()
		elif main.world is MatchView and not main.world.over:
			var v: MatchView = main.world
			var night: LastNight = null
			for k in v.get_children():
				if k is LastNight:
					night = k
			log.append("match" if night == null else ("ending" if night.closing else "opening"))
			for i in 60 * 600:
				if v.over or v != main.world:
					break
				v._physics_process(1.0 / 60.0)
				v.angle = -1
				v.replay_done = true
				if night != null and not v.over and v == main.world:
					night._physics_process(1.0 / 60.0)
		elif screen != null:
			if _press(screen, "Play"):
				log.append("title")
			elif _press(screen, "New club"):
				log.append("slots")
			elif _press(screen, "Take the keys"):
				log.append("found")
			elif _press(screen, "Continue"):
				log.append("report")
			elif _press(screen, "Sign"):
				log.append("season")
			elif _press(screen, "Back"):
				log.append("credits")
	log.append("stuck")
	return log

func _game() -> void:
	var path := "user://test_game_club_1.json"
	for i in 3:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_game_club_%d.json" % (i + 1)))
	var make := func(saved: bool) -> Node:
		var main: Node = load("res://main.tscn").instantiate()
		main.folder = "user://test_game_"
		main.skip_intro = true
		if saved:
			main.save_path = path
		main.autoplay = true
		main.half_seconds = 12.0
		root.add_child(main)
		return main
	var main: Node = make.call(false)
	var log := await _drive(main, func() -> bool: return main.club != null and main.club.league.round_no >= 4, 0)
	check(log.slice(0, 7) == (["slots", "title", "opening", "found", "key", "beat", "hub"] as Array[String]), "a new game goes title, last night, new club, the key, Edith, club: %s" % [log.slice(0, 7)])
	check(not "stuck" in log and "laundry" in log and log.count("match") == 4, "and on through four matches and their scenes: %s" % [log.slice(7)])
	main.free()

	var c := Club.found("Riverside FC", "c8102e")
	var quiet: Array[String] = []
	_career(c, 4, func(_n: int) -> int: return 0, func(_c: Club) -> Array: return [3, 0], quiet, quiet)
	c.save(path)
	main = make.call(true)
	check(main.club.league.division == 1, "a saved club comes back in Division 1")
	log = await _drive(main, func() -> bool: return main.club.league.season > c.league.season and main.club.league.round_no >= 1, 0)
	check(not "stuck" in log, "the last season plays through to the next one: %s" % [log])
	check(log.count("ending") == 1 and log.find("eve") < log.find("ending") and log.find("ending") < log.find("whistle") and log.find("whistle") < log.find("monday") and log.find("monday") < log.find("season"),
		"eve, the last nineteen, the whistle, Monday, then the summer")
	check(main.club.story.over(), "and the match is finished")

	main.club.league = League.start(30, 2, main.club.name, main.club.shirt)
	main.open_hub()
	(main.ui.get_children().back() as Hub).replay.emit(true)
	await process_frame
	check(main.world is MatchView and main.world.sim.sheets[1].name == "Kingsmere", "the last nineteen can be played again from any division")
	main.world.hud.bare = false
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	main.world.paused = false
	main._unhandled_input(esc)
	var back: Array = main.ui.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Back to the club")
	check(back.size() == 1, "and left again")
	if back.size() == 1:
		back[0].pressed.emit()
		await process_frame
		check(main.ui.get_children().any(func(n: Node) -> bool: return n is Hub), "back to the club")
	main.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
