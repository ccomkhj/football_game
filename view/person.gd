class_name Person
extends Figure
## Someone from the town, or a player seen up close: a Figure with clothes, a face and a mouth that moves.

## coat, legs and hair are colours. Every other key adds one thing to the figure.
const LOOKS := {
	"wim": {"skin": 4, "hair": "a8a49c", "coat": "e3dfd6", "under": "e3dfd6", "legs": "5f82ad", "cap": "7b746c", "old": true},
	"comfort": {"skin": 3, "hair": "2a2422", "coat": "7a2f4a", "under": "f1e6d0", "legs": "2d2430", "bun": true, "glasses": "e8c36a", "apron": "f0ebe0", "grey": true},
	"juno": {"skin": 1, "hair": "17131a", "coat": "f0a51e", "under": "22262e", "legs": "39465c", "bob": true, "phones": "e4572e"},
	"tove": {"skin": 0, "hair": "d8a24a", "coat": "20466b", "under": "d9d2c0", "legs": "2b2f36", "plaits": true, "scarf": true, "big": true},
	"holt": {"skin": 1, "hair": "5d5f63", "coat": "1d2a4c", "under": "f5f4f0", "legs": "1a2136", "tie": "9fb4d8", "sleek": true},
	"pell": {"skin": 0, "hair": "a99c86", "coat": "6f6a60", "under": "f0ece0", "legs": "44413b", "tie": "6d2e2e", "glasses": "2a2a2a", "bald": true, "old": true},
	"gus": {"skin": 1, "hair": "3a2a20", "coat": "6c7a48", "under": "ddd6c4", "legs": "39382f", "stubble": true, "cap": "2c3035"},
}

var brows: Array[Node3D] = []
var eyes: Array[Node3D] = []
var mouth: MeshInstance3D
var talking := false
var blink_at := 2.0
var age := 0.0
var sitting := false

static func from_look(who: String, club_color: Color) -> Person:
	assert(LOOKS.has(who), "nobody is called " + who)
	var look: Dictionary = LOOKS[who]
	var p := Person.new()
	p.dress(SKIN[look.skin], Color(look.hair), 1, Color(look.coat), Color(look.legs))
	p._recolour(Color(look.coat), Color(look.hair), Color(look.legs))
	p._wear(look, club_color)
	p._face(Color(look.hair), look.has("old"))
	return p

## A player. With a coat colour they are in their own clothes instead of the kit.
static func from_card(card: PlayerCard, kit: Kit, coat := Color.TRANSPARENT) -> Person:
	var p := Person.new()
	var trousers := Color("2f3440")
	var hair := Footballer.HAIR[card.hair % Footballer.HAIR.size()]
	var own := coat.a > 0.0
	p.dress(_tone(card), hair, card.number, coat if own else kit.shirt, trousers if own else kit.shorts)
	if own:
		p._recolour(coat, hair, trousers)
		p._ball(p.chest, Vector3(0, 0.50, 0.058), Vector3(0.056, 0.062, 0.045), Mesher.paint(kit.shirt, 0.8))
	p._face(hair, card.age >= 32)
	return p

## The skin colour here that is closest to the face the player has on the pitch.
static func _tone(card: PlayerCard) -> Color:
	var look := card.look % Footballer.looks() ## also loads the list
	var t: Array = Footballer.info.tones[look]
	var want := Color(t[0], t[1], t[2]).get_luminance()
	var best := SKIN[0]
	for c in SKIN:
		if absf(c.get_luminance() - want) < absf(best.get_luminance() - want):
			best = c
	return best

## Town people wear long sleeves, trousers and no number.
func _recolour(coat: Color, hair: Color, legs: Color) -> void:
	for n in chest.get_children():
		if n is Label3D:
			n.queue_free()
	var cloth := Mesher.paint(coat, 0.9)
	for i in 2:
		(arm[i].get_child(1) as MeshInstance3D).material_override = cloth
		Mesher.add(fore[i], Mesher.loft([[-0.245, .034, .034], [-0.20, .040, .040], [-0.05, .046, .046], [0.03, .044, .044]], 12), cloth)
		_ball(arm[i], Vector3(0.03 if i == 0 else -0.03, -0.01, 0), Vector3(0.075, 0.066, 0.07), cloth)
	(head.get_child(1) as MeshInstance3D).material_override = Mesher.paint(hair, 0.95)
	var trousers := Mesher.paint(legs, 0.9)
	for i in 2:
		(thigh[i].get_child(0) as MeshInstance3D).material_override = trousers
		(shin[i].get_child(0) as MeshInstance3D).visible = false
		Mesher.add(shin[i], Mesher.loft([[-0.42, .062, .072], [-0.2, .066, .074], [0.03, .068, .074]], 12), trousers)
		(shin[i].get_child(1) as MeshInstance3D).material_override = Mesher.paint(Color("2b2320"), 0.7)

