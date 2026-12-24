extends Node
## Moves between the club and its matches. Saves after every change to the club.
var save_path := "user://club.json"
var club: Club
var world: Node3D ## the stadium behind the menus, or the match
var ui := CanvasLayer.new()
var orbit := 0.6
var orbit_cam: Camera3D
var autoplay := false
var half_seconds := 180.0

func _ready() -> void:
	get_window().title = "Hometown"
	add_child(ui)
	club = Club.load_from(save_path)
	if club == null:
		_backdrop({"stadium": 1, "pitch": 1, "training": 1, "academy": 1}, "c8102e", 0.5, "Your Club")
		_show(Screens.found_club(func(club_name: String, shirt: String) -> void:
			club = Club.found(club_name, shirt)
			club.save(save_path)
			open_club()))
	else:
		open_club()

func _show(screen: Control) -> void:
	for n in ui.get_children():
		n.queue_free()
	if screen != null:
		ui.add_child(screen)

func _set_world(next: Node3D) -> void:
	if world != null:
		world.queue_free()
	world = next
	orbit_cam = null
	add_child(world)

func _backdrop(levels: Dictionary, shirt: String, fill: float, title: String) -> void:
	var s := Stadium.new()
	_set_world(s)
	s.build(levels, Color(shirt), Color.WHITE, fill, title)
	orbit_cam = Camera3D.new()
	orbit_cam.fov = 42.0
	orbit_cam.far = 3000.0
	s.add_child(orbit_cam)
	orbit_cam.make_current()
	_process(0.0)

func _process(dt: float) -> void:
	if orbit_cam == null:
		return
	orbit += dt * 0.035
	orbit_cam.position = Vector3(sin(orbit) * 112.0, 36.0, cos(orbit) * 92.0)
	orbit_cam.look_at(Vector3(0, 2, 0))
	## Shift the ground to the right of the menu.
	orbit_cam.h_offset = -22.0

func open_club() -> void:
	if club.league.finished():
		_backdrop(club.levels, club.shirt, 0.9, club.name)
		_show(Screens.season_end(club, func(i: int) -> void:
			club.finish_season(i)
			club.save(save_path)
			open_club()))
		return
	var hub := Hub.new(club)
	var draw_ground := func() -> void:
		_backdrop(club.levels, club.shirt, club.attendance() / float(Facilities.CAPACITY[club.levels.stadium - 1]), club.name)
	draw_ground.call()
	hub.changed.connect(func() -> void:
		club.save(save_path)
		draw_ground.call())
	hub.play_pressed.connect(play_match)
	_show(hub)

func play_match() -> void:
	var f := club.league.my_fixture()
	var home: bool = f[0] == 0
	var foe: int = f[1] if home else f[0]
	var mine := club.sheet()
	var theirs := club.opponent_sheet(foe)
	var tier := 1 + League.LOWEST - club.league.division
	var ground := club.levels if home else {"stadium": tier, "pitch": tier}
	var fill := club.attendance() / float(Facilities.CAPACITY[club.levels.stadium - 1]) if home else 0.7
	var sim := MatchSim.new(mine if home else theirs, theirs if home else mine,
		hash("%s/%d/%d" % [club.name, club.league.season, club.league.round_no]), half_seconds,
		Facilities.ROLL[ground.pitch - 1], Facilities.BUMPS[ground.pitch - 1])
	var view := MatchView.new()
	view.autoplay = autoplay
	_show(null)
	_set_world(view)
	view.setup(sim, 0 if home else 1, ground, fill)
	view.finished.connect(func(done: MatchSim) -> void: _settle(done, 0 if home else 1))

func _settle(sim: MatchSim, side: int, forfeit := false) -> void:
	var tallies := {}
	for p in sim.team(side):
		tallies[p.card.id] = p.tally
	if forfeit:
		sim.score[side] = 0
		sim.score[1 - side] = 3
		sim.goals.clear()
	var report := club.apply_result({"season": club.league.season, "round": club.league.round_no,
		"gf": sim.score[side], "ga": sim.score[1 - side], "tallies": tallies})
	club.save(save_path)
	_show(Screens.match_report(sim, side, report, open_club))

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel") or not world is MatchView or world.over:
		return
	var view: MatchView = world
	var resume := func() -> void:
		view.paused = false
		_show(null)
	if view.paused:
		resume.call()
		return
	view.paused = true
	_show(Screens.pause_menu(resume, func() -> void:
		view.over = true
		view.hud.visible = false
		_settle(view.sim, view.side, true)))
