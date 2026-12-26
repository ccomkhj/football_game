class_name Goose
extends Node3D
## The Linesman. Keeps level with the play and honks when it believes somebody is offside.
const LINE := 35.6 ## just outside the near touchline

var body := Node3D.new()
var neck := Node3D.new()
var wings: Array[Node3D] = []
var step := 0.0
var fuss := 0.0
var speed := 0.0
var idle := false ## for scenes: stands about instead of following the ball

func _init() -> void:
	var white := Mesher.paint(Color("f4f2ea"), 0.9)
	var orange := Mesher.paint(Color("ec8b2c"), 0.6)
	add_child(body)
	body.position.y = 0.42
	_ball(body, Vector3.ZERO, Vector3(0.16, 0.17, 0.30), white)
	_ball(body, Vector3(0, 0.07, -0.29), Vector3(0.08, 0.06, 0.12), white)
	body.add_child(neck)
	neck.position = Vector3(0, 0.02, 0.19)
	Mesher.add(neck, Mesher.loft([[-0.06, .095, .09], [0.08, .066, .07, .045], [0.20, .046, .05, .06], [0.34, .046, .05, .05]], 12), white)
	_ball(neck, Vector3(0, 0.375, 0.07), Vector3(0.058, 0.055, 0.08), white)
	_ball(neck, Vector3(0, 0.363, 0.165), Vector3(0.028, 0.022, 0.055), orange)
	for side: float in [-1.0, 1.0]:
		_ball(neck, Vector3(side * 0.048, 0.39, 0.105), Vector3(0.009, 0.009, 0.009), Mesher.paint(Color("15110e"), 0.2))
		var w := Node3D.new()
		w.position = Vector3(side * 0.13, 0.07, 0.06)
		body.add_child(w)
		_ball(w, Vector3(side * 0.03, -0.02, -0.12), Vector3(0.045, 0.11, 0.24), white)
		wings.append(w)
		Mesher.block(self, Vector3(0.025, 0.28, 0.025), Vector3(side * 0.07, 0.14, 0), orange)
		Mesher.block(self, Vector3(0.09, 0.015, 0.13), Vector3(side * 0.07, 0.01, 0.04), orange)
	position = Vector3(6.0, 0, LINE)
	scale = Vector3.ONE * 1.25

func _ball(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> void:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 16
	s.rings = 10
	Mesher.add(parent, s, mat, at).scale = size

func honk() -> void:
	fuss = 1.6

## Walk along the line towards level with the ball.
func follow(ball_x: float, dt: float) -> void:
	var gap := clampf(ball_x, -48.0, 48.0) - position.x
	var wanted := clampf(gap * 0.8, -3.4, 3.4) if absf(gap) > 1.5 and fuss <= 0.0 else 0.0
	speed = move_toward(speed, wanted, dt * 5.0)
	position.x += speed * dt
	var turn := PI if fuss > 0.0 or absf(speed) < 0.2 else signf(speed) * PI / 2.0
	rotation.y = lerp_angle(rotation.y, turn, minf(1.0, dt * 7.0))

func _process(dt: float) -> void:
	fuss = maxf(0.0, fuss - dt)
	step += dt * (2.0 + absf(speed) * 4.5)
	body.rotation.z = sin(step * 2.0) * 0.09 * clampf(absf(speed), 0.15, 1.0)
	neck.rotation.x = 0.55 if fuss > 0.0 else sin(step * 2.0) * 0.06
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		wings[i].rotation.z = side * (0.9 + sin(fuss * 34.0) * 0.6 if fuss > 0.0 else 0.0)
