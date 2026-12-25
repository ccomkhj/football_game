class_name Stadium
extends Node3D
## The ground, built from the club's facility levels. Upgrades change what you see here.
const STEP := 0.78 ## depth of one row
const RISE := 0.42

## Rows and roof for each side at each stadium level: [far, ends, near], upper tier rows, roof, corners.
const PLAN: Array[Dictionary] = [
	{"far": 7, "ends": 0, "near": 0, "upper": 0, "roof": ["far"], "far_len": 34.0, "corners": false},
	{"far": 12, "ends": 5, "near": 3, "upper": 0, "roof": ["far"], "far_len": 76.0, "corners": false},
	{"far": 18, "ends": 13, "near": 12, "upper": 0, "roof": ["far"], "far_len": 104.0, "corners": false},
	{"far": 24, "ends": 21, "near": 20, "upper": 0, "roof": ["far", "ends", "near"], "far_len": 108.0, "corners": true},
	{"far": 24, "ends": 24, "near": 22, "upper": 18, "roof": ["far", "ends", "near"], "far_len": 108.0, "corners": true},
]

var near_side := Node3D.new() ## hidden while the main camera looks over it
var crowd_mat: ShaderMaterial
var scoreboard: Node3D
var seats: Array[Transform3D] = []
var near_seats: Array[Transform3D] = []
var concrete := Mesher.paint(Color("8d9290"), 0.95)
var steel := Mesher.paint(Color("39424a"), 0.5)
var roof_mat := Mesher.paint(Color("c9d0d2"), 0.6)
var club_mat: StandardMaterial3D
var flags := RandomNumberGenerator.new()

## What the story has done to the ground. Every key may be left out.
var night := false ## dark sky, and the floodlights are the only light
var lamps := true ## the floodlights work
var board: Array = [] ## the old scoreboard: home goals, away goals, minute. Empty where there is none
var goose := false
var stand_name := ""
var packed := false ## the old night: people as deep as the lane

var lamp_mat: StandardMaterial3D
var beams: Array[SpotLight3D] = []
var plates: Array[Label3D] = []
var linesman: Goose

func build(levels: Dictionary, club_color: Color, away_color: Color, fill: float, club_name: String, look := {}) -> void:
	for key: String in look:
		set(key, look[key])
	flags.seed = hash(club_name)
	club_mat = Mesher.paint(club_color, 0.7)
	add_child(near_side)
	_light(levels.stadium)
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
	_floodlights(levels.stadium)
	_town(levels.stadium)
	crowd_mat = ShaderMaterial.new()
	crowd_mat.shader = load("res://view/crowd.gdshader")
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
	if night:
		switch(lamps)

func excite(amount: float) -> void:
	crowd_mat.set_shader_parameter("excite", amount)

func _light(level: int) -> void:
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("2f5f9e")
	sky.sky_horizon_color = Color("e6c6a4")
	sky.ground_horizon_color = Color("d8c3a4")
	sky.ground_bottom_color = Color("7d8a62")
	sky.sky_curve = 0.12
	if night:
		sky.sky_top_color = Color("050914")
		sky.sky_horizon_color = Color("1b2a45")
		sky.ground_horizon_color = Color("141d2e")
		sky.ground_bottom_color = Color("0a0f18")
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.72
	env.ssao_enabled = true
	env.ssao_radius = 0.7
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.fog_enabled = true
	env.fog_light_color = Color("cdbfae")
	env.fog_density = 0.0005
	env.fog_sky_affect = 0.1
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.05
	env.adjustment_contrast = 1.06
	if night:
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color("5b76ad")
		env.ambient_light_energy = 0.22
		env.tonemap_exposure = 0.95
		env.glow_intensity = 0.7
		env.fog_light_color = Color("16223a")
		env.fog_density = 0.0012
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 32, 0)
	sun.light_color = Color("ffe1bd")
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.directional_shadow_max_distance = 150.0
	add_child(sun)
	if night: ## the moon
		sun.light_color = Color("8fb0f0")
		sun.light_energy = 0.14
		return
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-50, -150, 0)
	fill.light_color = Color("a9c4ff")
	fill.light_energy = 0.25 + level * 0.06
	add_child(fill)

