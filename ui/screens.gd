class_name Screens
## One-off screens: founding the club, the match report, the end of a season, the pause menu.

static func _centre(width: float) -> Array:
	var root := CenterContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.panel(34)
	p.custom_minimum_size.x = width
	root.add_child(p)
	var v := UiKit.column(14)
	p.add_child(v)
	return [root, v]

static func title(begin: Callable, skip: Callable) -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := UiKit.column(10)
	v.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	v.offset_left = 90
	v.offset_bottom = -80
	v.offset_top = -80
	root.add_child(v)
	v.add_child(UiKit.label("Hometown", 104, UiKit.CHALK, 800))
	v.add_child(UiKit.label("The Last Nineteen", 34, UiKit.GOLD, 700))
	v.add_child(UiKit.label("Tallow Lane against Kingsmere, the last night of the season.\nOne-all. A full house. One more goal for the title.", 20, UiKit.CHALK))
	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	v.add_child(gap)
	var r := UiKit.row(14)
	v.add_child(r)
	var go := UiKit.button("Play", begin, true, 26)
	go.custom_minimum_size.x = 190
	r.add_child(go)
	r.add_child(UiKit.button("Skip to the new club", skip, false, 18))
	go.grab_focus.call_deferred()
	for l: Node in v.get_children():
		if l is Label:
			l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
			l.add_theme_constant_override("shadow_offset_y", 2)
	return root

static func found_club(done: Callable) -> Control:
	var made := _centre(620)
	var v: VBoxContainer = made[1]
	v.add_child(UiKit.label("Twenty-three years later", 44, UiKit.CHALK, 800))
	v.add_child(UiKit.label("Your grandfather has left you a key. It opens a football ground: one old stand,\na bumpy pitch, a scoreboard nobody has touched, and no club.", 19, UiKit.MUTED))
	v.add_child(UiKit.label("The name on the gate has rusted off. What should it say?", 19))
	var name_box := LineEdit.new()
	name_box.text = "Riverside FC"
	name_box.max_length = 20
	name_box.add_theme_font_override("font", UiKit.font(600))
	name_box.add_theme_font_size_override("font_size", 24)
	name_box.add_theme_stylebox_override("normal", UiKit.box(Color("0a100d"), 12, 6, UiKit.LINE))
	v.add_child(name_box)
	v.add_child(UiKit.label("Shirt colour", 16, UiKit.MUTED))
	var picked := {"hex": Names.KITS[0]}
	var kits := UiKit.row(10)
	v.add_child(kits)
	var group := ButtonGroup.new()
	for hex in Names.KITS:
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = hex == picked.hex
		b.custom_minimum_size = Vector2(50, 50)
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			var s := UiKit.box(Color(hex), 0, 6)
			if state in ["pressed", "hover_pressed", "focus"]:
				s = UiKit.box(Color(hex) if state != "focus" else Color.TRANSPARENT, 0, 6, UiKit.GOLD)
				s.set_border_width_all(4)
			b.add_theme_stylebox_override(state, s)
		b.pressed.connect(func() -> void: picked.hex = hex)
		kits.add_child(b)
	var go := UiKit.button("Found the club", func() -> void: done.call(name_box.text, picked.hex), true, 22)
	name_box.text_changed.connect(func(t: String) -> void: go.disabled = t.strip_edges() == "")
	v.add_child(go)
	return made[0]

