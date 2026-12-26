class_name MatchHud
extends Control
## The television graphics: score, clock, radar, player, quests and messages. Reads the match, never changes it.
signal quest_done

var sim: MatchSim
var side := 0
var input: HumanInput
var weather := ""
var toast := ""
var toast_t := 0.0
var toast_color := UiKit.CHALK
var card_text := ""
var card_t := 0.0
var replaying := false
var hint_t := 16.0
var wipe_t := 0.0
var scored := {}
var scored_by: SimPlayer
var scored_t := 0.0
var intro := false
var intro_shot := 0
var intro_age := 0.0
var star: PlayerCard
var announced := {} ## players whose quest was completed in this match
var quest_card: PlayerCard
var quest_t := 0.0
var station := "ROOF RADIO"
var on_air := "" ## what the commentator is saying
var air_t := 0.0
var verse := "" ## the song, sung by the crowd
var verse_t := 0.0
var caption := "" ## a line of the story over the match
var bare := false ## show only words, for the moment the lights are out
var bold := UiKit.head(800)
var semi := UiKit.head(600)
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

func card(text: String, seconds: float) -> void:
	card_text = text
	card_t = seconds

func wipe() -> void:
	wipe_t = 0.55

func goal(g: Dictionary, by: SimPlayer) -> void:
	scored = g
	scored_by = by
	scored_t = 5.0

func _process(dt: float) -> void:
	for key: String in ["toast_t", "card_t", "wipe_t", "scored_t", "quest_t", "air_t", "verse_t"]:
		set(key, maxf(0.0, get(key) - dt))
	if sim.phase == MatchSim.Phase.PLAY:
		hint_t = maxf(0.0, hint_t - dt)
	intro_age += dt
	if not intro:
		_watch_quests()
	queue_redraw()

func _watch_quests() -> void:
	for p in sim.team(side):
		if Quests.active(p.card) and not announced.has(p.card.id) and Quests.live(p.card, p.tally) >= Quests.chapter(p.card).quest[1]:
			announced[p.card.id] = true
			quest_card = p.card
			quest_t = 4.5
			quest_done.emit()

# --- Drawing ------------------------------------------------------------