func _ground(pitch_level: int) -> void:
	var grass := PlaneMesh.new()
	grass.size = Vector2(118, 80)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://view/pitch.gdshader")
	mat.set_shader_parameter("quality", (pitch_level - 1) / 4.0)
	Mesher.add(self, grass, mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var land := PlaneMesh.new()
	land.size = Vector2(3000, 3000)
	Mesher.add(self, land, Mesher.paint(Color("3a5a2a"), 1.0), Vector3(0, -0.06, 0))

func _goal(x: float) -> void:
	var white := Mesher.paint(Color("f5f5f2"), 0.35)
	var gx := x * Pitch.HALF_L
	for z: float in [-1.0, 1.0]:
		_rod(Vector3(gx, 0, z * 3.72), Vector3(gx, 2.5, z * 3.72), 0.06, white)
		_rod(Vector3(gx, 2.5, z * 3.72), Vector3(gx + x * 0.9, 2.45, z * 3.72), 0.025, white)
		_rod(Vector3(gx + x * 0.9, 2.45, z * 3.72), Vector3(gx + x * 2.0, 0, z * 3.72), 0.025, white)
	_rod(Vector3(gx, 2.5, -3.78), Vector3(gx, 2.5, 3.78), 0.06, white)
	var net := ImmediateMesh.new()
	net.surface_begin(Mesh.PRIMITIVE_LINES)
	var profile := [Vector2(0, 2.5), Vector2(0.9, 2.45), Vector2(2.0, 0)]
	var line := func(a: Vector3, b: Vector3) -> void:
		net.surface_add_vertex(a)
		net.surface_add_vertex(b)
	for i in 50:
		var z := -3.72 + 7.44 * i / 49.0
		for j in 2:
			line.call(Vector3(gx + x * profile[j].x, profile[j].y, z), Vector3(gx + x * profile[j + 1].x, profile[j + 1].y, z))
	for j in 2:
		for i in 17:
			var p: Vector2 = profile[j].lerp(profile[j + 1], i / 16.0)
			line.call(Vector3(gx + x * p.x, p.y, -3.72), Vector3(gx + x * p.x, p.y, 3.72))
			for z: float in [-3.72, 3.72]:
				line.call(Vector3(gx + x * p.x, p.y, z), Vector3(gx, p.y, z))
	net.surface_end()
	var thread := Mesher.paint(Color(1, 1, 1, 0.42))
	thread.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	thread.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	Mesher.add(self, net, thread).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for z: float in [-1.0, 1.0]:
		_rod(Vector3(gx, 0, z * 34.0), Vector3(gx, 1.5, z * 34.0), 0.02, white)
		Mesher.block(self, Vector3(0.4, 0.28, 0.02), Vector3(gx - x * 0.2, 1.35, z * 34.0), club_mat)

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
	var words := [club_name.to_upper(), stand_name.to_upper() if stand_name != "" else "MILL LANE BAKERY", "HARBOUR CYCLES", "OUR TOWN, OUR CLUB", "THE WICK", "HOSPITAL RADIO" if packed and club_name == LastNight.PEOPLE.name else "ROOF RADIO"]
	var spots: Array = []
	for i in 6 if level == 1 else 10:
		spots.append([Vector3(-46.0 + i * (18.4 if level == 1 else 10.2), 0.45, -37.2), 0.0])
	if level > 1:
		for x: float in [-1.0, 1.0]:
			for i in 5:
				spots.append([Vector3(x * 56.8, 0.45, -24.0 + i * 12.0), -x * PI / 2.0])
	for i in spots.size():
		var holder := Node3D.new()
		holder.position = spots[i][0]
		holder.rotation.y = spots[i][1]
		add_child(holder)
		var back := color if i % 2 == 0 else Color("f1efe6")
		Mesher.block(holder, Vector3(9.8, 0.9, 0.08), Vector3.ZERO, Mesher.paint(back, 0.6))
		var t := Label3D.new()
		t.text = words[i % words.size()]
		t.font = UiKit.font(800)
		t.font_size = 96
		t.pixel_size = 0.0052
		t.outline_size = 0
		t.modulate = Color.WHITE if back.get_luminance() < 0.5 else Color("1a2320")
		t.position.z = 0.06
		holder.add_child(t)

func _stand(parent: Node3D, out: Array[Transform3D], rows: int, length: float, at: Vector3, turn: float, roof: bool, upper: int) -> void:
	var s := Node3D.new()
	s.position = at
	s.rotation.y = turn
	parent.add_child(s)
	_tier(s, out, rows, length, 0.0, 0.8)
	var depth := rows * STEP
	var top := 0.8 + rows * RISE
	if upper > 0:
		_tier(s, out, upper, length, depth - 4.0, top + 3.2)
		Mesher.block(s, Vector3(length, 1.0, 0.3), Vector3(0, top + 2.9, -(depth - 4.0) + 0.2), club_mat)
		depth += upper * STEP - 4.0
		top += 3.2 + upper * RISE
	Mesher.block(s, Vector3(length, top + 2.6, 0.4), Vector3(0, (top + 2.6) / 2.0, -depth - 0.3), concrete)
	if roof:
		var high := top + 3.4
		var cover := Mesher.block(s, Vector3(length + 1.0, 0.25, depth * 0.85 + 1.5), Vector3(0, high, -depth * 0.58), roof_mat)
		cover.rotation.x = 0.06
		Mesher.block(s, Vector3(length + 1.0, 0.7, 0.2), Vector3(0, high + 0.1, -depth * 0.58 + depth * 0.425 + 0.75), club_mat)
		var posts := maxi(2, int(length / 14.0))
		for i in posts + 1:
			var x := -length / 2.0 + length * i / posts
			_rod(Vector3(x, 0, -depth), Vector3(x, high, -depth), 0.14, steel, s)

func _tier(s: Node3D, out: Array[Transform3D], rows: int, length: float, back: float, base: float) -> void:
	for r in rows:
		var y := base + r * RISE
		var z := -(back + r * STEP)
		var h := minf(y, 1.6)
		Mesher.block(s, Vector3(length, h, STEP), Vector3(0, y - h / 2.0, z), concrete)
		var n := int(length / 0.62)
		for i in n:
			if i % 24 == 0:
				continue
			out.append(s.transform * Transform3D(Basis(), Vector3(-length / 2.0 + (i + 0.5) * length / n, y, z)))

func _people(parent: Node3D, places: Array[Transform3D], fill: float, home: Color, away: Color) -> void:
	var picked: Array[Transform3D] = []
	for t in places:
		if flags.randf() < fill:
			picked.append(t)
	if picked.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _person()
	mm.instance_count = picked.size()
	for i in picked.size():
		var t := picked[i]
		t.origin += Vector3(flags.randf_range(-0.08, 0.08), 0, flags.randf_range(-0.06, 0.06))
		mm.set_instance_transform(i, t.scaled_local(Vector3.ONE * flags.randf_range(0.88, 1.08)))
		var roll := flags.randf()
		var c := home if roll < 0.45 else (away if roll < 0.52 else Color.from_hsv(flags.randf(), 0.25, flags.randf_range(0.2, 0.75)))
		mm.set_instance_color(i, c.lerp(Color.from_hsv(flags.randf(), 0.4, 0.6), 0.18))
		mm.set_instance_custom_data(i, Color(flags.randf(), flags.randf(), flags.randf()))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = crowd_mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)

