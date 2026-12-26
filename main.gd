extends Node
## Moves between the title, the club, its story and its matches. Saves after every change to the club.
const OLD := {"stadium": 1, "pitch": 1, "training": 1, "academy": 1} ## the ground as you find it
const SLOTS := 3
var save_path := "" ## the open slot
var folder := "user://" ## tools use their own
var club: Club
var world: Node3D ## the ground behind the menus, or the match
var ui := CanvasLayer.new()
var music: AudioStreamPlayer
var clicks: AudioStreamPlayer
var chime: AudioStreamPlayer
var autoplay := false
var skip_intro := false
var half_seconds := 0.0 ## 0 means the player's setting
var force_weather := "" ## for tools
var leave := Callable() ## the way out of a match played again from the Story tab

func _ready() -> void:
	get_window().title = "Hometown"
	get_window().min_size = Vector2i(1024, 576)
	var press := InputEventJoypadButton.new() ## Godot gives its menu "accept" no gamepad button
	press.button_index = JOY_BUTTON_A
	press.device = -1
	InputMap.action_add_event("ui_accept", press)
	Settings.load_file()
	Settings.apply(get_window())
	add_child(Faces.new())
	add_child(ui)
	music = Sfx.voice(self, "theme", "Music", -4.0, true)
	clicks = Sfx.voice(self, "press", "Sound", -12.0)
	chime = Sfx.voice(self, "quest", "Sound", -8.0)
	UiKit.on_press = func() -> void: clicks.play()
	music.play()
	if save_path != "":
		club = Club.load_from(save_path)
		if club != null:
			open_club()
			return
	open_title()

func _process(dt: float) -> void:
	var want := -60.0 if world is MatchView else -4.0
	music.volume_db = move_toward(music.volume_db, want, dt * (30.0 if want < -20.0 else 40.0))

func _show(screen: Control) -> void:
	UiKit.clear(ui)
	if screen != null:
		ui.add_child(screen)

func _set_world(next: Node3D) -> void:
	if world != null:
		remove_child(world)
		world.queue_free()
	world = next
	leave = Callable()
	add_child(world)

func _backdrop(levels: Dictionary, shirt: String, fill: float, title: String, sky := "afternoon", town := {}) -> Backdrop:
	var b := Backdrop.new()
	_set_world(b)
	b.build(levels, shirt, fill, title, sky if force_weather == "" else force_weather, town)
	return b

# --- Title --------------------------------------------------------------

func _slot(i: int) -> String:
	return folder + "club_%d.json" % (i + 1)

func open_title() -> void:
	if not world is Backdrop or club != null:
		_backdrop({"stadium": 3, "pitch": 4, "training": 1, "academy": 1}, "c8102e", 0.8, "Hometown", "dusk")
	club = null
	(world as Backdrop).wide()
	var slots := []
	for i in SLOTS:
		slots.append(Club.load_from(_slot(i)))
	_show(Screens.title(slots, _title_act))

func _title_act(what: String, i: int) -> void:
	match what:
		"new": _prologue(i)
		"open":
			save_path = _slot(i)
			club = Club.load_from(save_path)
			open_club()
		"delete":
			DirAccess.remove_absolute(ProjectSettings.globalize_path(_slot(i)))
			open_title()
		"settings": _show(Screens.settings(get_window(), open_title))
		"how to play": _show(Screens.help(open_title))
		"credits": _show(Screens.credits(open_title))
		"quit": get_tree().quit()

## A new game starts with the night the lights went out, on the old club's side.
func _prologue(i: int) -> void:
	_backdrop(OLD, LastNight.PEOPLE.shirt, 1.0, LastNight.PEOPLE.name, "night", {"packed": true}).wide()
	_show(Screens.prologue(func() -> void: play_last_night(_new_club.bind(i)), func() -> void: _new_club(Story.NIGHT, i), _leave_for_title))

## The title keeps the ground it finds behind it, so take the old one away first.
func _leave_for_title() -> void:
	_set_world(Node3D.new())
	open_title()

## `night` is what the old match left behind.
func _new_club(night: Dictionary, i: int) -> void:
	var b := _backdrop(OLD, "8d9290", 0.0, "Tallow Lane", "dusk", {"lamps": false, "board": [night.home, night.away, 71], "goose": true})
	var model := Club.found("Preview", Names.KITS[0])
	var captain := model.player(model.lineup[2])
	var preview := func(hex: String, pattern: Kit.Pattern) -> void:
		model.shirt = hex
		model.pattern = pattern
		b.dismiss_guest()
		b.stage(captain, model.kit(), "idle", -0.75, 4.4)
	preview.call(Names.KITS[0], Kit.Pattern.PLAIN)
	_show(Screens.found_club(func(club_name: String, shirt: String, pattern: Kit.Pattern) -> void:
		save_path = _slot(i)
		club = Club.found(club_name, shirt, pattern)
		club.story.night = night.duplicate()
		club.save(save_path)
		open_club(), _leave_for_title, preview))

