class_name Stadium
extends Node3D
## The ground, built from the club's facility levels. Upgrades change what you see here.
const STEP := 0.78 ## depth of one row
const RISE := 0.42

## Rows for each side at each stadium level: far, ends, near, the upper tier, which sides have a roof, corners.
const PLAN: Array[Dictionary] = [
	{"far": 7, "ends": 0, "near": 0, "upper": 0, "roof": ["far"], "far_len": 34.0, "corners": false},
	{"far": 12, "ends": 5, "near": 3, "upper": 0, "roof": ["far"], "far_len": 76.0, "corners": false},
	{"far": 18, "ends": 13, "near": 12, "upper": 0, "roof": ["far"], "far_len": 104.0, "corners": false},
	{"far": 24, "ends": 21, "near": 20, "upper": 0, "roof": ["far", "ends", "near"], "far_len": 108.0, "corners": true},
	{"far": 24, "ends": 24, "near": 22, "upper": 18, "roof": ["far", "ends", "near"], "far_len": 108.0, "corners": true},
]
const SPONSORS: Array[String] = ["MILL LANE BAKERY", "HARBOUR CYCLES", "OUR TOWN, OUR CLUB", "KESTREL COFFEE", "ROOF RADIO", "TIDEWATER INN"]

var near_side := Node3D.new() ## hidden while the main camera looks over it
var crowd_mat: ShaderMaterial
var seats: Array[Transform3D] = []
var near_seats: Array[Transform3D] = []
var concrete := Mesher.paint(Color("7f8583"), 0.95)
var steel := Mesher.paint(Color("2f373d"), 0.45)
var roof_mat := Mesher.paint(Color("aab2b5"), 0.55)
var seat_mat: StandardMaterial3D
var club_mat: StandardMaterial3D
var dice := RandomNumberGenerator.new()
var look: Dictionary
var kind := "afternoon"
var grass_mat: ShaderMaterial
var shells := Node3D.new()
var falling: GPUParticles3D
var confetti: Array[GPUParticles3D] = []
var env: Environment
var net_mats: Array[ShaderMaterial] = []

## What the story has done to the ground. Every key of `town` may be left out.
var lamps := true ## the floodlights work
var board: Array = [] ## the old scoreboard: home goals, away goals, minute. Empty where there is none
var goose := false
var stand_name := ""
var packed := false ## the old night: people as deep as the lane

var lamp_mat: StandardMaterial3D
var beams: Array[SpotLight3D] = []
var strips: Array[ShaderMaterial] = [] ## the electric boards
var scoreboard: Node3D
var plates: Array[Label3D] = []
var linesman: Goose

func build(levels: Dictionary, club_color: Color, away_color: Color, fill: float, club_name: String, weather := "afternoon", town := {}) -> void:
	for key: String in town:
		assert(key in ["lamps", "board", "goose", "stand_name", "packed"], "the ground knows nothing about " + key)
		set(key, town[key])
	kind = weather
	look = Weather.LOOK[weather]
	dice.seed = hash(club_name)
	club_mat = Mesher.paint(club_color, 0.6)
	seat_mat = Mesher.paint(club_color.lerp(Color(0.2, 0.2, 0.22), 0.15), 0.5)
	add_child(near_side)
	_sky()
	_ground(levels.pitch)
	for x: float in [-1.0, 1.0]:
		_goal(x)
	_boards(club_color, club_name, levels.stadium)
	var plan := PLAN[levels.stadium - 1]
	_stand(self, seats, plan.far, plan.far_len, Vector3(0, 0, -39.5), 0.0, "far" in plan.roof, plan.upper)
	if plan.near > 0:
		_stand(near_side, near_seats, plan.near, plan.far_len, Vector3(0, 0, 39.5), PI, "near" in plan.roof, plan.upper)
	if plan.ends > 0:
		for x: float in [-1.0, 1.0]:
			_stand(self, seats, plan.ends, 70.0, Vector3(x * 59.5, 0, 0), -x * PI / 2.0, "ends" in plan.roof, plan.upper)
	if plan.corners:
		for x: float in [-1.0, 1.0]:
			_stand(self, seats, plan.ends, 19.0, Vector3(x * 58.5, 0, -38.5), -x * PI / 4.0, true, plan.upper)
			_stand(near_side, near_seats, plan.ends, 19.0, Vector3(x * 58.5, 0, 38.5), PI + x * PI / 4.0, true, plan.upper)
	_touchline()
	_floodlights(levels.stadium)
	_town(levels.stadium)
	crowd_mat = ShaderMaterial.new()
	crowd_mat.shader = load("res://view/shaders/crowd.gdshader")
	crowd_mat.set_shader_parameter("club", club_color)
	_people(self, seats, fill, club_color, away_color)
	_people(near_side, near_seats, fill, club_color, away_color)
	if levels.stadium == 1:
		_standing_fans(fill, club_color, away_color)
	if not board.is_empty():
		_scoreboard(levels.stadium)
	if stand_name != "":
		_name_stand(plan, stand_name)
	if goose:
		linesman = Goose.new()
		add_child(linesman)
	_weather()
	_make_confetti(club_color)

func excite(amount: float) -> void:
	crowd_mat.set_shader_parameter("excite", amount)

