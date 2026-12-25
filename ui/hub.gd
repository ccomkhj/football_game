class_name Hub
extends Control
## The club between matches. Your real ground is behind every screen, so an upgrade shows at once.
signal play_pressed
signal changed
signal reread(id: String)
signal replay(ending: bool) ## one of the two halves of the abandoned match
signal tab_changed(tab: String)

var club: Club
var tab := "Match"
var body := UiKit.column(12)
var header := UiKit.column(2)
var tabs := UiKit.row(6)
var picked := -1

func _init(c: Club) -> void:
	club = c

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var side := UiKit.panel(26)
	side.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	side.offset_left = 28
	side.offset_top = 28
	side.offset_bottom = -28
	side.offset_right = 28 + 610
	add_child(side)
	var all := UiKit.column(18)
	side.add_child(all)
	all.add_child(header)
	all.add_child(tabs)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	all.add_child(scroll)
	UiKit.grow(body)
	scroll.add_child(body)
	refresh()

func refresh() -> void:
	for box: Node in [header, tabs, body]:
		for n in box.get_children():
			box.remove_child(n)
			n.queue_free()
	header.add_child(UiKit.label(club.name, 38, UiKit.CHALK, 800))
	header.add_child(UiKit.label("Division %d, season %d.  %s in the bank.  %s fans." % [club.league.division, club.league.season,
		UiKit.money(club.cash), UiKit.commas(club.fans)], 17, UiKit.MUTED))
	for t: String in ["Match", "Club", "Squad", "League", "Story"]:
		var b := UiKit.button(t, func() -> void:
			tab = t
			tab_changed.emit(t)
			picked = -1
			refresh())
		b.modulate.a = 1.0 if t == tab else 0.55
		tabs.add_child(b)
	match tab:
		"Match": _match_tab()
		"Club": _club_tab()
		"Squad": _squad_tab()
		"League": _league_tab()
		"Story": _story_tab()

func _match_tab() -> void:
	var f := club.league.my_fixture()
	var home: bool = f[0] == 0
	var foe: Dictionary = club.league.clubs[f[1] if home else f[0]]
	body.add_child(UiKit.label("Match %d of %d, %s" % [club.league.round_no + 1, League.ROUNDS, "at home" if home else "away"], 17, UiKit.MUTED))
	body.add_child(UiKit.label("%s v %s" % ([club.name, foe.name] if home else [foe.name, club.name]), 28, UiKit.CHALK, 700))
	var gap: float = club.rating() - foe.level
	var mood := "You are favourites." if gap > 4 else ("They are favourites." if gap < -4 else "Evenly matched.")
	body.add_child(UiKit.label("Your eleven average %d, theirs %d. %s" % [club.rating(), roundi(foe.level), mood], 18))
	if home:
		body.add_child(UiKit.label("Expected crowd %s of %s." % [UiKit.commas(club.attendance()), UiKit.commas(Facilities.CAPACITY[club.levels.stadium - 1])], 18))
	body.add_child(UiKit.label("Weekly wages %s." % UiKit.money(club.wages()), 18))
	var favour := Favours.today(club)
	if not favour.is_empty():
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UiKit.box(Color("ffffff0c"), 16, 8))
		body.add_child(p)
		var v := UiKit.column(6)
		p.add_child(v)
		v.add_child(UiKit.label("%s has a favour to ask" % club.story.name_of(favour.who), 16, UiKit.GOLD, 700))
		v.add_child(_text("\"%s\"" % favour.ask, 18))
		var worth: String = "%s" % UiKit.money(int(favour.cash * (1.0 + 0.8 * (League.LOWEST - club.league.division)))) if favour.has("cash") \
			else "%d fans" % int(favour.fans * (1.0 + 0.8 * (League.LOWEST - club.league.division)))
		v.add_child(UiKit.label("%s, worth %s" % [favour.task, worth], 16, UiKit.MUTED))
	var go := UiKit.button("Play match", func() -> void: play_pressed.emit(), true, 24)
	body.add_child(go)
	if is_inside_tree():
		go.grab_focus()

func _club_tab() -> void:
	for kind: String in Facilities.INFO:
		var info: Dictionary = Facilities.INFO[kind]
		var level: int = club.levels[kind]
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UiKit.box(Color("ffffff0c"), 16, 8))
		body.add_child(p)
		var v := UiKit.column(6)
		p.add_child(v)
		var top := UiKit.row()
		v.add_child(top)
		top.add_child(UiKit.grow(UiKit.label(info.title, 22, UiKit.CHALK, 700)))
		top.add_child(UiKit.label("Level %d" % level, 17, UiKit.GOLD, 700))
		v.add_child(UiKit.label("%s. %s." % [info.levels[level - 1], Facilities.effect(kind, level)], 16, UiKit.MUTED))
		var cost := club.upgrade_cost(kind)
		if cost < 0:
			v.add_child(UiKit.label("Fully built.", 16, UiKit.GRASS))
			continue
		var line := UiKit.row(12)
		v.add_child(line)
		line.add_child(UiKit.grow(UiKit.label("Next: %s. %s." % [info.levels[level], Facilities.effect(kind, level + 1)], 16)))
		var b := UiKit.button("Build %s" % UiKit.money(cost), func() -> void:
			if club.upgrade(kind):
				changed.emit()
				refresh(), club.cash >= cost, 15)
		b.disabled = club.cash < cost
		line.add_child(b)

