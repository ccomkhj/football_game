class_name Screens
## One-off screens: title, new club, settings, help, match report, end of a season, pause and credits.

static func _centre(width: float) -> Array:
	var root := CenterContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.panel(34)
	p.custom_minimum_size.x = width
	root.add_child(p)
	var v := UiKit.column(14)
	p.add_child(v)
	return [root, v]

static func _left(width: float) -> Array:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UiKit.column(12)
	root.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	v.offset_left = 110
	v.offset_right = 110 + width
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	return [root, v]

const UNREADABLE := "unreadable"

## `slots` holds a Club, null for an empty slot, or UNREADABLE for a file that must not be overwritten. `act` is called with a word and a slot number.
static func title(slots: Array, act: Callable) -> Control:
	var made := _left(460)
	var v: VBoxContainer = made[1]
	v.add_child(UiKit.title("HOMETOWN", 132))
	v.add_child(UiKit.words("The mill closed. The bank closed. The football ground is still here.", 22, UiKit.CHALK))
	v.add_child(Control.new())
	var first: Button
	for i in slots.size():
		var lost: bool = slots[i] is String
		var c: Club = null if lost else slots[i]
		var r := UiKit.row(8)
		v.add_child(r)
		var text := "New club" if c == null else "%s   Division %d, season %d" % [c.name, c.league.division, c.league.season]
		var b := UiKit.button(text, func() -> void: act.call("new" if c == null else "open", i), c != null, 21)
		if lost:
			b.text = "A save this version cannot read"
			b.disabled = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		r.add_child(UiKit.grow(b))
		if first == null and not lost:
			first = b
		if c != null or lost:
			var gone := UiKit.button("Delete", Callable(), false, 15)
			gone.pressed.connect(func() -> void:
				if gone.text == "Delete":
					gone.text = "Sure?"
				else:
					act.call("delete", i))
			r.add_child(gone)
	var low := UiKit.row(8)
	v.add_child(low)
	for w: String in ["Settings", "How to play", "Credits", "Quit"]:
		var b := UiKit.button(w, func() -> void: act.call(w.to_lower(), 0), false, 16)
		low.add_child(UiKit.grow(b))
		if first == null:
			first = b
	UiKit.focus(first)
	return made[0]

## Before a new club: the last night of the old one, to be played or skipped.
static func prologue(begin: Callable, skip: Callable, back: Callable) -> Control:
	var made := _left(620)
	var v: VBoxContainer = made[1]
	v.add_child(UiKit.title("THE LAST NINETEEN", 92))
	v.add_child(UiKit.words("Twenty-three years ago. Tallow Lane against Kingsmere, the last night of the season. One-all, a full house, and one more goal for the title.", 22))
	v.add_child(Control.new())
	var go := UiKit.button("Play the last night", begin, true, 24)
	UiKit.focus(go)
	v.add_child(go)
	v.add_child(UiKit.button("Skip to the new club", skip, false, 18))
	v.add_child(UiKit.button("Back", back, false, 18))
	return made[0]

static func found_club(done: Callable, back: Callable, preview: Callable) -> Control:
	var made := _left(560)
	var v: VBoxContainer = made[1]
	v.add_child(UiKit.title("Twenty-three years later", 72))
	v.add_child(UiKit.words("Your grandfather has left you a key. It opens a football ground: one old stand, a bumpy pitch, a scoreboard nobody has touched, and no club. The name on the gate has rusted off. What should it say?", 18, UiKit.CHALK, 600))
	v.add_child(UiKit.label("Name", 16, UiKit.MUTED))
	var name_box := LineEdit.new()
	name_box.text = "Riverside FC"
	name_box.max_length = 20
	name_box.add_theme_font_override("font", UiKit.font(600))
	name_box.add_theme_font_size_override("font_size", 26)
	name_box.add_theme_stylebox_override("normal", UiKit.box(Color("0a100de0"), 12, 6, UiKit.LINE))
	v.add_child(name_box)
	var picked := {"hex": Names.KITS[0], "pattern": Kit.Pattern.PLAIN}
	v.add_child(UiKit.label("Shirt colour", 16, UiKit.MUTED))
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
		b.pressed.connect(func() -> void:
			picked.hex = hex
			preview.call(hex, picked.pattern))
		kits.add_child(b)
	v.add_child(UiKit.label("Pattern", 16, UiKit.MUTED))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)
	for key: String in Kit.Pattern:
		grid.add_child(UiKit.grow(UiKit.button(key.capitalize(), func() -> void:
			picked.pattern = Kit.Pattern[key]
			preview.call(picked.hex, picked.pattern), false, 16)))
	var line := UiKit.row(10)
	v.add_child(line)
	line.add_child(UiKit.button("Back", back, false, 20))
	var go := UiKit.button("Take the keys", func() -> void: done.call(name_box.text.strip_edges(), picked.hex, picked.pattern), true, 22)
	name_box.text_changed.connect(func(t: String) -> void: go.disabled = t.strip_edges() == "")
	UiKit.focus(go)
	line.add_child(UiKit.grow(go))
	return made[0]

