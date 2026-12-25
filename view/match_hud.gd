class_name MatchHud
extends Control
## Score, clock, radar, the controlled player and messages. Draws from the simulation, never changes it.
var sim: MatchSim
var side := 0
var input: HumanInput
var toast := ""
var toast_t := 0.0
var toast_color := UiKit.CHALK
var replaying := false
var hint_t := 14.0
var station := "ROOF RADIO"
var on_air := "" ## what the commentator is saying
var air_t := 0.0
var air_y := 30.0
var verse := "" ## the song, sung by the crowd
var verse_t := 0.0
var caption := "" ## a line of the story over the match
var bare := false ## show only words, for the moment the lights are out
var bold := UiKit.font(700)
var plain := UiKit.font(500)

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

func say(text: String, seconds := 1.8, color := UiKit.CHALK) -> void:
	toast = text
	toast_t = seconds
	toast_color = color

func speak(text: String) -> void:
	if text != "":
		on_air = text
		air_t = 3.0 + text.length() * 0.045

func sing(text: String, seconds := 5.0) -> void:
	verse = text
	verse_t = seconds

func _process(dt: float) -> void:
	toast_t = maxf(0.0, toast_t - dt)
	air_t = maxf(0.0, air_t - dt)
	## Below the big messages while one is up.
	air_y = lerpf(air_y, 222.0 if (hint_t > 0.0 or toast_t > 0.0) and not bare else 30.0, 1.0 if air_t <= 0.0 else minf(1.0, dt * 6.0))
	verse_t = maxf(0.0, verse_t - dt)
	if sim.phase == MatchSim.Phase.PLAY:
		hint_t = maxf(0.0, hint_t - dt)
	queue_redraw()