func _text(at: Vector2, text: String, px: int, color: Color, f: Font = bold, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string(f, at, text, align, width, px, color)

func _wide(text: String, px: int, f: Font = bold) -> float:
	return f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x

## A bar with a slanted end, the shape every graphic shares.
func _slab(at: Vector2, wide: float, high: float, color: Color, slant := 14.0) -> void:
	draw_colored_polygon(PackedVector2Array([at, at + Vector2(wide + slant, 0), at + Vector2(wide, high), at + Vector2(-slant * 0.0, high)]), color)

func _ease(left: float, total: float, inn := 0.35, out := 0.3) -> float:
	var a := clampf((total - left) / inn, 0.0, 1.0)
	return (1.0 - pow(1.0 - a, 3.0)) * clampf(left / out, 0.0, 1.0)

func _draw() -> void:
	if intro:
		_intro()
		return
	_words()
	if bare:
		return
	_score()
	if replaying:
		_slab(Vector2(40, size.y - 92), 150, 44, UiKit.GOLD)
		_text(Vector2(58, size.y - 59), "REPLAY", 34, UiKit.INK)
		_text(Vector2(222, size.y - 62), HumanInput.main_key() + " to skip", 18, UiKit.CHALK, plain)
	else:
		_radar()
		_player()
		_quests()
		_hint()
	_goal_strap()
	_toast()
	_quest_banner()
	_card()
	if wipe_t > 0.0:
		var k := 1.0 - wipe_t / 0.55
		var x := lerpf(-size.x * 0.7, size.x * 1.35, k * k * (3.0 - 2.0 * k))
		var kit := sim.sheets[side].kit
		for i in 3:
			var c: Color = [UiKit.INK, kit.shirt, UiKit.GOLD][i]
			var w: float = size.x * [0.42, 0.10, 0.03][i]
			var at: float = x + size.x * [0.0, 0.43, 0.54][i]
			draw_colored_polygon(PackedVector2Array([Vector2(at + 160, 0), Vector2(at + w + 160, 0), Vector2(at + w - 160, size.y), Vector2(at - 160, size.y)]), c)

## The radio, the song and the story.
func _words() -> void:
	if air_t > 0.0 and not replaying:
		var a := minf(1.0, air_t * 2.0)
		var w := 430.0
		var tall := plain.get_multiline_string_size(on_air, HORIZONTAL_ALIGNMENT_LEFT, w - 40, 20).y
		var r := Rect2(40, 96, w, tall + 52) ## under the score, clear of the quests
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
	var at := Vector2(40, 34)
	var wide := 82.0
	_slab(at, 356, 46, Color(UiKit.INK, 0.94))
	for t in 2:
		var kit := sim.sheets[t].kit
		var x := 14.0 if t == 0 else 188.0
		draw_rect(Rect2(at + Vector2(x, 9), Vector2(7, 28)), kit.shirt)
		draw_rect(Rect2(at + Vector2(x + 7, 9), Vector2(3, 28)), kit.second)
		_text(at + Vector2(x + 20, 34), short_name(sim.sheets[t].name), 32, UiKit.CHALK)
	draw_rect(Rect2(at + Vector2(102, 0), Vector2(wide, 46)), UiKit.GOLD)
	_text(at + Vector2(102, 36), "%d - %d" % [sim.score[0], sim.score[1]], 36, UiKit.INK, bold, HORIZONTAL_ALIGNMENT_CENTER, wide)
	_text(at + Vector2(276, 33), "%02d:%02d" % [int(sim.clock), int(fmod(sim.clock, 1.0) * 60.0)], 28, UiKit.CHALK, semi)

static func short_name(full: String) -> String:
	return full.replace(" ", "").left(3).to_upper()

func _radar() -> void:
	var r := Vector2(228, 148)
	var at := Vector2(size.x / 2.0 - r.x / 2.0, size.y - r.y - 22)
	draw_style_box(UiKit.box(Color(0.03, 0.08, 0.06, 0.55), 0, 6, Color(1, 1, 1, 0.22)), Rect2(at, r))
	var mid := at + r / 2.0
	var ink := Color(1, 1, 1, 0.2)
	draw_line(Vector2(mid.x, at.y), Vector2(mid.x, at.y + r.y), ink)
	draw_arc(mid, 19, 0, TAU, 24, ink)
	var k := r / Vector2(105, 68)
	for x: float in [-1.0, 1.0]:
		draw_rect(Rect2(mid + Vector2(x * 52.5 * k.x - (0.0 if x < 0 else 16.5 * k.x), -20.16 * k.y), Vector2(16.5, 40.3) * k), ink, false)
	for p in sim.players:
		var c := sim.sheets[p.team].kit.shirt
		if p.keeper:
			c = c.lightened(0.45)
		var spot := mid + p.pos * k
		draw_circle(spot, 5.4, Color(1, 1, 1, 0.8) if c.get_luminance() < 0.2 else Color(0, 0, 0, 0.6))
		draw_circle(spot, 4.2, c)
		if p == sim.controlled[side]:
			draw_arc(spot, 8.0, 0, TAU, 16, UiKit.GOLD, 2.0)
	draw_circle(mid + sim.ball.flat() * k, 3.2, Color.WHITE)

func _player() -> void:
	var p := sim.controlled[side]
	if p == null:
		return
	var at := Vector2(40, size.y - 98)
	_slab(at, 330, 66, Color(UiKit.INK, 0.9))
	draw_rect(Rect2(at, Vector2(62, 66)), sim.sheets[side].kit.shirt)
	_text(at + Vector2(0, 49), str(p.card.number), 46, sim.sheets[side].kit.ink(), bold, HORIZONTAL_ALIGNMENT_CENTER, 62)
	_text(at + Vector2(76, 32), p.card.name.to_upper(), 28, UiKit.CHALK)
	draw_rect(Rect2(at + Vector2(76, 44), Vector2(236, 7)), Color(1, 1, 1, 0.14))
	draw_rect(Rect2(at + Vector2(76, 44), Vector2(236 * p.stamina, 7)), UiKit.GRASS if p.stamina > 0.35 else UiKit.BAD)
	if not p.card.traits.is_empty():
		_text(at + Vector2(76, -10), Cast.TRAITS[p.card.traits[0]][0].to_upper(), 18, UiKit.GOLD, semi)
	if input.charging != "":
		var bar := Rect2(at + Vector2(0, 74), Vector2(330, 10))
		draw_rect(bar, Color(UiKit.INK, 0.9))
		draw_rect(Rect2(bar.position, Vector2(330 * input.charge, 10)), UiKit.GOLD.lerp(UiKit.BAD, input.charge))

## Up to three quests, the closest to done first.
func _quests() -> void:
	var live: Array = []
	for p in sim.team(side):
		if Quests.active(p.card):
			var q: Array = Quests.chapter(p.card).quest
			live.append([minf(1.0, Quests.live(p.card, p.tally) / q[1]), p.card, q])
	live.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else a[1].id < b[1].id)
	var y := 34.0
	for row: Array in live.slice(0, 3):
		var at := Vector2(size.x - 330, y)
		draw_rect(Rect2(at, Vector2(290, 48)), Color(UiKit.INK, 0.78))
		draw_rect(Rect2(at, Vector2(4, 48)), UiKit.GOLD if row[0] >= 1.0 else UiKit.GRASS)
		var c: PlayerCard = row[1]
		_text(at + Vector2(16, 20), c.name.get_slice(" ", c.name.get_slice_count(" ") - 1).to_upper(), 19, UiKit.GOLD, semi)
		_text(at + Vector2(16, 38), Quests.text(row[2]), 15, UiKit.CHALK, plain)
		draw_rect(Rect2(at + Vector2(200, 14), Vector2(76, 6)), Color(1, 1, 1, 0.16))
		draw_rect(Rect2(at + Vector2(200, 14), Vector2(76 * row[0], 6)), UiKit.GOLD if row[0] >= 1.0 else UiKit.GRASS)
		y += 54.0

