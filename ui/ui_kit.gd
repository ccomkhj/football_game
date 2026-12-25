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

static func font(weight := 500) -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Avenir Next", "Apple SD Gothic Neo", "Segoe UI", "Noto Sans"])
	f.font_weight = weight
	return f

static func label(text: String, size := 18, color := CHALK, weight := 500) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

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

## Put the keyboard on a button once this frame's changes are done, if it is still on screen by then.
static func focus(b: Button) -> void:
	_focus.call_deferred(b.get_instance_id())

static func _focus(id: int) -> void:
	var b: Button = instance_from_id(id)
	if b != null and b.is_inside_tree():
		b.grab_focus()
