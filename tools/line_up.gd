extends SceneTree
## Shows players up close for judging models and clips.
## godot --path . -s tools/line_up.gd -- <output folder> faces|clips|kits
var out := ""

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	_run.call_deferred(a[1])

func _card(i: int) -> PlayerCard:
	var c := PlayerCard.new()
	c.id = i
	c.look = i
	c.hair = [2, 0, 0, 1, 0, 3, 0, 1, 0, 1, 0, 0, 0, 4, 0, 0, 1, 0, 3, 0][i % 20]
	c.name = "Test Player"
	c.number = i + 1
	return c

func _run(mode: String) -> void:
	var world := Node3D.new()
	root.add_child(world)
	var s := Stadium.new()
	world.add_child(s)
	s.build({"stadium": 2, "pitch": 4, "training": 1, "academy": 1}, Color("c8102e"), Color.WHITE, 0.8, "Test")
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.make_current()
	var men: Array[Footballer] = []
	var clips := ["idle", "walk", "jog", "run", "sprint", "shoot", "pass", "jump", "ready", "tackle", "slide", "down", "dive_l", "dive_r", "hold", "throw", "throw_ready", "cheer_run", "cheer_jump", "cheer_arms", "clap", "crossed", "sad"]
	var n := clips.size() if mode == "clips" else (20 if mode == "faces" else 8)
	var wide := 10 if mode == "faces" else 8
	for i in n:
		var f := Footballer.new()
		world.add_child(f)
		var k := Kit.make(Color("c8102e"), Color.WHITE, i % 8 if mode == "kits" else 0, "Mill Lane")
		f.dress(_card(i % 20), k, i == 3 and mode == "kits")
		var gap := 0.42 if mode == "faces" else 1.9
		f.position = Vector3((i % wide - (wide - 1) / 2.0) * gap, 0, -(i / wide) * (1.6 if mode == "faces" else 3.2))
		if mode == "faces":
			f.position.x += (i / wide) * 0.21
			f.position.y = (i / wide) * 0.34
		if mode == "kits" and i % 2:
			f.rotation.y = PI
		men.append(f)
	match mode:
		"faces":
			cam.position = Vector3(0.15, 1.75, 6.2)
			cam.look_at(Vector3(0.15, 1.78, 0))
			cam.fov = 17
		_:
			cam.position = Vector3(0, 3.6, 13.5) if mode == "clips" else Vector3(0, 1.4, 11)
			cam.look_at(Vector3(0, 0.9 if mode != "clips" else 0.8, -1.5 if mode == "clips" else 0.0))
			cam.fov = 40 if mode == "clips" else 36
	for i in 20:
		await process_frame
	for shot in (6 if mode == "clips" else 1):
		for i in men.size():
			if mode == "clips":
				men[i].start(clips[i], 0.0, true)
				men[i].action_w = 1.0
				var d: float = Footballer.info.clips[clips[i]].seconds
				men[i].action_t = d * shot / 5.99
			men[i]._advance(0.0001)
		await process_frame
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png("%s/%s_%d.png" % [out, mode, shot])
	quit()