func _person() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := Mesher.loft([[0.0, .2, .16], [0.55, .23, .15], [0.95, .2, .12], [1.02, .07, .07]], 6)
	var face := Mesher.loft([[1.02, .06, .06], [1.12, .1, .11], [1.24, .08, .09], [1.29, .02, .02]], 6)
	for pair: Array in [[body, Color.WHITE], [face, Color(0.92, 0.72, 0.58)]]:
		var a: Array = pair[0].surface_get_arrays(0)
		for idx: int in a[Mesh.ARRAY_INDEX]:
			st.set_color(pair[1])
			st.set_normal(a[Mesh.ARRAY_NORMAL][idx])
			st.add_vertex(a[Mesh.ARRAY_VERTEX][idx])
	return st.commit()

## At the smallest ground most people just stand behind the rail.
func _standing_fans(fill: float, home: Color, away: Color) -> void:
	var rail: Array[Transform3D] = []
	for deep in 5 if packed else 1:
		for i in 150:
			var x := -56.0 + i * 0.75
			if absf(x) > 18.5:
				rail.append(Transform3D(Basis(), Vector3(x, 0, -39.0 - deep * 0.9 - flags.randf() * 1.5)))
	_people(self, rail, 0.95 if packed else fill * 0.55, home, away)
	for x: float in [-1.0, 1.0]:
		_rod(Vector3(x * 58, 1.0, -38.4), Vector3(x * 18, 1.0, -38.4), 0.03, steel)