func _text(at: Vector2, text: String, px: int, color: Color, f: Font = bold, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string(f, at, text, align, width, px, color)

func _draw() -> void:
	_words()
	if bare:
		return
	_score()
	if replaying:
		_text(Vector2(40, size.y - 48), "REPLAY", 30, UiKit.GOLD)
		_text(Vector2(160, size.y - 50), "Press S to skip", 18, UiKit.MUTED, plain)
		return
	_radar()
	_player()
	if toast_t > 0.0:
		var a := minf(1.0, toast_t * 3.0)
		var w := bold.get_string_size(toast, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x + 64
		var r := Rect2(size.x / 2.0 - w / 2.0, size.y * 0.17, w, 68)
		draw_style_box(UiKit.box(Color(UiKit.INK, 0.86 * a), 0, 8), r)
		_text(r.position + Vector2(32, 48), toast, 40, Color(toast_color, a))
	if hint_t > 0.0:
		var text := "Arrows move    E sprint    C close control        Attack: S pass  D shoot  A lob  W through        Defend: S switch  D tackle  A slide"
		var a := minf(1.0, hint_t)
		var w := plain.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 40
		draw_style_box(UiKit.box(Color(UiKit.INK, 0.8 * a), 0, 6), Rect2(size.x / 2.0 - w / 2.0, 90, w, 38))
		_text(Vector2(size.x / 2.0 - w / 2.0 + 20, 115), text, 17, Color(UiKit.CHALK, a), plain)

## The radio, the song and the story.
func _words() -> void:
	if air_t > 0.0 and not replaying:
		var a := minf(1.0, air_t * 2.0)
		var w := 470.0
		var tall := plain.get_multiline_string_size(on_air, HORIZONTAL_ALIGNMENT_LEFT, w - 40, 20).y
		var r := Rect2(size.x - 36 - w, air_y, w, tall + 52)
		draw_style_box(UiKit.box(Color(UiKit.INK, 0.86 * a), 0, 8), r)
		draw_circle(r.position + Vector2(26, 24), 5.0, Color(UiKit.BAD, a * (0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.006))))
		_text(r.position + Vector2(40, 30), station, 15, Color(UiKit.GOLD, a))
		draw_multiline_string(plain, r.position + Vector2(20, 58), on_air, HORIZONTAL_ALIGNMENT_LEFT, w - 40, 20, -1, Color(UiKit.CHALK, a))
	if verse_t > 0.0 and not replaying:
		var a := minf(1.0, verse_t * 1.5)
		var y := size.y * 0.72
		for off: Vector2 in [Vector2(2, 3), Vector2.ZERO]:
			draw_string(bold, Vector2(0, y) + off, verse, HORIZONTAL_ALIGNMENT_CENTER, size.x, 38, Color(0, 0, 0, 0.6 * a) if off != Vector2.ZERO else Color(UiKit.GOLD, a))
	if caption != "":
		var lines := caption.split("\n")
		for i in lines.size():
			draw_string(bold, Vector2(0, size.y * 0.46 + i * 52.0), lines[i], HORIZONTAL_ALIGNMENT_CENTER, size.x, 34, UiKit.CHALK)

func _score() -> void:
	var at := Vector2(36, 30)
	var names := [sim.sheets[0].name.left(3).to_upper(), sim.sheets[1].name.left(3).to_upper()]
	draw_style_box(UiKit.box(Color(UiKit.INK, 0.92), 0, 6), Rect2(at, Vector2(300, 46)))
	for t in 2:
		var x := 14.0 + t * 152.0
		draw_rect(Rect2(at + Vector2(x if t == 0 else x + 58, 12), Vector2(6, 22)), sim.sheets[t].shirt)
		_text(at + Vector2(x + (14 if t == 0 else 0), 32), names[t], 22, UiKit.CHALK)
	_text(at + Vector2(84, 33), "%d  %d" % [sim.score[0], sim.score[1]], 26, UiKit.GOLD, bold, HORIZONTAL_ALIGNMENT_CENTER, 74)
	_text(at + Vector2(238, 32), "%02d:%02d" % [int(sim.clock), int(fmod(sim.clock, 1.0) * 60.0)], 20, UiKit.MUTED, plain)

func _radar() -> void:
	var r := Vector2(236, 153)
	var at := Vector2(size.x / 2.0 - r.x / 2.0, size.y - r.y - 22)
	draw_style_box(UiKit.box(Color(0.05, 0.12, 0.08, 0.62), 0, 6, Color(1, 1, 1, 0.25)), Rect2(at, r))
	var mid := at + r / 2.0
	draw_line(Vector2(mid.x, at.y), Vector2(mid.x, at.y + r.y), Color(1, 1, 1, 0.22))
	draw_arc(mid, 20, 0, TAU, 24, Color(1, 1, 1, 0.22))
	var k := r / Vector2(105, 68)
	for p in sim.players:
		var c := sim.sheets[p.team].shirt
		if p.keeper:
			c = c.lightened(0.45)
		draw_circle(mid + p.pos * k, 5.2, Color(0, 0, 0, 0.55))
		draw_circle(mid + p.pos * k, 4.2, c)
		if p == sim.controlled[side]:
			draw_arc(mid + p.pos * k, 7.5, 0, TAU, 16, UiKit.GOLD, 2.0)
	draw_circle(mid + sim.ball.flat() * k, 3.0, Color.WHITE)

func _player() -> void:
	var p := sim.controlled[side]
	if p == null:
		return
	var at := Vector2(36, size.y - 92)
	draw_style_box(UiKit.box(Color(UiKit.INK, 0.86), 0, 6), Rect2(at, Vector2(320, 66)))
	_text(at + Vector2(16, 42), str(p.card.number), 30, UiKit.GOLD)
	_text(at + Vector2(66, 30), p.card.name, 20, UiKit.CHALK)
	draw_rect(Rect2(at + Vector2(66, 44), Vector2(230, 6)), Color(1, 1, 1, 0.14))
	draw_rect(Rect2(at + Vector2(66, 44), Vector2(230 * p.stamina, 6)), UiKit.GRASS if p.stamina > 0.35 else UiKit.BAD)
	if input.charging != "":
		var bar := Rect2(at + Vector2(0, -22), Vector2(320, 12))
		draw_style_box(UiKit.box(Color(UiKit.INK, 0.86), 0, 4), bar)
		draw_rect(Rect2(bar.position + Vector2(2, 2), Vector2(316 * input.charge, 8)), UiKit.GOLD.lerp(UiKit.BAD, input.charge))
