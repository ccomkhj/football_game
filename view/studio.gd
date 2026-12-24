class_name Studio
## Portrait lighting, shared by the story portraits and the live player pictures.
static func light(parent: Node, accent := Color("ffb46b"), backing := Color.TRANSPARENT) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR if backing.a > 0.0 else Environment.BG_CLEAR_COLOR
	env.background_color = backing
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a9b8d6")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)
	for spec: Array in [[Vector3(-28, -38, 0), Color("fff0dc"), 1.5, true], [Vector3(-20, 145, 0), accent, 2.2, false], [Vector3(-10, -150, 0), Color("7fa8ff"), 1.1, false]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = spec[0]
		l.light_color = spec[1]
		l.light_energy = spec[2]
		l.shadow_enabled = spec[3]
		l.directional_shadow_max_distance = 6.0
		parent.add_child(l)
