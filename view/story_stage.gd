class_name StoryStage
extends Node3D
## The place where a scene happens, the people in it, and a camera that watches whoever is speaking.
## Places outside are the real ground, so they show what you have built.
const SETS := {
	"gate": {"at": Vector3(0, 0, 82.4), "outside": true},
	"touch": {"at": Vector3(9, 0, 30), "outside": true},
	"centre": {"at": Vector3(0, 0, 2.0), "outside": true},
	"centre_night": {"at": Vector3(0, 0, 2.0), "outside": true, "night": true},
	"night": {"at": Vector3(9, 0, 30), "outside": true, "night": true},
	"board": {"at": Vector3(0, 0, -35.8), "outside": true},
	"stand": {"at": Vector3(2, 1.64, -41.0), "outside": true},
	"roof": {"at": Vector3(74, 9, 70), "outside": true, "face": 0.72},
	"street": {"at": Vector3(0, 0, 94), "outside": true},
	"wash": {"at": Vector3.ZERO}, "wick": {"at": Vector3.ZERO}, "registry": {"at": Vector3.ZERO}, "shed": {"at": Vector3.ZERO},
}
const COAT := Color("6e4a2c") ## Ebenezer Osei's match coat

var people := {} ## name in Cast to Person
var cam := Camera3D.new()
var stadium: Stadium
var turning: Array[Node3D] = [] ## washing going round
var home := Transform3D() ## where the scene stands and which way it faces
var spots := {}
var eye := Vector3.ZERO
var look := Vector3.ZERO
var fov := 30.0
var room := 1.0 ## how wide the wide shot is

func setup(scene: Dictionary, club: Club) -> void:
	var place: Dictionary = SETS[scene["set"]]
	var story := club.story
	home = Transform3D(Basis(Vector3.UP, place.get("face", 0.0)), place.at)
	if place.has("outside"):
		stadium = Stadium.new()
		add_child(stadium)
		stadium.build(club.levels, Color(club.shirt), Color("1b2f6b"), 0.92 if scene.has("crowd") else 0.0, club.name, _sky(place, club), club.look())
		if stadium.linesman != null:
			stadium.linesman.idle = true
	else:
		_indoors()
	match scene["set"]:
		"gate": _gate(club)
		"board":
			home.origin.x = Stadium.board_at(club.levels.stadium).x
			if club.levels.stadium > 1: ## it hangs too high to be seen from here, so it has been let down for cleaning
				stadium.scoreboard.position = home.origin + Vector3(0, 3.5, -1.9)
		"roof": _roof()
		"street": _street(story)
		"wash": _wash()
		"wick": _wick()
		"registry": _registry()
		"shed": _shed(scene.id, story)
	var cast: Array = scene.cast
	for i in cast.size():
		var p := _person(cast[i], scene, club)
		add_child(p)
		var side := i - (cast.size() - 1) / 2.0
		var gap := 0.95 if cast.size() < 4 else 0.82
		p.transform = home * Transform3D(Basis(Vector3.UP, -side * 0.34), Vector3(side * gap, 0, absf(side) * 0.16))
		if scene["set"] == "stand":
			p.sit()
		people[cast[i]] = p
	room = maxf(1.5 if scene["set"] == "gate" else 1.0, cast.size() * 0.42)
	if stadium != null and stadium.linesman != null and scene["set"] in ["gate", "touch", "night", "centre"]:
		stadium.linesman.position = home * Vector3(cast.size() * 0.5 + 0.75, 0, 0.2)
		stadium.linesman.rotation.y = -0.4
	add_child(cam)
	cam.far = 3000.0
	cam.make_current()
	watch("")
	_move(1.0)

## Scenes show the day as it is, but rain and dark would hide a face, so those wait for the match.
func _sky(place: Dictionary, club: Club) -> String:
	if place.has("night"):
		return "night"
	var kind := club.weather()
	return kind if kind in ["afternoon", "dusk", "snow"] else "dusk"