static func settings(window: Window, back: Callable) -> Control:
	var made := _centre(640)
	var v: VBoxContainer = made[1]
	v.add_child(UiKit.title("Settings", 48))
	var rows := [
		["Graphics", "quality", [0, 1, 2], Settings.QUALITY], ["Full screen", "fullscreen", [false, true], ["Off", "On"]],
		["Difficulty", "level", [0, 1, 2], Settings.LEVELS], ["Half length", "half_minutes", [2.0, 3.0, 4.0, 5.0], ["2 minutes", "3 minutes", "4 minutes", "5 minutes"]],
		["Camera shake", "shake", [false, true], ["Off", "On"]],
		["Music", "music", [0.0, 0.2, 0.4, 0.6, 0.8, 1.0], ["Off", "20%", "40%", "60%", "80%", "100%"]],
		["Sound", "sound", [0.0, 0.3, 0.5, 0.7, 0.9, 1.0], ["Off", "30%", "50%", "70%", "90%", "100%"]]]
	for line: Array in rows:
		var r := UiKit.row()
		v.add_child(r)
		r.add_child(UiKit.grow(UiKit.label(line[0], 20)))
		var values: Array = line[2]
		var names: Array = line[3]
		var where := {"i": maxi(0, values.find(Settings.get_choice(line[1])))}
		var b := UiKit.button(names[where.i], Callable(), false, 18)
		b.custom_minimum_size.x = 200
		b.pressed.connect(func() -> void:
			where.i = (where.i + 1) % values.size()
			b.text = names[where.i]
			Settings.set_choice(line[1], values[where.i])
			Settings.apply(window)
			Settings.save_file())
		r.add_child(b)
	var go := UiKit.button("Done", back, true, 20)
	v.add_child(go)
	UiKit.focus(go)
	return made[0]

static func help(back: Callable) -> Control:
	var made := _centre(860)
	var v: VBoxContainer = made[1]
	v.add_child(UiKit.title("How to play", 48))
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 34)
	g.add_theme_constant_override("v_separation", 9)
	v.add_child(g)
	for h: String in ["Keyboard", "Gamepad", "With the ball", "Without it"]:
		g.add_child(UiKit.label(h, 16, UiKit.GOLD, 700))
	for line: Array in [["Arrow keys", "Left stick", "Run", "Run"], ["E", "Right trigger", "Sprint", "Sprint"], ["C", "Left trigger", "Close control", "Stay goal side"],
			["S", "A", "Pass, hold for longer", "Change player"], ["D", "B", "Shoot, hold for power", "Tackle"], ["A", "X", "Lob or cross", "Slide"], ["W", "Y", "Through ball", ""], ["Esc", "Start", "Pause", "Pause"]]:
		for i in 4:
			g.add_child(UiKit.label(line[i], 18, UiKit.CHALK, 700 if i < 2 else 500))
	v.add_child(UiKit.words("Players improve at what they do in matches. Listen to them, give them a quest, and make sure they start: only starters make progress.", 18, UiKit.MUTED))
	var go := UiKit.button("Got it", back, true, 20)
	v.add_child(go)
	UiKit.focus(go)
	return made[0]

