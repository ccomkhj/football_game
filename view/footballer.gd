class_name Footballer
extends Node3D
## One footballer: a skinned human in club kit, moved by captured motion.
## pose() turns what the simulation says into clips. It never decides anything about the match.
const DATA := "res://assets/players/"
const HAIR: Array[Color] = [Color("0d0a09"), Color("1f130d"), Color("3b2414"), Color("8a6234"), Color("6b2d14"), Color("8d8880")]
const GAITS: Array[String] = ["walk", "jog", "run", "sprint"]
## Match speed in m/s at which each gait is shown pure.
const GAIT_AT: Array[float] = [1.4, 3.4, 5.8, 8.4]

static var info := {}
static var meshes := {}
static var library: AnimationLibrary
static var rig: PackedScene
static var shaders := {}

var skeleton: Skeleton3D
var tree := AnimationTree.new()
var action_node := AnimationNodeAnimation.new()
var neck: LookAtModifier3D
var kit_mat: ShaderMaterial
var wetness: Array[ShaderMaterial] = []

var action := ""
var action_t := 0.0
var action_len := 1.0
var action_loop := false
var action_w := 0.0
var shown_speed := 0.0
var lean := 0.0
var last_facing := 0.0
var last_state := SimPlayer.State.MOVE
var last_state_t := 0.0
var face: MeshInstance3D
var face_now := {"blink": 0.0, "smile": 0.0, "talk": 0.0, "worry": 0.0}
var face_i := {} ## blend shape index by name
var blink_in := 1.0
var talking := false
var warmth := 0.3 ## a resting smile, 0 to 1
var mood := 0 ## which celebration this player likes

static func _load() -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string(DATA + "footballer.json"))
	rig = load(DATA + "footballer.glb")
	var scene := rig.instantiate()
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		meshes[String(n.name)] = [n.mesh, n.skin]
	library = scene.find_children("*", "AnimationPlayer", true, false)[0].get_animation_library("")
	scene.free()
	for key: String in ["kit", "cloth", "skin", "hair", "boot"]:
		shaders[key] = load("res://view/shaders/%s.gdshader" % key)

static func looks() -> int:
	if info.is_empty():
		_load()
	return info.looks.size()

