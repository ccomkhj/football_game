class_name MatchView
extends Node3D
## Shows one MatchSim: players, ball, cameras, replay, sound. Never decides anything about the match.
signal finished(sim: MatchSim)

const REPLAY_TICKS := 330
const REPLAY_SPEED := 0.6
const GOOSE_EVERY := [40.0, 95.0] ## seconds between two opinions of the goose
const GOOSE_LATE := 2.5 ## and how long after a real offside it notices

var sim: MatchSim
var side := 0
var human := HumanInput.new()
var stadium := Stadium.new()
var figures: Array[Footballer] = []
var ball_mesh: MeshInstance3D
var marker: MeshInstance3D
var cam := Camera3D.new()
var hud := MatchHud.new()
var sfx: Sfx
var frames: Array[Dictionary] = []
var replay_at := -1.0
var replay_done := false
var look := Vector3.ZERO
var buzz := 0.0
var paused := false
var over := false
var autoplay := false ## the computer plays both sides, for tools
var radio: Radio ## null when nobody is on the roof
var live_board := false ## the scoreboard follows this match
var shown_board := []
var old_ball := false
var honk_in := 30.0

func setup(match_sim: MatchSim, my_side: int, levels: Dictionary, fill: float, look := {}) -> void:
	sim = match_sim
	side = my_side
	add_child(stadium)
	stadium.build(levels, sim.sheets[0].shirt, sim.sheets[1].shirt, fill, sim.sheets[0].name, look)
	for p in sim.players:
		var f := Footballer.new()
		add_child(f)
		f.dress(p.card, sim.sheets[p.team].shirt, sim.sheets[p.team].shorts, p.keeper)
		figures.append(f)
	var sphere := SphereMesh.new()
	sphere.radius = 0.125
	sphere.height = 0.25
	var skin := ShaderMaterial.new()
	skin.shader = load("res://view/ball.gdshader")
	ball_mesh = Mesher.add(self, sphere, Mesher.paint(Color("9a5a2c"), 0.7) if old_ball else skin)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.5
	ring.outer_radius = 0.6
	ring.ring_segments = 6
	var gold := Mesher.paint(UiKit.GOLD)
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker = Mesher.add(self, ring, gold)
	marker.scale.y = 0.2
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cam)
	cam.fov = 24.0
	cam.far = 3000.0
	cam.make_current()
	_broadcast(1.0)
	sfx = Sfx.new(fill, levels.stadium)
	add_child(sfx)
	hud.sim = sim
	hud.side = side
	hud.input = human
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	if not autoplay:
		sim.commands[side] = Command.new()
	_record()
	_say("kickoff")

func _physics_process(dt: float) -> void:
	if paused or over:
		return
	if replay_at >= 0.0:
		_run_replay()
		return
	if not autoplay:
		human.read(sim, side, dt)
	sim.tick()
	_record()
	_react()
	_town(dt)
	if sim.phase == MatchSim.Phase.GOAL and sim.phase_t > 2.6 and not replay_done:
		replay_at = 0.0
		replay_done = true
		hud.replaying = true
	if sim.phase == MatchSim.Phase.FULL_TIME and sim.phase_t > 2.2:
		over = true
		hud.visible = false
		finished.emit(sim)

func _run_replay() -> void:
	replay_at += REPLAY_SPEED
	var skip := Input.is_physical_key_pressed(KEY_S) or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	if replay_at >= frames.size() - 60 or skip and replay_at > 20.0:
		replay_at = -1.0
		hud.replaying = false
		human.was["s"] = true

func _say(moment: String, more := {}) -> void:
	if radio != null:
		hud.speak(radio.line(moment, more))

## The goose, the scoreboard and the quiet spells.
func _town(dt: float) -> void:
	if stadium.linesman != null:
		stadium.linesman.follow(sim.ball.pos.x, dt)
		if sim.phase == MatchSim.Phase.PLAY:
			honk_in -= dt
		if honk_in <= 0.0:
			honk_in = randf_range(GOOSE_EVERY[0], GOOSE_EVERY[1])
			stadium.linesman.honk()
			sfx.hit("honk", 0.7)
			if radio != null and radio.since > 6.0 and randf() < 0.5:
				_say("goose")
	if live_board:
		var now := [sim.score[0], sim.score[1], mini(int(sim.clock), 90)]
		if now != shown_board:
			shown_board = now
			stadium.set_board(now)
	if radio == null:
		return
	radio.since += dt
	var lead := sim.score[side] - sim.score[1 - side]
	if sim.clock > 80.0 and not radio.late:
		radio.late = true
		_say("late_up" if lead > 0 else ("late_down" if lead < 0 else "late_level"))
	elif radio.since > 14.0 and sim.phase == MatchSim.Phase.PLAY:
		_say("quiet")

