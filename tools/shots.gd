extends SceneTree
## Runs the real game in a window, saves screenshots and frame times.
## godot --path . -s tools/shots.gd -- <output folder> <scene> [facility level]
## Scenes: title, story, hub, intro, match, goal, report, season, keys, weather, night, ending, and tell:<scene id> for one scene of the main story
var out := ""
var scene := ""
var level := 1
var main: Node
var tell := ""

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	scene = args[1]
	level = int(args[2]) if args.size() > 2 else 1
	_run.call_deferred()
	## A script error ends _run early, so never wait longer than this.
	create_timer(170.0).timeout.connect(func() -> void:
		print("ERROR: gave up after 170 seconds")
		quit(1))

func _shot(tag: String) -> void:
	await process_frame
	RenderingServer.force_draw(false) ## works even when another window covers this one
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, scene, tag])

func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func _run() -> void:
	main = load("res://main.tscn").instantiate()
	main.save_path = "user://shots_%s_%d.json" % [scene, level]
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.save_path))
	main.autoplay = scene != "keys"
	main.half_seconds = 180.0
	if scene.begins_with("tell:"):
		tell = scene.trim_prefix("tell:")
		scene = "tell_" + tell
		main.save_path = "user://shots_%s_%d.json" % [scene, level]
	main.folder = "user://shots_"
	main.skip_intro = scene != "intro"
	if not scene in ["title", "night"]:
		var c := Club.found("Riverside FC", "c8102e")
		for k: String in c.levels:
			c.levels[k] = level
		c.fans = int(Facilities.CAPACITY[level - 1] * 0.8)
		c.cash = 30000
		if scene in ["hub", "season", "report", "goal", "intro"]:
			while not Plot.next(c).is_empty():
				var b := Plot.next(c)
				c.see_beat(b.id, 1 if b.has("choice") else -1)
			for p in c.visitors().slice(1):
				c.see_chapter(p.id, 0 if Quests.chapter(p).has("choice") else -1)
				p.progress = Quests.chapter(p).quest[1] * 0.6 if Quests.chapter(p).quest[2] == "total" else 0.0
		if scene == "season":
			while not c.league.finished():
				c.league.play_round(2, 1)
			c._scout()
		c.story.seen.append("key")
		if scene == "hub":
			_live(c, 7)
			while not Plot.next(c).is_empty():
				var b := Plot.next(c)
				c.see_beat(b.id, 1 if b.has("choice") else -1)
		if scene == "ending":
			_live(c, 70)
		c.save(main.save_path)
	root.add_child(main)
	await _wait(1.0)
	if tell != "":
		await _tell()
	match scene:
		"night", "ending":
			await _last_night()
		"season":
			await _shot("a")
		"title":
			await _shot("a")
			main._prologue(0)
			await _wait(0.6)
			await _shot("prologue")
			main._new_club(Story.NIGHT, 0)
			await _wait(0.6)
			await _shot("new")
			main._title_act("settings", 0)
			await _wait(0.3)
			await _shot("settings")
			main._title_act("how to play", 0)
			await _wait(0.3)
			await _shot("help")
		"story":
			await _wait(1.5)
			await _shot("edith")
			for who: String in ["vane", "slope", "priya"]:
				main._ground()
				main._play_beat(Plot.find(who))
				await _wait(1.8)
				await _shot(who)
			main._play_chapter(main.club.squad[2].id)
			await _wait(1.8)
			await _shot("okoro")
			main._scene(StoryScreen.ending(main.club.squad[2], {"title": "The round", "end": "Mrs. Adley hugged me.", "reward": {}, "trait": ""}), main.club.kit())
			await _wait(1.6)
			await _shot("smile")
			main._play_chapter(main.club.squad[2].id)
			var s: StoryScreen = main.ui.get_child(0)
			while not s.ended:
				s.reveal = 1e6
				await _wait(0.1)
				s._next()
			await _wait(0.3)
			await _shot("quest")
			main.club.squad[13].step = 1
			main._play_chapter(main.club.squad[13].id)
			s = main.ui.get_child(0)
			while s.list.get_child_count() == 0:
				s.reveal = 1e6
				await _wait(0.1)
				s._next()
			await _wait(0.5)
			await _shot("choice")
		"intro":
			main.play_match()
			for i in 5:
				await _wait(1.9)
				await _shot(str(i))
		"weather":
			for kind in Weather.KINDS:
				main.force_weather = kind
				main.play_match()
				var v: MatchView = main.world
				await _wait(2.5)
				await _shot(kind + "_wide")
				v.set_process(false)
				v.set_physics_process(false)
				v.stadium.near_side.visible = true
				v.stadium.close_up(true)
				var p: Vector3 = v.ball_mesh.position
				v.cam.position = p + Vector3(4.5, 1.5, 6.5)
				v.cam.look_at(p + Vector3(0, 1.1, 0))
				v.cam.fov = 45
				await _wait(0.3)
				await _shot(kind + "_low")
				v.cam.position = Vector3(70, 40, 78)
				v.cam.look_at(Vector3(-8, 0, -10))
				v.cam.fov = 48
				await _wait(0.2)
				await _shot(kind + "_air")
		"hub":
			for t: String in Hub.TABS:
				var hub: Hub = main.ui.get_child(0)
				hub.open_tab(t)
				await _wait(1.8)
				await _shot(t.to_lower())
		"match":
			main.play_match()
			await _wait(4.0)
			var t0 := Time.get_ticks_usec()
			var n := Engine.get_frames_drawn()
			for i in 5:
				await _wait(2.2)
				await _shot(str(i))
			print("FRAMES %.1f per second at level %d, draw calls %d" % [(Engine.get_frames_drawn() - n) * 1e6 / (Time.get_ticks_usec() - t0), level,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
			## A close look at the players.
			var v: MatchView = main.world
			v.set_process(false)
			v.set_physics_process(false)
			var p: Vector3 = v.ball_mesh.position
			v.cam.position = p + Vector3(3.5, 2.2, 7.0)
			v.cam.look_at(p + Vector3(0, 0.8, 0))
			v.cam.fov = 45
			await _wait(0.1)
			await _shot("close")
		"keys":
			await _keys()
		"goal", "report":
			main.play_match()
			await _wait(0.5)
			var v: MatchView = main.world
			while v.sim.goals.is_empty() and v.sim.phase != MatchSim.Phase.FULL_TIME:
				for i in 60:
					v.sim.tick()
					v._record()
					v._react()
					if not v.sim.goals.is_empty():
						break
				await process_frame
			await _wait(1.3)
			await _shot("celebrate")
			await _wait(3.5)
			await _shot("replay")
			if scene == "report":
				v.angle = -1
				v.hud.replaying = false
				v.replay_done = true
				while v.sim.phase != MatchSim.Phase.FULL_TIME:
					v.sim.tick()
				while main.ui.get_child_count() == 0:
					await _wait(0.2)
				await _wait(1.0)
				await _shot("a")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.save_path))
	print("DONE ", scene)
	quit()

