class_name Foley
## Short sounds the story needs, made from code not recorded.
const RATE := 22050
## How high somebody talks. 1 is the middle.
const PITCH := {"wim": 0.62, "comfort": 1.0, "juno": 1.5, "tove": 0.92, "captain": 0.8, "kid": 1.32, "gus": 0.7, "pell": 1.14, "holt": 0.74}

static var made := {}

static func sound(name: String) -> AudioStreamWAV:
	if made.has(name):
		return made[name]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var w: AudioStreamWAV
	match name:
		"crack": ## a beam going: a snap, then splinters, then a low groan
			w = _wave(1.3, func(t: float) -> float: return rng.randf_range(-1.0, 1.0) * (exp(-t * 60.0) + 0.5 * exp(-absf(t - 0.07) * 90.0) + 0.3 * exp(-absf(t - 0.16) * 70.0)) + sin(TAU * (92.0 - 30.0 * t) * t) * 0.55 * exp(-t * 3.4))
		"clunk": ## one big iron switch
			w = _wave(0.5, func(t: float) -> float: return sin(TAU * 118.0 * t) * 0.8 * exp(-t * 26.0) + rng.randf_range(-0.7, 0.7) * exp(-t * 190.0) + sin(TAU * 840.0 * t) * 0.22 * exp(-t * 40.0) + rng.randf_range(-0.5, 0.5) * exp(-absf(t - 0.09) * 160.0))
		"honk":
			w = _wave(0.55, func(t: float) -> float:
				var f := 410.0 + 70.0 * sin(minf(t, 0.5) * TAU)
				var gate := 1.0 if fmod(t, 0.28) < 0.2 else 0.0
				return (fmod(t * f, 1.0) - 0.5) * 0.6 * gate * minf(1.0, (0.55 - t) * 12.0))
		"drum": ## four beats
			w = _wave(2.1, func(t: float) -> float:
				var k := fmod(t, 0.5)
				return sin(TAU * (74.0 * k - 40.0 * k * k)) * 0.95 * exp(-k * 9.0) + rng.randf_range(-0.2, 0.2) * exp(-k * 60.0))
		"talk":
			w = _wave(0.055, func(t: float) -> float: return (sin(TAU * 235.0 * t) + 0.35 * sin(TAU * 470.0 * t)) * 0.30 * sin(PI * t / 0.055))
	assert(w != null, "no sound called " + name)
	made[name] = w
	return w

static func _wave(seconds: float, f: Callable) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	var n := int(seconds * RATE)
	bytes.resize(n * 2)
	for i in n:
		bytes.encode_s16(i * 2, int(clampf(f.call(i / float(RATE)), -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	return w

## Play once and forget.
static func play(parent: Node, name: String, db := -4.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer.new()
	p.bus = "Sound"
	p.stream = sound(name)
	p.volume_db = db
	p.pitch_scale = pitch
	parent.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
