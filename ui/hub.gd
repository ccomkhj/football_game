class_name Hub
extends Control
## The club between matches. Your real ground, or the player you chose, is behind every screen.
signal play_pressed
signal changed
signal scene_wanted(player_id: int)
signal menu_pressed
signal player_shown(card: PlayerCard) ## null for none
signal part_bought
signal reread(id: String)
signal replay(ending: bool) ## one of the two halves of the abandoned match

const TABS: Array[String] = ["Home", "Squad", "Ground", "League", "Story"]
const ROLE := {"GK": "Goalkeeper", "DF": "Defender", "MF": "Midfielder", "FW": "Forward"}
var club: Club
var tab := "Home"
var body := UiKit.column(10)
var header := UiKit.column(0)
var tabs := UiKit.row(6)
var scroll := ScrollContainer.new()
var detail := UiKit.panel(22)
var shown := -1 ## player id on the profile
var swapping := false

func _init(c: Club) -> void:
	club = c

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var side := UiKit.panel(24)
	add_child(side)
	side.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	side.offset_left = 28
	side.offset_top = 28
	side.offset_bottom = -28
	side.offset_right = 28 + 590
	var all := UiKit.column(16)
	side.add_child(all)
	all.add_child(header)
	all.add_child(tabs)
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	all.add_child(scroll)
	UiKit.grow(body)
	scroll.add_child(body)
	add_child(detail)
	detail.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	detail.offset_left = -28 - 440
	detail.offset_right = -28
	detail.offset_top = 28
	detail.offset_bottom = -28
	refresh()

func open_tab(t: String) -> void:
	tab = t
	swapping = false
	shown = club.lineup[9] if t == "Squad" else -1
	scroll.scroll_vertical = 0
	refresh()

func refresh() -> void:
	var held := _held()
	for box: Node in [header, tabs, body]:
		UiKit.clear(box)
	var top := UiKit.row()
	header.add_child(top)
	top.add_child(UiKit.grow(UiKit.title(club.name, 48)))
	top.add_child(UiKit.button("Menu", func() -> void: menu_pressed.emit(), false, 15))
	header.add_child(UiKit.label("Division %d, season %d     %s     %s fans" % [club.league.division, club.league.season, UiKit.money(club.cash), UiKit.commas(club.fans)], 18, UiKit.GOLD, 600))
	for t in TABS:
		var n := club.visitors().size() if t == "Home" else 0
		var b := UiKit.button(t + ("  %d" % n if n > 0 else ""), open_tab.bind(t), t == tab, 17)
		tabs.add_child(UiKit.grow(b))
	match tab:
		"Home": _home()
		"Squad": _squad()
		"Ground": _ground()
		"League": _league()
		"Story": _story()
	detail.visible = shown >= 0
	player_shown.emit(club.player(shown) if shown >= 0 else null)
	if shown >= 0:
		_profile(club.player(shown))
	_hold(held)

## Rebuilding the screen frees the focused button, so remember where it was: [its container, its place in it].
func _held() -> Array:
	var on := get_viewport().gui_get_focus_owner()
	for box: Node in [header, tabs, body, detail]:
		if on != null and box.is_ancestor_of(on):
			return [box, box.find_children("*", "Button", true, false).find(on)]
	return []

## Focus the button that took its place, or the open tab. A new hub starts on its own button instead.
func _hold(held: Array) -> void:
	if held.is_empty():
		if tab != "Home":
			UiKit.refocus(tabs.get_child(TABS.find(tab)))
		return
	var there: Array = held[0].find_children("*", "Button", true, false) if held[0].visible else []
	there = there.filter(func(b: Button) -> bool: return not b.disabled)
	UiKit.refocus(tabs.get_child(TABS.find(tab)) if there.is_empty() else there[clampi(held[1], 0, there.size() - 1)])

# --- Home ---------------------------------------------------------------

