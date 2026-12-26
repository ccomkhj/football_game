class_name Figure
extends Node3D
## A jointed body drawn from code, for scenes in the town. Players in a match are Footballer.
const SKIN: Array[Color] = [Color("f0c8a6"), Color("dba67e"), Color("b97d55"), Color("86543a"), Color("573625")]

static var parts := {}

var hips := Node3D.new()
var chest := Node3D.new()
var head := Node3D.new()
var thigh: Array[Node3D] = []
var shin: Array[Node3D] = []
var arm: Array[Node3D] = []
var fore: Array[Node3D] = []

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

func dress(tone: Color, hair_color: Color, number: int, shirt: Color, shorts: Color) -> void:
	if parts.is_empty():
		_build_parts()
	var cloth := Mesher.paint(shirt, 0.75)
	var pants := Mesher.paint(shorts, 0.75)
	var skin := Mesher.paint(tone, 0.6)
	var hair := Mesher.paint(hair_color, 0.9)
	var boots := Mesher.paint(Color.from_hsv(fmod(number * 0.27, 1.0), 0.75, 0.95), 0.4)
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
		Mesher.add(a, parts.upper, skin)
		var f := _joint(a, Vector3(0, -0.27, 0))
		Mesher.add(f, parts.fore, skin)
		arm.append(a)
		fore.append(f)
	var num := Label3D.new()
	num.text = str(number)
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

func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var j := Node3D.new()
	j.position = at
	parent.add_child(j)
	return j