func _hint() -> void:
	if hint_t <= 0.0:
		return
	var a := minf(1.0, hint_t)
	var text := "Arrows move    E sprint    C close control        Attack: S pass  D shoot  A lob  W through        Defend: S switch  D tackle  A slide"
	if not Input.get_connected_joypads().is_empty():
		text = "Stick move    RT sprint    LT close control        Attack: A pass  B shoot  X lob  Y through        Defend: A switch  B tackle  X slide"
	var w := _wide(text, 17, plain) + 40
	draw_style_box(UiKit.box(Color(UiKit.INK, 0.8 * a), 0, 6), Rect2(size.x / 2.0 - w / 2.0, size.y - 222, w, 38))
	_text(Vector2(size.x / 2.0 - w / 2.0 + 20, size.y - 197), text, 17, Color(UiKit.CHALK, a), plain)

func _goal_strap() -> void:
	if scored_t <= 0.0:
		return
	var k := _ease(scored_t, 5.0)
	var name_text := String(scored.scorer).to_upper()
	var w := maxf(520.0, _wide(name_text, 66) + 230.0)
	var at := Vector2(lerpf(-w - 60.0, 40.0, k), size.y - 250)
	var kit := sim.sheets[scored.team].kit
	_slab(at, w, 92, Color(UiKit.INK, 0.95), 28)
	_slab(at, 118, 92, kit.shirt, 28)
	_text(at + Vector2(0, 68), str(scored_by.card.number), 72, kit.ink(), bold, HORIZONTAL_ALIGNMENT_CENTER, 124)
	_text(at + Vector2(166, 66), name_text, 66, UiKit.CHALK)
	_slab(at + Vector2(0, 92), 118 + 260, 32, UiKit.GOLD, 10)
	var line := "OWN GOAL" if scored.own else ("GOAL  %d'" % scored.minute)
	if scored.assist != "":
		line += "   FROM " + String(scored.assist).to_upper()
	_text(at + Vector2(18, 117), line, 24, UiKit.INK, semi, HORIZONTAL_ALIGNMENT_LEFT, 360)

