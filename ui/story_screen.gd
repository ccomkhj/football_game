class_name StoryScreen
extends Control
## Plays one scene: who speaks, what they say, a choice if there is one, and what it leads to.
signal done(choice: int)
signal talking(on: bool) ## while the words are appearing
signal speaking(who: String) ## "me" for the player on the grass, otherwise a key in Cast.PEOPLE

var lines: Array = []
var options: Array = []
var heading := ""
var small := ""
var me: PlayerCard
var after: Array = [] ## [title, text, colour] cards shown at the end
var at := -1
var choice := -1
var replied := false
var ended := false
var reveal := 0.0
var was_talking := false
var warmth := 0.4 ## how much the player smiles

var portrait := TextureRect.new()
var name_l := UiKit.title("", 34, UiKit.GOLD)
var job_l := UiKit.label("", 17, UiKit.MUTED)
var text_l := UiKit.words("", 27)
var hint := UiKit.label(HumanInput.main_key() + " or click", 15, UiKit.MUTED)
var list := UiKit.column(10)

static func beat(b: Dictionary) -> StoryScreen:
	var s := StoryScreen.new()
	s.heading = b.title
	s.small = b.act
	s.lines = b.scene
	s.options = b.get("choice", [])
	if b.has("gift"):
		s.after = [["For the club", Quests.reward_text(b.gift), UiKit.GRASS]]
	return s

static func chapter(p: PlayerCard) -> StoryScreen:
	var c := Quests.chapter(p)
	var s := StoryScreen.new()
	s.me = p
	s.heading = c.title
	s.small = "%s, chapter %d of %d" % [p.name, p.step + 1, Quests.arc(p).size()]
	s.lines = c.scene
	s.options = c.get("choice", [])
	s.after = [["New quest", "%s.   Reward: %s" % [Quests.text(c.quest), Quests.reward_text(c.reward)], UiKit.GOLD]]
	return s

static func ending(p: PlayerCard, q: Dictionary) -> StoryScreen:
	var s := StoryScreen.new()
	s.me = p
	s.heading = q.title
	s.small = "Quest complete"
	s.warmth = 0.85
	s.lines = [["me", q.end]]
	s.after = [["Reward", Quests.reward_text(q.reward), UiKit.GRASS]]
	if q["trait"] != "":
		s.after.append(["Trait unlocked: " + Cast.TRAITS[q["trait"]][0], Cast.TRAITS[q["trait"]][1], UiKit.GOLD])
	return s

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var shade := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(0.02, 0.05, 0.04, 0.0), Color(0.02, 0.05, 0.04, 0.0), Color(0.02, 0.05, 0.04, 0.92)])
	g.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.fill_to = Vector2(0, 1)
	shade.texture = g
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	portrait.mouse_filter = MOUSE_FILTER_IGNORE
	portrait.modulate = Color(1.0, 0.95, 0.89)
	add_child(portrait)
	portrait.set_anchors_preset(PRESET_BOTTOM_RIGHT)
	portrait.offset_left = -860
	portrait.offset_right = -170
	portrait.offset_top = -828
	portrait.offset_bottom = 0
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	var top := UiKit.column(0)
	add_child(top)
	top.position = Vector2(80, 64)
	top.add_child(UiKit.label(small, 19, UiKit.GOLD, 600))
	top.add_child(UiKit.title(heading, 72))

	var low := UiKit.column(4)
	add_child(low)
	low.set_anchors_preset(PRESET_BOTTOM_WIDE)
	low.offset_left = 80
	low.offset_right = -80
	low.offset_bottom = -56
	low.offset_top = -56
	low.grow_vertical = GROW_DIRECTION_BEGIN
	low.mouse_filter = MOUSE_FILTER_IGNORE
	list.size_flags_horizontal = SIZE_SHRINK_BEGIN
	list.custom_minimum_size.x = 860
	low.add_child(name_l)
	low.add_child(job_l)
	text_l.custom_minimum_size.y = 84
	text_l.add_theme_constant_override("line_spacing", 5)
	low.add_child(text_l)
	low.add_child(list)
	low.add_child(hint)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35)
	_next()

func _say(who: String, text: String) -> void:
	speaking.emit(who)
	portrait.visible = who != "me"
	if who == "me":
		name_l.text = me.name
		job_l.text = Quests.about(me).job
	else:
		portrait.texture = load("res://assets/portraits/%s.png" % who)
		name_l.text = Cast.PEOPLE[who].name
		job_l.text = Cast.PEOPLE[who].job
	text_l.text = text
	reveal = 0.0

func _process(dt: float) -> void:
	reveal += dt * 52.0
	text_l.visible_characters = -1 if reveal >= text_l.text.length() else int(reveal)
	var now := text_l.visible_characters >= 0
	if now != was_talking:
		was_talking = now
		talking.emit(now)

func _next() -> void:
	if ended or list.get_child_count() > 0:
		return
	if text_l.visible_characters >= 0 and at >= 0:
		reveal = 1e6
		return
	at += 1
	if at < lines.size():
		_say(lines[at][0], lines[at][1])
	elif not options.is_empty() and choice < 0:
		_ask()
	elif choice >= 0 and not replied:
		replied = true
		_say(lines.back()[0], options[choice][2])
	else:
		_end()

func _ask() -> void:
	hint.visible = false
	for i in options.size():
		var o: Array = options[i]
		var b := UiKit.button("%s      %s" % [o[0], Quests.reward_text(o[1])], func() -> void:
			choice = i
			UiKit.clear(list)
			hint.visible = true
			_next(), false, 21)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if i == 0:
			UiKit.focus(b)
		list.add_child(b)

func _end() -> void:
	ended = true
	hint.visible = false
	for a: Array in after:
		var c := UiKit.card(16, Color(UiKit.INK, 0.9))
		list.add_child(c[0])
		c[1].add_child(UiKit.title(a[0], 26, a[2]))
		c[1].add_child(UiKit.words(a[1], 20))
	var go := UiKit.button("Continue", func() -> void: done.emit(choice), true, 20)
	go.size_flags_horizontal = SIZE_SHRINK_BEGIN
	UiKit.focus(go)
	list.add_child(go)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_next()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_echo() or not e.is_pressed():
		return
	if e.is_action("ui_accept") or (e is InputEventKey and e.physical_keycode == KEY_S):
		get_viewport().set_input_as_handled()
		if ended:
			done.emit(choice)
		else:
			_next()
