class_name Footballer
extends Node3D
## A jointed player drawn from code. pose() sets the joints from what the simulation says.
const SKIN: Array[Color] = [Color("f0c8a6"), Color("dba67e"), Color("b97d55"), Color("86543a"), Color("573625")]
const HAIR: Array[Color] = [Color("17120f"), Color("33211a"), Color("5d3d25"), Color("a67a42"), Color("241a18")]

static var parts := {}

var hips := Node3D.new()
var chest := Node3D.new()
var head := Node3D.new()
var thigh: Array[Node3D] = []
var shin: Array[Node3D] = []
var arm: Array[Node3D] = []
var fore: Array[Node3D] = []
var stride := 0.0

static func _build_parts() -> void:
	parts = {
		"torso": Mesher.loft([[-0.04, .135, .10], [0.06, .14, .10], [0.20, .15, .105], [0.34, .178, .115], [0.45, .19, .11], [0.51, .15, .09], [0.545, .065, .065]]),
		"neck": Mesher.loft([[0.5, .055, .055], [0.62, .052, .055]], 10),
		"head": Mesher.loft([[0.0, .035, .05, .02], [0.03, .068, .085, .012], [0.09, .084, .1], [0.15, .087, .104], [0.20, .078, .094], [0.24, .05, .06], [0.255, .012, .015]]),
		"hair": Mesher.loft([[0.10, .088, .08, -.03], [0.16, .094, .108, -.01], [0.21, .087, .103, -.004], [0.25, .06, .072], [0.272, .015, .02]]),
		"pelvis": Mesher.loft([[-0.13, .13, .10], [-0.04, .16, .115], [0.06, .142, .103]]),
		"short": Mesher.loft([[-0.27, .102, .108], [-0.12, .10, .105], [0.03, .085, .09]], 12),
		"thigh": Mesher.loft([[-0.44, .052, .056], [-0.30, .066, .072], [-0.05, .08, .085]], 12),
		"shin": Mesher.loft([[-0.43, .037, .042], [-0.30, .046, .053, -.008], [-0.14, .056, .064, -.014], [0.02, .052, .055]], 12),
		"boot": Mesher.loft([[0.0, .044, .125, .055], [0.035, .046, .118, .048], [0.075, .038, .06, .0]], 12),
		"sleeve": Mesher.loft([[-0.19, .06, .062], [-0.08, .06, .062], [0.0, .054, .057], [0.045, .03, .035]], 10),
		"upper": Mesher.loft([[-0.28, .036, .038], [-0.10, .045, .047]], 10),
		"fore": Mesher.loft([[-0.30, .036, .024], [-0.25, .026, .026], [-0.08, .038, .038], [0.02, .037, .037]], 10),
	}

func dress(card: PlayerCard, shirt: Color, shorts: Color, keeper: bool) -> void:
	if parts.is_empty():
		_build_parts()
	if keeper:
		shirt = Color("d6e64a") if shirt.g < 0.6 else Color("d24fa0")
		shorts = Color("23262e")
	var cloth := Mesher.paint(shirt, 0.75)
	var pants := Mesher.paint(shorts, 0.75)
	var skin := Mesher.paint(SKIN[card.skin], 0.6)
	var hair := Mesher.paint(HAIR[card.hair], 0.9)
	var boots := Mesher.paint(Color.from_hsv(fmod(card.number * 0.27, 1.0), 0.75, 0.95), 0.4)
	add_child(hips)
	hips.position.y = 0.93
	Mesher.add(hips, parts.pelvis, pants)
	hips.add_child(chest)
	chest.position.y = 0.03
	Mesher.add(chest, parts.torso, cloth)
	Mesher.add(chest, parts.neck, skin)
	chest.add_child(head)
	head.position.y = 0.59
	Mesher.add(head, parts.head, skin)
	Mesher.add(head, parts.hair, hair)
	for side: float in [-1.0, 1.0]:
		var t := _joint(hips, Vector3(side * 0.088, -0.04, 0))
		Mesher.add(t, parts.thigh, skin)
		Mesher.add(t, parts.short, pants)
		var s := _joint(t, Vector3(0, -0.44, 0))
		Mesher.add(s, parts.shin, cloth)
		Mesher.add(s, parts.boot, boots, Vector3(0, -0.47, 0))
		thigh.append(t)
		shin.append(s)
		var a := _joint(chest, Vector3(side * 0.205, 0.455, 0))
		Mesher.add(a, parts.sleeve, cloth)
		Mesher.add(a, parts.upper, cloth if keeper else skin)
		var f := _joint(a, Vector3(0, -0.27, 0))
		Mesher.add(f, parts.fore, skin)
		arm.append(a)
		fore.append(f)
	var num := Label3D.new()
	num.text = str(card.number)
	num.font = UiKit.font(800)
	num.font_size = 96
	num.pixel_size = 0.0026
	num.outline_size = 0
	num.modulate = Color("14181c") if shirt.get_luminance() > 0.5 else Color.WHITE
	num.position = Vector3(0, 0.33, -0.128)
	num.rotation.y = PI
	num.double_sided = false
	num.shaded = true
	chest.add_child(num)
	scale = Vector3.ONE * (1.0 + (card.id * 37 % 9 - 4) * 0.008)

