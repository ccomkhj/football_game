class_name Sfx
extends Node
## All sound is made from code when the match loads.
const RATE := 22050
var crowd := AudioStreamPlayer.new()
var roar := AudioStreamPlayer.new()
var one_shots := {}
var mood := 0.0

func _init(fill: float, level: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var size := clampf(0.25 + level * 0.12 + fill * 0.15, 0.0, 1.0)
	crowd.stream = _murmur(rng, 6.0, 0.05)
	roar.stream = _murmur(rng, 4.0, 0.16)
	crowd.volume_db = linear_to_db(size * 0.35)
	roar.volume_db = -60.0
	roar.set_meta("size", size)
	one_shots = {
		"kick": _wave(0.13, func(t: float) -> float: return sin(TAU * (150.0 * t - 380.0 * t * t)) * exp(-t * 34.0) + rng.randf_range(-0.35, 0.35) * exp(-t * 130.0)),
		"post": _wave(0.6, func(t: float) -> float: return (sin(TAU * 610.0 * t) + 0.6 * sin(TAU * 1480.0 * t)) * 0.4 * exp(-t * 9.0)),
		"whistle": _wave(0.38, func(t: float) -> float: return sin(TAU * 2750.0 * t + 5.0 * sin(TAU * 38.0 * t)) * 0.35 * minf(1.0, (0.38 - t) * 14.0)),
		"whistle_long": _wave(1.1, func(t: float) -> float: return sin(TAU * 2750.0 * t + 5.0 * sin(TAU * 38.0 * t)) * 0.35 * minf(1.0, (1.1 - t) * 9.0)),
		"tackle": _wave(0.16, func(t: float) -> float: return rng.randf_range(-0.5, 0.5) * exp(-t * 26.0)),
	}

func _ready() -> void:
	for p: AudioStreamPlayer in [crowd, roar]:
		add_child(p)
		p.play()
	for key: String in one_shots:
		var p := AudioStreamPlayer.new()
		p.stream = one_shots[key]
		p.max_polyphony = 4
		add_child(p)
		one_shots[key] = p
	for key: String in ["crack", "clunk", "honk", "drum"]:
		var p := AudioStreamPlayer.new()
		p.stream = Foley.sound(key)
		add_child(p)
		one_shots[key] = p

## Every voice in the ground at once stops.
func silence(on := true) -> void:
	crowd.stream_paused = on
	roar.stream_paused = on

func hit(kind: String, loud := 1.0) -> void:
	one_shots[kind].volume_db = linear_to_db(loud * 0.8)
	one_shots[kind].play()

func set_mood(target: float, dt: float) -> void:
	mood = lerpf(mood, target, 1.0 - exp(-dt * (5.0 if target > mood else 0.9)))
	roar.volume_db = linear_to_db(maxf(0.001, mood * roar.get_meta("size")))

func _wave(seconds: float, f: Callable) -> AudioStreamWAV:
	var data := PackedFloat32Array()
	for i in int(seconds * RATE):
		data.append(f.call(i / float(RATE)))
	return _pack(data, false)

## Many voices far away: filtered noise that loops without a click.
func _murmur(rng: RandomNumberGenerator, seconds: float, bright: float) -> AudioStreamWAV:
	var n := int(seconds * RATE)
	var fade := RATE / 2
	var raw := PackedFloat32Array()
	var low := 0.0
	var lower := 0.0
	var swell := 0.0
	for i in n + fade:
		low += (rng.randf_range(-1.0, 1.0) - low) * bright
		lower += (low - lower) * 0.012
		swell += (rng.randf_range(-1.0, 1.0) - swell) * 0.0006
		raw.append((low - lower) * (1.0 + swell * 9.0) * (0.35 / sqrt(bright)))
	var data := raw.slice(0, n)
	for i in fade:
		var k := i / float(fade)
		data[i] = raw[i] * sqrt(k) + raw[n + i] * sqrt(1.0 - k)
	return _pack(data, true)

func _pack(data: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		bytes.encode_s16(i * 2, int(clampf(data[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = data.size()
	return w