func _toast() -> void:
	if toast_t <= 0.0:
		return
	var a := minf(1.0, toast_t * 3.0)
	var w := _wide(toast, 40) + 64
	var r := Rect2(size.x / 2.0 - w / 2.0, size.y * 0.17, w, 62)
	draw_style_box(UiKit.box(Color(UiKit.INK, 0.9 * a), 0, 4), r)
	_text(r.position + Vector2(32, 45), toast, 40, Color(toast_color, a))

func _quest_banner() -> void:
	if quest_t <= 0.0:
		return
	var k := _ease(quest_t, 4.5)
	var c := Quests.chapter(quest_card)
	var line := "%s:  %s" % [quest_card.name, c.title]
	var w := maxf(460.0, _wide(line, 34, semi) + 60.0)
	var at := Vector2(size.x - (w + 40.0) * k, 210)
	draw_rect(Rect2(at, Vector2(w + 40, 84)), Color(UiKit.GOLD, 0.97))
	_text(at + Vector2(26, 32), "QUEST COMPLETE", 24, Color(UiKit.INK, 0.75), semi)
	_text(at + Vector2(26, 68), line, 34, UiKit.INK, semi)

func _card() -> void:
	if card_t <= 0.0:
		return
	var k := _ease(card_t, 2.4)
	draw_rect(Rect2(0, size.y / 2.0 - 90 * k, size.x, 180 * k), Color(UiKit.INK, 0.9))
	if k < 0.6:
		return
	_text(Vector2(0, size.y / 2.0 - 22), card_text.to_upper(), 40, UiKit.GOLD, semi, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	_text(Vector2(0, size.y / 2.0 + 50), "%s   %d - %d   %s" % [sim.sheets[0].name, sim.score[0], sim.score[1], sim.sheets[1].name], 64, UiKit.CHALK, bold, HORIZONTAL_ALIGNMENT_CENTER, size.x)

func _intro() -> void:
	for y: float in [0.0, size.y - 64.0]:
		draw_rect(Rect2(0, y, size.x, 64), Color.BLACK)
	_text(Vector2(size.x - 220, size.y - 24), HumanInput.main_key() + " to skip", 18, UiKit.MUTED, plain, HORIZONTAL_ALIGNMENT_RIGHT, 180)
	var k := clampf(intro_age / 0.5, 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 3.0)
	match intro_shot:
		0:
			var at := Vector2(80, size.y - 290)
			_text(at + Vector2(0, 0), weather.to_upper(), 28, Color(UiKit.GOLD, k), semi)
			_text(at + Vector2(-40.0 * (1.0 - k), 82), sim.sheets[0].name.to_upper(), 92, Color(UiKit.CHALK, k))
			_text(at + Vector2(-80.0 * (1.0 - k), 166), "v  " + sim.sheets[1].name.to_upper(), 92, Color(UiKit.CHALK, k))
		2:
			if star == null:
				return
			var at := Vector2(80, size.y - 250)
			_text(at, star.name.to_upper(), 84, UiKit.CHALK)
			_text(at + Vector2(0, 38), String(Quests.about(star).job), 26, UiKit.GOLD, plain)
			if Quests.active(star):
				var q: Array = Quests.chapter(star).quest
				_text(at + Vector2(0, 86), "%s.  %d of %d" % [Quests.text(q), int(star.progress), q[1]], 30, UiKit.CHALK, semi)