# --- Club ---------------------------------------------------------------

func _ground() -> Backdrop:
	return _backdrop(club.levels, club.shirt, club.attendance() / float(Facilities.CAPACITY[club.levels.stadium - 1]), club.name, club.weather(), club.look())

## Walk into the club. The night the lights went out goes first, if it has something to say.
func open_club() -> void:
	var scene := club.story.next("summer" if club.league.finished() else "club", club)
	if not scene.is_empty():
		tell(scene, open_club if club.league.finished() else _walk_in)
	elif club.league.finished() and "eve" in club.story.seen and not club.story.over():
		play_last_nineteen()
	elif club.story.over() and not "monday" in club.story.seen:
		tell(club.story.next("whistle", club), open_club)
	else:
		_walk_in()

## Then whoever owns the ground, then the club itself.
func _walk_in() -> void:
	var b := _ground()
	var beat := Plot.next(club)
	if not beat.is_empty():
		_play_beat(beat)
		return
	if club.league.finished():
		_show(Screens.season_end(club, func(i: int) -> void:
			club.finish_season(i)
			club.save(save_path)
			open_club()))
		return
	open_hub("Home", b)

func open_hub(tab := "Home", b: Backdrop = null) -> void:
	if b == null:
		b = world if world is Backdrop else _ground()
	var stand := {"ground": b}
	var hub := Hub.new(club)
	hub.tab = tab
	hub.changed.connect(func() -> void: club.save(save_path))
	hub.changed.connect(func() -> void:
		var scene := club.story.urgent(club)
		if not scene.is_empty():
			tell(scene, open_hub.bind(hub.tab))
			return
		## Building something shows at once.
		if hub.tab == "Ground":
			stand.ground = _ground())
	hub.player_shown.connect(func(p: PlayerCard) -> void:
		if p == null:
			stand.ground.wide()
		else:
			stand.ground.stage(p, club.kit(), "crossed" if p.id % 3 == 0 else "idle", 0.1, 4.6))
	hub.scene_wanted.connect(_play_chapter)
	hub.play_pressed.connect(play_match)
	hub.menu_pressed.connect(open_title)
	hub.part_bought.connect(func() -> void:
		club.save(save_path)
		_walk_in())
	hub.reread.connect(func(id: String) -> void: tell(Story.find(id), open_hub.bind("Story"), true))
	hub.replay.connect(func(ending: bool) -> void:
		if ending:
			play_last_nineteen(open_hub.bind("Story"))
		else:
			play_last_night(func(_n: Dictionary) -> void: open_hub("Story"))
		leave = open_hub.bind("Story"))
	_show(hub)

# --- Story --------------------------------------------------------------

## Show one scene of the main story on its own stage, then carry on.
func tell(scene: Dictionary, then: Callable, again := false) -> void:
	var stage := StoryStage.new()
	_set_world(stage)
	stage.setup(scene, club)
	var screen := StoryScene.new(scene, stage, club, again)
	screen.done.connect(func() -> void:
		if not again:
			club.story.finish(scene.id, club)
			club.save(save_path)
		if scene.has("then"):
			tell(Story.find(scene["then"]), then, again)
		else:
			then.call())
	_show(screen)

func _scene(s: StoryScreen, kit: Kit) -> void:
	var b: Backdrop = world
	s.speaking.connect(func(who: String) -> void:
		b.stage(s.me if who == "me" else null, kit, ["idle", "crossed"][s.at % 2] if who == "me" else "idle", -0.42, 2.25)
		if b.guest != null:
			b.guest.warmth = s.warmth)
	s.talking.connect(func(on: bool) -> void:
		if b.guest != null:
			b.guest.talking = on)
	_show(s)

func _play_beat(beat: Dictionary) -> void:
	var s := StoryScreen.beat(Plot.told(beat, club))
	s.done.connect(func(choice: int) -> void:
		club.see_beat(beat.id, choice)
		club.save(save_path)
		if beat.id == "champion":
			_show(Screens.credits(_walk_in))
		else:
			_walk_in())
	_scene(s, club.kit())