static func _mat(kind: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shaders[kind]
	for key: String in params:
		m.set_shader_parameter(key, params[key])
	return m

static func _tex(file: String) -> Texture2D:
	return load(DATA + file)

func dress(card: PlayerCard, kit: Kit, keeper: bool) -> void:
	if info.is_empty():
		_load()
	mood = absi(card.id * 7 + card.look) % 3
	if keeper:
		kit = kit.for_keeper()
	skeleton = Skeleton3D.new()
	add_child(skeleton)
	_copy_bones()
	var look := card.look % looks()
	var t: Array = info.tones[look]
	var tone := Color(t[0], t[1], t[2])
	kit_mat = _mat("kit", {"base": kit.shirt, "second": kit.second, "pattern": kit.pattern, "ink": kit.ink(),
		"folds": _tex("cloth_normal.png"), "ao_map": _tex("cloth_ao.jpg")})
	_part("Shirt", [kit_mat])
	_part("Shorts", [_mat("cloth", {"base": kit.shorts, "trim": kit.shirt, "kind": 0})])
	_part("Socks", [_mat("cloth", {"base": kit.socks, "trim": kit.second if kit.second != kit.socks else kit.shorts, "kind": 1})])
	_part("Boots", [_mat("boot", {"map": _tex("boots.jpg"), "tint": Color.from_hsv(fmod(card.number * 0.27, 1.0), 0.8, 0.9) if card.number % 3 else Color(0.06, 0.06, 0.07)})])
	_part("Limbs", [_mat("skin", {"map": _tex("limbs.jpg"), "limbs": true, "tone": tone, "gloves": keeper, "sleeve": kit.shirt, "glove": kit.second})])
	var hair_tint := HAIR[card.hair % HAIR.size()]
	var spec: Dictionary = info.looks[look]
	var head: Array[Material] = [_mat("skin", {"map": _tex("head_%02d.jpg" % look)}), Mesher.eye_material(),
		_mat("hair", {"map": _tex("brow%03d.png" % int(spec.brow)), "tint": hair_tint * 0.6, "cut": 0.3})]
	if spec.hair != "":
		head.append(_mat("hair", {"map": _tex("hair_%s.png" % spec.hair), "tint": hair_tint}))
	_part("Look%02d" % look, head)
	face = skeleton.get_child(skeleton.get_child_count() - 1)
	for key: String in face_now:
		face_i[key] = face.find_blend_shape_by_name(key)
		assert(face_i[key] >= 0, "the head has no expression called " + key)
	_animate()
	scale = Vector3.ONE * (1.0 + (absi(card.id) * 37 % 9 - 4) * 0.009)
	KitPrint.make(self, kit_mat, card.name.get_slice(" ", card.name.get_slice_count(" ") - 1), card.number, kit.sponsor)

func _copy_bones() -> void:
	var source: Skeleton3D = rig.instantiate().find_children("*", "Skeleton3D", true, false)[0]
	for i in source.get_bone_count():
		skeleton.add_bone(source.get_bone_name(i))
	for i in source.get_bone_count():
		skeleton.set_bone_parent(i, source.get_bone_parent(i))
		skeleton.set_bone_rest(i, source.get_bone_rest(i))
	skeleton.reset_bone_poses()
	skeleton.name = source.name
	source.owner = null
	var top: Node = source
	while top.get_parent() != null:
		top = top.get_parent()
	top.free()

func _part(key: String, mats: Array) -> void:
	assert(meshes.has(key), "no mesh called " + key)
	var m := MeshInstance3D.new()
	m.mesh = meshes[key][0]
	m.skin = meshes[key][1]
	skeleton.add_child(m)
	m.skeleton = NodePath("..")
	for i in mats.size():
		m.set_surface_override_material(i, mats[i])
		if mats[i] is ShaderMaterial and mats[i].shader != shaders.hair and mats[i].shader != shaders.boot:
			wetness.append(mats[i])

func set_wet(amount: float) -> void:
	for m in wetness:
		m.set_shader_parameter("wet", amount)

func _animate() -> void:
	var player := AnimationPlayer.new()
	add_child(player)
	player.add_animation_library("", library)
	player.root_node = NodePath("..")
	var graph := AnimationNodeBlendTree.new()
	var gait := AnimationNodeBlendSpace1D.new()
	gait.min_space = 0.0
	gait.max_space = GAITS.size() - 1.0
	gait.sync = true
	for i in GAITS.size():
		gait.add_blend_point(_clip(GAITS[i]), i, -1, GAITS[i])
	graph.add_node("gait", gait)
	graph.add_node("pace", AnimationNodeTimeScale.new())
	graph.add_node("idle", _clip("idle"))
	graph.add_node("move", AnimationNodeBlend2.new())
	graph.add_node("act", action_node)
	graph.add_node("seek", AnimationNodeTimeSeek.new())
	graph.add_node("out", AnimationNodeBlend2.new())
	action_node.animation = "idle"
	graph.connect_node("pace", 0, "gait")
	graph.connect_node("move", 0, "idle")
	graph.connect_node("move", 1, "pace")
	graph.connect_node("seek", 0, "act")
	graph.connect_node("out", 0, "move")
	graph.connect_node("out", 1, "seek")
	graph.connect_node("output", 0, "out")
	tree.tree_root = graph
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	tree.anim_player = NodePath("../" + player.name)
	add_child(tree)
	tree.root_node = NodePath("..")
	tree.active = true
	tree.advance(randf() * 3.0)

func _clip(key: String) -> AnimationNodeAnimation:
	var n := AnimationNodeAnimation.new()
	n.animation = key
	return n

## Turn the head towards something, within what a neck can do.
func watch(target: Node3D) -> void:
	neck = LookAtModifier3D.new()
	skeleton.add_child(neck)
	neck.bone_name = "head"
	neck.forward_axis = SkeletonModifier3D.BONE_AXIS_PLUS_Z
	neck.primary_rotation_axis = Vector3.AXIS_Y
	neck.use_secondary_rotation = true
	neck.use_angle_limitation = true
	neck.symmetry_limitation = true
	neck.primary_limit_angle = deg_to_rad(120.0)
	neck.secondary_limit_angle = deg_to_rad(50.0)
	neck.duration = 0.25
	neck.target_node = neck.get_path_to(target)
	neck.influence = 0.75

func start(key: String, at := 0.0, loop := false) -> void:
	action = key
	action_t = at
	action_len = info.clips[key].seconds
	action_loop = loop
	action_node.animation = key

func stop() -> void:
	action = ""

## f holds: pos, facing, speed, state, state_t, state_dir, holding, mood ("happy", "sad", "ready", "throw" or ""), shot.
func pose(f: Dictionary, dt: float) -> void:
	position = Vector3(f.pos.x, 0, f.pos.y)
	rotation.y = PI / 2.0 - f.facing
	var speed: float = f.speed
	shown_speed = lerpf(shown_speed, speed, 1.0 - exp(-dt * 14.0))
	_pick_action(f, speed)
	var turn := wrapf(f.facing - last_facing, -PI, PI) / maxf(dt, 0.001)
	last_facing = f.facing
	lean = lerpf(lean, clampf(turn * shown_speed * 0.012, -0.3, 0.3), 1.0 - exp(-dt * 7.0))
	skeleton.rotation.z = lean
	_advance(dt)

func _pick_action(f: Dictionary, speed: float) -> void:
	var state: SimPlayer.State = f.state
	var fresh: bool = state != last_state or f.state_t > last_state_t + 0.05
	last_state = state
	last_state_t = f.state_t
	if fresh:
		match state:
			SimPlayer.State.KICK:
				if f.state_dir.length() > 0.0:
					start("jump", 0.55)
				elif f.mood == "throw":
					start("throw", 0.08)
				else:
					var key := "shoot" if f.shot else "pass"
					start(key, info.clips[key].hit - 0.05)
				action_w = maxf(action_w, 0.55)
			SimPlayer.State.TACKLE: start("tackle")
			SimPlayer.State.SLIDE: start("slide")
			SimPlayer.State.DOWN:
				if action not in ["dive_l", "dive_r"]:
					start("down", 0.35 if f.state_t < 0.42 else 0.0)
			SimPlayer.State.DIVE:
				## Which side of the body the dive goes to: the left hand is at +X in body space.
				start("dive_l" if f.state_dir.dot(Vector2.from_angle(f.facing - PI / 2.0)) > 0.0 else "dive_r", 0.06)
	if state != SimPlayer.State.MOVE:
		return
	var busy := action != "" and not action_loop and action_t < action_len
	if busy and action in ["shoot", "pass", "throw"] and action_t > 0.42 and speed > 3.5:
		busy = false
	if busy and not (f.mood == "happy" and action in ["shoot", "pass"]):
		return
	var want := ""
	if f.holding:
		want = "hold"
	elif f.mood == "throw":
		want = "throw_ready"
	elif f.mood == "happy":
		want = "cheer_run" if speed > 2.0 else ["cheer_jump", "cheer_arms", "cheer_jump"][mood]
	elif f.mood == "sad" and speed < 1.5:
		want = "sad"
	elif f.mood == "ready" and speed < 1.2:
		want = "ready"
	if want == "":
		stop()
	elif want != action or not action_loop:
		start(want, 0.0, true)

## Blink, talk, and show how the match is going.
func _express(dt: float) -> void:
	blink_in -= dt
	if blink_in < -0.13:
		blink_in = randf_range(1.6, 5.5)
	var t := Time.get_ticks_msec() * 0.001
	var glad := action.begins_with("cheer")
	var want := {"blink": 1.0 if blink_in < 0.0 else 0.0, "smile": 1.0 if glad else warmth, "worry": 0.9 if action == "sad" else 0.0,
		"talk": 0.9 if glad else (absf(sin(t * 9.0) * sin(t * 5.3)) if talking else 0.0)}
	for key: String in want:
		var speed := 22.0 if key in ["blink", "talk"] else 4.0
		var now := lerpf(face_now[key], want[key], 1.0 - exp(-dt * speed))
		if absf(now - face_now[key]) > 0.001:
			face_now[key] = now
			face.set_blend_shape_value(face_i[key], now)

func _advance(dt: float) -> void:
	_express(dt)
	var g := 0.0
	for i in GAIT_AT.size() - 1:
		g += clampf((shown_speed - GAIT_AT[i]) / (GAIT_AT[i + 1] - GAIT_AT[i]), 0.0, 1.0)
	var low := GAITS[int(g)]
	var high := GAITS[mini(int(g) + 1, GAITS.size() - 1)]
	var natural := lerpf(info.clips[low].speed, info.clips[high].speed, fmod(g, 1.0))
	tree["parameters/gait/blend_position"] = g
	tree["parameters/pace/scale"] = maxf(shown_speed, 0.6) / natural
	tree["parameters/move/blend_amount"] = smoothstep(0.15, 1.1, shown_speed)
	var on := action != ""
	action_w = move_toward(action_w, 1.0 if on else 0.0, dt * (9.0 if on else 5.0))
	tree["parameters/out/blend_amount"] = action_w * action_w * (3.0 - 2.0 * action_w)
	if on:
		action_t += dt
		if action == "cheer_run":
			action_t += dt * (maxf(shown_speed, 2.0) / info.clips.cheer_run.speed - 1.0)
		if action_loop:
			action_t = fposmod(action_t, action_len)
		tree["parameters/seek/seek_request"] = minf(action_t, action_len)
	tree.advance(dt)
	if neck != null:
		neck.influence = 0.0 if action in ["slide", "down", "dive_l", "dive_r", "sad"] else 0.75