## Go through `rounds` matches without playing them, reading every scene on the way.
func _live(c: Club, rounds: int) -> void:
	var read := func(moment: String) -> void:
		var s := c.story.next(moment, c)
		while not s.is_empty():
			var play := Screenplay.new(c, s.text)
			var step := play.next()
			while step.type != "end":
				if step.type == "ask":
					play.choose(0)
				step = play.next()
			c.story.finish(s.id, c)
			s = Story.find(s["then"]) if s.has("then") else {}
	for i in rounds:
		var tallies := {}
		for id in c.lineup:
			tallies[id] = {"pass": 8, "shot": 1, "goal": 0, "assist": 0, "carry": 60.0, "tackle": 1, "save": 0, "run": 200.0}
		read.call("kickoff")
		var home: bool = c.league.my_fixture()[0] == 0
		var foe := Story.foe(c)
		var report := c.apply_result({"season": c.league.season, "round": c.league.round_no, "gf": 2, "ga": 0, "tallies": tallies})
		c.story.after_match(c, {"gf": 2, "ga": 0, "home": home, "foe": foe, "crowd": report.crowd})
		if c.league.finished():
			read.call("summer")
			if i < rounds - 1:
				c.finish_season(0)
		read.call("club")

func _tell() -> void:
	var c: Club = main.club
	c.story.people.kid = c._new_player(RandomNumberGenerator.new(), "FW", 50.0, 17, 80).to_dict()
	c.story.next("club", c)
	c.story.last = {"gf": 2, "ga": 0, "home": true, "foe": "Saltmarsh Town", "crowd": 412}
	c.story.seen.append_array(["laundry", "roof", "pocket"])
	c.story.flags.merge({"tarp": "yes", "treasurer": "painted", "line": "home", "stand": "osei"} if level > 1 else {"line": "home"})
	if Story.act_of(tell) == 5 and tell in ["whistle", "monday"]:
		c.story.settle({"home": 2, "away": 1})
	main.tell(Story.find(tell), func() -> void: pass)
	await _wait(0.6)
	var screen: StoryScene = main.ui.get_child(main.ui.get_child_count() - 1)
	if screen.card != null:
		await _shot("card")
		screen._close_card()
	var n := 0
	while not screen.over and n < 60:
		if screen.waiting:
			screen.shown = 100000.0
			screen._process(0.0)
		if n in [0, 3, 6, 9, 14, 20, 27, 35] or not screen.play.asked.is_empty():
			screen.stage._move(1.0)
			await _shot("%02d" % n)
		n += 1
		if not screen.play.asked.is_empty():
			screen.asked_at = -1000
			screen._choose(0)
		else:
			screen._step()