func _react() -> void:
	for e in sim.events:
		match e.type:
			"kick": sfx.hit("kick", e.power)
			"tackle": sfx.hit("tackle", 0.6)
			"post":
				sfx.hit("post")
				buzz = 0.8
				_say("post")
			"save":
				buzz = 0.75
				_say("save_us" if sim.last_touch != null and sim.last_touch.team == side else "save_them")
			"whistle":
				sfx.hit("whistle")
				hud.say(e.text)
				if e.text == "Offside":
					_say("offside")
					honk_in = GOOSE_LATE
				elif e.text.begins_with("Yellow"):
					_say("yellow")
			"whistle_long":
				sfx.hit("whistle_long")
				hud.say("Half time" if sim.half == 1 else "Full time", 2.2)
				if sim.half == 1:
					var lead := sim.score[side] - sim.score[1 - side]
					_say("half_up" if lead > 0 else ("half_down" if lead < 0 else "half_level"))
			"kickoff":
				sfx.hit("whistle", 0.8)
				replay_done = false
			"goal":
				buzz = 1.0 if e.team == 0 else 0.45
				var g: Dictionary = sim.goals.back()
				hud.say("Goal!  %s  %d'%s" % [g.scorer, g.minute, "  own goal" if g.own else ""], 2.6, UiKit.GOLD)
				_say("goal_us" if g.team == side else "goal_them", {"scorer": g.scorer.split(" ")[0]})

func _record() -> void:
	var men := []
	for p in sim.players:
		men.append({"pos": p.pos, "facing": p.facing, "speed": p.vel.length(), "state": p.state, "state_t": p.state_t,
			"state_dir": p.state_dir, "holding": p.keeper and sim.owner == p and p.hold_t > 0.0,
			"happy": sim.phase == MatchSim.Phase.GOAL and sim.goals.back().team == p.team})
	frames.append({"ball": sim.ball.pos, "men": men})
	if frames.size() > REPLAY_TICKS:
		frames.pop_front()

func _process(dt: float) -> void:
	if paused:
		return
	var replaying := replay_at >= 0.0
	var at := frames.size() - 2 + Engine.get_physics_interpolation_fraction()
	if replaying:
		at = replay_at + Engine.get_physics_interpolation_fraction() * REPLAY_SPEED
	at = clampf(at, 0.0, frames.size() - 1.0)
	var a := frames[int(at)]
	var b := frames[mini(int(at) + 1, frames.size() - 1)]
	var k := fmod(at, 1.0)
	var pose_dt := dt * (REPLAY_SPEED if replaying else 1.0)
	for i in 22:
		var f: Dictionary = b.men[i].duplicate()
		var from: Vector2 = a.men[i].pos
		f.pos = from.lerp(f.pos, k) if from.distance_to(f.pos) < 2.0 else f.pos
		f.facing = lerp_angle(a.men[i].facing, f.facing, k)
		figures[i].pose(f, pose_dt)
	var ball_at: Vector3 = a.ball.lerp(b.ball, k) if a.ball.distance_to(b.ball) < 2.0 else b.ball
	var moved := ball_at - ball_mesh.position
	if moved.length() < 2.0 and moved.length() > 0.0005:
		var axis := Vector3.UP.cross(moved)
		if axis.length() > 0.0005:
			ball_mesh.rotate(axis.normalized(), moved.length() / 0.125)
	ball_mesh.position = ball_at + Vector3(0, 0.015, 0)
	var mine := sim.controlled[side]
	marker.visible = mine != null and not replaying and not autoplay and not hud.bare
	if mine != null:
		marker.position = figures[mine.idx].position + Vector3(0, 0.03, 0)
	stadium.near_side.visible = replaying
	if replaying:
		_replay_camera(ball_at)
	else:
		_broadcast(1.0 - exp(-dt * 3.2))
	var danger := smoothstep(24.0, 44.0, absf(sim.ball.pos.x)) * 0.45
	buzz = maxf(0.0, buzz - dt * 0.22)
	var level := maxf(danger, buzz)
	stadium.excite(level)
	sfx.set_mood(level, dt)

func _broadcast(k: float) -> void:
	var b := ball_mesh.position if ball_mesh != null else Vector3.ZERO
	var goal := Vector3(clampf(b.x + sim.ball.vel.x * 0.35, -40.0, 40.0), 0, clampf(b.z * 0.6, -17.0, 15.0))
	look = look.lerp(goal, k)
	cam.position = Vector3(look.x * 0.93, 25.0, look.z + 54.0)
	cam.look_at(look + Vector3(0, 0.5, 0))
	cam.fov = 24.0

func _replay_camera(ball_at: Vector3) -> void:
	var end := signf(frames.back().ball.x)
	cam.position = Vector3(end * 44.0, 3.2, 21.0)
	cam.look_at(ball_at.lerp(Vector3(end * 50.0, 1.0, 0), 0.25))
	cam.fov = 34.0
