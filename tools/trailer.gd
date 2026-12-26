extends SceneTree
## Films the trailer inside the real game. Cuts land on the bars of the music made by tools/bake/audio.py.
## tools/trailer.sh runs this, adds the music and writes media/.
const END := 64.0
var t := 0.0
var next := 0
var main: Node
var view: MatchView
var drop: Backdrop
var aim := Callable() ## moves the camera after everything else has run
var shot_t := 0.0
var title := Label.new()
var small := Label.new()
var bar := ColorRect.new()
var black := ColorRect.new()
var plate := CanvasLayer.new()
var club: Club
var cues: Array[Array] = []

class Late extends Node:
	var run: Callable
	func _process(dt: float) -> void:
		run.call(dt)

func _init() -> void:
	_start.call_deferred()

func _start() -> void:
	main = load("res://main.tscn").instantiate()
	main.folder = "user://trailer_"
	root.add_child(main)
	Settings.quality = 2
	Settings.fullscreen = false
	Settings.apply(root)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), true)
	UiKit.clear(main.ui)
	club = TrailerMatch.club()
	_plate()
	_cues()
	var late := Late.new()
	late.process_priority = 1000
	late.run = _tick
	root.add_child(late)

func _plate() -> void:
	plate.layer = 50
	root.add_child(plate)
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	plate.add_child(black)
	bar.color = UiKit.GOLD
	plate.add_child(bar)
	for l: Label in [title, small]:
		l.add_theme_color_override("font_color", UiKit.CHALK)
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 3)
		l.add_theme_constant_override("shadow_outline_size", 22)
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
		plate.add_child(l)
	title.add_theme_font_override("font", UiKit.head(800))
	small.add_theme_font_override("font", UiKit.head(600))
	small.add_theme_color_override("font_color", UiKit.GOLD)

# --- Building shots -----------------------------------------------------

func _levels(n: int) -> Dictionary:
	return {"stadium": n, "pitch": n, "training": n, "academy": n}

func _ground(level: int, sky: String, camera := Callable()) -> void:
	view = null
	main.force_weather = sky
	drop = main._backdrop(_levels(level), "c8102e", 0.92, "Riverside FC", sky)
	UiKit.clear(main.ui)
	aim = camera

func _person(key: String) -> PlayerCard:
	return club.squad.filter(func(p: PlayerCard) -> bool: return p.story == key)[0]

## A real scene from the game, starting at one of its lines.
func _scene(s: StoryScreen, line: int) -> void:
	aim = Callable()
	main._scene(s, club.kit())
	s.modulate.a = 1.0
	s.at = line
	s._say(s.lines[line][0], s.lines[line][1])
	s.reveal = 18.0

## Play a seeded match up to `lead` ticks before `goal_at`, then let it run.
func _match(at_seed: int, goal_at: int, lead: int, level: int, sky: String, hud := false, camera := Callable()) -> void:
	drop = null
	view = MatchView.new()
	view.autoplay = true
	view.skip_intro = true
	UiKit.clear(main.ui)
	main._set_world(view)
	view.setup(TrailerMatch.sim(club, at_seed, 5), 0, _levels(level), 0.95, sky)
	for i in goal_at - lead:
		view.sim.tick()
		if i > goal_at - lead - 440:
			view._record()
	view.hud.hint_t = 0.0
	view.hud.visible = hud
	view.look = Vector3(view.sim.ball.pos.x, 0, view.sim.ball.pos.z * 0.6)
	view._broadcast(1.0)
	aim = camera

## The same, but shown through a replay camera.
func _replay(at_seed: int, goal_at: int, lead: int, level: int, sky: String, which: int) -> void:
	_match(at_seed, goal_at, -75, level, sky)
	view.goal_tick = 75
	view.strikes = {}
	view.angle = which
	view.hud.replaying = true
	view.replay_at = view.frames.size() - 75 - lead
	view.stadium.close_up(true)
	if view.sim.goals.back().team == 0:
		view.stadium.excite(0.8)

func _hub(tab: String, who := "") -> void:
	aim = Callable()
	main.club = club
	main.open_hub(tab, drop)
	if who != "":
		var h: Hub = main.ui.get_child(0)
		h.shown = _person(who).id
		h.refresh()

func _say(big: String, little := "", high := false) -> void:
	title.text = big
	small.text = little
	shot_t = 0.0
	title.set_meta("at", t)
	title.set_meta("high", high)

func _dark(on: bool) -> void:
	black.visible = on

# --- The film -----------------------------------------------------------

