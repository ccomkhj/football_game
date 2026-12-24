extends SceneTree
## Runs the real game in a window, saves screenshots and frame times.
## godot --path . -s tools/shots.gd -- <output folder> <scene> [facility level]
## Scenes: start, hub, match, goal, report, season, keys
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
	create_timer(45.0).timeout.connect(func() -> void:
		print("ERROR: gave up after 45 seconds")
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
	if scene != "start":
		var c := Club.found("Riverside FC", "c8102e")
		for k: String in c.levels:
			c.levels[k] = level
		c.fans = int(Facilities.CAPACITY[level - 1] * 0.8)
		c.cash = 30000
		if scene == "season":
			while not c.league.finished():
				c.league.play_round(2, 1)
			c._scout()
		c.save(main.save_path)
	root.add_child(main)
	await _wait(1.0)
	match scene:
		"start", "season":
			await _shot("a")
		"hub":
			for t: String in ["Match", "Club", "Squad", "League"]:
				var hub: Hub = main.ui.get_child(0)
				hub.tab = t
				hub.refresh()
				await _wait(0.3)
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
					if not v.sim.goals.is_empty():
						break
				await process_frame
			await _wait(1.3)
			await _shot("celebrate")
			await _wait(3.5)
			await _shot("replay")
			if scene == "report":
				v.replay_at = -1.0
				v.replay_done = true
				while v.sim.phase != MatchSim.Phase.FULL_TIME:
					v.sim.tick()
				await _wait(3.0)
				await _shot("a")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.save_path))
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
