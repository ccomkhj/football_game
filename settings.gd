class_name Settings
## Player choices that outlast a club. Saved beside the club files.
const PATH := "user://settings.cfg"

static var quality := 2 ## 0 low, 1 medium, 2 high
static var fullscreen := false
static var music := 0.6
static var sound := 0.9
static var half_minutes := 3.0
static var level := 1 ## 0 friendly, 1 fair, 2 fierce
static var shake := true

const KEYS: Array[String] = ["quality", "fullscreen", "music", "sound", "half_minutes", "level", "shake"]
const QUALITY: Array[String] = ["Low", "Medium", "High"]
const LEVELS: Array[String] = ["Friendly", "Fair", "Fierce"]

static func _values() -> Dictionary:
	return {"quality": quality, "fullscreen": fullscreen, "music": music, "sound": sound, "half_minutes": half_minutes, "level": level, "shake": shake}

static func load_file() -> void:
	var f := ConfigFile.new()
	if f.load(PATH) != OK:
		return
	quality = clampi(int(f.get_value("game", "quality", quality)), 0, 2)
	fullscreen = bool(f.get_value("game", "fullscreen", fullscreen))
	music = clampf(float(f.get_value("game", "music", music)), 0.0, 1.0)
	sound = clampf(float(f.get_value("game", "sound", sound)), 0.0, 1.0)
	half_minutes = clampf(float(f.get_value("game", "half_minutes", half_minutes)), 1.0, 6.0)
	level = clampi(int(f.get_value("game", "level", level)), 0, 2)
	shake = bool(f.get_value("game", "shake", shake))

static func save_file() -> void:
	var f := ConfigFile.new()
	var v := _values()
	for key in KEYS:
		f.set_value("game", key, v[key])
	f.save(PATH)

## Put the choices into effect on the running game.
static func apply(window: Window) -> void:
	window.mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
	window.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][quality]
	window.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if quality < 2 else Viewport.SCREEN_SPACE_AA_DISABLED
	window.scaling_3d_scale = [0.77, 1.0, 1.0][quality]
	window.positional_shadow_atlas_size = [1024, 2048, 4096][quality]
	for bus: Array in [["Music", music], ["Sound", sound]]:
		var i := AudioServer.get_bus_index(bus[0])
		if i < 0:
			i = AudioServer.bus_count
			AudioServer.add_bus(i)
			AudioServer.set_bus_name(i, bus[0])
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(bus[1], 0.0001)))

static func get_choice(key: String) -> Variant:
	return _values()[key]

static func set_choice(key: String, value: Variant) -> void:
	match key:
		"quality": quality = value
		"fullscreen": fullscreen = value
		"music": music = value
		"sound": sound = value
		"half_minutes": half_minutes = value
		"level": level = value
		"shake": shake = value
		_: assert(false, "unknown setting " + key)