func _cues() -> void:
	var drift := func(from: Vector3, to: Vector3, a: Vector3, b: Vector3, fov: float, seconds: float) -> Callable:
		return func(c: Camera3D) -> void:
			var k := clampf(shot_t / seconds, 0.0, 1.0)
			c.position = from.lerp(to, k)
			c.look_at(a.lerp(b, k))
			c.h_offset = 0.0
			c.fov = fov
	cues = [
		[0.0, func() -> void:
			_ground(1, "dusk", drift.call(Vector3(-95, 30, 92), Vector3(-78, 22, 80), Vector3(20, 8, -40), Vector3(14, 6, -40), 40.0, 4.0))
			_dark(false)
			_say("The mill closed.")],
		[4.0, func() -> void:
			_say("The bank closed.")
			aim = drift.call(Vector3(30, 5, 26), Vector3(20, 4, 20), Vector3(-6, 6, -44), Vector3(-6, 6, -44), 42.0, 4.0)],
		[8.0, func() -> void:
			_say("")
			_scene(StoryScreen.beat(Plot.find("keys")), 2)],
		[12.0, func() -> void:
			main._show(null)
			_match(55, 1257, 400, 1, "afternoon")
			view._line_up()
			view.intro_t = view.INTRO[0] + 0.5
			_say("Eighteen people still turn up.")],
		[16.0, func() -> void:
			_say("")
			_match(55, 1257, 175, 2, "afternoon", true)],
		[21.0, func() -> void: _replay(42, 11823, 95, 2, "dusk", 1)],
		[24.0, func() -> void:
			_ground(2, "afternoon")
			_say("")
			_scene(StoryScreen.chapter(_person("adeyemi")), 0)],
		[27.0, func() -> void:
			_say("Every one of them has a story.", "", true)
			_scene(StoryScreen.chapter(_person("brandt")), 1)],
		[30.0, func() -> void:
			_say("")
			_quests()
			_hub("Squad", "adeyemi")],
		[33.0, func() -> void: _replay(36, 11896, 80, 3, "afternoon", 0)],
		[35.0, func() -> void: _replay(16, 17862, 70, 4, "rain", 0)],
		[37.0, func() -> void: _replay(53, 6025, 75, 3, "snow", 1)],
		[39.0, func() -> void:
			_ground(1, "afternoon", _tower)
			_say("Build it back.")],
		[40.0, func() -> void: _ground(2, "afternoon", _tower)],
		[41.0, func() -> void: _ground(3, "dusk", _tower)],
		[42.0, func() -> void: _ground(4, "dusk", _tower)],
		[43.0, func() -> void: _ground(5, "night", _tower)],
		[45.0, func() -> void:
			_say("")
			_replay(39, 12177, 70, 5, "night", 0)],
		[48.0, func() -> void:
			_ground(2, "dusk")
			_scene(StoryScreen.beat(Plot.find("vane")), 2)],
		[50.0, func() -> void: _match(63, 5921, 62, 5, "night", true)],
		[54.0, func() -> void:
			_replay(78, 21847, 50, 5, "dusk", 1)
			_say("Play every match.")],
		[56.0, func() -> void:
			_replay(94, 1778, 70, 5, "night", 0)
			_say("Win back the ground.")],
		[58.0, func() -> void:
			_match(70, 9236, -45, 5, "night")
			_say("")
			view.scorer = view.sim.goals.back().get("by", view.sim.players[9])
			view.stadium.celebrate(1.0)
			view.stadium.celebrate(-1.0)],
		[60.0, func() -> void:
			_ground(5, "night", drift.call(Vector3(-84, 44, 86), Vector3(-92, 50, 95), Vector3(0, 2, -8), Vector3(0, 4, -8), 44.0, 4.0))
			_say("HOMETOWN", "macOS, Windows, Linux.   Star it on GitHub.")],
	]

func _quests() -> void:
	for p in club.squad:
		if p.story in ["adeyemi", "rossi", "brandt", "okoro", "mensah"]:
			p.told = true
			p.progress = Quests.chapter(p).quest[1] * 0.5

func _tower(c: Camera3D) -> void:
	var a := 0.72 + (t - 39.0) * 0.035
	c.position = Vector3(sin(a) * 100.0, 44.0, cos(a) * 92.0)
	c.look_at(Vector3(0, 3, -6))
	c.h_offset = 0.0
	c.fov = 46.0

func _tick(dt: float) -> void:
	while next < cues.size() and t >= cues[next][0] - 0.0001:
		shot_t = 0.0
		cues[next][1].call()
		next += 1
	if view != null and view.scorer == null and view.sim.phase == MatchSim.Phase.GOAL and view.angle < 0:
		view.scorer = view.sim.players[9]
	if aim.is_valid():
		aim.call(view.cam if view != null else drop.cam)
	_draw_plate()
	## A window covered by another one is not drawn, which would freeze the film.
	if not DisplayServer.window_can_draw():
		RenderingServer.force_draw(false, dt)
	t += dt
	shot_t += dt
	if t >= END:
		quit()

func _draw_plate() -> void:
	var size := root.get_visible_rect().size
	var last := title.text == "HOMETOWN"
	var k := clampf((t - float(title.get_meta("at", 0.0))) / 0.35, 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 3.0)
	title.add_theme_font_size_override("font_size", 230 if last else (66 if title.get_meta("high", false) else 104))
	small.add_theme_font_size_override("font_size", 46)
	title.reset_size()
	small.reset_size()
	if last:
		title.position = Vector2((size.x - title.size.x) / 2.0, size.y * 0.27)
		small.position = Vector2((size.x - small.size.x) / 2.0, size.y * 0.27 + 262.0)
	else:
		title.position = Vector2(84.0 - 40.0 * (1.0 - k), 170.0 if title.get_meta("high", false) else size.y - 190.0)
	title.modulate.a = k
	small.modulate.a = k
	bar.visible = title.text != "" and not last
	bar.position = Vector2(56, title.position.y + (12.0 if title.get_meta("high", false) else 18.0))
	bar.size = Vector2(9, (56.0 if title.get_meta("high", false) else 96.0) * k)
	if t > END - 0.7:
		black.visible = true
		black.color.a = clampf((t - (END - 0.7)) / 0.6, 0.0, 1.0)
	elif t < 0.8:
		black.visible = true
		black.color.a = 1.0 - t / 0.8
	else:
		black.visible = false
