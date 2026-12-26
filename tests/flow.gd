extends SceneTree
## Walks the real game through seasons: every scene, choice, screen and button a player meets. Fails if it gets stuck.
var main: Node
var failed := false

func _init() -> void:
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	print("  ", "ok    " if ok else "FAIL  ", what)
	failed = failed or not ok

func _press(text: String) -> bool:
	for b: Button in main.ui.find_children("*", "Button", true, false):
		if b.text.begins_with(text) and not b.disabled:
			b.pressed.emit()
			return true
	return false

func _finish_scene(s: StoryScreen) -> void:
	for i in 60:
		if s.ended:
			break
		s.reveal = 1e6
		s._process(0.0)
		s._next()
		if s.list.get_child_count() > 0 and not s.ended:
			(s.list.get_child(randi() % 2) as Button).pressed.emit()
	assert(s.ended, "a scene never ended")
	s.done.emit(s.choice)

func _finish_stage(s: StoryScene) -> void:
	s._close_card()
	for i in 400:
		if s.over:
			return
		if s.play.asked.is_empty():
			s.advance()
		else:
			s.asked_at = -1000
			s._choose(randi() % s.play.asked.size())
	assert(false, "a scene never ended")

func _run() -> void:
	main = load("res://main.tscn").instantiate()
	main.folder = "user://flow_"
	main.autoplay = true
	main.skip_intro = true
	main.half_seconds = 6.0
	for i in 3:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://flow_club_%d.json" % (i + 1)))
	root.add_child(main)
	await process_frame
	check(_press("Settings") and _press("Done") and _press("How to play") and _press("Got it") and _press("Credits") and _press("Back"), "title screens open and close")
	check(_press("New club") and _press("Skip to") and _press("Take the keys"), "a club can be founded")
	var beats := 0
	var stages := 0
	var chapters := 0
	var endings := 0
	var matches := 0
	var reports := 0
	for step in 4000:
		await process_frame
		var screen: Node = main.ui.get_child(0) if main.ui.get_child_count() > 0 else null
		if screen is StoryScreen:
			if screen.small == "Quest complete": endings += 1
			elif screen.me != null: chapters += 1
			else: beats += 1
			_finish_scene(screen)
		elif screen is StoryScene:
			stages += 1
			_finish_stage(screen)
		elif screen is Hub:
			if main.club.league.season == 3:
				break
			for t in Hub.TABS:
				screen.open_tab(t)
			if not main.club.visitors().is_empty():
				screen.scene_wanted.emit(main.club.visitors()[0].id)
			else:
				screen.play_pressed.emit()
		elif main.world is MatchView and not main.world.over:
			var v: MatchView = main.world
			matches += 1
			v.set_physics_process(false)
			while not v.over:
				v.angle = -1
				v.replay_done = true
				v._physics_process(1.0 / 60.0)
				if v.sim.phase == MatchSim.Phase.FULL_TIME:
					## Good results, so the story moves.
					if matches % 4 != 0:
						v.sim.score[v.side] = v.sim.score[1 - v.side] + 2
						for p in v.sim.team(v.side):
							p.tally.goal += 1
							p.tally.tackle += 3
							p.tally.pass += 12
		elif not _press("Continue") and not _press("Sign") and not _press("Back"):
			check(false, "stuck on a screen with no way forward")
			break
		else:
			reports += 1
	check(matches == 28, "two seasons were played, %d matches" % matches)
	check(stages >= 15, "the main story moved on, %d scenes" % stages)
	check(beats >= 8, "and so did the fight for the ground, %d scenes" % beats)
	check(chapters >= 25 and endings >= 10, "players had %d scenes and finished %d quests" % [chapters, endings])
	check(Club.load_from("user://flow_club_1.json").league.season == 3, "the save is up to date")
	main.club.cash = 1000000
	main.open_hub("Ground")
	for i in 4:
		await process_frame
		if main.ui.get_child(0) is Hub:
			main.ui.get_child(0).open_tab("Ground")
		check(_press("Buy back"), "part %d of the ground is bought from the screen" % (i + 1))
		await process_frame
		_finish_scene(main.ui.get_child(0))
	check(_press("Menu"), "back to the title")
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://flow_club_1.json"))
	print("flow failed" if failed else "flow passed")
	quit(1 if failed else 0)