func _home() -> void:
	var f := club.league.my_fixture()
	var home: bool = f[0] == 0
	var foe: Dictionary = club.league.clubs[f[1] if home else f[0]]
	var next := UiKit.card(20, Color(UiKit.GOLD, 0.13))
	body.add_child(next[0])
	var v: VBoxContainer = next[1]
	v.add_child(UiKit.label("Match %d of %d, %s" % [club.league.round_no + 1, League.ROUNDS, "at home" if home else "away"], 16, UiKit.GOLD, 600))
	v.add_child(UiKit.title("%s  v  %s" % ([club.name, foe.name] if home else [foe.name, club.name]), 36))
	var strength := club.foe_level(f[1] if home else f[0])
	var gap := club.rating() - strength
	var odds := "You are favourites." if gap > 4 else ("They are favourites." if gap < -4 else "Evenly matched.")
	v.add_child(UiKit.words("Your eleven %d, theirs %d. %s%s" % [club.rating(), roundi(strength), odds,
		" About %s people will come." % UiKit.commas(club.attendance()) if home else ""], 17, UiKit.CHALK))
	var go := UiKit.button("Play match", func() -> void: play_pressed.emit(), true, 24)
	scroll.follow_focus = false ## focusing the button must not scroll its card out of view
	if get_viewport().gui_get_focus_owner() == null:
		UiKit.focus(go)
	v.add_child(go)
	get_tree().create_timer(0.2).timeout.connect(scroll.set.bind("follow_focus", true))
	_favour()
	body.add_child(UiKit.words(Plot.aim(club), 17, UiKit.MUTED))
	var callers := club.visitors()
	if not callers.is_empty():
		body.add_child(UiKit.title("Want a word with you", 26, UiKit.GOLD))
	for p in callers:
		_line(p, Quests.chapter(p).title, Quests.about(p).job, func() -> void: scene_wanted.emit(p.id), -1.0, "Listen")
	var busy := club.squad.filter(func(p: PlayerCard) -> bool: return Quests.active(p))
	if not busy.is_empty():
		body.add_child(UiKit.title("Quests", 26, UiKit.GOLD))
	busy.sort_custom(func(a: PlayerCard, b: PlayerCard) -> bool: return _share(a) > _share(b))
	for p: PlayerCard in busy:
		var q: Array = Quests.chapter(p).quest
		_line(p, "%s  (%d/%d)" % [Quests.text(q), int(p.progress), q[1]], "Reward: " + Quests.reward_text(Quests.chapter(p).reward) + ("" if p.id in club.lineup else ".  On the bench"), func() -> void:
			tab = "Squad"
			shown = p.id
			refresh(), _share(p))

## Something small a person in the town would like to see in this match.
func _favour() -> void:
	var favour := Favours.today(club)
	if favour.is_empty():
		return
	var c := UiKit.card(14)
	body.add_child(c[0])
	c[1].add_child(UiKit.label("%s has a favour to ask" % club.story.name_of(favour.who), 16, UiKit.GOLD, 700))
	c[1].add_child(UiKit.words("\"%s\"" % favour.ask, 17))
	c[1].add_child(UiKit.words("%s, worth %s" % [favour.task, Favours.worth(club, favour)], 15, UiKit.MUTED))

static func _share(p: PlayerCard) -> float:
	return p.progress / Quests.chapter(p).quest[1]

## A row with a face, a name, a line of text and perhaps a progress bar.
func _line(p: PlayerCard, main_text: String, sub: String, action: Callable, share := -1.0, tag := "") -> void:
	var b := UiKit.button("", action, false, 16)
	b.custom_minimum_size.y = 76
	body.add_child(b)
	var r := UiKit.row(14)
	b.add_child(r)
	r.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 8)
	r.mouse_filter = MOUSE_FILTER_IGNORE
	r.add_child(Faces.of(p, club.kit(), 60))
	var v := UiKit.column(1)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = MOUSE_FILTER_IGNORE
	r.add_child(UiKit.grow(v))
	v.add_child(UiKit.label("%s:  %s" % [p.name, main_text], 17, UiKit.CHALK, 600))
	v.add_child(UiKit.label(sub, 15, UiKit.MUTED))
	for l: Label in v.get_children():
		l.clip_text = true
	if share >= 0.0:
		v.add_child(UiKit.bar(share, UiKit.GOLD, 5))
	if tag != "":
		var t := UiKit.label(tag, 16, UiKit.GOLD, 700)
		t.size_flags_vertical = SIZE_SHRINK_CENTER
		r.add_child(t)

# --- Squad --------------------------------------------------------------

