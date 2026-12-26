extends SceneTree
## Photographs the story characters baked by tools/bake/people.py.
## godot --path . -s tools/portraits.gd -- <folder with the models> <output folder>
const PEOPLE := {"edith": ["body", "brow", "hair", "a9a6a1"], "walt": ["body", "brow", "", "a8a49c"], "vane": ["body", "brow", "hair", "46423d"], "priya": ["body", "brow", "hair", "1b120e"]}

func _init() -> void:
	_run.call_deferred()

func _load(path: String) -> Texture2D:
	var img := Image.load_from_file(path)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _run() -> void:
	var from := OS.get_cmdline_user_args()[0]
	var to := OS.get_cmdline_user_args()[1]
	for key: String in PEOPLE:
		var port := SubViewport.new()
		port.size = Vector2i(1200, 1440)
		port.own_world_3d = true
		port.transparent_bg = true
		port.msaa_3d = Viewport.MSAA_8X
		port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(port)
		Studio.light(port)
		for l: DirectionalLight3D in port.find_children("*", "DirectionalLight3D", true, false):
			l.light_energy *= 0.62
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		assert(doc.append_from_file(from + "/%s.glb" % key, state) == OK)
		var model := doc.generate_scene(state)
		port.add_child(model)
		for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			m.material_override = _material(from, key, String(m.name))
		var player: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
		player.play("pose")
		player.advance(0.1)
		var bones: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
		var head := bones.get_bone_global_pose(bones.find_bone("head")).origin
		var cam := Camera3D.new()
		port.add_child(cam)
		cam.fov = 16.5
		cam.position = Vector3(-0.35, head.y + 0.04, 2.05)
		cam.look_at(Vector3(0.0, head.y - 0.005, 0))
		cam.make_current()
		for i in 6:
			await process_frame
		RenderingServer.force_draw(false)
		var img := port.get_texture().get_image()
		img.resize(600, 720, Image.INTERPOLATE_LANCZOS)
		img.save_png("%s/%s.png" % [to, key])
		port.queue_free()
	quit()

func _material(from: String, key: String, part: String) -> Material:
	if part == "eyes":
		return Mesher.eye_material()
	if part in ["brow", "hair"]:
		var h := ShaderMaterial.new()
		h.shader = load("res://view/shaders/hair.gdshader")
		var img := Image.load_from_file("%s/%s_%s_diffuse.png" % [from, key, part])
		img.convert(Image.FORMAT_RGBA8)
		## Even out the paint, so one tint works for every hair asset.
		var sum := 0.0
		var n := 0
		for y in range(0, img.get_height(), 8):
			for x in range(0, img.get_width(), 8):
				var c := img.get_pixel(x, y)
				if c.a > 0.5:
					sum += c.get_luminance()
					n += 1
		img.adjust_bcs(minf(8.0, 0.43 / maxf(sum / maxf(n, 1), 0.01)), 1.0, 0.0)
		img.generate_mipmaps()
		h.set_shader_parameter("map", ImageTexture.create_from_image(img))
		h.set_shader_parameter("tint", Color(PEOPLE[key][3]) * (0.9 if part == "brow" else 1.0))
		return h
	var m := StandardMaterial3D.new()
	m.albedo_texture = _load(from + ("/%s_body.jpg" % key if part == "body" else "/%s_diffuse.png" % part))
	m.roughness = 0.5 if part == "body" else 0.85
	if part == "body":
		m.subsurf_scatter_enabled = true
		m.subsurf_scatter_strength = 0.15
	elif FileAccess.file_exists(from + "/%s_normal.png" % part):
		m.normal_enabled = true
		m.normal_texture = _load(from + "/%s_normal.png" % part)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED if part != "body" else BaseMaterial3D.CULL_BACK
	return m