static func credits(back: Callable) -> Control:
	var made := _centre(820)
	var v: VBoxContainer = made[1]
	v.add_child(UiKit.title("HOMETOWN", 72, UiKit.GOLD))
	v.add_child(UiKit.words("For everyone who still turns up on a Saturday.", 22))
	v.add_child(UiKit.words("Made with Godot Engine.\nPlayer models built from MakeHuman community assets (CC0).\nMotion data: mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217.\nBarlow typeface by Jeremy Tribby (OFL).\nMusic, crowd and sound effects were made for this game.\nEvery person and club in this story is invented.", 18, UiKit.MUTED))
	var go := UiKit.button("Back", back, true, 20)
	v.add_child(go)
	UiKit.focus(go)
	return made[0]

## Marks out of ten for the match screen.
static func mark(p: SimPlayer, conceded: int, won: bool) -> float:
	var t := p.tally
	var m: float = 5.9 + t.goal * 1.3 + t.assist * 0.8 + t.tackle * 0.18 + t.pass * 0.045 + t.save * 0.35 + t.shot * 0.08 + (0.4 if won else 0.0)
	if p.card.role in ["GK", "DF"]:
		m += 0.6 if conceded == 0 else -0.22 * conceded
	return clampf(m, 3.0, 10.0)

static func match_report(sim: MatchSim, side: int, report: Dictionary, done: Callable) -> Control:
	var made := _centre(1120)
	var v: VBoxContainer = made[1]
	var top := UiKit.row(20)
	v.add_child(top)
	for i in 3:
		var t := UiKit.title([sim.sheets[0].name, "%d - %d" % [sim.score[0], sim.score[1]], sim.sheets[1].name][i], 76 if i == 1 else 40, UiKit.GOLD if i == 1 else UiKit.CHALK)
		t.horizontal_alignment = [HORIZONTAL_ALIGNMENT_RIGHT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_LEFT][i]
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(t if i == 1 else UiKit.grow(t))
	var goals: Array[String] = []
	for g in sim.goals:
		goals.append("%s %d'%s" % [g.scorer, g.minute, " (og)" if g.own else ""])
	if not goals.is_empty():
		var l := UiKit.words(",   ".join(goals), 17, UiKit.MUTED)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var cols := UiKit.row(34)
	v.add_child(cols)
	var best: SimPlayer
	var best_mark := 0.0
	for p in sim.team(side):
		var m := mark(p, sim.score[1 - side], sim.score[side] > sim.score[1 - side])
		if m > best_mark:
			best = p
			best_mark = m
	var star := UiKit.column(6)
	cols.add_child(star)
	star.add_child(UiKit.title("Best on the pitch", 26, UiKit.GOLD))
	star.add_child(Faces.of(best.card, sim.sheets[side].kit, 190))
	star.add_child(UiKit.title("%s  %.1f" % [best.card.name, best_mark], 28))
	var left := UiKit.column(8)
	cols.add_child(UiKit.grow(left))
	left.add_child(UiKit.title("The match", 26, UiKit.GOLD))
	var a := sim.stats[0]
	var b := sim.stats[1]
	var held := maxi(1, a.possession + b.possession)
	for line: Array in [["Possession %", roundi(100.0 * a.possession / held), roundi(100.0 * b.possession / held)],
			["Shots", a.shots, b.shots], ["On target", a.on_target, b.on_target], ["Passes made", a.completed, b.completed], ["Tackles won", a.tackles, b.tackles], ["Fouls", a.fouls, b.fouls]]:
		var r := UiKit.row()
		for i in 3:
			var l := UiKit.label(str(line[[1, 0, 2][i]]), 17, UiKit.MUTED if i == 1 else UiKit.CHALK, 600)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			r.add_child(UiKit.grow(l))
			l.size_flags_stretch_ratio = 2.0 if i == 1 else 1.0
		left.add_child(r)
		var split := UiKit.row(3)
		left.add_child(split)
		for i in 2:
			var part := UiKit.bar(1.0, sim.sheets[i].kit.shirt.lightened(0.15), 4)
			part.size_flags_stretch_ratio = maxf(0.02, float(line[1 + i]) / maxf(1.0, line[1] + line[2]))
			split.add_child(part)
	var right := UiKit.column(5)
	cols.add_child(UiKit.grow(right))
	right.add_child(UiKit.title("The club", 26, UiKit.GOLD))
	var money := [["Prize", report.prize], ["Wages", -report.wages]]
	if report.crowd > 0:
		money.push_front(["Gate, %s people" % UiKit.commas(report.crowd), report.gate])
	if report.rent > 0:
		money.append(["Rent to Vane Estates", -report.rent])
	for line: Array in money:
		var r := UiKit.row()
		right.add_child(r)
		r.add_child(UiKit.grow(UiKit.label(line[0], 17, UiKit.MUTED)))
		r.add_child(UiKit.label(UiKit.money(line[1]), 17, UiKit.CHALK if line[1] >= 0 else UiKit.BAD, 600))
	right.add_child(UiKit.label("%+d fans" % report.fans, 17, UiKit.GRASS if report.fans >= 0 else UiKit.BAD, 600))
	var asked: Dictionary = report.get("favour", {})
	if not asked.is_empty():
		right.add_child(UiKit.words(asked.text, 16, UiKit.GRASS if asked.done else UiKit.MUTED))
	right.add_child(UiKit.title("Who improved", 26, UiKit.GOLD))
	for g: Dictionary in report.growth.slice(0, 5):
		right.add_child(UiKit.label("%s   %s +%.1f, now %d" % [g.name, g.attr, g.gain, int(g.now)], 17))
	for q: Dictionary in report.quests:
		var c := UiKit.card(12, Color(UiKit.GOLD, 0.16))
		v.add_child(c[0])
		c[1].add_child(UiKit.label("Quest complete.  %s: %s" % [q.name, q.title], 19, UiKit.GOLD, 700))
	var go := UiKit.button("Continue", done, true, 20)
	v.add_child(go)
	UiKit.focus(go)
	return made[0]