func _person(who: String, scene: Dictionary, club: Club) -> Person:
	if not who in ["captain", "kid"]:
		return Person.from_look(who, Color(club.shirt))
	var story := club.story
	var coat := Color.TRANSPARENT
	if who == "kid" and scene.id == "whistle": ## straight off the pitch, on one side or the other
		if story.flags.has("sold_kid"):
			return Person.from_card(story.card(who), League.kit_of(League.rival(1)))
	elif who == "kid" and "pocket" in story.seen and (scene.get("moment", "") != "kickoff" or story.flags.has("sold_kid")):
		coat = COAT
	if who == "captain" and club.player(int(story.people.captain.id)) == null:
		coat = Color("39465c")
	return Person.from_card(story.card(who), club.kit(), coat)

## Point the camera at a speaker, or at everybody.
func watch(who: String) -> void:
	for name: String in people:
		people[name].talking = name == who
	if people.has(who):
		var p: Person = people[who]
		var front := p.transform.basis.z.normalized()
		var side := front.cross(Vector3.UP)
		var head := p.position + Vector3(0, 1.62 - (0.37 if p.sitting else 0.0), 0)
		eye = head + front * 2.05 + side * 0.45 + Vector3(0, 0.02, 0)
		look = head + Vector3(0, -0.17, 0) + side * -0.24
		fov = 27.0
	else:
		eye = home * Vector3(-0.9 * room, 1.75, 4.6 * room)
		look = home * Vector3(0, 1.25, 0)
		fov = 36.0

func hush() -> void:
	for name: String in people:
		people[name].talking = false

func _move(k: float) -> void:
	cam.position = cam.position.lerp(eye, k)
	cam.fov = lerpf(cam.fov, fov, k)
	cam.set_meta("look", cam.get_meta("look", look).lerp(look, k))
	cam.look_at(cam.get_meta("look"))

func _process(dt: float) -> void:
	_move(1.0 - exp(-dt * 5.0))
	for d in turning:
		d.rotation.z += dt * 2.2

# --- Outside --------------------------------------------------------------

func _sign(parent: Node3D, text: String, at: Vector3, size: float, color: Color, turn := 0.0) -> Label3D:
	var t := Label3D.new()
	t.text = text
	t.font = UiKit.font(800)
	t.font_size = 128
	t.pixel_size = size
	t.outline_size = 0
	t.modulate = color
	t.shaded = true
	t.position = at
	t.rotation.y = turn
	parent.add_child(t)
	return t

