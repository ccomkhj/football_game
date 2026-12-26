class_name Sfx
extends Node
## Sound for a match: the crowd's mood, the terrace song, and everything that is hit.
const DIR := "res://assets/audio/"
const SHOTS := {"kick": -8.0, "shot": -4.0, "tackle": -8.0, "post": -4.0, "net": -5.0, "whistle": -13.0, "whistle_long": -12.0, "goal": -3.0, "ooh": -9.0, "groan": -10.0, "quest": -8.0}
const FOLEY := {"crack": -2.0, "clunk": -2.0, "honk": -4.0, "drum": -3.0} ## made from code, for the story

var crowd: AudioStreamPlayer
var song: AudioStreamPlayer
var players := {}
var size := 0.5
var mood := 0.0
var song_t := 8.0
var singing := false

func _init(fill: float, level: int) -> void:
	size = clampf(0.25 + level * 0.12 + fill * 0.15, 0.0, 1.0)

static func voice(parent: Node, file: String, bus: String, db := 0.0, loop := false) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = load(DIR + file + ".ogg")
	p.stream.loop = loop
	p.bus = bus
	p.volume_db = db
	parent.add_child(p)
	return p

func _ready() -> void:
	crowd = voice(self, "crowd", "Sound", linear_to_db(size * 0.5), true)
	song = voice(self, "song", "Sound", -60.0, true)
	crowd.play(randf() * 10.0)
	song.play()
	for key: String in SHOTS:
		players[key] = voice(self, key, "Sound", SHOTS[key])
		players[key].max_polyphony = 4
	for key: String in FOLEY:
		players[key] = AudioStreamPlayer.new()
		players[key].stream = Foley.sound(key)
		players[key].bus = "Sound"
		add_child(players[key])

## Every voice in the ground stops at once.
func silence(on := true) -> void:
	crowd.stream_paused = on
	song.stream_paused = on

func hit(kind: String, loud := 1.0) -> void:
	var p: AudioStreamPlayer = players[kind]
	var people := kind in ["goal", "ooh", "groan"]
	p.volume_db = SHOTS.get(kind, FOLEY.get(kind, 0.0)) + linear_to_db(maxf(0.05, loud * (size if people else 1.0)))
	p.pitch_scale = randf_range(0.97, 1.03) if people or kind == "whistle" else randf_range(0.93, 1.07)
	p.play()

func set_mood(target: float, dt: float) -> void:
	mood = lerpf(mood, target, 1.0 - exp(-dt * (5.0 if target > mood else 0.9)))
	crowd.volume_db = linear_to_db(size * (0.45 + 0.9 * mood))
	## The end sings in spells, louder in a bigger ground.
	song_t -= dt
	if song_t <= 0.0:
		singing = not singing
		song_t = randf_range(18.0, 30.0) if singing else randf_range(14.0, 26.0)
	song.volume_db = move_toward(song.volume_db, linear_to_db(size * 0.42) if singing else -60.0, dt * (14.0 if singing else 9.0))