func _floodlights(level: int) -> void:
	var lamp := Mesher.paint(Color("fff6df") if lamps else Color("8b8f8e"))
	lamp.emission_enabled = lamps
	lamp.emission = Color("fff1cf")
	lamp.emission_energy_multiplier = 6.0 if night else 2.5
	lamp_mat = lamp
	var high := 13.0 + level * 4.0
	if night:
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				_beam_of_light(Vector3(x * 62, maxf(high, 26.0), z * 50), Vector3(x * 14, 0, z * 5))
	if level >= 4:
		## No pylons left on the big ground. The old lamps sit along the edge of the roof.
		if night or board.size() > 0:
			var up := 0.8 + 24 * RISE + (3.2 + 18 * RISE if level == 5 else 0.0) + 4.4
			var out := -39.5 - (24 * STEP + (18 * STEP - 4.0 if level == 5 else 0.0)) * 0.155 + 1.0
			for i in 24:
				Mesher.block(self, Vector3(1.6, 0.7, 0.3), Vector3(-46.0 + i * 4.0, up, out), lamp)
		return
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var parent: Node3D = self if z < 0 else near_side
			var foot := Vector3(x * 62, 0, z * 46)
			_rod(foot, foot + Vector3(0, high, 0), 0.22, steel, parent)
			for i in 3 + level:
				Mesher.block(parent, Vector3(0.9, 0.7, 0.3), foot + Vector3((i - (2 + level) / 2.0) * 1.0, high + 0.4, -z * 0.2), lamp)

func _town(level: int) -> void:
	var wall_colors := [Color("d9c3a0"), Color("c98f6b"), Color("b9b3a6"), Color("a65f4a"), Color("e3d9c4")]
	var roof := Mesher.paint(Color("7c4334"), 0.9)
	var walls: Array[Material] = []
	for c: Color in wall_colors:
		walls.append(Mesher.paint(c, 0.95))
	var trunk := Mesher.paint(Color("5b4330"), 1.0)
	var leaves: Array[Material] = [Mesher.paint(Color("3f6b34"), 1.0), Mesher.paint(Color("567a35"), 1.0), Mesher.paint(Color("8a7a35"), 1.0)]
	var window := Mesher.paint(Color("ffcf7a"))
	window.emission_enabled = true
	window.emission = Color("ffb452")
	window.emission_energy_multiplier = 1.4
	var gable := PrismMesh.new()
	var crown := SphereMesh.new()
	crown.radial_segments = 10
	crown.rings = 6
	for i in 210:
		var angle := flags.randf() * TAU
		var far := flags.randf_range(100.0, 230.0)
		var at := Vector3(cos(angle) * far * 1.15, 0, sin(angle) * far)
		if i % 5 < 2:
			var size := Vector3(flags.randf_range(7, 12), flags.randf_range(4.5, 8.5), flags.randf_range(7, 10))
			var house := Node3D.new()
			house.position = at
			house.rotation.y = roundf(flags.randf() * 4.0) * PI / 2.0 + 0.2
			add_child(house)
			Mesher.block(house, size, Vector3(0, size.y / 2.0, 0), walls[flags.randi() % walls.size()])
			var top := Mesher.add(house, gable, roof, Vector3(0, size.y + 1.4, 0))
			top.scale = Vector3(size.x * 1.08, 2.8, size.z * 1.08)
			if night and i % 3 > 0:
				for side: float in [-1.0, 1.0]:
					Mesher.block(house, Vector3(1.1, 1.2, size.z + 0.1), Vector3(side * size.x * 0.24, size.y * 0.45, 0), window)
		else:
			var s := flags.randf_range(2.2, 4.4)
			_rod(at, at + Vector3(0, s, 0), 0.25, trunk)
			var top := Mesher.add(self, crown, leaves[flags.randi() % 3], at + Vector3(0, s * 1.5, 0))
			top.scale = Vector3(s * 1.5, s * 1.9, s * 1.5)

func _beam_of_light(from: Vector3, to: Vector3) -> void:
	var l := SpotLight3D.new()
	add_child(l)
	l.look_at_from_position(from, to)
	l.spot_range = 150.0
	l.spot_angle = 44.0
	l.spot_angle_attenuation = 0.6
	l.spot_attenuation = 0.35
	l.light_color = Color("fff3dc")
	l.light_energy = 4.4
	l.shadow_enabled = from.z > 0.0
	beams.append(l)

## The switch under the stand.
func switch(on: bool) -> void:
	lamps = on
	for l in beams:
		l.visible = on
	lamp_mat.emission_enabled = on
	lamp_mat.albedo_color = Color("fff6df") if on else Color("6d5a48")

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