func _play_chapter(id: int) -> void:
	var s := StoryScreen.chapter(club.player(id))
	s.done.connect(func(choice: int) -> void:
		club.see_chapter(id, choice)
		club.save(save_path)
		chime.play()
		open_hub())
	_scene(s, club.kit())

## Each finished quest gets its moment, one after another.
func _play_endings(quests: Array) -> void:
	if quests.is_empty():
		open_club()
		return
	if not world is Backdrop:
		_ground()
	var q: Dictionary = quests[0]
	var s := StoryScreen.ending(club.player(q.id), q)
	s.done.connect(func(_c: int) -> void: _play_endings(quests.slice(1)))
	chime.play()
	_scene(s, club.kit())

# --- Matches ------------------------------------------------------------

func play_match() -> void:
	var before := club.story.next("kickoff", club)
	if not before.is_empty():
		tell(before, play_match)
		return
	var f := club.league.my_fixture()
	var home: bool = f[0] == 0
	var foe: int = f[1] if home else f[0]
	var mine := club.sheet()
	var theirs := club.opponent_sheet(foe)
	var tier := 1 + League.LOWEST - club.league.division
	var ground := club.levels if home else {"stadium": tier, "pitch": tier}
	var fill := club.attendance() / float(Facilities.CAPACITY[club.levels.stadium - 1]) if home else 0.7
	var sim := MatchSim.new(mine if home else theirs, theirs if home else mine,
		hash("%s/%d/%d" % [club.name, club.league.season, club.league.round_no]), half_seconds if half_seconds > 0.0 else Settings.half_minutes * 60.0,
		Facilities.ROLL[ground.pitch - 1], Facilities.BUMPS[ground.pitch - 1])
	var view := MatchView.new()
	view.autoplay = autoplay
	view.skip_intro = skip_intro
	_show(null)
	_set_world(view)
	if "roof" in club.story.seen:
		view.radio = Radio.new(sim.rng.seed, {"us": club.name, "them": theirs.name, "colour": shirt_word(mine.kit.shirt)})
	view.live_board = home and club.story.over()
	view.setup(sim, 0 if home else 1, ground, fill, force_weather if force_weather != "" else club.weather(home), club.look() if home else {})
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
	var report := club.apply_result({"season": club.league.season, "round": club.league.round_no,
		"gf": sim.score[side], "ga": sim.score[1 - side], "tallies": tallies})
	report.favour = favour
	club.story.after_match(club, {"gf": sim.score[side], "ga": sim.score[1 - side], "home": side == 0, "foe": foe, "crowd": report.crowd})
	club.save(save_path)
	_show(Screens.match_report(sim, side, report, func() -> void: _play_endings(report.quests)))

## `then` is called with what the night left behind. From the Story tab it only goes back to the club.
func play_last_night(then: Callable) -> void:
	var view := MatchView.new()
	view.autoplay = autoplay
	view.old_ball = true
	view.skip_intro = true
	_show(null)
	_set_world(view)
	view.setup(LastNight.opening_match(), 0, OLD, 1.0, "night", {"packed": true})
	var night := LastNight.new(view)
	night.over.connect(then)
	view.add_child(night)

## The match that was abandoned, from the seventy-first minute. Only the first time counts.
func play_last_nineteen(again := Callable()) -> void:
	var story := club.story
	var view := MatchView.new()
	view.autoplay = autoplay
	view.old_ball = true
	view.skip_intro = true
	view.live_board = true
	_show(null)
	_set_world(view)
	var town := club.look()
	town.lamps = true ## somebody is about to lift the switch
	view.setup(LastNight.ending_match(club), 0, club.levels, 1.0, "night", town)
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
	var start: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START
	if not (event.is_action_pressed("ui_cancel") or start) or not world is MatchView or world.over:
		return
	var view: MatchView = world
	if view.hud.bare: ## the lights are out, and nothing can be hurried
		return
	if view.paused:
		_resume(view)
	else:
		_pause(view)

func _resume(view: MatchView) -> void:
	view.paused = false
	view.human.was["s"] = true
	_show(null)

func _pause(view: MatchView) -> void:
	view.paused = true
	var other := func(what: String) -> void:
		_show(Screens.help(_pause.bind(view)) if what == "how to play" else Screens.settings(get_window(), _pause.bind(view)))
	if view.old_ball: ## the last night cannot be forfeited, only left when it is played again
		_show(Screens.pause_menu(_resume.bind(view), other, leave, "Back to the club"))
		return
	_show(Screens.pause_menu(_resume.bind(view), other, func() -> void:
		view.over = true
		view.hud.visible = false
		_settle(view.sim, view.side, true)))