func _squad() -> void:
	body.add_child(UiKit.words("Choose who takes %s's place." % club.player(shown).name if swapping else "Starting eleven, rated %d" % club.rating(), 17, UiKit.GOLD if swapping else UiKit.MUTED))
	for id in club.lineup:
		_man(club.player(id))
	body.add_child(UiKit.title("Bench", 24, UiKit.GOLD))
	for p in club.squad:
		if not p.id in club.lineup:
			_man(p)
	body.add_child(UiKit.button("Pick strongest eleven", func() -> void:
		club.pick_best()
		changed.emit()
		refresh()))

func _man(p: PlayerCard) -> void:
	var b := UiKit.button("", func() -> void:
		if swapping:
			_swap(p)
		else:
			shown = p.id
		refresh(), false, 15)
	b.custom_minimum_size.y = 50
	if p.id == shown:
		b.add_theme_stylebox_override("normal", UiKit.box(Color("35493f"), 8, 6, UiKit.GOLD))
	if swapping and (p.role != club.player(shown).role or p.id == shown):
		b.modulate.a = 0.35
	body.add_child(b)
	var r := UiKit.row(10)
	b.add_child(r)
	r.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 5)
	r.mouse_filter = MOUSE_FILTER_IGNORE
	r.add_child(Faces.of(p, club.kit(), 40))
	for c: Array in [[p.role, 30, UiKit.GOLD], [str(p.number), 26, UiKit.MUTED], [p.name, 170, UiKit.CHALK], [str(p.overall()), 30, UiKit.CHALK]]:
		var l := UiKit.label(c[0], 17, c[2], 600)
		l.custom_minimum_size.x = c[1]
		l.mouse_filter = MOUSE_FILTER_IGNORE
		r.add_child(l)
	var tail := ""
	if not p.traits.is_empty():
		tail = Cast.TRAITS[p.traits[0]][0]
	elif Quests.waiting(p, club.history.size() * League.ROUNDS + club.league.round_no):
		tail = "Wants a word"
	if tail != "":
		r.add_child(UiKit.label(tail, 15, UiKit.GOLD, 600))
	elif Quests.active(p):
		var bar := UiKit.bar(_share(p), UiKit.GOLD, 5)
		bar.size_flags_vertical = SIZE_SHRINK_CENTER
		r.add_child(bar)

func _swap(p: PlayerCard) -> void:
	var a := club.lineup.find(shown)
	var b := club.lineup.find(p.id)
	if a >= 0:
		swapping = not club.set_slot(a, p.id)
	elif b >= 0:
		swapping = not club.set_slot(b, shown)
	if not swapping:
		changed.emit()

