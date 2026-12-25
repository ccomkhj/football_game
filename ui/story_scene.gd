class_name StoryScene
extends Control
## Shows one scene of the story over its StoryStage: who speaks, what they say, and what you can answer.
signal done

const SPEED := 58.0 ## letters per second
const NUMERALS := ["", "I", "II", "III", "IV", "V"]

var stage: StoryStage
var play: Screenplay
var scene := {}
var story: Story
var again := false
var box: PanelContainer
var body := UiKit.column(10)
var tag := UiKit.label("", 19, UiKit.INK, 800)
var tag_box := PanelContainer.new()
var words: Label
var hint := UiKit.label("S or click", 14, UiKit.MUTED)
var notes := UiKit.column(8)
var title := UiKit.column(0)
var card: Control
var shown := 0.0
var waiting := false ## a line is on screen
var speaker := ""
var chatter := 0
var over := false
var asked_at := 0 ## when the choice came up, in milliseconds

func _init(for_scene: Dictionary, for_stage: StoryStage, club: Club, reread := false) -> void:
	scene = for_scene
	stage = for_stage
	story = club.story
	again = reread
	play = Screenplay.new(club, scene.text)
	play.again = reread

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	box = PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiKit.box(Color("0c1411f2"), 30, 12, UiKit.LINE))
	box.set_anchors_preset(PRESET_CENTER_BOTTOM)
	box.grow_horizontal = GROW_DIRECTION_BOTH
	box.grow_vertical = GROW_DIRECTION_BEGIN
	box.custom_minimum_size = Vector2(1180, 176)
	box.offset_bottom = -38
	box.offset_top = -38
	box.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(box)
	box.add_child(body)
	tag_box.add_theme_stylebox_override("panel", UiKit.box(UiKit.GOLD, 8, 6))
	tag_box.add_child(tag)
	tag_box.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(tag_box)
	notes.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	notes.grow_horizontal = GROW_DIRECTION_BEGIN
	notes.offset_right = -36
	notes.offset_top = 34
	notes.offset_left = -36
	add_child(notes)
	title.position = Vector2(48, 38)
	add_child(title)
	var act := Story.act_of(scene.id)
	if act > 0:
		title.add_child(UiKit.label("Act %s. %s" % [NUMERALS[act], [Act1, Act2, Act3, Act4, Act5][act - 1].TITLE], 17, UiKit.GOLD, 700))
	title.add_child(UiKit.label(scene.name, 34, UiKit.CHALK, 800))
	for l: Label in title.get_children():
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
		l.add_theme_constant_override("shadow_offset_y", 2)
		l.add_theme_color_override("font_outline_color", Color(UiKit.INK, 0.6))
		l.add_theme_constant_override("outline_size", 8)
	if act > 0 and Story.scenes().filter(func(s: Dictionary) -> bool: return Story.act_of(s.id) == act)[0].id == scene.id and not again:
		_act_card(act)
	else:
		_step()

## A dark card between acts.
func _act_card(act: int) -> void:
	box.visible = false
	tag_box.visible = false
	title.visible = false
	card = ColorRect.new()
	card.color = UiKit.INK
	card.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	card.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(card)
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mid.mouse_filter = MOUSE_FILTER_IGNORE
	card.add_child(mid)
	var v := UiKit.column(4)
	mid.add_child(v)
	for line: Array in [["Act %s" % NUMERALS[act], 26, UiKit.GOLD], [[Act1, Act2, Act3, Act4, Act5][act - 1].TITLE, 64, UiKit.CHALK], ["Division %d" % (League.LOWEST + 1 - act), 22, UiKit.MUTED]]:
		var l := UiKit.label(line[0], line[1], line[2], 800)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var t := create_tween()
	t.tween_interval(2.2)
	t.tween_property(card, "modulate:a", 0.0, 0.7)
	t.tween_callback(_close_card)

func _close_card() -> void:
	if card == null:
		return
	card.queue_free()
	card = null
	title.visible = true
	_step()

func _clear() -> void:
	for n in body.get_children():
		body.remove_child(n)
		if n != hint:
			n.queue_free()
	words = null

