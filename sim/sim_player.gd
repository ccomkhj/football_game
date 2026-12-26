class_name SimPlayer
extends RefCounted
enum State { MOVE, KICK, TACKLE, SLIDE, DOWN, DIVE }

var idx := 0
var team := 0
var slot := 0
var card: PlayerCard
var keeper := false

var pos := Vector2.ZERO
var vel := Vector2.ZERO
var facing := 0.0
var prev_pos := Vector2.ZERO
var prev_facing := 0.0
var stamina := 1.0

var state := State.MOVE
var state_t := 0.0
var state_dir := Vector2.ZERO
var tackle_done := false
var tackle_wait := 0.0
var no_touch := 0.0

var want := Vector2.ZERO
var want_sprint := false
var close := false
var hold_t := 0.0
var run_t := 0.0
var react_t := 0.0
var reach_t := 0.0 ## seconds until this player can meet the ball
var booked := false

## Counted actions. The club turns these into growth.
var tally := {"pass": 0, "shot": 0, "goal": 0, "assist": 0, "carry": 0.0, "tackle": 0, "save": 0, "run": 0.0}

func a(key: String) -> float:
	return card.attrs[key] / 99.0

func dir() -> Vector2:
	return Vector2.from_angle(facing)

func enter(next: State, seconds: float, toward := Vector2.ZERO) -> void:
	state = next
	state_t = seconds
	state_dir = toward

func top_speed(sprinting: bool, with_ball: bool) -> float:
	var s := lerpf(7.0, 9.3, a("pace")) if sprinting else 5.4
	if sprinting and card.has("rocket"):
		s *= 1.035
	s *= lerpf(0.86, 1.0, stamina)
	if with_ball:
		s *= lerpf(0.84, 0.95, a("dribbling"))
		if close:
			s *= 0.62
	return s