func _tube(parent: Node3D, r: float, h: float, at: Vector3, mat: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	return Mesher.add(parent, c, mat, at)

func _gate(club: Club) -> void:
	var brick := Mesher.paint(Color("6f4437"), 0.95)
	var cap := Mesher.paint(Color("c9bfa8"), 0.9)
	var iron := Mesher.paint(Color("23302b"), 0.5)
	var g := Node3D.new()
	g.position = Vector3(0, 0, 80)
	add_child(g)
	for x: float in [-1.0, 1.0]:
		Mesher.block(g, Vector3(0.8, 3.4, 0.8), Vector3(x * 2.4, 1.7, 0), brick)
		Mesher.block(g, Vector3(1.0, 0.2, 1.0), Vector3(x * 2.4, 3.5, 0), cap)
		Mesher.block(g, Vector3(30, 2.3, 0.4), Vector3(x * 17.8, 1.15, 0), brick)
		Mesher.block(g, Vector3(30, 0.15, 0.55), Vector3(x * 17.8, 2.35, 0), cap)
	## The bars stand open once you have learnt to lift.
	for x: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position = Vector3(x * 2.0, 0, 0)
		leaf.rotation.y = x * -1.1
		g.add_child(leaf)
		for i in 7:
			_tube(leaf, 0.025, 2.3, Vector3(-x * (0.1 + i * 0.29), 1.3, 0), iron)
		for y: float in [0.3, 1.4, 2.3]:
			Mesher.block(leaf, Vector3(1.95, 0.06, 0.05), Vector3(-x * 0.97, y, 0), iron)
	Mesher.block(g, Vector3(5.6, 0.75, 0.14), Vector3(0, 4.0, 0), iron)
	_sign(g, club.name.to_upper() if club.story.seen.size() > 0 else "T   LLOW  LA E", Vector3(0, 4.0, 0.09), 0.0036, Color("efe6cf"))
	if "laundry" in club.story.seen:
		## The officers' board.
		var b := Node3D.new()
		b.position = Vector3(2.4, 1.75, 0.45)
		g.add_child(b)
		Mesher.block(b, Vector3(0.7, 0.62, 0.04), Vector3.ZERO, Mesher.paint(Color("1f3a2c"), 0.9))
		var rows := ["GROUNDSMAN, W. TARRANT", "GOOSE"]
		if club.story.flags.get("treasurer", "") == "painted" or "pocket" in club.story.seen:
			rows.insert(1, "TREASURER, C. OSEI")
		_sign(b, "\n".join(rows), Vector3(0, 0, 0.03), 0.00036, Color("efe6cf"))

func _roof() -> void:
	var b := Node3D.new()
	b.transform = home
	add_child(b)
	var wall := Mesher.paint(Color("94614b"), 0.95)
	var tar := Mesher.paint(Color("4c4f52"), 1.0)
	var steel := Mesher.paint(Color("aeb6ba"), 0.4)
	Mesher.block(b, Vector3(11, 9, 9), Vector3(0, -4.55, 0.5), wall)
	Mesher.block(b, Vector3(10.6, 0.1, 8.6), Vector3(0, 0.0, 0.5), tar)
	for x: float in [-1.0, 1.0]:
		Mesher.block(b, Vector3(0.3, 0.45, 9), Vector3(x * 5.35, 0.2, 0.5), wall)
	Mesher.block(b, Vector3(11, 0.45, 0.3), Vector3(0, 0.2, -3.85), wall)
	## A mast made of a clothes prop, three coat hangers and hope.
	_tube(b, 0.04, 4.2, Vector3(-1.9, 2.1, -1.4), steel)
	for i in 3:
		var h := Node3D.new()
		h.position = Vector3(-1.9, 2.7 + i * 0.55, -1.4)
		h.rotation.y = i * 0.9
		b.add_child(h)
		for s: float in [-1.0, 1.0]:
			Mesher.block(h, Vector3(0.62, 0.025, 0.025), Vector3(s * 0.28, -0.1, 0), steel).rotation.z = s * -0.4
		Mesher.block(h, Vector3(1.1, 0.025, 0.025), Vector3(0, -0.22, 0), steel)
	## The desk: a crate, a mixer, a mug.
	Mesher.block(b, Vector3(1.2, 0.75, 0.6), Vector3(1.75, 0.42, -1.1), Mesher.paint(Color("a9834f"), 0.95))
	Mesher.block(b, Vector3(0.7, 0.12, 0.4), Vector3(1.7, 0.86, -1.1), Mesher.paint(Color("2a2d33"), 0.4))
	for i in 5:
		_tube(b, 0.025, 0.05, Vector3(1.45 + i * 0.12, 0.94, -1.02), Mesher.paint([Color("e4572e"), Color("f0a51e"), Color("5fbf6b"), Color("5bb0e8"), Color.WHITE][i], 0.5))
	_tube(b, 0.05, 0.11, Vector3(2.2, 0.86, -1.0), Mesher.paint(Color("c8102e"), 0.5))
	var vent := Mesher.paint(Color("d8dcdd"), 0.5)
	for i in 3:
		_tube(b, 0.16, 0.7, Vector3(3.4, 0.35, -2.2 + i * 0.9), vent)

func _street(story: Story) -> void:
	var g := Node3D.new()
	g.position = Vector3(0, 0, 91.5)
	add_child(g)
	var wall := Mesher.paint(Color("94614b"), 0.95)
	Mesher.block(g, Vector3(13, 6.4, 1.0), Vector3(0, 3.2, -0.5), wall)
	Mesher.block(g, Vector3(40, 0.08, 9), Vector3(0, 0.03, 4), Mesher.paint(Color("8d8f8c"), 1.0))
	Mesher.block(g, Vector3(9.4, 0.8, 0.25), Vector3(0, 3.7, 0.1), Mesher.paint(Color("2f6f73"), 0.7))
	_sign(g, "OSEI LAUNDERETTE", Vector3(0, 3.7, 0.25), 0.0045, Color("f7f1df"))
	var slat := Mesher.paint(Color("9aa3a6"), 0.5)
	for i in 14:
		Mesher.block(g, Vector3(6.6, 0.2, 0.08), Vector3(0, 0.25 + i * 0.22, 0.03), slat).rotation.x = 0.22
	_sign(g, "STILL OWING", Vector3(0, 1.95, 0.16), 0.0072, Color("8c1c1c")).rotation.z = 0.03
	for x: float in [-1.0, 1.0]:
		Mesher.block(g, Vector3(1.3, 1.5, 0.15), Vector3(x * 4.7, 1.9, 0.0), Mesher.paint(Color("31424a"), 0.2))

# --- Inside ---------------------------------------------------------------

func _indoors() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0b0f0e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b9c6d8")
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	env.ssao_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.4
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

func _room(wall: Color, floor_color: Color, light: Color, power: float, ambient: float) -> void:
	var w := Mesher.paint(wall, 0.95)
	Mesher.block(self, Vector3(9, 3.4, 0.2), Vector3(0, 1.7, -2.4), w)
	for x: float in [-1.0, 1.0]:
		Mesher.block(self, Vector3(0.2, 3.4, 9), Vector3(x * 4.5, 1.7, 2.0), w)
	Mesher.block(self, Vector3(9, 0.1, 9), Vector3(0, -0.05, 2.0), Mesher.paint(floor_color, 0.8))
	Mesher.block(self, Vector3(9, 0.1, 9), Vector3(0, 3.4, 2.0), w)
	var key := OmniLight3D.new()
	key.position = Vector3(1.7, 2.9, 2.6)
	key.light_color = light
	key.light_energy = power
	key.omni_range = 9.0
	key.shadow_enabled = true
	key.shadow_blur = 2.0
	add_child(key)
	var back := OmniLight3D.new()
	back.position = Vector3(-2.6, 2.6, -1.2)
	back.light_color = light.lerp(Color("9fc0ff"), 0.6)
	back.light_energy = power * 0.5
	back.omni_range = 6.0
	add_child(back)
	for n in get_children():
		if n is WorldEnvironment:
			n.environment.ambient_light_energy = ambient

func _wash() -> void:
	_room(Color("a9cfc8"), Color("d9d2c0"), Color("fff4e2"), 2.4, 0.5)
	var white := Mesher.paint(Color("eef0ee"), 0.35)
	var chrome := Mesher.paint(Color("aab3b6"), 0.25)
	var glass := Mesher.paint(Color("20343a"), 0.1)
	for i in 5:
		var m := Node3D.new()
		m.position = Vector3(-3.4 + i * 1.7, 0, -1.9)
		add_child(m)
		Mesher.block(m, Vector3(1.2, 1.35, 0.8), Vector3(0, 0.68, 0), white)
		Mesher.block(m, Vector3(1.1, 0.16, 0.03), Vector3(0, 1.22, 0.41), chrome)
		_sign(m, str(i + 3), Vector3(0.44, 1.22, 0.43), 0.0009, Color("20343a"))
		var ring := TorusMesh.new()
		ring.inner_radius = 0.27
		ring.outer_radius = 0.35
		Mesher.add(m, ring, chrome, Vector3(0, 0.66, 0.41)).rotation.x = PI / 2.0
		var pane := _tube(m, 0.28, 0.02, Vector3(0, 0.66, 0.40), glass)
		pane.rotation.x = PI / 2.0
		var drum := Node3D.new()
		drum.position = Vector3(0, 0.66, 0.42)
		m.add_child(drum)
		if i != 3: ## machine six is resting
			for j in 5:
				var c := Color.from_hsv(fmod(i * 0.31 + j * 0.17, 1.0), 0.5, 0.85)
				var s := SphereMesh.new()
				s.radius = 0.09
				s.height = 0.12
				Mesher.add(drum, s, Mesher.paint(c, 0.9), Vector3(cos(j * 1.25) * 0.15, sin(j * 1.25) * 0.15, 0.0))
			turning.append(drum)
	Mesher.block(self, Vector3(8.2, 0.07, 0.5), Vector3(0, 2.0, -2.1), Mesher.paint(Color("a9834f"), 0.9))
	for i in 9:
		for j in 2 + i % 3:
			Mesher.block(self, Vector3(0.56, 0.11, 0.36), Vector3(-3.6 + i * 0.9, 2.1 + j * 0.12, -2.1),
				Mesher.paint([Color("f4f1e6"), Color("7fb2c9"), Color("e3a08a"), Color("f1d58a")][(i + j) % 4], 1.0))
	_sign(self, "CHECK THE POCKETS", Vector3(0, 2.92, -2.28), 0.0026, Color("20494c"))

func _wick() -> void:
	_room(Color("5d3a26"), Color("3a271b"), Color("ffc98a"), 2.6, 0.22)
	var oak := Mesher.paint(Color("7b4a2a"), 0.5)
	var brass := Mesher.paint(Color("d9a94a"), 0.25)
	Mesher.block(self, Vector3(8.4, 1.1, 0.7), Vector3(0, 0.55, -0.75), oak)
	Mesher.block(self, Vector3(8.6, 0.08, 0.9), Vector3(0, 1.12, -0.75), Mesher.paint(Color("8f5a34"), 0.25))
	for i in 4:
		_tube(self, 0.035, 0.42, Vector3(1.2 + i * 0.28, 1.35, -0.9), brass)
		_tube(self, 0.05, 0.16, Vector3(1.2 + i * 0.28, 1.62, -0.9), Mesher.paint([Color("c8102e"), Color("1f3a2c"), Color("20466b"), Color("f0ece0")][i], 0.5))
	for y: float in [1.5, 2.15]:
		Mesher.block(self, Vector3(3.0, 0.05, 0.3), Vector3(-2.6, y, -2.2), oak)
		for i in 11:
			_tube(self, 0.045, 0.32, Vector3(-3.9 + i * 0.26, y + 0.18, -2.2), Mesher.paint([Color("7a3b1e"), Color("2f5d3a"), Color("caa24a"), Color("6a2a2a")][(i * 3 + int(y)) % 4], 0.15))
	Mesher.block(self, Vector3(2.0, 1.15, 0.06), Vector3(1.5, 2.25, -2.27), brass)
	Mesher.block(self, Vector3(1.86, 1.02, 0.07), Vector3(1.5, 2.25, -2.26), Mesher.paint(Color("cfc6ae"), 0.8))
	var ink := Mesher.paint(Color("6e6654"), 1.0)
	for i in 90: ## three thousand people, more or less
		Mesher.block(self, Vector3(0.05, 0.07, 0.02), Vector3(0.66 + (i % 15) * 0.12 + (i / 15 % 2) * 0.05, 1.86 + (i / 15) * 0.13, -2.21), ink)

func _registry() -> void:
	_room(Color("8b9384"), Color("6d6455"), Color("ffeccb"), 1.7, 0.42)
	var green := Mesher.paint(Color("5b6b60"), 0.5)
	var paper := Mesher.paint(Color("efe9d6"), 0.95)
	for i in 7:
		if i in [3]:
			continue
		for j in 4:
			Mesher.block(self, Vector3(0.86, 0.5, 0.6), Vector3(-3.0 + i * 1.0, 0.27 + j * 0.53, -1.95), green)
			Mesher.block(self, Vector3(0.24, 0.05, 0.05), Vector3(-3.0 + i * 1.0, 0.33 + j * 0.53, -1.63), Mesher.paint(Color("c6bda0"), 0.4))
	for i in 12: ## what does not fit in the cabinets
		Mesher.block(self, Vector3(0.5, 0.10, 0.36), Vector3(-3.0 + (i % 4) * 2.0 + (i % 3) * 0.04, 2.22 + (i / 4) * 0.1, -1.95), paper)
	Mesher.block(self, Vector3(1.0, 1.3, 0.05), Vector3(0, 2.2, -2.27), Mesher.paint(Color("dfe9ee"), 0.3)).material_override.emission_enabled = true
	Mesher.block(self, Vector3(1.1, 0.06, 0.08), Vector3(0, 2.2, -2.24), Mesher.paint(Color("6d6455"), 0.9))
	var desk := Mesher.paint(Color("6a4a30"), 0.5)
	Mesher.block(self, Vector3(2.2, 0.08, 0.8), Vector3(0, 0.98, 0.62), desk)
	Mesher.block(self, Vector3(2.0, 0.9, 0.6), Vector3(0, 0.48, 0.55), desk)
	Mesher.block(self, Vector3(0.3, 0.01, 0.42), Vector3(-0.1, 1.03, 0.7), paper)
	Mesher.block(self, Vector3(0.42, 0.03, 0.05), Vector3(0.25, 1.04, 0.72), Mesher.paint(Color("c8a24a"), 0.5)).rotation.y = 0.2
	for j in 8:
		Mesher.block(self, Vector3(0.32, 0.035, 0.44), Vector3(-0.75, 1.04 + j * 0.036, 0.65), paper).rotation.y = j * 0.06
	_tube(self, 0.02, 0.4, Vector3(0.75, 1.2, 0.6), Mesher.paint(Color("c8a24a"), 0.3))
	var shade := Mesher.paint(Color("2f7a55"), 0.3)
	Mesher.block(self, Vector3(0.42, 0.1, 0.16), Vector3(0.75, 1.42, 0.62), shade)

func _shed(id: String, story: Story) -> void:
	_room(Color("6b543d"), Color("4a3d30"), Color("ffd9a0"), 2.6, 0.24)
	var plank := Mesher.paint(Color("4a392a"), 1.0)
	for i in 13:
		Mesher.block(self, Vector3(0.03, 3.4, 0.03), Vector3(-4.2 + i * 0.7, 1.7, -2.28), plank)
	var bare := not story.flags.has("tarp") and not "old_stand_late" in story.seen and id != "old_stand"
	var old := Mesher.paint(Color("2c2118"), 0.95)
	var b := Node3D.new()
	b.position = Vector3(-0.75, 2.05 if bare else 1.0, -1.25)
	add_child(b)
	if bare or id in ["beam", "pencil", "old_stand_late"]:
		## Cracked across, two thirds of the way through.
		Mesher.block(b, Vector3(3.6, 0.42, 0.36), Vector3(-1.95, 0.02, 0), old).rotation.z = 0.02
		Mesher.block(b, Vector3(3.6, 0.42, 0.36), Vector3(1.95, 0.02, 0), old).rotation.z = -0.02
		var split := Mesher.paint(Color("c39a63"), 1.0)
		for i in 9:
			var y := -0.17 + i * 0.043
			Mesher.block(b, Vector3(0.16 + 0.10 * (i * 7 % 4) * 0.3, 0.035, 0.33), Vector3(0.03 * ((i * 5) % 3 - 1), y, 0), split).rotation.z = 0.5 * ((i % 2) * 2 - 1)
		_sign(b, "GOOD FOR 800.  A. ROOK", Vector3(2.3, 0.03, 0.2), 0.0014, Color("d8c9a4")).rotation.z = -0.02
	else:
		var tarp := Mesher.paint(Color("3c5b43"), 0.9)
		Mesher.block(b, Vector3(7.4, 0.6, 0.56), Vector3.ZERO, tarp)
		for i in 5:
			Mesher.block(b, Vector3(0.05, 0.64, 0.6), Vector3(-2.9 + i * 1.45, 0, 0), Mesher.paint(Color("c9bfa8"), 1.0))
	var steel := Mesher.paint(Color("7b8488"), 0.4)
	if bare:
		_tube(self, 0.07, 1.85, Vector3(-0.33, 0.92, -1.25), steel)
		Mesher.block(self, Vector3(0.4, 0.05, 0.4), Vector3(-0.33, 1.83, -1.25), steel)
	else:
		for x: float in [-2.4, 2.4]:
			for s: float in [-1.0, 1.0]:
				Mesher.block(self, Vector3(0.09, 0.85, 0.09), Vector3(x + s * 0.2, 0.38, -1.25), plank).rotation.z = s * 0.24
	## Tools on the wall.
	for i in 3:
		_tube(self, 0.02, 1.5, Vector3(-3.4 + i * 0.35, 1.9, -2.2), Mesher.paint(Color("a9834f"), 0.9))
		Mesher.block(self, Vector3(0.3, 0.06, 0.05), Vector3(-3.4 + i * 0.35, 1.15, -2.2), steel)
