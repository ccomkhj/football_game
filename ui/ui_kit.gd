class_name UiKit
## Colours, type and small builders shared by every screen.
const INK := Color("0e1512")
const PANEL := Color("111b17ee")
const LINE := Color("ffffff1c")
const CHALK := Color("f3f1e7")
const MUTED := Color("a3b0a8")
const GOLD := Color("f2c14e")
const GRASS := Color("5fbf6b")
const BAD := Color("e0705a")

static func commas(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(-3)
	return ("-" if n < 0 else "") + s + out

static func money(n: int) -> String:
	return ("-" if n < 0 else "") + "€" + commas(absi(n))

static var _fonts := {}

static func _face(file: String) -> Font:
	if not _fonts.has(file):
		_fonts[file] = load("res://assets/fonts/%s.ttf" % file)
	return _fonts[file]

## Reading text.
static func font(weight := 500) -> Font:
	return _face("Barlow-Bold" if weight >= 700 else ("Barlow-SemiBold" if weight >= 600 else ("Barlow-Medium" if weight >= 500 else "Barlow-Regular")))

## Headlines, numbers and shirts.
static func head(weight := 800) -> Font:
	return _face("BarlowCondensed-ExtraBold" if weight >= 800 else ("BarlowCondensed-SemiBold" if weight >= 600 else "BarlowCondensed-Medium"))

static func label(text: String, size := 18, color := CHALK, weight := 500) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

## Condensed type for headlines and numbers.
static func title(text: String, size := 40, color := CHALK, weight := 800) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", head(weight))
	return l

## Text that wraps inside its column.
static func words(text: String, size := 18, color := CHALK, weight := 500) -> Label:
	var l := label(text, size, color, weight)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

static func bar(share: float, color := GRASS, high := 8.0) -> Control:
	var b := Control.new()
	b.custom_minimum_size = Vector2(60, high)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.draw.connect(func() -> void:
		b.draw_rect(Rect2(Vector2.ZERO, b.size), Color(1, 1, 1, 0.12))
		b.draw_rect(Rect2(0, 0, b.size.x * clampf(share, 0.0, 1.0), b.size.y), color))
	return grow(b)

static func clear(box_node: Node) -> void:
	for n in box_node.get_children():
		box_node.remove_child(n)
		n.queue_free()

static func card(pad := 16, color := Color("ffffff0c")) -> Array:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(color, pad, 8))
	var v := column(6)
	p.add_child(v)
	return [p, v]

## Put the keyboard and gamepad focus here, once the screen is up.
static func focus(b: Control) -> void:
	b.ready.connect(func() -> void:
		b.get_tree().process_frame.connect(b.grab_focus, CONNECT_ONE_SHOT)) ## dropped by itself if the button is gone

## The same for a button that is already on the screen.
static func refocus(b: Control) -> void:
	if not b.get_tree().process_frame.is_connected(b.grab_focus):
		b.get_tree().process_frame.connect(b.grab_focus, CONNECT_ONE_SHOT)

static var on_press := func() -> void: pass ## the menu's click sound, set by main

static func box(color: Color, pad := 16, radius := 8, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.set_corner_radius_all(radius)
	b.set_content_margin_all(pad)
	if border.a > 0.0:
		b.border_color = border
		b.set_border_width_all(1)
	return b

static func panel(pad := 18) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(PANEL, pad, 10, LINE))
	return p

static func button(text: String, action: Callable, primary := false, size := 17) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", font(700 if primary else 600))
	b.add_theme_font_size_override("font_size", size)
	var base := GOLD if primary else Color("22302a")
	var ink := INK if primary else CHALK
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var c := base
		if state == "hover": c = base.lightened(0.12)
		if state == "pressed": c = base.darkened(0.15)
		if state == "disabled": c = Color("1a2420")
		var s := box(c, 11, 6)
		if state == "focus":
			s = box(Color.TRANSPARENT, 11, 6, CHALK)
			s.set_border_width_all(2)
		b.add_theme_stylebox_override(state, s)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, ink)
	b.add_theme_color_override("font_disabled_color", Color("6d7a73"))
	b.pressed.connect(func() -> void: on_press.call())
	if action.is_valid():
		b.pressed.connect(action)
	return b

static func column(gap := 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	return v

static func row(gap := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	return h

static func grow(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c