func celebrate(x_side: float) -> void:
	for c in confetti:
		if signf(c.position.x) == signf(x_side):
			c.restart()

## Standing grass, only worth drawing when the camera is low.
func close_up(on: bool) -> void:
	shells.visible = on and Settings.quality > 0

# --- Sky and light ------------------------------------------------------

func _sky() -> void:
	var sky := ShaderMaterial.new()
	sky.shader = load("res://view/shaders/sky.gdshader")
	for pair: Array in [["top", "top"], ["low", "low"], ["land", "land"], ["cloud_lit", "lit"], ["cloud_dark", "dark"]]:
		sky.set_shader_parameter(pair[0], Color(look[pair[1]]))
	for key: String in ["cover", "stars", "glow"]:
		sky.set_shader_parameter(key, look[key])
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = look.ambient
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = look.exposure * 1.25
	env.tonemap_white = 8.0
	env.ssao_enabled = Settings.quality > 0
	env.ssao_radius = 0.9
	env.ssao_intensity = 2.0
	env.ssil_enabled = Settings.quality > 1
	env.ssil_intensity = 0.7
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.fog_enabled = true
	env.fog_light_color = Color(look.fog)
	env.fog_light_energy = 0.8
	env.fog_density = look.fog_density
	env.fog_sky_affect = 0.12
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.08
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = look.sun_angle
	sun.light_color = Color(look.sun)
	sun.light_energy = look.sun_power
	sun.shadow_enabled = look.sun_power > 0.3
	sun.shadow_blur = 1.0 if look.wet < 0.5 else 3.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 140.0
	sun.light_angular_distance = 0.5
	add_child(sun)

func _weather() -> void:
	if look.wet < 0.9 and look.snow == 0.0:
		return
	var snowing: bool = look.snow > 0.0
	falling = GPUParticles3D.new()
	var flow := ParticleProcessMaterial.new()
	flow.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	flow.emission_box_extents = Vector3(38, 1, 34)
	flow.direction = Vector3(0.15, -1, 0.05)
	flow.spread = 3.0 if not snowing else 25.0
	flow.gravity = Vector3.ZERO
	flow.initial_velocity_min = 24.0 if not snowing else 2.5
	flow.initial_velocity_max = 30.0 if not snowing else 4.5
	falling.process_material = flow
	var drop := QuadMesh.new()
	drop.size = Vector2(0.012, 0.55) if not snowing else Vector2(0.05, 0.05)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.8, 0.88, 1.0, 0.22) if not snowing else Color(1, 1, 1, 0.85)
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 4.0
	m.distance_fade_max_distance = 12.0
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if not snowing else BaseMaterial3D.BILLBOARD_ENABLED
	drop.material = m
	falling.draw_pass_1 = drop
	falling.amount = 5000 if not snowing else 3500
	falling.lifetime = 0.95 if not snowing else 7.0
	falling.preprocess = falling.lifetime
	falling.visibility_aabb = AABB(Vector3(-60, -40, -60), Vector3(120, 60, 120))
	falling.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	falling.position.y = 22.0
	add_child(falling)

## Keep the rain around the camera.
func follow(cam: Camera3D) -> void:
	if falling != null:
		var ahead := cam.global_position - cam.global_basis.z * 26.0
		falling.global_position = Vector3(ahead.x, maxf(16.0, cam.global_position.y + 9.0), ahead.z)

func _make_confetti(color: Color) -> void:
	for x: float in [-1.0, 1.0]:
		var c := GPUParticles3D.new()
		var flow := ParticleProcessMaterial.new()
		flow.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		flow.emission_box_extents = Vector3(2, 1, 26)
		flow.direction = Vector3(-x, 1.3, 0)
		flow.spread = 35.0
		flow.gravity = Vector3(0, -3.2, 0)
		flow.initial_velocity_min = 6.0
		flow.initial_velocity_max = 14.0
		flow.damping_min = 1.5
		flow.damping_max = 3.0
		flow.angle_max = 360.0
		flow.angular_velocity_min = -300.0
		flow.angular_velocity_max = 300.0
		var ramp := Gradient.new()
		ramp.set_color(0, color.lightened(0.15))
		ramp.set_color(1, Color.WHITE)
		var tex := GradientTexture1D.new()
		tex.gradient = ramp
		flow.color_initial_ramp = tex
		c.process_material = flow
		var bit := QuadMesh.new()
		bit.size = Vector2(0.09, 0.14)
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		bit.material = m
		c.draw_pass_1 = bit
		c.amount = 1400
		c.lifetime = 6.0
		c.explosiveness = 0.9
		c.one_shot = true
		c.emitting = false
		c.position = Vector3(x * 60, 3, 0)
		c.visibility_aabb = AABB(Vector3(-40, -10, -45), Vector3(80, 40, 90))
		add_child(c)
		confetti.append(c)

# --- Pitch --------------------------------------------------------------