static func season_end(club: Club, done: Callable) -> Control:
	var made := _centre(960)
	var v: VBoxContainer = made[1]
	var at := club.league.position()
	var next := club.league.next_division()
	var word := "Promoted!" if next < club.league.division else ("Relegated" if next > club.league.division else "Season over")
	if at == 1:
		word = "Champions!"
	v.add_child(UiKit.title(word, 84, UiKit.GOLD))
	v.add_child(UiKit.words("%s finished %d of %d in division %d. Next season: division %d." % [club.name, at, League.SIZE, club.league.division, next], 20))
	var top := club.squad.duplicate()
	top.sort_custom(func(x: PlayerCard, y: PlayerCard) -> bool: return x.record.goals > y.record.goals)
	v.add_child(UiKit.words("Top scorer for the club: %s, %d goals. Three youngsters are ready to join. You can sign one." % [top[0].name, top[0].record.goals], 19, UiKit.MUTED))
	var cards := UiKit.row(14)
	v.add_child(cards)
	for i in club.prospects.size():
		var p := club.prospects[i]
		var box := UiKit.card(18, Color("ffffff10"))
		cards.add_child(UiKit.grow(box[0]))
		var c: VBoxContainer = box[1]
		c.add_child(Faces.of(p, club.kit(), 130))
		c.add_child(UiKit.title(p.name, 30))
		c.add_child(UiKit.label("%s, %d years old" % [Hub.ROLE[p.role], p.age], 16, UiKit.MUTED))
		c.add_child(UiKit.label("Now %d, can reach %d" % [p.overall(), p.potential], 18, UiKit.GRASS))
		var best := PlayerCard.ATTRS.duplicate()
		best.sort_custom(func(x: String, y: String) -> bool: return p.attrs[x] > p.attrs[y])
		c.add_child(UiKit.label("Best at %s and %s" % [best[0], best[1]], 16))
		var b := UiKit.button("Sign", func() -> void: done.call(i), true)
		c.add_child(b)
		if i == 0:
			UiKit.focus(b)
	return made[0]

static func pause_menu(resume: Callable, other: Callable, quit: Callable, quit_text := "Forfeit match, 0-3") -> Control:
	var made := _centre(420)
	var v: VBoxContainer = made[1]
	v.add_child(UiKit.title("Paused", 48))
	var b := UiKit.button("Resume", resume, true, 20)
	v.add_child(b)
	for w: String in ["Settings", "How to play"]:
		v.add_child(UiKit.button(w, func() -> void: other.call(w.to_lower())))
	if quit.is_valid():
		v.add_child(UiKit.button(quit_text, quit))
	UiKit.focus(b)
	return made[0]