func _squad_tab() -> void:
	body.add_child(UiKit.label("Choose a starter, then choose who replaces them." if picked < 0 else "Now choose a replacement in the same position.", 16, UiKit.MUTED))
	for i in 11:
		_player_row(club.player(club.lineup[i]), i)
	body.add_child(UiKit.label("Bench", 18, UiKit.GOLD, 700))
	for p in club.squad:
		if not p.id in club.lineup:
			_player_row(p, -1)
	body.add_child(UiKit.button("Pick strongest eleven", func() -> void:
		club.pick_best()
		picked = -1
		changed.emit()
		refresh()))

func _player_row(p: PlayerCard, slot: int) -> void:
	var b := UiKit.button("", func() -> void:
		if picked >= 0 and club.set_slot(picked, p.id):
			picked = -1
			changed.emit()
		else:
			picked = slot
		refresh(), false, 15)
	b.custom_minimum_size.y = 40
	if picked >= 0:
		b.modulate.a = 1.0 if p.role == TeamSheet.FORMATION[picked][0] else 0.4
	body.add_child(b)
	var r := UiKit.row(10)
	r.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 10)
	r.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(r)
	var cells := [[p.role, 34, UiKit.GOLD], [p.name + ("  (academy)" if p.homegrown else ""), 220, UiKit.CHALK], ["%d yrs" % p.age, 56, UiKit.MUTED],
		["%d" % p.overall(), 34, UiKit.CHALK], ["can reach %d" % p.potential, 110, UiKit.GRASS if p.potential - p.overall() > 8 else UiKit.MUTED]]
	for c: Array in cells:
		var l := UiKit.label(c[0], 15, c[2], 600)
		l.custom_minimum_size.x = c[1]
		l.mouse_filter = MOUSE_FILTER_IGNORE
		r.add_child(l)

func _league_tab() -> void:
	body.add_child(UiKit.label("Top two go up. Bottom two go down.", 16, UiKit.MUTED))
	var g := GridContainer.new()
	g.columns = 7
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 10)
	body.add_child(g)
	for h: String in ["", "Club", "P", "W", "GD", "Pts", "Form"]:
		g.add_child(UiKit.label(h, 15, UiKit.MUTED))
	var rows := club.league.table()
	for i in rows.size():
		var c := rows[i]
		var mine: bool = c == club.league.clubs[0]
		var color := UiKit.GOLD if mine else UiKit.CHALK
		for cell: String in [str(i + 1), c.name, str(c.p), str(c.w), "%+d" % (c.gf - c.ga), str(c.pts), "".join(c.form)]:
			g.add_child(UiKit.label(cell, 17, color, 700 if mine else 500))

func _text(text: String, size: int, color := UiKit.CHALK) -> Label:
	var l := UiKit.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 480
	return l

## What the town knows, who is on your side, and every scene so far to read again.
func _story_tab() -> void:
	var story := club.story
	var act := story.act()
	body.add_child(UiKit.label("Act %s. %s" % [StoryScene.NUMERALS[act], [Act1, Act2, Act3, Act4, Act5][act - 1].TITLE] if not story.over() else "The match is finished", 26, UiKit.CHALK, 700))
	body.add_child(UiKit.label("What we know about that night", 18, UiKit.GOLD, 700))
	if story.facts.is_empty():
		body.add_child(_text("Nothing yet. The scoreboard stopped at %d-%d. People change the subject." % [story.night.home, story.night.away], 16, UiKit.MUTED))
	for id: String in story.facts:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UiKit.box(Color("ffffff0c"), 14, 8))
		body.add_child(p)
		var v := UiKit.column(4)
		p.add_child(v)
		v.add_child(UiKit.label(Facts.ALL[id].title, 18, UiKit.CHALK, 700))
		v.add_child(_text(story.fill_in(Facts.ALL[id].text, club), 16, UiKit.MUTED))
	body.add_child(UiKit.label("The town", 18, UiKit.GOLD, 700))
	for who: String in Cast.PEOPLE:
		if who == "you" or not _met(who):
			continue
		var line: String = Cast.PEOPLE[who].job
		if story.trust.has(who):
			line += ", " + Cast.warmth(story.trust[who])
		body.add_child(UiKit.label("%s. %s" % [story.name_of(who), line], 17, UiKit.CHALK, 700))
		body.add_child(_text(Cast.PEOPLE[who].about, 15, UiKit.MUTED))
	body.add_child(UiKit.label("Play again", 18, UiKit.GOLD, 700))
	body.add_child(UiKit.button("The night the lights went out", func() -> void: replay.emit(false), false, 15))
	if story.over():
		body.add_child(UiKit.button("The last nineteen minutes", func() -> void: replay.emit(true), false, 15))
	body.add_child(UiKit.label("Read again", 18, UiKit.GOLD, 700))
	for i in range(story.seen.size() - 1, -1, -1):
		var id := story.seen[i]
		var s := Story.find(id)
		var n := Story.act_of(id)
		var b := UiKit.button(("Act %s   " % StoryScene.NUMERALS[n] if n > 0 else "") + s.name, func() -> void: reread.emit(id), false, 15)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		body.add_child(b)

func _met(who: String) -> bool:
	for id in club.story.seen:
		if who in Story.find(id).cast:
			return true
	return false