func _face(hair: Color, old: bool) -> void:
	var skin: Color = (head.get_child(0) as MeshInstance3D).material_override.albedo_color
	var white := Mesher.paint(Color("f7f3ea"), 0.35)
	var dark := Mesher.paint(Color("1d1614"), 0.25)
	for side: float in [-1.0, 1.0]:
		var eye := _ball(head, Vector3(side * 0.033, 0.142, 0.092), Vector3(0.0155, 0.0135, 0.008), white)
		_ball(head, Vector3(side * 0.0325, 0.142, 0.0985), Vector3(0.0075, 0.0085, 0.0045), dark)
		eyes.append(eye)
		var brow := Node3D.new()
		brow.position = Vector3(side * 0.034, 0.166, 0.099)
		head.add_child(brow)
		var b := Mesher.block(brow, Vector3(0.036, 0.0075, 0.012), Vector3.ZERO, Mesher.paint(hair.darkened(0.15), 0.95))
		b.rotation.z = side * -0.10
		b.rotation.y = side * 0.32
		brows.append(brow)
		_ball(head, Vector3(side * 0.087, 0.125, 0.0), Vector3(0.012, 0.024, 0.017), Mesher.paint(skin.darkened(0.06), 0.65))
		if old:
			_ball(head, Vector3(side * 0.036, 0.122, 0.0925), Vector3(0.017, 0.004, 0.005), Mesher.paint(skin.darkened(0.16), 0.8))
	_ball(head, Vector3(0, 0.115, 0.106), Vector3(0.0145, 0.022, 0.017), Mesher.paint(skin.lerp(Color("d8765a"), 0.16), 0.6))
	mouth = _ball(head, Vector3(0, 0.070, 0.0935), Vector3(0.024, 0.0035, 0.009), Mesher.paint(skin.lerp(Color("5a1d1c"), 0.7), 0.6))

func _wear(look: Dictionary, club_color: Color) -> void:
	var hair := Mesher.paint(Color(look.hair), 0.95)
	var under := Mesher.paint(Color(look.under), 0.9)
	## The open collar shows what is worn under the coat.
	_ball(chest, Vector3(0, 0.50, 0.058), Vector3(0.056, 0.062, 0.045), under)
	if look.has("tie"):
		Mesher.block(chest, Vector3(0.03, 0.24, 0.012), Vector3(0, 0.36, 0.118), Mesher.paint(Color(look.tie), 0.6)).rotation.x = -0.05
		for side: float in [-1.0, 1.0]:
			var lapel := Mesher.block(chest, Vector3(0.045, 0.2, 0.012), Vector3(side * 0.045, 0.42, 0.108), Mesher.paint(Color(look.coat).lightened(0.09), 0.8))
			lapel.rotation = Vector3(-0.08, 0, side * 0.3)
	if look.has("apron"):
		Mesher.add(chest, Mesher.loft([[-0.03, .128, .100, .016], [0.10, .134, .102, .018], [0.24, .128, .104, .020], [0.36, .098, .100, .026]]), Mesher.paint(Color(look.apron), 0.95))
	if look.has("cap"):
		var cap := Mesher.paint(Color(look.cap), 1.0)
		Mesher.add(head, Mesher.loft([[0.195, .098, .112], [0.225, .108, .122, .004], [0.262, .094, .108, .006], [0.282, .05, .06], [0.286, .01, .01]]), cap)
		_ball(head, Vector3(0, 0.203, 0.118), Vector3(0.078, 0.009, 0.05), cap)
	if look.has("beard"):
		var beard := Mesher.paint(Color(look.beard), 1.0)
		_ball(head, Vector3(0, 0.050, 0.060), Vector3(0.066, 0.046, 0.046), beard)
		for side: float in [-1.0, 1.0]:
			_ball(head, Vector3(side * 0.064, 0.085, 0.030), Vector3(0.026, 0.05, 0.04), beard)
			_ball(head, Vector3(side * 0.018, 0.090, 0.098), Vector3(0.022, 0.009, 0.011), beard).rotation.z = side * -0.25
	if look.has("stubble"):
		_ball(head, Vector3(0, 0.052, 0.048), Vector3(0.062, 0.038, 0.048), Mesher.paint(SKIN[look.skin].darkened(0.28), 1.0))
	if look.has("bun"):
		_ball(head, Vector3(0, 0.262, -0.055), Vector3(0.052, 0.05, 0.05), hair)
		if look.has("grey"):
			_ball(head, Vector3(0.03, 0.222, 0.066), Vector3(0.022, 0.016, 0.03), Mesher.paint(Color("9c948c"), 1.0))
	if look.has("bob"):
		Mesher.add(head, Mesher.loft([[0.045, .092, .058, -.045], [0.10, .104, .088, -.03], [0.17, .102, .112, -.008], [0.225, .092, .106, -.002], [0.262, .062, .075], [0.284, .012, .02]]), hair)
		_ball(head, Vector3(0.02, 0.198, 0.088), Vector3(0.062, 0.02, 0.024), hair).rotation.z = 0.2
	if look.has("plaits"):
		for side: float in [-1.0, 1.0]:
			for i in 5:
				_ball(head, Vector3(side * (0.092 + i * 0.004), 0.07 - i * 0.042, 0.012 + i * 0.008), Vector3(0.022, 0.027, 0.022) * (1.0 - i * 0.07), hair)
	if look.has("sleek"):
		_ball(head, Vector3(-0.012, 0.222, 0.028), Vector3(0.082, 0.036, 0.082), hair)
	if look.has("bald"):
		var skin: Material = (head.get_child(0) as MeshInstance3D).material_override
		_ball(head, Vector3(0, 0.215, 0.012), Vector3(0.082, 0.056, 0.095), skin)
	if look.has("glasses"):
		var frame := Mesher.paint(Color(look.glasses), 0.35)
		for side: float in [-1.0, 1.0]:
			var ring := TorusMesh.new()
			ring.inner_radius = 0.0205
			ring.outer_radius = 0.025
			var r := Mesher.add(head, ring, frame, Vector3(side * 0.034, 0.141, 0.108))
			r.rotation.x = PI / 2.0
			Mesher.block(head, Vector3(0.003, 0.004, 0.10), Vector3(side * 0.078, 0.146, 0.06), frame).rotation.y = side * -0.42
		Mesher.block(head, Vector3(0.02, 0.004, 0.004), Vector3(0, 0.146, 0.112), frame)
	if look.has("phones"):
		var plastic := Mesher.paint(Color(look.phones), 0.4)
		for side: float in [-1.0, 1.0]:
			_ball(head, Vector3(side * 0.107, 0.13, -0.004), Vector3(0.018, 0.036, 0.034), plastic)
		var band := TorusMesh.new()
		band.inner_radius = 0.105
		band.outer_radius = 0.118
		var b := Mesher.add(head, band, plastic, Vector3(0, 0.175, -0.012))
		b.rotation.x = PI / 2.0
		b.scale = Vector3(1.0, 1.0, 1.12)
	if look.has("scarf"):
		for i in 2:
			var ring := TorusMesh.new()
			ring.inner_radius = 0.05
			ring.outer_radius = 0.098
			var r := Mesher.add(chest, ring, Mesher.paint(club_color if i == 0 else Color("f1efe6"), 1.0), Vector3(0, 0.535 + i * 0.026, 0.005))
			r.scale = Vector3(1.08, 0.62, 1.0)
		Mesher.block(chest, Vector3(0.062, 0.26, 0.024), Vector3(0.05, 0.39, 0.118), Mesher.paint(club_color, 1.0)).rotation.z = 0.05
	if look.has("big"):
		chest.scale = Vector3(1.14, 1.0, 1.1)
		head.scale = Vector3(0.95, 1.0, 0.97)

