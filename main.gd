extends Node
const OLD := {"stadium": 1, "pitch": 1, "training": 1, "academy": 1}
## Moves between the club and its matches. Saves after every change to the club.
var save_path := "user://club.json"
var club: Club
var world: Node3D ## the stadium behind the menus, or the match
var ui := CanvasLayer.new()
var orbit := 0.6
var orbit_cam: Camera3D
var centred := false ## keep the ground in the middle, with no menu beside it
var autoplay := false
var half_seconds := 180.0
var hub_tab := "Match"
var leave := Callable() ## the way out of a match played again from the Story tab

func _ready() -> void:
	## A gamepad can press every button, too. Start pauses.
	for pad: Array in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_START]]:
		var press := InputEventJoypadButton.new()
		press.button_index = pad[1]
		press.device = -1
		InputMap.action_add_event(pad[0], press)
	get_window().title = "Hometown"
	add_child(ui)
	club = Club.load_from(save_path)
	if club == null:
		open_title()
	else:
		open_club()

## A new game starts with the night the lights went out, on the old club's side.
func open_title() -> void:
	_backdrop(OLD, LastNight.PEOPLE.shirt, 1.0, LastNight.PEOPLE.name, {"night": true, "packed": true, "goose": false})
	orbit_cam.h_offset = 0.0
	centred = true
	_show(Screens.title(func() -> void: play_last_night(), func() -> void: found_club({})))

## `then` is called with what the night left behind. From the Story tab it only goes back to the club.
func play_last_night(then := found_club) -> void:
	var view := MatchView.new()
	view.autoplay = autoplay
	view.old_ball = true
	_show(null)
	_set_world(view)
	view.setup(LastNight.opening_match(), 0, OLD, 1.0, {"night": true, "packed": true})
	var night := LastNight.new(view)
	night.over.connect(then)
	view.add_child(night)

func found_club(night: Dictionary) -> void:
	var state: Dictionary = Story.NIGHT if night.is_empty() else night
	_backdrop(OLD, "8d9290", 0.0, "Tallow Lane", {"lamps": false, "board": [state.home, state.away, 71], "goose": true})
	_show(Screens.found_club(func(club_name: String, shirt: String) -> void:
		club = Club.found(club_name, shirt)
		club.story.night = state.duplicate()
		club.save(save_path)
		open_club()))

func _show(screen: Control) -> void:
	for n in ui.get_children():
		n.queue_free()
	if screen != null:
		ui.add_child(screen)

func _set_world(next: Node3D) -> void:
	if world != null:
		world.queue_free()
	world = next
	leave = Callable()
	orbit_cam = null
	add_child(world)

func _backdrop(levels: Dictionary, shirt: String, fill: float, title: String, look := {}) -> void:
	var s := Stadium.new()
	centred = false
	_set_world(s)
	s.build(levels, Color(shirt), Color.WHITE, fill, title, look)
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
	orbit_cam.h_offset = 0.0 if centred else -22.0

## Walk into the club. The story goes first, if it has something to say.
func open_club() -> void:
	var scene := club.story.next("summer" if club.league.finished() else "club", club)
	if not scene.is_empty():
		tell(scene, open_club if club.league.finished() else open_hub)
	elif club.league.finished() and "eve" in club.story.seen and not club.story.over():
		play_last_nineteen()
	elif club.story.over() and not "monday" in club.story.seen:
		tell(club.story.next("whistle", club), open_club)
	else:
		open_hub()

## Show one scene, then carry on.
func tell(scene: Dictionary, then: Callable, again := false) -> void:
	var stage := StoryStage.new()
	_set_world(stage)
	stage.setup(scene, club)
	var screen := StoryScene.new(scene, stage, club, again)
	_show(screen)
	screen.done.connect(func() -> void:
		if not again:
			club.story.finish(scene.id, club)
			club.save(save_path)
		if scene.has("then"):
			tell(Story.find(scene["then"]), then, again)
		else:
			then.call())