func _step() -> void:
	waiting = false
	while true:
		var step := play.next()
		match step.type:
			"line":
				_line(step.who, step.text)
				return
			"ask":
				_ask(step.options)
				return
			"note":
				_note(step.text)
			"sound":
				Foley.play(self, step.name)
				if step.name == "honk" and stage.stadium != null and stage.stadium.linesman != null:
					stage.stadium.linesman.honk()
			"end":
				_end()
				return

func _line(who: String, text: String) -> void:
	_clear()
	speaker = who
	box.visible = true
	words = UiKit.label(text, 26 if who != "" else 24, UiKit.CHALK if who != "" else Color("cdd6cf"), 500)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size = Vector2(1120, 74)
	words.add_theme_constant_override("line_spacing", 6)
	words.visible_characters = 0
	body.add_child(words)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	body.add_child(hint)
	shown = 0.0
	chatter = 0
	waiting = true
	tag_box.visible = who != ""
	if who != "":
		var job: String = Cast.PEOPLE[who].job
		tag.text = "You" if who == "you" else story.name_of(who) + ("   " + job if job != "" else "")
	stage.watch(who)

func _ask(options: Array) -> void:
	asked_at = Time.get_ticks_msec()
	_clear()
	stage.watch("")
	tag_box.visible = false
	box.visible = true
	for i in options.size():
		var b := UiKit.button("%d   %s" % [i + 1, options[i]], func() -> void: _choose(i), false, 22)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = 1120
		body.add_child(b)
		if i == 0:
			UiKit.focus(b)

func _choose(i: int) -> void:
	## Somebody tapping through the lines should not pick an answer by accident.
	if play.asked.is_empty() or Time.get_ticks_msec() - asked_at < 350:
		return
	play.choose(i)
	_step()

## Effects slide in at the top right and fade.
func _note(text: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.box(Color("0c1411e6"), 12, 8, Color(UiKit.GOLD, 0.5)))
	p.size_flags_horizontal = SIZE_SHRINK_END
	p.add_child(UiKit.label(text, 18, UiKit.GOLD, 700))
	p.mouse_filter = MOUSE_FILTER_IGNORE
	notes.add_child(p)
	p.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(p, "modulate:a", 1.0, 0.25)
	t.tween_interval(3.6)
	t.tween_property(p, "modulate:a", 0.0, 0.6)
	t.tween_callback(p.queue_free)

func _end() -> void:
	if over:
		return
	over = true
	done.emit()

func _process(dt: float) -> void:
	tag_box.position = box.position + Vector2(28, -tag_box.size.y + 12)
	if not waiting or words == null:
		return
	var total := words.get_total_character_count()
	if words.visible_characters >= 0 and words.visible_characters < total:
		shown += dt * SPEED
		words.visible_characters = mini(int(shown), total)
		if speaker != "" and speaker != "you" and int(shown) / 4 > chatter:
			chatter = int(shown) / 4
			Foley.play(self, "talk", -16.0, Foley.PITCH[speaker] * randf_range(0.92, 1.08))
	else:
		stage.hush()
	hint.modulate.a = 1.0 if words.visible_characters >= total else 0.0

func advance() -> void:
	if card != null:
		_close_card()
	elif waiting and words != null:
		if words.visible_characters < words.get_total_character_count():
			shown = 100000.0
			words.visible_characters = words.get_total_character_count()
		else:
			_step()

## Skip to the next thing you have to decide, or to the end.
func skip() -> void:
	if card != null:
		_close_card()
	while waiting and not over:
		_step()

func _unhandled_input(event: InputEvent) -> void:
	if over:
		return
	if event.is_action_pressed("ui_cancel"):
		accept_event()
		skip()
	elif event is InputEventKey and event.pressed and not event.echo:
		var first := KEY_KP_1 if event.keycode >= KEY_KP_0 and event.keycode <= KEY_KP_9 else KEY_1
		if not play.asked.is_empty() and event.keycode >= first and event.keycode < first + play.asked.size():
			accept_event()
			_choose(event.keycode - first)
		elif event.physical_keycode == KEY_S or event.is_action("ui_accept"):
			accept_event()
			advance()
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_A:
		accept_event()
		advance()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()
