extends SceneTree
## Runs the real game in a window, saves screenshots and frame times.
## godot --path . -s tools/shots.gd -- <output folder> <scene> [facility level]
## Scenes: title, story, hub, intro, match, goal, report, season, keys, weather
var out := ""
var scene := ""
var level := 1
var main: Node

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	scene = args[1]
	level = int(args[2]) if args.size() > 2 else 1
	_run.call_deferred()
	## A script error ends _run early, so never wait longer than this.
	create_timer(90.0).timeout.connect(func() -> void:
		print("ERROR: gave up after 90 seconds")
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
	main.folder = "user://shots_"
	main.skip_intro = scene != "intro"
	if scene != "title":
		var c := Club.found("Riverside FC", "c8102e")
		for k: String in c.levels:
			c.levels[k] = level
		c.fans = int(Facilities.CAPACITY[level - 1] * 0.8)
		c.cash = 30000
		if scene in ["hub", "season", "report", "goal", "intro"]:
			while not Plot.next(c).is_empty():
				c.see_beat(Plot.next(c).id)
			for p in c.visitors().slice(1):
				c.see_chapter(p.id, 0 if Quests.chapter(p).has("choice") else -1)
				p.progress = Quests.chapter(p).quest[1] * 0.6 if Quests.chapter(p).quest[2] == "total" else 0.0
		if scene == "season":
			while not c.league.finished():
				c.league.play_round(2, 1)
			c._scout()
		c.save(main.save_path)
	root.add_child(main)
	await _wait(1.0)
	match scene:
		"season":
			await _shot("a")
		"title":
			await _shot("a")
			main._new_club(0)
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
			for who: String in ["vane", "walt", "priya"]:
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