func _profile(p: PlayerCard) -> void:
	UiKit.clear(detail)
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail.add_child(s)
	var v := UiKit.column(8)
	s.add_child(UiKit.grow(v))
	v.add_child(UiKit.title(p.name, 44))
	v.add_child(UiKit.words("%s, %d.  %s." % [ROLE[p.role], p.age, Quests.about(p).job], 17, UiKit.GOLD, 600))
	v.add_child(UiKit.words(Quests.about(p).bio, 17))
	var top := UiKit.row(24)
	v.add_child(top)
	for pair: Array in [[p.overall(), "rating"], [p.potential, "can reach"], [p.record.games, "games"], [p.record.goals, "goals"], [p.record.assists, "assists"]]:
		var c := UiKit.column(-4)
		top.add_child(c)
		c.add_child(UiKit.title(str(pair[0]), 38, UiKit.GOLD if pair[1] == "rating" else UiKit.CHALK))
		c.add_child(UiKit.label(pair[1], 14, UiKit.MUTED))
	var free := club.focus_slots() - club.focus.size()
	v.add_child(UiKit.words("Extra training: choose what to work on. %d of %d places free." % [free, club.focus_slots()], 15, UiKit.MUTED))
	for key in PlayerCard.ATTRS:
		if key == "keeping" and p.role != "GK":
			continue
		var on: bool = club.focus.get(p.id, "") == key
		var r := UiKit.row(10)
		v.add_child(r)
		var l := UiKit.label(key.capitalize(), 16, UiKit.CHALK if PlayerCard.WEIGHTS[p.role].has(key) else UiKit.MUTED, 600)
		l.custom_minimum_size.x = 84
		r.add_child(l)
		var n := UiKit.title(str(int(p.attrs[key])), 22)
		n.custom_minimum_size.x = 26
		r.add_child(n)
		var bar := UiKit.bar(p.attrs[key] / 99.0, UiKit.GOLD if on else UiKit.GRASS, 9)
		bar.size_flags_vertical = SIZE_SHRINK_CENTER
		r.add_child(bar)
		var b := UiKit.button("Training" if on else "Train", func() -> void:
			club.set_focus(p.id, "" if on else key)
			changed.emit()
			refresh(), on, 14)
		b.custom_minimum_size.x = 84
		b.disabled = not on and free <= 0 and not club.focus.has(p.id)
		r.add_child(b)
	for t in p.traits:
		v.add_child(UiKit.title(Cast.TRAITS[t][0], 24, UiKit.GOLD))
		v.add_child(UiKit.words(Cast.TRAITS[t][1], 16))
	if Quests.active(p):
		var c := Quests.chapter(p)
		var box := UiKit.card(14, Color(UiKit.GOLD, 0.13))
		v.add_child(box[0])
		box[1].add_child(UiKit.title("Chapter %d: %s" % [p.step + 1, c.title], 24, UiKit.GOLD))
		box[1].add_child(UiKit.words("%s.  %d of %d." % [Quests.text(c.quest), int(p.progress), c.quest[1]], 16))
		box[1].add_child(UiKit.bar(_share(p), UiKit.GOLD, 6))
		box[1].add_child(UiKit.words("Reward: " + Quests.reward_text(c.reward), 15, UiKit.MUTED))
	elif Quests.finished(p):
		v.add_child(UiKit.words("Story complete.", 16, UiKit.GRASS))
	elif Quests.waiting(p, club.history.size() * League.ROUNDS + club.league.round_no):
		v.add_child(UiKit.button("Listen to %s" % p.name.get_slice(" ", 0), func() -> void: scene_wanted.emit(p.id), true))
	else:
		v.add_child(UiKit.words("Does not know you well enough to talk yet. Play a few more matches.", 16, UiKit.MUTED))
	if not Quests.finished(p) and p.traits.is_empty():
		var t: Array = Cast.TRAITS[Quests.about(p)["trait"]]
		v.add_child(UiKit.words("Final chapter unlocks %s: %s" % [t[0], t[1]], 15, UiKit.MUTED))
	v.add_child(UiKit.button("Cancel swap" if swapping else "Swap place in the team", func() -> void:
		swapping = not swapping
		refresh()))

# --- Ground -------------------------------------------------------------

func _ground() -> void:
	if "vane" in club.seen:
		var c := UiKit.card(16, Color(UiKit.GOLD, 0.13))
		body.add_child(c[0])
		var v: VBoxContainer = c[1]
		v.add_child(UiKit.title("Who owns this place", 26, UiKit.GOLD))
		var r := UiKit.row(6)
		v.add_child(r)
		for i in Plot.PARTS.size():
			r.add_child(UiKit.bar(1.0 if i < club.parts_paid else 0.0, UiKit.GOLD, 12))
		var cost := club.part_cost()
		if cost < 0:
			v.add_child(UiKit.words("The town does. Every brick.", 17))
		else:
			v.add_child(UiKit.words("Vane Estates holds %d of 4 parts and takes %s rent at each home match." % [4 - club.parts_paid, UiKit.money(Plot.rent(club.parts_paid))], 16))
			var b := UiKit.button("Buy back: %s, %s" % [Plot.PARTS[club.parts_paid].title, UiKit.money(cost)], func() -> void:
				if club.buy_part():
					part_bought.emit(), true)
			b.disabled = club.cash < cost
			v.add_child(b)
	for kind: String in Facilities.INFO:
		var info: Dictionary = Facilities.INFO[kind]
		var level: int = club.levels[kind]
		var c := UiKit.card()
		body.add_child(c[0])
		var v: VBoxContainer = c[1]
		var top := UiKit.row()
		v.add_child(top)
		top.add_child(UiKit.grow(UiKit.title(info.title, 26)))
		top.add_child(UiKit.label("Level %d of %d" % [level, Facilities.MAX_LEVEL], 16, UiKit.GOLD, 700))
		v.add_child(UiKit.words("%s. %s." % [info.levels[level - 1], Facilities.effect(kind, level)], 16, UiKit.MUTED))
		var cost := club.upgrade_cost(kind)
		if cost < 0:
			v.add_child(UiKit.label("Fully built.", 16, UiKit.GRASS))
			continue
		var line := UiKit.row(12)
		v.add_child(line)
		line.add_child(UiKit.grow(UiKit.words("Next: %s. %s." % [info.levels[level], Facilities.effect(kind, level + 1)], 16)))
		var b := UiKit.button("Build %s" % UiKit.money(cost), func() -> void:
			if club.upgrade(kind):
				changed.emit()
				refresh(), club.cash >= cost, 15)
		b.disabled = club.cash < cost
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		line.add_child(b)