func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var j := Node3D.new()
	j.position = at
	parent.add_child(j)
	return j

## f holds: pos, facing, speed, state, state_t, state_dir, holding, happy.
func pose(f: Dictionary, dt: float) -> void:
	position = Vector3(f.pos.x, 0, f.pos.y)
	rotation.y = PI / 2.0 - f.facing
	var speed: float = f.speed
	stride = fposmod(stride + dt * TAU * speed / (1.55 + speed * 0.26), TAU)
	var run := clampf(speed / 7.5, 0.0, 1.15)
	var hip_y := 0.93
	var tilt := Vector3(run * 0.24, 0, 0)
	var body := Vector3.ZERO
	var th := [0.0, 0.0]
	var kn := [0.0, 0.0]
	var ar := [Vector3(0, 0, -0.12), Vector3(0, 0, 0.12)]
	var fo := [-0.25, -0.25]
	for i in 2:
		var ph := stride + PI * i
		th[i] = -sin(ph) * run * 0.92 - run * 0.16 - 0.03
		kn[i] = 0.06 + run * (0.28 + 1.45 * maxf(0.0, cos(ph)))
		ar[i].x = sin(ph) * run * 0.95
		fo[i] = -0.25 - run * 1.25
	hip_y += absf(cos(stride)) * 0.055 * run - 0.045 * run
	var quick := 14.0
	match f.state:
		SimPlayer.State.KICK:
			quick = 34.0
			if f.state_dir.length() > 0.0:
				hip_y += sin(clampf(f.state_t / 0.3, 0.0, 1.0) * PI) * 0.45
				tilt.x = 0.45
				kn = [0.7, 0.5]
				ar[0].z = -0.9
				ar[1].z = 0.9
			else:
				var k := 1.0 - clampf(f.state_t / 0.22, 0.0, 1.0)
				th[1] = lerpf(-0.35, -1.35, sin(k * PI * 0.8))
				kn[1] = lerpf(0.7, 0.05, minf(1.0, k * 2.5))
				th[0] = 0.18
				kn[0] = 0.22
				tilt.x = -0.12
				ar[0] = Vector3(-0.8, 0, -0.75)
				ar[1] = Vector3(0.7, 0, 0.45)
		SimPlayer.State.TACKLE:
			quick = 26.0
			th = [0.45, -0.95]
			kn = [0.75, 0.15]
			hip_y = 0.80
			tilt.x = 0.15
			ar[0].z = -0.7
			ar[1].z = 0.7
		SimPlayer.State.SLIDE:
			quick = 20.0
			hip_y = 0.24
			body.x = -1.0
			th = [-0.75, -0.55]
			kn = [1.5, 0.05]
			ar[0] = Vector3(0.9, 0, -0.9)
			ar[1] = Vector3(0.3, 0, 1.1)
		SimPlayer.State.DOWN:
			quick = 11.0
			var low := clampf(f.state_t / 0.35, 0.0, 1.0)
			hip_y = lerpf(0.9, 0.42, low)
			th = [-1.35 * low, -0.4 * low]
			kn = [1.8 * low, 1.7 * low]
			tilt.x = 0.5 * low
			ar[0].x = -0.6 * low
			ar[1].x = -0.6 * low
		SimPlayer.State.DIVE:
			quick = 24.0
			var side := signf(f.state_dir.y * cos(f.facing))
			body.z = side * -1.25 * (1.0 if f.state_t < 0.42 else 0.5)
			body.z *= -1.0
			hip_y = 0.55 + sin(clampf(f.state_t / 0.5, 0.0, 1.0) * PI) * 0.45
			ar[0] = Vector3(-2.9, 0, -0.2)
			ar[1] = Vector3(-2.9, 0, 0.2)
			fo = [-0.1, -0.1]
			th = [-0.2, 0.2]
			kn = [0.5, 0.2]
	if f.holding:
		ar[0] = Vector3(-0.85, 0, 0.25)
		ar[1] = Vector3(-0.85, 0, -0.25)
		fo = [-0.9, -0.9]
	if f.happy and speed < 5.0:
		hip_y += absf(sin(stride * 0.5 + position.x + Time.get_ticks_msec() * 0.008)) * 0.22
		ar[0] = Vector3(-2.7, 0, -0.35)
		ar[1] = Vector3(-2.7, 0, 0.35)
		fo = [-0.2, -0.2]
	var w := 1.0 - exp(-quick * dt)
	var gait := w if f.state != SimPlayer.State.MOVE else 1.0 - exp(-30.0 * dt)
	hips.position.y = lerpf(hips.position.y, hip_y, w)
	hips.rotation = hips.rotation.lerp(body, w)
	chest.rotation = chest.rotation.lerp(tilt + Vector3(0, sin(stride) * run * 0.16, 0), w)
	head.rotation.x = lerpf(head.rotation.x, -tilt.x * 0.7, w)
	for i in 2:
		thigh[i].rotation.x = lerpf(thigh[i].rotation.x, th[i], gait)
		shin[i].rotation.x = lerpf(shin[i].rotation.x, kn[i], gait)
		arm[i].rotation = arm[i].rotation.lerp(ar[i], gait)
		fore[i].rotation.x = lerpf(fore[i].rotation.x, fo[i], gait)