func _ball(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 20
	s.rings = 12
	var i := Mesher.add(parent, s, mat, at)
	i.scale = size
	return i

func sit() -> void:
	sitting = true
	for i in 2:
		thigh[i].rotation.x = -1.5
		shin[i].rotation.x = 1.5
		arm[i].rotation.x = -0.5
		fore[i].rotation.x = -0.7

## Breathing, blinking and talking.
func _process(dt: float) -> void:
	age += dt
	hips.position.y = (0.56 if sitting else 0.93) + sin(age * 1.7) * 0.003
	var open := 0.0
	if talking:
		open = maxf(0.0, sin(age * 17.0) * 0.6 + sin(age * 11.3) * 0.5)
	mouth.scale.y = lerpf(mouth.scale.y, 0.0035 + open * 0.010, minf(1.0, dt * 22.0))
	head.rotation.x = lerpf(head.rotation.x, sin(age * 6.0) * 0.035 if talking else 0.0, minf(1.0, dt * 6.0))
	head.rotation.y = sin(age * 0.6) * 0.07
	head.rotation.z = sin(age * 0.43) * 0.02
	var shut := age > blink_at
	for e in eyes:
		e.scale.y = 0.0135
	if shut:
		blink_at = age + 2.0 + fmod(age * 7.3, 2.6)
	for i in 2:
		arm[i].rotation.z = -0.06 if i == 0 else 0.06
	if sitting:
		return
	## Most people talk with one hand.
	var wave := -0.95 + sin(age * 2.3) * 0.28 + sin(age * 5.1) * 0.12 if talking else -0.18
	fore[1].rotation.x = lerpf(fore[1].rotation.x, wave, minf(1.0, dt * 5.0))
	fore[1].rotation.y = lerpf(fore[1].rotation.y, -0.5 if talking else 0.0, minf(1.0, dt * 5.0))
	arm[1].rotation.x = lerpf(arm[1].rotation.x, -0.22 if talking else 0.0, minf(1.0, dt * 5.0))
	fore[0].rotation.x = -0.18