func open_hub() -> void:
	if club.league.finished():
		_backdrop(club.levels, club.shirt, 0.9, club.name, club.look())
		_show(Screens.season_end(club, func(i: int) -> void:
			club.finish_season(i)
			club.save(save_path)
			open_club()))
		return
	var hub := Hub.new(club)
	var draw_ground := func() -> void:
		_backdrop(club.levels, club.shirt, club.attendance() / float(Facilities.CAPACITY[club.levels.stadium - 1]), club.name, club.look())
	draw_ground.call()
	hub.changed.connect(func() -> void:
		club.save(save_path)
		var scene := club.story.urgent(club)
		if not scene.is_empty():
			tell(scene, open_hub)
			return
		draw_ground.call())
	hub.play_pressed.connect(play_match)
	hub.replay.connect(func(ending: bool) -> void:
		if ending:
			play_last_nineteen(open_hub)
		else:
			play_last_night(func(_n: Dictionary) -> void: open_hub())
		leave = open_hub)
	hub.reread.connect(func(id: String) -> void: tell(Story.find(id), open_hub, true))
	hub.tab = hub_tab
	hub.tab_changed.connect(func(t: String) -> void: hub_tab = t)
	_show(hub)

func play_match() -> void:
	var before := club.story.next("kickoff", club)
	if not before.is_empty():
		tell(before, play_match)
		return
	hub_tab = "Match"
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
	if "roof" in club.story.seen:
		view.radio = Radio.new(sim.rng.seed, {"us": club.name, "them": theirs.name, "colour": shirt_word(mine.shirt)})
	_show(null)
	_set_world(view)
	## Once the lights are back, one home match in every two is an evening match.
	var evening := home and club.story.over() and club.league.round_no % 4 == 0
	view.live_board = home and club.story.over()
	view.setup(sim, 0 if home else 1, ground, fill, club.look(evening) if home else {})
	view.finished.connect(func(done: MatchSim) -> void: _settle(done, 0 if home else 1))

func _settle(sim: MatchSim, side: int, forfeit := false) -> void:
	var tallies := {}
	for p in sim.team(side):
		tallies[p.card.id] = p.tally
	if forfeit:
		sim.score[side] = 0
		sim.score[1 - side] = 3
		sim.goals.clear()
	var favour := {} if forfeit else Favours.settle(club, Favours.today(club), sim, side)
	var foe := Story.foe(club)
	var home := side == 0
	var report := club.apply_result({"season": club.league.season, "round": club.league.round_no,
		"gf": sim.score[side], "ga": sim.score[1 - side], "tallies": tallies})
	report.favour = favour
	club.story.after_match(club, {"gf": sim.score[side], "ga": sim.score[1 - side], "home": home, "foe": foe, "crowd": report.crowd})
	club.save(save_path)
	_show(Screens.match_report(sim, side, report, open_club))

## The match that was abandoned, from the seventy-first minute. Only the first time counts.
func play_last_nineteen(again := Callable()) -> void:
	var story := club.story
	var view := MatchView.new()
	view.autoplay = autoplay
	view.old_ball = true
	view.live_board = true
	_show(null)
	_set_world(view)
	view.setup(LastNight.ending_match(club), 0, club.levels, 1.0, club.look(true))
	var night := LastNight.new(view, true)
	night.last_line = Song.LAST[story.flags.line]
	night.years = story.fill_in("{years}", club)
	night.switch_words = {"wim": "Wim Tarrant puts his hand on the switch. He pushes. It sticks.\n\"Lift,\" says Comfort Osei.",
		"comfort": "Comfort Osei reads the meter, and writes it down.\nThen she puts her hand on the switch, and lifts.",
		"both": "Two hands on one switch. Neither of them looks at the other.\nThey push. They lift."}[story.flags.switch]
	view.add_child(night)
	view.finished.connect(func(done: MatchSim) -> void:
		if again.is_valid():
			again.call()
			return
		story.settle({"home": done.score[0], "away": done.score[1]})
		club.save(save_path)
		open_club())

static func shirt_word(c: Color) -> String:
	if c.s < 0.25:
		return "white" if c.v > 0.6 else "black"
	if c.v < 0.2:
		return "black"
	var h := c.h * 360.0
	for step: Array in [[18, "red"], [40, "orange"], [68, "gold"], [165, "green"], [205, "sky blue"], [255, "blue"], [320, "purple"], [361, "red"]]:
		if h < step[0]:
			return step[1]
	return "red"

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel") or not world is MatchView or world.over:
		return
	var view: MatchView = world
	if view.hud.bare:
		return
	var resume := func() -> void:
		view.paused = false
		_show(null)
	if view.paused:
		resume.call()
		return
	view.paused = true
	if view.sim.half_seconds != half_seconds: ## the last night cannot be forfeited
		_show(Screens.pause_menu(resume, leave, "Back to the club"))
		return
	_show(Screens.pause_menu(resume, func() -> void:
		view.over = true
		view.hud.visible = false
		_settle(view.sim, view.side, true)))
