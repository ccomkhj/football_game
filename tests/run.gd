extends SceneTree
## Behaviour tests. godot --headless --path . -s tests/run.gd -- <group>
## Groups: response, rules, club. tests/run.sh runs them all in parallel.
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