static func match_report(sim: MatchSim, side: int, report: Dictionary, done: Callable) -> Control:
	var made := _centre(900)
	var v: VBoxContainer = made[1]
	v.add_child(UiKit.label("%s  %d  -  %d  %s" % [sim.sheets[0].name, sim.score[0], sim.score[1], sim.sheets[1].name], 34, UiKit.CHALK, 800))
	for g in sim.goals:
		v.add_child(UiKit.label("%d'  %s%s%s" % [g.minute, g.scorer, " (own goal)" if g.own else "", ", from " + g.assist if g.assist != "" else ""], 17,
			UiKit.GOLD if g.team == side else UiKit.MUTED))
	var cols := UiKit.row(44)
	v.add_child(cols)
	var left := UiKit.column(6)
	cols.add_child(UiKit.grow(left))
	left.add_child(UiKit.label("The match", 20, UiKit.GOLD, 700))
	var a := sim.stats[0]
	var b := sim.stats[1]
	var held := maxi(1, a.possession + b.possession)
	for line: Array in [["Possession", "%d%%" % roundi(100.0 * a.possession / held), "%d%%" % roundi(100.0 * b.possession / held)],
			["Shots", a.shots, b.shots], ["On target", a.on_target, b.on_target], ["Passes made", a.completed, b.completed], ["Tackles won", a.tackles, b.tackles], ["Fouls", a.fouls, b.fouls]]:
		var r := UiKit.row()
		for i in 3:
			var l := UiKit.label(str(line[[1, 0, 2][i]]), 17, UiKit.MUTED if i == 1 else UiKit.CHALK)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			r.add_child(UiKit.grow(l))
			l.size_flags_stretch_ratio = 2.0 if i == 1 else 1.0
		left.add_child(r)
	var right := UiKit.column(6)
	cols.add_child(UiKit.grow(right))
	right.add_child(UiKit.label("The club", 20, UiKit.GOLD, 700))
	if report.crowd > 0:
		right.add_child(UiKit.label("Gate %s from %s people" % [UiKit.money(report.gate), UiKit.commas(report.crowd)], 17))
	right.add_child(UiKit.label("Prize %s, wages %s" % [UiKit.money(report.prize), UiKit.money(-report.wages)], 17))
	right.add_child(UiKit.label("%+d fans" % report.fans, 17, UiKit.GRASS if report.fans >= 0 else UiKit.BAD))
	var asked: Dictionary = report.get("favour", {})
	if not asked.is_empty():
		var l := UiKit.label(asked.text, 17, UiKit.GRASS if asked.done else UiKit.MUTED)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		right.add_child(l)
	right.add_child(UiKit.label("Who improved", 20, UiKit.GOLD, 700))
	for g: Dictionary in report.growth.slice(0, 6):
		right.add_child(UiKit.label("%s  %s +%.1f, now %d" % [g.name, g.attr, g.gain, int(g.now)], 17))
	var go := UiKit.button("Back to the club", done, true, 20)
	v.add_child(go)
	go.grab_focus.call_deferred()
	return made[0]

static func season_end(club: Club, done: Callable) -> Control:
	var made := _centre(900)
	var v: VBoxContainer = made[1]
	var at := club.league.position()
	var next := club.league.next_division()
	var word := "Promoted!" if next < club.league.division else ("Relegated" if next > club.league.division else "Season over")
	if at == 1:
		word = "Champions!"
	v.add_child(UiKit.label(word, 44, UiKit.GOLD, 800))
	v.add_child(UiKit.label("%s finished %d of %d in division %d. Next season: division %d." % [club.name, at, League.SIZE, club.league.division, next], 19))
	v.add_child(UiKit.label("Your academy has three youngsters ready. You can sign one.", 19, UiKit.MUTED))
	var cards := UiKit.row(14)
	v.add_child(cards)
	for i in club.prospects.size():
		var p := club.prospects[i]
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", UiKit.box(Color("ffffff10"), 18, 8))
		cards.add_child(UiKit.grow(box))
		var c := UiKit.column(6)
		box.add_child(c)
		c.add_child(UiKit.label(p.name, 22, UiKit.CHALK, 700))
		c.add_child(UiKit.label("%s, %d years old" % [{"GK": "Goalkeeper", "DF": "Defender", "MF": "Midfielder", "FW": "Forward"}[p.role], p.age], 16, UiKit.MUTED))
		c.add_child(UiKit.label("Now %d, can reach %d" % [p.overall(), p.potential], 18, UiKit.GRASS))
		var best := PlayerCard.ATTRS.duplicate()
		best.sort_custom(func(x: String, y: String) -> bool: return p.attrs[x] > p.attrs[y])
		c.add_child(UiKit.label("Best at %s and %s" % [best[0], best[1]], 16))
		c.add_child(UiKit.button("Sign", func() -> void: done.call(i), true))
	return made[0]

static func pause_menu(resume: Callable, quit: Callable) -> Control:
	var made := _centre(420)
	var v: VBoxContainer = made[1]
	v.add_child(UiKit.label("Paused", 34, UiKit.CHALK, 800))
	var b := UiKit.button("Resume", resume, true, 20)
	v.add_child(b)
	if quit.is_valid():
		v.add_child(UiKit.button("Forfeit match, 0-3", quit))
	b.grab_focus.call_deferred()
	return made[0]
