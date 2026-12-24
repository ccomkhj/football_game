extends SceneTree
## Behaviour tests. godot --headless --path . -s tests/run.gd -- <group>
## Groups: response, rules, club, story, human. tests/run.sh runs them all in parallel.
var failed := 0

func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	failed += 0 if ok else 1

func _init() -> void:
	var group: String = OS.get_cmdline_user_args()[0]
	print(group)
	call("_" + group)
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
	check(Plot.next(c).is_empty(), "the next beat waits for the next match")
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