func _ground(pitch_level: int) -> void:
	var grass := PlaneMesh.new()
	grass.size = Vector2(122, 82)
	grass_mat = _grass(pitch_level, 0.0)
	Mesher.add(self, grass, grass_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shells)
	shells.visible = false
	for i in 9:
		var layer := Mesher.add(shells, grass, _grass(pitch_level, (i + 1) / 9.5))
		layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var land := PlaneMesh.new()
	land.size = Vector2(3000, 3000)
	var dirt := Color("3d4a2c") if look.snow == 0.0 else Color("a9b2ba")
	Mesher.add(self, land, Mesher.paint(dirt.darkened(look.wet * 0.25), 1.0), Vector3(0, -0.06, 0))

func _grass(pitch_level: int, shell: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://view/shaders/pitch.gdshader")
	mat.set_shader_parameter("quality", (pitch_level - 1) / 4.0)
	mat.set_shader_parameter("wet", look.wet)
	mat.set_shader_parameter("snow", look.snow)
	mat.set_shader_parameter("shell", shell)
	return mat

func _goal(x: float) -> void:
	var white := Mesher.paint(Color("f5f5f2"), 0.25)
	var gx := x * Pitch.HALF_L
	for z: float in [-1.0, 1.0]:
		_rod(Vector3(gx, 0, z * 3.72), Vector3(gx, 2.5, z * 3.72), 0.06, white)
		_rod(Vector3(gx, 2.5, z * 3.72), Vector3(gx + x * 0.9, 2.45, z * 3.72), 0.025, steel)
		_rod(Vector3(gx + x * 2.2, 0, z * 4.1), Vector3(gx + x * 2.2, 2.7, z * 4.1), 0.04, steel)
	_rod(Vector3(gx, 2.5, -3.78), Vector3(gx, 2.5, 3.78), 0.06, white)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://view/shaders/net.gdshader")
	net_mats.append(mat)
	## The net is a cloth sheet: roof, back and two sides, dense enough to bulge.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile := [Vector2(0, 2.5), Vector2(0.9, 2.45), Vector2(1.9, 1.2), Vector2(2.0, 0)]
	var along: Array[Vector2] = []
	for j in 3:
		for i in 8:
			along.append(profile[j].lerp(profile[j + 1], i / 8.0))
	along.append(profile[3])
	var travel := 0.0
	for j in along.size() - 1:
		var step: float = along[j].distance_to(along[j + 1])
		for i in 24:
			var z0 := -3.72 + 7.44 * i / 24.0
			var z1 := -3.72 + 7.44 * (i + 1) / 24.0
			_net_quad(st, [Vector3(along[j].x, along[j].y, z0), Vector3(along[j + 1].x, along[j + 1].y, z0), Vector3(along[j + 1].x, along[j + 1].y, z1), Vector3(along[j].x, along[j].y, z1)],
				[Vector2(z0, travel), Vector2(z0, travel + step), Vector2(z1, travel + step), Vector2(z1, travel)], gx, x)
		travel += step
		for z: float in [-3.72, 3.72]:
			_net_quad(st, [Vector3(0, along[j].y, z), Vector3(along[j].x, along[j].y, z), Vector3(along[j + 1].x, along[j + 1].y, z), Vector3(0, along[j + 1].y, z)],
				[Vector2(0, along[j].y), Vector2(along[j].x, along[j].y), Vector2(along[j + 1].x, along[j + 1].y), Vector2(0, along[j + 1].y)], gx, x)
	st.generate_normals()
	Mesher.add(self, st.commit(), mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for z: float in [-1.0, 1.0]:
		_rod(Vector3(gx, 0, z * 34.0), Vector3(gx, 1.5, z * 34.0), 0.02, white)
		Mesher.block(self, Vector3(0.4, 0.28, 0.02), Vector3(gx - x * 0.2, 1.35, z * 34.0), club_mat)

func _net_quad(st: SurfaceTool, at: Array, uv: Array, gx: float, x: float) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_uv(uv[i])
		st.add_vertex(Vector3(gx + x * at[i].x, at[i].y, at[i].z))

## Make the net bulge where the ball meets it.
func push_net(ball: Vector3) -> void:
	net_mats[0 if ball.x < 0.0 else 1].set_shader_parameter("ball", ball)

func _rod(a: Vector3, b: Vector3, r: float, mat: Material, parent: Node3D = self) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = a.distance_to(b)
	c.radial_segments = 10
	c.rings = 1
	var i := Mesher.add(parent, c, mat, (a + b) / 2.0)
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	i.basis = Basis(side, up, side.cross(up))

func _boards(color: Color, club_name: String, level: int) -> void:
	var words: Array[String] = [club_name.to_upper()]
	words.append_array(SPONSORS)
	if stand_name != "":
		words[1] = stand_name.to_upper()
	if packed:
		words[5] = "HOSPITAL RADIO"
	var spots: Array = []
	for i in 6 if level == 1 else 11:
		spots.append([Vector3(-46.0 + i * (18.4 if level == 1 else 9.2), 0.45, -37.2), 0.0])
	if level > 1:
		for x: float in [-1.0, 1.0]:
			for i in 6:
				spots.append([Vector3(x * 56.8, 0.45, -24.0 + i * 9.6), -x * PI / 2.0])
	var led := level >= 3
	var strip: ShaderMaterial = _led(words, color) if led else null
	for i in spots.size():
		var holder := Node3D.new()
		holder.position = spots[i][0]
		holder.rotation.y = spots[i][1]
		add_child(holder)
		var back := color if i % 2 == 0 else Color("e9e6da")
		Mesher.block(holder, Vector3(9.2, 0.94, 0.1), Vector3(0, 0, -0.03), steel if led else Mesher.paint(back, 0.6))
		if led:
			var face := QuadMesh.new()
			face.size = Vector2(9.1, 0.88)
			var m: ShaderMaterial = strip.duplicate()
			strips.append(m)
			m.set_shader_parameter("offset", i / float(words.size()))
			m.set_shader_parameter("span", 1.0 / words.size())
			Mesher.add(holder, face, m, Vector3(0, 0, 0.04))
			continue
		var t := Label3D.new()
		t.text = words[i % words.size()]
		t.font = UiKit.head(800)
		t.font_size = 120
		t.pixel_size = 0.0055
		t.outline_size = 0
		t.shaded = true
		t.modulate = Color.WHITE if back.get_luminance() < 0.5 else Color("1a2320")
		t.position.z = 0.06
		holder.add_child(t)

func _led(words: Array[String], color: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://view/shaders/board.gdshader")
	mat.set_shader_parameter("power", 0.9 if look.lamps < 0.2 else 1.5)
	var port := SubViewport.new()
	port.size = Vector2i(512 * words.size(), 56)
	port.disable_3d = true
	port.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(port)
	for i in words.size():
		var back := ColorRect.new()
		back.color = [color, Color("0d1626"), Color("efeadb")][i % 3]
		back.position = Vector2(512 * i, 0)
		back.size = Vector2(512, 56)
		port.add_child(back)
		var t := UiKit.label(words[i], 46, Color.WHITE if back.color.get_luminance() < 0.5 else Color("10202a"), 800)
		t.add_theme_font_override("font", UiKit.head(800))
		t.position = back.position
		t.size = back.size
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		port.add_child(t)
	mat.set_shader_parameter("strip", port.get_texture())
	return mat

## Dugouts, benches and a tunnel on the far side.
func _touchline() -> void:
	var glass := Mesher.paint(Color(0.7, 0.85, 0.95, 0.28), 0.05)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for x: float in [-1.0, 1.0]:
		var at := Vector3(x * 11.0, 0, -36.0)
		Mesher.block(self, Vector3(7.0, 0.12, 1.4), at + Vector3(0, 0.06, 0), concrete)
		Mesher.block(self, Vector3(7.0, 2.0, 0.08), at + Vector3(0, 1.1, -0.7), glass)
		Mesher.block(self, Vector3(7.0, 0.08, 1.3), at + Vector3(0, 2.1, -0.1), glass)
		for i in 7:
			Mesher.block(self, Vector3(0.6, 0.5, 0.5), at + Vector3(-2.7 + i * 0.9, 0.4, -0.3), seat_mat)
			Mesher.block(self, Vector3(0.6, 0.7, 0.1), at + Vector3(-2.7 + i * 0.9, 0.9, -0.55), seat_mat)
		for i in 8:
			_rod(at + Vector3(-3.5 + i, 0, 0.55), at + Vector3(-3.5 + i, 0.02, 0.55), 0.02, steel)

# --- Stands -------------------------------------------------------------

func _stand(parent: Node3D, out: Array[Transform3D], rows: int, length: float, at: Vector3, turn: float, roof: bool, upper: int) -> void:
	var s := Node3D.new()
	s.position = at
	s.rotation.y = turn
	parent.add_child(s)
	_tier(s, out, rows, length, 0.0, 0.8)
	var depth := rows * STEP
	var top := 0.8 + rows * RISE
	Mesher.block(s, Vector3(length, 1.1, 0.12), Vector3(0, 0.55, 0.55), club_mat)
	if upper > 0:
		_tier(s, out, upper, length, depth - 4.0, top + 3.2)
		Mesher.block(s, Vector3(length, 1.0, 0.3), Vector3(0, top + 2.9, -(depth - 4.0) + 0.2), club_mat)
		var glow := Mesher.paint(Color.WHITE)
		glow.emission_enabled = true
		glow.emission = Color("ffe9c4")
		glow.emission_energy_multiplier = 0.4 + 2.2 * look.lamps
		Mesher.block(s, Vector3(length, 0.12, 0.1), Vector3(0, top + 2.35, -(depth - 4.0) + 0.3), glow)
		depth += upper * STEP - 4.0
		top += 3.2 + upper * RISE
	Mesher.block(s, Vector3(length, top + 2.6, 0.4), Vector3(0, (top + 2.6) / 2.0, -depth - 0.3), concrete)
	if roof:
		var high := top + 3.4
		var run := depth * 0.85 + 1.5
		var cover := Mesher.block(s, Vector3(length + 1.0, 0.25, run), Vector3(0, high, -depth * 0.58), roof_mat)
		cover.rotation.x = 0.06
		var lip := -depth * 0.58 + run / 2.0
		Mesher.block(s, Vector3(length + 1.0, 0.8, 0.2), Vector3(0, high - 0.1, lip), club_mat)
		var posts := maxi(2, int(length / 11.0))
		for i in posts + 1:
			var x := -length / 2.0 + length * i / posts
			_rod(Vector3(x, 0, -depth), Vector3(x, high, -depth), 0.14, steel, s)
			_rod(Vector3(x, high + 1.6, -depth), Vector3(x, high + 0.1, lip), 0.09, steel, s)
			_rod(Vector3(x, high, -depth), Vector3(x, high + 1.7, -depth), 0.12, steel, s)
			_rod(Vector3(x, high - 1.8, -depth), Vector3(x, high - 0.2, -depth * 0.55), 0.07, steel, s)
		## Lamps along the roof edge replace the pylons on big grounds.
		if rows >= 20:
			var lamp := _lamp_mat()
			for i in int(length / 5.0):
				Mesher.block(s, Vector3(2.2, 0.35, 0.35), Vector3(-length / 2.0 + 2.5 + i * 5.0, high + 0.5, lip + 0.15), lamp)

func _tier(s: Node3D, out: Array[Transform3D], rows: int, length: float, back: float, base: float) -> void:
	var n := int(length / 0.62)
	var chairs: Array[Transform3D] = []
	for r in rows:
		var y := base + r * RISE
		var z := -(back + r * STEP)
		var h := minf(y, 1.6)
		Mesher.block(s, Vector3(length, h, STEP), Vector3(0, y - h / 2.0, z), concrete)
		for i in n:
			if i % 24 == 0:
				continue
			var t := Transform3D(Basis(), Vector3(-length / 2.0 + (i + 0.5) * length / n, y, z))
			chairs.append(t)
			out.append(s.transform * t)
	var chair := BoxMesh.new()
	chair.size = Vector3(0.46, 0.42, 0.08)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = chair
	mm.instance_count = chairs.size()
	for i in chairs.size():
		mm.set_instance_transform(i, chairs[i].translated_local(Vector3(0, 0.45, -0.3)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = seat_mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(node)

const SECTION := 14.0 ## metres of stand drawn together
const FAR := 48.0 ## metres at which people become simpler

# --- People -------------------------------------------------------------

func _people(parent: Node3D, places: Array[Transform3D], fill: float, home: Color, away: Color) -> void:
	var picked: Array[Transform3D] = []
	var share: float = fill * [0.55, 1.0, 1.0][Settings.quality]
	for t in places:
		if dice.randf() < share:
			picked.append(t)
	if picked.is_empty():
		return
	## Sections of a stand, so the ones behind the camera cost nothing.
	var sections := {}
	for t in picked:
		t.origin += Vector3(dice.randf_range(-0.08, 0.08), 0, dice.randf_range(-0.06, 0.06))
		t = t.rotated_local(Vector3.UP, dice.randf_range(-0.35, 0.35))
		var put := (t.scaled_local(Vector3.ONE * dice.randf_range(0.88, 1.06)))
		## Away fans sit together at one end.
		var visitors := t.origin.x > 40.0 and t.origin.z < -14.0 and absf(t.origin.z) < 40.0
		var roll := dice.randf()
		var plain := Color.from_hsv(dice.randf(), dice.randf_range(0.05, 0.45), dice.randf_range(0.06, 0.55))
		var c := plain
		if visitors:
			c = away if roll < 0.6 else plain
		elif roll < 0.48:
			c = home.darkened(dice.randf() * 0.35)
		elif roll < 0.56:
			c = Color(0.8, 0.8, 0.78)
		var tint := c.srgb_to_linear()
		var own := Color(dice.randf(), dice.randf(), dice.randf(), 1.0 if not visitors and dice.randf() < 0.22 else 0.0)
		var cell := Vector2i((t.origin.x + 100.0) / SECTION, (t.origin.z + 100.0) / SECTION)
		if not sections.has(cell):
			sections[cell] = []
		sections[cell].append([put, tint, own])
	for section: Array in sections.values():
		for detail: Array in [[_person(), 0.0, FAR], [_far_person(), FAR, 0.0]]:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = detail[0]
			mm.instance_count = section.size()
			for i in section.size():
				mm.set_instance_transform(i, section[i][0])
				mm.set_instance_color(i, section[i][1])
				mm.set_instance_custom_data(i, section[i][2])
			var node := MultiMeshInstance3D.new()
			node.multimesh = mm
			node.material_override = crowd_mat
			node.visibility_range_begin = detail[1]
			node.visibility_range_end = detail[2]
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(node)

static var _far_body: ArrayMesh

## The same person with a tenth of the triangles.
func _far_person() -> ArrayMesh:
	if _far_body == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var torso := Mesher.loft([[0.5, .16, .12], [1.36, .21, .13]], 4)
		var face := Mesher.loft([[1.40, .06, .07], [1.62, .08, .09]], 4)
		var hair := Mesher.loft([[1.58, .09, .10, -.02], [1.71, .05, .05, -.01]], 4)
		_append(st, torso, 0, 0, Vector3.ZERO)
		_append(st, face, 1, 0, Vector3.ZERO)
		_append(st, hair, 3, 0, Vector3.ZERO)
		var arm := Mesher.loft([[-0.52, .045, .045], [0.0, .06, .06]], 3)
		for x: float in [-1.0, 1.0]:
			_append(st, arm, 0, 1, Vector3(x * 0.24, 1.33, 0))
		_far_body = st.commit()
	return _far_body

static var _body: ArrayMesh

func _person() -> ArrayMesh:
	if _body != null:
		return _body
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var torso := Mesher.loft([[0.78, .17, .12], [1.0, .17, .125], [1.28, .215, .13], [1.38, .17, .10], [1.42, .06, .06]], 7)
	var legs := Mesher.loft([[0.0, .15, .10], [0.8, .17, .12]], 6)
	var face := Mesher.loft([[1.40, .05, .055], [1.46, .07, .085], [1.55, .083, .10], [1.64, .07, .085], [1.68, .02, .03]], 7)
	var hair := Mesher.loft([[1.52, .088, .07, -.045], [1.62, .088, .095, -.018], [1.69, .055, .06, -.01], [1.71, .01, .01, -.01]], 6)
	var scarf := Mesher.loft([[1.33, .16, .125], [1.38, .13, .12, .01], [1.42, .09, .09]], 7)
	for pair: Array in [[torso, 0, 0], [legs, 2, 0], [face, 1, 0], [hair, 3, 0], [scarf, 4, 0]]:
		_append(st, pair[0], pair[1], pair[2], Vector3.ZERO)
	var sleeve := Mesher.loft([[-0.30, .045, .045], [0.0, .06, .06], [0.03, .03, .03]], 5)
	var hand := Mesher.loft([[-0.62, .03, .03], [-0.55, .045, .035], [-0.30, .038, .038]], 5)
	for x: float in [-0.235, 0.235]:
		_append(st, sleeve, 0, 1, Vector3(x, 1.33, 0.02))
		_append(st, hand, 1, 1, Vector3(x, 1.33, 0.02))
	_body = st.commit()
	return _body

func _append(st: SurfaceTool, mesh: ArrayMesh, part: int, arm: int, at: Vector3) -> void:
	var a := mesh.surface_get_arrays(0)
	for idx: int in a[Mesh.ARRAY_INDEX]:
		st.set_uv(Vector2(part, arm))
		st.set_normal(a[Mesh.ARRAY_NORMAL][idx])
		st.add_vertex(a[Mesh.ARRAY_VERTEX][idx] + at)

## At the smallest ground most people just stand behind the rail.
func _standing_fans(fill: float, home: Color, away: Color) -> void:
	var rail: Array[Transform3D] = []
	for deep in 5 if packed else 1:
		for i in 150:
			var x := -56.0 + i * 0.75
			if absf(x) > 18.5:
				rail.append(Transform3D(Basis(), Vector3(x, 0, -39.0 - deep * 0.9 - dice.randf() * 1.5)))
	_people(self, rail, 0.95 if packed else fill * 0.55, home, away)
	for x: float in [-1.0, 1.0]:
		_rod(Vector3(x * 58, 1.0, -38.4), Vector3(x * 18, 1.0, -38.4), 0.03, steel)
		for i in 9:
			_rod(Vector3(x * (18 + i * 5), 0, -38.4), Vector3(x * (18 + i * 5), 1.0, -38.4), 0.03, steel)

# --- Lamps --------------------------------------------------------------

func _lamp_mat() -> StandardMaterial3D:
	if lamp_mat == null:
		lamp_mat = Mesher.paint(Color("fff6df"))
		lamp_mat.emission = Color("f3f6ff")
		lamp_mat.emission_energy_multiplier = 0.6 + 9.0 * look.lamps
		_light(lamps)
	return lamp_mat

func _light(on: bool) -> void:
	lamp_mat.emission_enabled = on
	lamp_mat.albedo_color = Color("fff6df") if on else Color("6d5a48")

## The switch under the stand. Only does something in a ground that was built with its lamps lit.
func switch(on: bool) -> void:
	lamps = on
	_light(on)
	for l in beams:
		l.visible = on
	for m in strips:
		m.set_shader_parameter("power", 1.5 if on else 0.03)
	env.ambient_light_energy = look.ambient * (1.0 if on else 0.35)

func _floodlights(level: int) -> void:
	var high := 13.0 + level * 4.0
	var lamp := _lamp_mat()
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var parent: Node3D = self if z < 0 else near_side
			var foot := Vector3(x * 62, 0, z * 46)
			if level < 4:
				_rod(foot, foot + Vector3(0, high, 0), 0.22, steel, parent)
				for i in 3 + level:
					for j in 2:
						Mesher.block(parent, Vector3(0.9, 0.7, 0.3), foot + Vector3((i - (2 + level) / 2.0) * 1.0, high + 0.4 + j * 0.8, -z * 0.2), lamp)
			if look.lamps <= 0.0 or not lamps:
				continue
			## Four real lights give every player the four crossed shadows of a night match.
			var l := SpotLight3D.new()
			l.position = Vector3(x * 58, 34, z * 44)
			add_child(l)
			beams.append(l)
			l.look_at(Vector3(x * 12, 0, z * 5))
			l.spot_range = 130.0
			l.spot_angle = 52.0
			l.spot_attenuation = 0.35
			l.spot_angle_attenuation = 0.5
			l.light_color = Color("eef3ff")
			l.light_energy = 4.6 * look.lamps
			l.light_specular = 0.35
			l.shadow_enabled = Settings.quality > 0
			l.shadow_blur = 1.4
			l.shadow_bias = 0.05

# --- Town ---------------------------------------------------------------

func _town(level: int) -> void:
	var night := clampf(look.lamps * 1.2, 0.0, 1.0)
	var walls: Array[Material] = []
	for c: String in ["b88f6a", "9c5a42", "a59c8c", "8b4a38", "c9bb9c"]:
		var m := ShaderMaterial.new()
		m.shader = load("res://view/shaders/house.gdshader")
		m.set_shader_parameter("wall", Color(c))
		m.set_shader_parameter("night", night)
		walls.append(m)
	var tile := Color("6b3a2e") if look.snow == 0.0 else Color("dfe6ec")
	var roof := Mesher.paint(tile, 0.85)
	var gable := PrismMesh.new()
	var cube := BoxMesh.new()
	for i in 90:
		var angle := dice.randf() * TAU
		var far := dice.randf_range(95.0, 240.0)
		var at := Vector3(cos(angle) * far * 1.15, 0, sin(angle) * far)
		var size := Vector3(dice.randf_range(7, 13), dice.randf_range(5.6, 11.2), dice.randf_range(7, 10))
		var turn := roundf(dice.randf() * 4.0) * PI / 2.0 + 0.2
		var house := Mesher.add(self, cube, walls[dice.randi() % walls.size()], at + Vector3(0, size.y / 2.0, 0))
		house.basis = Basis(Vector3.UP, turn).scaled_local(size)
		var top := Mesher.add(self, gable, roof, at + Vector3(0, size.y + 1.5, 0))
		top.basis = Basis(Vector3.UP, turn).scaled_local(Vector3(size.x * 1.08, 3.0, size.z * 1.08))
		var stack := Mesher.add(self, cube, walls[1], at + Vector3(0, size.y + 2.6, 0) + Basis(Vector3.UP, turn) * Vector3(size.x * 0.25, 0, 0))
		stack.basis = Basis(Vector3.UP, turn).scaled_local(Vector3(0.9, 2.4, 0.9))
	_mill(walls[3], roof)
	_trees()
	_hills()

## The old mill the town grew around. It stands behind the far stand in every season.
func _mill(brick: Material, roof: Material) -> void:
	var cube := BoxMesh.new()
	var hall := Mesher.add(self, cube, brick, Vector3(-46, 11, -118))
	hall.scale = Vector3(58, 22, 18)
	var gable := PrismMesh.new()
	for i in 5:
		var top := Mesher.add(self, gable, roof, Vector3(-69.4 + i * 11.6, 23.8, -118))
		top.scale = Vector3(11.6, 4, 18.4)
		gable.left_to_right = 0.1
	var c := CylinderMesh.new()
	c.top_radius = 1.6
	c.bottom_radius = 2.8
	c.height = 48
	Mesher.add(self, c, Mesher.paint(Color("7c4434"), 0.95), Vector3(-10, 24, -122))
	var band := CylinderMesh.new()
	band.top_radius = 2.0
	band.bottom_radius = 2.0
	band.height = 2.0
	Mesher.add(self, band, Mesher.paint(Color("d8d2c2"), 0.9), Vector3(-10, 46.5, -122))
	## The church, for a second landmark.
	var tower := Mesher.add(self, cube, Mesher.paint(Color("8f8c84"), 0.95), Vector3(62, 12, -138))
	tower.scale = Vector3(8, 24, 8)
	var spire := CylinderMesh.new()
	spire.top_radius = 0.05
	spire.bottom_radius = 5.4
	spire.height = 17
	spire.radial_segments = 4
	Mesher.add(self, spire, Mesher.paint(Color("46525a"), 0.7), Vector3(62, 32.5, -138)).rotation.y = PI / 4.0

func _trees() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ball := SphereMesh.new()
	ball.radial_segments = 9
	ball.rings = 6
	ball.radius = 1.0
	ball.height = 2.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 9:
		var a := i * 2.4
		var high := 1.1 + i * 0.22
		var r := 0.95 * (1.0 - absf(i - 3.5) / 9.0)
		var spread := 0.75 * (1.0 - i / 11.0)
		st.append_from(ball, 0, Transform3D(Basis().scaled(Vector3.ONE * r * rng.randf_range(0.75, 1.05)), Vector3(cos(a) * spread, high, sin(a) * spread)))
	var crown := st.commit()
	var leaf := ShaderMaterial.new()
	leaf.shader = load("res://view/shaders/leaf.gdshader")
	leaf.set_shader_parameter("snow", look.snow)
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.10
	trunk.bottom_radius = 0.18
	trunk.height = 1.4
	var spots: Array[Transform3D] = []
	for i in 260:
		var angle := dice.randf() * TAU
		var far := dice.randf_range(84.0, 300.0)
		var s := dice.randf_range(2.4, 4.6)
		spots.append(Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3(s, s * dice.randf_range(0.9, 1.3), s)), Vector3(cos(angle) * far * 1.15, 0, sin(angle) * far)))
	for pair: Array in [[crown, leaf, Vector3.ZERO], [trunk, Mesher.paint(Color("4a3626"), 1.0), Vector3(0, 0.7, 0)]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = pair[0]
		mm.instance_count = spots.size()
		for i in spots.size():
			mm.set_instance_transform(i, spots[i].translated_local(pair[2]))
			mm.set_instance_color(i, [Color("24381a"), Color("33481f"), Color("4d4a1f"), Color("5c3a18")][(i * 7) % 4 if i % 3 == 0 else i % 2].srgb_to_linear())
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = pair[1]
		add_child(node)

func _hills() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := FastNoiseLite.new()
	n.seed = 12
	n.frequency = 0.9
	var ring := 96
	for i in ring:
		var p := []
		for k in 2:
			var a := TAU * (i + k) / ring
			var out := Vector3(cos(a), 0, sin(a))
			var high := 26.0 + 34.0 * absf(n.get_noise_2d(cos(a) * 2.0, sin(a) * 2.0)) * 2.0 + 10.0 * n.get_noise_2d(cos(a) * 9.0, sin(a) * 9.0)
			p.append_array([out * 420.0, out * 640.0 + Vector3(0, high, 0)])
		for idx: int in [0, 1, 2, 2, 1, 3]:
			st.add_vertex(p[idx])
	st.index()
	st.generate_normals()
	var tone := Color("3c5230") if look.snow == 0.0 else Color("c3ccd6")
	var m := Mesher.paint(tone, 1.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	Mesher.add(self, st.commit(), m, Vector3(0, -2, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# --- Story --------------------------------------------------------------

## Total dark, and then, here and there in the stand, people striking matches.
func strike_match(k: int) -> void:
	var flame := Mesher.paint(Color("ffdf9a"))
	flame.emission_enabled = true
	flame.emission = Color("ffb347")
	flame.emission_energy_multiplier = 5.0
	var s := SphereMesh.new()
	s.radius = 0.09
	s.height = 0.26
	var t := seats[(k * 7919) % seats.size()]
	Mesher.add(self, s, flame, t.origin + Vector3(0.22, 1.05, 0.25)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Four plates on four nails. It stands where it always stood until the stands grow past it, and then it goes up on the roof.
func _scoreboard(level: int) -> void:
	var b := Node3D.new()
	b.position = board_at(level)
	add_child(b)
	scoreboard = b
	var wood := Mesher.paint(Color("1f3a2c"), 0.9)
	var frame := Mesher.paint(Color("e9e2cf"), 0.9)
	Mesher.block(b, Vector3(11.0, 5.0, 0.3), Vector3(0, 0, 0), wood)
	Mesher.block(b, Vector3(11.4, 0.25, 0.4), Vector3(0, 2.55, 0), frame)
	Mesher.block(b, Vector3(11.4, 0.25, 0.4), Vector3(0, -2.55, 0), frame)
	for x: float in [-1.0, 1.0]:
		Mesher.block(b, Vector3(0.25, 5.3, 0.4), Vector3(x * 5.6, 0, 0), frame)
		_rod(Vector3(x * 4.4, -b.position.y, -0.35), Vector3(x * 4.4, 0, -0.35), 0.16, steel, b)
	_board_text(b, "TALLOW LANE", 1.75, 0.0, 0.011, Color("e9e2cf"))
	for part: Array in [["HOME", -3.6], ["AWAY", 0.0], ["MIN", 3.6]]:
		_board_text(b, part[0], 0.75, part[1], 0.0062, Color("b9c4b0"))
		Mesher.block(b, Vector3(2.3, 2.1, 0.12), Vector3(part[1], -0.85, 0.2), frame)
		plates.append(_board_text(b, "", -0.85, part[1], 0.017, Color("16211b"), 0.3))
	set_board(board)

static func board_at(level: int) -> Vector3:
	return [Vector3(-31, 4.6, -46), Vector3(-47, 4.6, -46), Vector3(0, 14.4, -51), Vector3(0, 17.6, -50), Vector3(0, 27.6, -50)][level - 1]

func _board_text(parent: Node3D, text: String, y: float, x: float, size: float, color: Color, z := 0.2) -> Label3D:
	var t := Label3D.new()
	t.text = text
	t.font = UiKit.font(800)
	t.font_size = 128
	t.pixel_size = size
	t.outline_size = 0
	t.modulate = color
	t.shaded = true
	t.position = Vector3(x, y, z)
	parent.add_child(t)
	return t

func set_board(numbers: Array) -> void:
	board = numbers
	for i in plates.size():
		plates[i].text = str(numbers[i])

func _name_stand(plan: Dictionary, text: String) -> void:
	var t := _board_text(self, text.to_upper(), 0, 0, 0.011, Color.WHITE if club_mat.albedo_color.get_luminance() < 0.6 else Color("1a2320"))
	var top: float = 0.8 + plan.far * RISE
	var depth: float = plan.far * STEP
	if plan.upper > 0:
		t.position = Vector3(0, top + 2.9, -39.5 - depth + 4.4)
		return
	Mesher.block(self, Vector3(text.length() * 1.05 + 2.0, 1.7, 0.2), Vector3(0, top + 3.6, -39.5 - depth * 0.155 + 0.95), club_mat)
	t.position = Vector3(0, top + 3.6, -39.5 - depth * 0.155 + 1.1)