# --- League -------------------------------------------------------------

func _league() -> void:
	body.add_child(UiKit.words("Win the division for the title." if club.league.division == 1 else "Top two go up. Bottom two go down.", 17, UiKit.MUTED))
	var g := GridContainer.new()
	g.columns = 7
	g.add_theme_constant_override("h_separation", 20)
	g.add_theme_constant_override("v_separation", 12)
	body.add_child(g)
	for h: String in ["", "Club", "P", "W", "GD", "Pts", "Form"]:
		g.add_child(UiKit.label(h, 15, UiKit.MUTED))
	var rows := club.league.table()
	for i in rows.size():
		var c := rows[i]
		var mine: bool = c == club.league.clubs[0]
		var color := UiKit.GOLD if mine else UiKit.CHALK
		for cell: String in [str(i + 1), c.name, str(c.p), str(c.w), "%+d" % (c.gf - c.ga), str(c.pts), " ".join(c.form)]:
			var l := UiKit.label(cell, 18, color, 700 if mine else 500)
			g.add_child(UiKit.grow(l) if cell == c.name else l)
	if not club.history.is_empty():
		body.add_child(UiKit.title("Seasons", 26, UiKit.GOLD))
		for h in club.history:
			body.add_child(UiKit.label("Season %d:  %d in division %d" % [h.season, h.position, h.division], 17))

# --- Story --------------------------------------------------------------

## What the town knows, who is on your side, and every scene so far to read again.
func _story() -> void:
	var story := club.story
	var act := story.act()
	body.add_child(UiKit.title("Act %s. %s" % [StoryScene.NUMERALS[act], [Act1, Act2, Act3, Act4, Act5][act - 1].TITLE] if not story.over() else "The match is finished", 34))
	body.add_child(UiKit.title("What we know about that night", 26, UiKit.GOLD))
	if story.facts.is_empty():
		body.add_child(UiKit.words("Nothing yet. The scoreboard stopped at %d-%d. People change the subject." % [story.night.home, story.night.away], 16, UiKit.MUTED))
	for id: String in story.facts:
		var c := UiKit.card(14)
		body.add_child(c[0])
		c[1].add_child(UiKit.label(Facts.ALL[id].title, 18, UiKit.CHALK, 700))
		c[1].add_child(UiKit.words(story.fill_in(Facts.ALL[id].text, club), 16, UiKit.MUTED))
	body.add_child(UiKit.title("The town", 26, UiKit.GOLD))
	for who: String in Cast.PEOPLE:
		if who == "you" or not _met(who):
			continue
		var line: String = Cast.PEOPLE[who].job
		if story.trust.has(who):
			line += ", " + Cast.warmth(story.trust[who])
		body.add_child(UiKit.words("%s. %s" % [story.name_of(who), line], 17, UiKit.CHALK, 700))
		body.add_child(UiKit.words(Cast.PEOPLE[who].about, 15, UiKit.MUTED))
	body.add_child(UiKit.title("Play again", 26, UiKit.GOLD))
	body.add_child(UiKit.button("The night the lights went out", func() -> void: replay.emit(false), false, 15))
	if story.over():
		body.add_child(UiKit.button("The last nineteen minutes", func() -> void: replay.emit(true), false, 15))
	if story.seen.is_empty():
		return
	body.add_child(UiKit.title("Read again", 26, UiKit.GOLD))
	for i in range(story.seen.size() - 1, -1, -1):
		var id := story.seen[i]
		var n := Story.act_of(id)
		var b := UiKit.button(("Act %s   " % StoryScene.NUMERALS[n] if n > 0 else "") + Story.find(id).name, func() -> void: reread.emit(id), false, 15)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		body.add_child(b)

func _met(who: String) -> bool:
	return club.story.seen.any(func(id: String) -> bool: return who in Story.find(id).cast) \
		or club.seen.any(func(id: String) -> bool: return Plot.find(id).scene.any(func(l: Array) -> bool: return l[0] == who))
