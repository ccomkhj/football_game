class_name Ball
extends RefCounted
## Ball flight, bounce and roll. Knows nothing about players.
const G := 9.81
const DRAG := 0.011
const BOUNCE := 0.58

var pos := Vector3(0, Pitch.BALL_R, 0)
var vel := Vector3.ZERO
var spin := 0.0 ## sideways curl, positive bends to the ball's right
var roll := 3.2 ## ground slowdown in m/s2, set by pitch quality
var hit_frame := false

func flat() -> Vector2:
	return Vector2(pos.x, pos.z)

func step(dt: float) -> void:
	hit_frame = false
	for i in 2:
		_substep(dt * 0.5)

func _substep(dt: float) -> void:
	var speed := vel.length()
	var acc := -vel * DRAG * speed
	acc += Vector3(-vel.z, 0, vel.x) * spin
	spin *= 1.0 - 0.5 * dt
	var grounded := pos.y <= Pitch.BALL_R + 0.005 and absf(vel.y) < 0.6
	if grounded:
		pos.y = Pitch.BALL_R
		vel.y = 0.0
		var flat_speed := Vector2(vel.x, vel.z).length()
		if flat_speed <= roll * dt:
			vel = Vector3.ZERO
			return
		acc -= vel / flat_speed * roll
	else:
		acc.y -= G
	vel += acc * dt
	var before := pos
	pos += vel * dt
	if pos.y < Pitch.BALL_R:
		pos.y = Pitch.BALL_R
		if vel.y < 0.0:
			vel.y = -vel.y * BOUNCE
			vel.x *= 0.86
			vel.z *= 0.86
	_frame(before)
	_net(before)

func _frame(before: Vector3) -> void:
	var gx := signf(pos.x) * Pitch.HALF_L
	var r := Pitch.BALL_R + 0.06
	if absf(pos.x - gx) > 1.0:
		return
	for side: float in [-1.0, 1.0]:
		var post := Vector2(gx, side * (Pitch.GOAL_HALF + 0.06))
		var near := Geometry2D.get_closest_point_to_segment(post, Vector2(before.x, before.z), flat())
		if pos.y < Pitch.GOAL_H + 0.1 and near.distance_to(post) < r:
			_bounce_off((near - post).normalized(), near)
			return
	if absf(pos.z) < Pitch.GOAL_HALF:
		var bar := Vector2(gx, Pitch.GOAL_H + 0.06)
		var hit := Geometry2D.get_closest_point_to_segment(bar, Vector2(before.x, before.y), Vector2(pos.x, pos.y))
		if hit.distance_to(bar) < r:
			var n := (hit - bar).normalized()
			var v := Vector2(vel.x, vel.y)
			if v.dot(n) < 0.0:
				v = v.bounce(n) * 0.65
				vel.x = v.x
				vel.y = v.y
				pos.x = bar.x + n.x * r
				pos.y = bar.y + n.y * r
				hit_frame = true

func _bounce_off(n: Vector2, at: Vector2) -> void:
	var v := Vector2(vel.x, vel.z)
	if v.dot(n) >= 0.0:
		return
	v = v.bounce(n) * 0.65
	vel.x = v.x
	vel.z = v.y
	pos.x = at.x + n.x * 0.02
	pos.z = at.y + n.y * 0.02
	hit_frame = true

func _net(before: Vector3) -> void:
	if absf(before.x) <= Pitch.HALF_L or absf(before.x) > Pitch.HALF_L + Pitch.NET_DEPTH:
		return
	var was_in := absf(before.z) < Pitch.GOAL_HALF and before.y < Pitch.GOAL_H
	if was_in:
		var back := Pitch.HALF_L + Pitch.NET_DEPTH - 0.15
		if absf(pos.x) > back:
			pos.x = signf(pos.x) * back
			vel *= Vector3(-0.08, 0.3, 0.2)
		if absf(pos.z) > Pitch.GOAL_HALF - 0.1:
			pos.z = signf(pos.z) * (Pitch.GOAL_HALF - 0.1)
			vel *= Vector3(0.3, 0.3, -0.1)
		if pos.y > Pitch.GOAL_H - 0.1:
			pos.y = Pitch.GOAL_H - 0.1
			vel.y *= -0.1
	elif absf(pos.z) < Pitch.GOAL_HALF and pos.y < Pitch.GOAL_H:
		pos.z = before.z
		pos.y = maxf(before.y, pos.y)
		vel *= Vector3(0.2, 0.2, -0.2)

## Speed needed to roll `dist` metres and still move at `arrive` m/s.
func roll_speed(dist: float, arrive: float) -> float:
	var c := roll / DRAG
	return sqrt((arrive * arrive + c) * exp(2.0 * DRAG * dist) - c)

## Launch velocity that passes through `target` for a given flat speed.
static func launch(from: Vector3, target: Vector3, flat_speed: float) -> Vector3:
	var d := Vector2(target.x - from.x, target.z - from.z)
	var dist := maxf(d.length(), 0.1)
	var t := (exp(DRAG * dist) - 1.0) / (DRAG * flat_speed)
	var vy := (target.y - from.y + 0.5 * G * t * t) / t
	vy *= 1.0 + DRAG * dist * 0.35
	var h := d / dist * flat_speed
	return Vector3(h.x, vy, h.y)