## Both halves of the abandoned match, run faster than real time between the pictures.
func _last_night() -> void:
	if scene == "night":
		main._set_world(Node3D.new())
		main.play_last_night(func(_n: Dictionary) -> void: pass)
	await process_frame
	var v: MatchView = main.world
	var night: LastNight = v.get_child(v.get_child_count() - 1)
	v.set_physics_process(false)
	night.set_physics_process(false)
	var run := func(seconds: float) -> void:
		for i in int(seconds * 60.0):
			if not is_instance_valid(night) or night.is_queued_for_deletion() or v.over:
				return
			v._physics_process(1.0 / 60.0)
			night._physics_process(1.0 / 60.0)
			v.angle = -1
			v.replay_done = true
			v.hud._process(1.0 / 60.0)
	var snap := func(tag: String) -> void:
		if night.dark < 0.0:
			v._broadcast(1.0)
		for i in 3:
			await process_frame
		await _shot(tag)
	if scene == "ending":
		await snap.call("dark")
		run.call(5.0)
		await snap.call("switch")
		run.call(6.0)
		await snap.call("lights")
		while v.sim.clock < 86.6 and not v.over:
			run.call(0.5)
		await snap.call("song")
		while not v.over:
			run.call(1.0)
		await _wait(1.0)
		await _shot("after")
		print("ENDING ", main.club.story.result, " ", main.club.story.ending)
		return
	run.call(3.0)
	await snap.call("a")
	while v.sim.clock < 70.2:
		run.call(0.25)
	await snap.call("song")
	while night.dark < 0.0:
		run.call(1.0 / 60.0)
	await snap.call("dark")
	run.call(9.0)
	await snap.call("matches")
	run.call(7.0)
	await _wait(0.5)
	await _shot("later")
	print("NIGHT ", night.state() if is_instance_valid(night) else "over")

func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)

## Press real keys and check the match obeys them.
func _keys() -> void:
	main.play_match()
	var v: MatchView = main.world
	var m := v.sim
	var side := v.side
	while not (m.phase == MatchSim.Phase.RESTART and m.restart_team == side and m.taker_ready()) and m.phase != MatchSim.Phase.FULL_TIME:
		await physics_frame
	_key(KEY_S, true)
	await _wait(0.15)
	_key(KEY_S, false)
	await _wait(0.1)
	print("KEYS S takes the kick-off: ", m.phase == MatchSim.Phase.PLAY and m.stats[side].passes == 1)
	while m.owner == null or m.owner.team != side:
		await physics_frame
	var p := m.owner
	_key(KEY_UP, true)
	_key(KEY_E, true)
	await _wait(0.5)
	print("KEYS up and E run up the screen: ", p.vel.y < -4.0, " at ", snappedf(p.vel.length(), 0.1), " m/s")
	await _shot("run")
	_key(KEY_UP, false)
	_key(KEY_E, false)
	while m.owner == null or m.owner.team != side:
		await physics_frame
	var shots: int = m.stats[side].shots
	_key(KEY_D, true)
	await _wait(0.35)
	await _shot("charge")
	_key(KEY_D, false)
	await _wait(0.1)
	print("KEYS holding D charges and shoots: ", m.stats[side].shots == shots + 1)
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await _wait(0.2)
	print("KEYS Esc pauses: ", v.paused)
	await _shot("pause")
