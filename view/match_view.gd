class_name MatchView
extends Node3D
## Shows one MatchSim: players, ball, cameras, replays, sound. Never decides anything about the match.
signal finished(sim: MatchSim)

const BUFFER := 460 ## ticks kept for replays
## Replay angles: ticks before the goal, ticks after it, speed.
const REPLAYS := [[190, 45, 0.62], [85, 30, 0.34]]
const INTRO := [3.6, 4.6, 3.0]
const BALL_R := 0.125
const GOOSE_EVERY := [40.0, 95.0] ## seconds between two opinions of the goose
const GOOSE_LATE := 2.5 ## and how long after a real offside it notices

var sim: MatchSim
var side := 0
var human := HumanInput.new()
var stadium := Stadium.new()
var figures: Array[Footballer] = []
var ball_mesh: MeshInstance3D
var marker: MeshInstance3D
var aim_mark: MeshInstance3D
var cam := Camera3D.new()
var lens := CameraAttributesPractical.new()
var hud := MatchHud.new()
var sfx: Sfx
var frames: Array[Dictionary] = []
var strikes := {} ## idx of players whose last kick was struck hard
var goal_tick := 0 ## frames recorded since the goal
var scorer: SimPlayer
var angle := -1 ## which replay is showing, -1 for none
var replay_at := 0.0
var replay_done := false
var intro_t := -1.0 ## seconds into the walk-out, negative once play has begun
var star: Footballer ## the player the walk-out ends on
var look := Vector3.ZERO
var zoom := 18.2
var buzz := 0.0
var jolt := 0.0
var paused := false
var over := false
var autoplay := false ## the computer plays both sides, for tools
var skip_intro := false
var radio: Radio ## null when nobody is on the roof
var live_board := false ## the scoreboard follows this match
var shown_board := []
var old_ball := false
var honk_in := 30.0

func setup(match_sim: MatchSim, my_side: int, levels: Dictionary, fill: float, weather := "afternoon", town := {}) -> void:
	sim = match_sim
	side = my_side
	add_child(stadium)
	stadium.build(levels, sim.sheets[0].kit.shirt, sim.sheets[1].kit.shirt, fill, sim.sheets[0].name, weather, town)
	ball_mesh = _ball()
	for p in sim.players:
		var f := Footballer.new()
		add_child(f)
		f.dress(p.card, sim.sheets[p.team].kit, p.keeper)
		f.set_wet(maxf(0.15, stadium.look.wet))
		f.watch(ball_mesh)
		figures.append(f)
	marker = _ring(0.5, 0.6, UiKit.GOLD)
	aim_mark = _ring(0.28, 0.34, Color(1, 1, 1, 0.7))
	add_child(cam)
	cam.far = 3000.0
	cam.attributes = lens
	cam.make_current()
	sfx = Sfx.new(fill, levels.stadium)
	add_child(sfx)
	hud.sim = sim
	hud.side = side
	hud.input = human
	hud.weather = Weather.title(weather)
	hud.quest_done.connect(func() -> void: sfx.hit("quest"))
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	if not autoplay:
		sim.commands[side] = Command.new()
	_record()
	if skip_intro:
		_kick_off()
	else:
		_line_up()

func _ball() -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = BALL_R
	sphere.height = BALL_R * 2.0
	var skin := ShaderMaterial.new()
	skin.shader = load("res://view/shaders/ball.gdshader")
	return Mesher.add(self, sphere, Mesher.paint(Color("9a5a2c"), 0.7) if old_ball else skin)

func _ring(inner: float, outer: float, color: Color) -> MeshInstance3D:
	var ring := TorusMesh.new()
	ring.inner_radius = inner
	ring.outer_radius = outer
	ring.ring_segments = 6
	var m := Mesher.paint(color)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var r := Mesher.add(self, ring, m)
	r.scale.y = 0.2
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.visible = false
	return r

# --- Ticks --------------------------------------------------------------

func _physics_process(dt: float) -> void:
	if paused or over or intro_t >= 0.0:
		return
	if angle >= 0:
		_run_replay()
		return
	if not autoplay:
		human.read(sim, side, dt)
	sim.tick()
	_record()
	_react()
	_town(dt)
	if sim.phase == MatchSim.Phase.GOAL:
		goal_tick += 1
		if sim.phase_t > 2.9 and not replay_done:
			replay_done = true
			_start_replay(0)
	if sim.phase == MatchSim.Phase.FULL_TIME and sim.phase_t > 3.0:
		over = true
		hud.visible = false
		finished.emit(sim)

func _start_replay(which: int) -> void:
	angle = which
	replay_at = maxf(0.0, frames.size() - goal_tick - REPLAYS[which][0])
	hud.replaying = true
	stadium.close_up(true)
	hud.wipe()

func _run_replay() -> void:
	replay_at += REPLAYS[angle][2]
	var skip := HumanInput.skip_pressed()
	if skip or replay_at >= frames.size() - goal_tick + REPLAYS[angle][1]:
		if angle + 1 < REPLAYS.size() and not skip:
			_start_replay(angle + 1)
			return
		angle = -1
		hud.replaying = false
		stadium.close_up(false)
		hud.wipe()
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
			"kick":
				sfx.hit("shot" if e.power > 0.9 else "kick", 0.5 + e.power * 0.5)
				if e.has("player"):
					strikes[e.player.idx] = e.power > 0.7
			"tackle": sfx.hit("tackle", 0.8)
			"post":
				sfx.hit("post")
				sfx.hit("ooh")
				buzz = 0.85
				jolt = 0.5
				_say("post")
			"save":
				buzz = 0.75
				sfx.hit("ooh", 0.8)
				_say("save_us" if sim.last_touch != null and sim.last_touch.team == side else "save_them")
			"whistle":
				sfx.hit("whistle")
				hud.say(e.text)
				if e.text == "Offside":
					_say("offside")
					honk_in = GOOSE_LATE
				elif e.text.begins_with("Yellow"):
					_say("yellow")
			"restart":
				if e.kind == MatchSim.Restart.GOAL_KICK and sim.shot_by != null and absf(sim.ball_prev.z) < 9.0 and sim.stats[sim.shot_by.team].shots > 0:
					sfx.hit("ooh", 0.7)
			"whistle_long":
				sfx.hit("whistle_long")
				hud.card("Half time" if sim.half == 1 else "Full time", 2.4)
				if sim.half == 1:
					var lead := sim.score[side] - sim.score[1 - side]
					_say("half_up" if lead > 0 else ("half_down" if lead < 0 else "half_level"))
			"kickoff":
				sfx.hit("whistle", 0.8)
				replay_done = false
				scorer = null
			"goal":
				_goal(e)

func _goal(e: Dictionary) -> void:
	scorer = e.scorer
	goal_tick = 0
	jolt = 1.0
	buzz = 1.0 if e.team == 0 else 0.45
	sfx.hit("net")
	sfx.hit("goal" if e.team == 0 else "groan")
	stadium.push_net(sim.ball.pos)
	if e.team == 0:
		stadium.celebrate(sim.ball.pos.x)
	hud.goal(sim.goals.back(), scorer)
	var g: Dictionary = sim.goals.back()
	_say("goal_us" if g.team == side else "goal_them", {"scorer": g.scorer.split(" ")[0]})

func _record() -> void:
	var men := []
	for p in sim.players:
		men.append({"pos": p.pos, "facing": p.facing, "speed": p.vel.length(), "state": p.state, "state_t": p.state_t,
			"state_dir": p.state_dir, "holding": p.keeper and sim.owner == p and p.hold_t > 0.0,
			"mood": _mood(p), "shot": strikes.get(p.idx, false)})
	frames.append({"ball": sim.ball.pos, "men": men})
	if frames.size() > BUFFER:
		frames.pop_front()

func _mood(p: SimPlayer) -> String:
	if sim.phase == MatchSim.Phase.GOAL:
		return "happy" if sim.goals.back().team == p.team else "sad"
	if sim.phase == MatchSim.Phase.FULL_TIME:
		var lead: int = sim.score[p.team] - sim.score[1 - p.team]
		return "happy" if lead > 0 else ("sad" if lead < 0 else "")
	if sim.phase == MatchSim.Phase.RESTART and sim.restart == MatchSim.Restart.THROW_IN and p == sim.taker and sim.taker_ready():
		return "throw"
	if p.keeper and sim.owner != p and absf(sim.ball.pos.x - p.pos.x) < 45.0:
		return "ready"
	return ""

# --- Drawing ------------------------------------------------------------

func _process(dt: float) -> void:
	if paused:
		return
	if intro_t >= 0.0:
		_walk_out(dt)
		return
	var replaying := angle >= 0
	var speed: float = REPLAYS[angle][2] if replaying else 1.0
	var at := replay_at if replaying else frames.size() - 2.0
	at = clampf(at + Engine.get_physics_interpolation_fraction() * speed, 0.0, frames.size() - 1.0)
	var a := frames[int(at)]
	var b := frames[mini(int(at) + 1, frames.size() - 1)]
	var k := fmod(at, 1.0)
	for i in 22:
		var f: Dictionary = b.men[i].duplicate()
		var from: Vector2 = a.men[i].pos
		f.pos = from.lerp(f.pos, k) if from.distance_to(f.pos) < 2.0 else f.pos
		f.facing = lerp_angle(a.men[i].facing, f.facing, k)
		figures[i].pose(f, dt * speed)
	_place_ball(a.ball.lerp(b.ball, k) if a.ball.distance_to(b.ball) < 2.0 else b.ball)
	_marks(replaying)
	jolt = maxf(0.0, jolt - dt * 1.6)
	if replaying:
		_replay_camera(dt)
	elif scorer != null and sim.phase == MatchSim.Phase.GOAL and sim.phase_t > 0.75:
		_hero_camera(dt)
	else:
		_broadcast(1.0 - exp(-dt * 3.4))
	stadium.near_side.visible = cam.position.z < 38.0
	stadium.follow(cam)
	var danger := smoothstep(24.0, 44.0, absf(sim.ball.pos.x)) * 0.45
	buzz = maxf(0.0, buzz - dt * 0.2)
	var level := maxf(danger, buzz)
	stadium.excite(level)
	sfx.set_mood(level, dt)

func _place_ball(at: Vector3) -> void:
	var moved := at - ball_mesh.position
	if moved.length() < 2.0 and moved.length() > 0.0005:
		var axis := Vector3.UP.cross(moved)
		if axis.length() > 0.0005:
			ball_mesh.rotate(axis.normalized(), moved.length() / BALL_R)
	ball_mesh.position = at + Vector3(0, 0.015, 0)

func _marks(replaying: bool) -> void:
	var mine := sim.controlled[side]
	marker.visible = mine != null and not replaying and not autoplay and scorer == null
	aim_mark.visible = false
	if not marker.visible:
		return
	marker.position = figures[mine.idx].position + Vector3(0, 0.03, 0)
	## While a pass is being weighed, show who it would find.
	if human.charging in ["s", "w", "a"] and sim.owner == mine:
		var c := sim.commands[side]
		var aim := c.move if c.move.length() > 0.15 else mine.dir()
		var mate := sim._receiver(mine, aim.normalized(), human.charge, HumanInput.ATTACK[human.charging])
		if mate != null:
			aim_mark.visible = true
			aim_mark.position = figures[mate.idx].position + Vector3(0, 0.03, 0)

# --- Cameras ------------------------------------------------------------

func _focus(distance: float, blur: float) -> void:
	lens.dof_blur_far_enabled = blur > 0.0 and Settings.quality > 0
	lens.dof_blur_far_distance = distance * 1.35
	lens.dof_blur_far_transition = distance * 1.2
	lens.dof_blur_amount = blur

func _shake() -> void:
	if Settings.shake and jolt > 0.0:
		var t := Time.get_ticks_msec() * 0.001
		cam.rotation += Vector3(sin(t * 47.0), sin(t * 39.0 + 1.0), 0.0) * jolt * jolt * 0.004

func _broadcast(k: float) -> void:
	var b := ball_mesh.position
	var goal := Vector3(clampf(b.x + sim.ball.vel.x * 0.35, -41.0, 41.0), 0, clampf(b.z * 0.62, -18.0, 16.0))
	look = look.lerp(goal, k)
	## Tighten near the goals, open out for long balls.
	var want := 18.2 - 1.8 * smoothstep(26.0, 46.0, absf(b.x)) + 2.5 * smoothstep(4.0, 14.0, b.y)
	zoom = lerpf(zoom, want, k * 0.5)
	cam.position = Vector3(look.x * 0.93, 22.0, look.z + 53.0)
	cam.look_at(look + Vector3(0, 0.8, 0))
	cam.fov = zoom
	_focus(60.0, 0.0)
	_shake()

## Run alongside the scorer.
func _hero_camera(dt: float) -> void:
	var f := figures[scorer.idx]
	var first := sim.phase_t < 0.75 + dt * 2.0
	var out := Vector3(signf(sim.ball.pos.x) * 3.4, 1.25, signf(f.position.z + 0.01) * 4.6)
	var spot := f.position + out
	spot.x = clampf(spot.x, -56.0, 56.0)
	spot.z = clampf(spot.z, -36.0, 36.0)
	cam.position = spot if first else cam.position.lerp(spot, 1.0 - exp(-dt * 5.0))
	cam.look_at(f.position + Vector3(0, 1.25, 0))
	cam.fov = 36.0
	_focus(cam.position.distance_to(f.position), 0.09)
	stadium.close_up(first or stadium.shells.visible)

func _replay_camera(dt: float) -> void:
	var end := signf(frames[maxi(0, frames.size() - goal_tick - 1)].ball.x)
	var b := ball_mesh.position
	b.y = minf(b.y, 2.5)
	match angle:
		0: ## low behind the goal line, looking out at the attack
			cam.position = Vector3(end * 58.5, 2.7, 9.5)
			cam.look_at(b.lerp(Vector3(end * 46.0, 1.0, 0), 0.35))
			cam.fov = lerpf(24.0, 40.0, smoothstep(34.0, 6.0, cam.position.distance_to(b)))
		1: ## over the shoulder of whoever hit it
			var from: Vector3 = frames[maxi(0, frames.size() - goal_tick - 55)].ball
			var goal := Vector3(end * 52.5, 1.0, 0)
			var back := Vector3(from.x - goal.x, 0, from.z - goal.z).normalized()
			cam.position = Vector3(from.x, 0, from.z) + back * 8.5 + back.cross(Vector3.UP) * 1.8 + Vector3(0, 2.1, 0)
			cam.look_at(b.lerp(goal, 0.6))
			cam.fov = 34.0
	_focus(cam.position.distance_to(b), 0.05)

# --- Walk-out -----------------------------------------------------------

func _line_up() -> void:
	intro_t = 0.0
	hud.intro = true
	stadium.close_up(true)
	## The camera ends on whoever has the most to play for.
	var best := -1.0
	for p in sim.team(side):
		var keen: float = Quests.live(p.card, p.tally) / Quests.chapter(p.card).quest[1] if Quests.active(p.card) else -0.5
		if keen > best or star == null:
			best = keen
			star = figures[p.idx]
			hud.star = p.card
	for p in sim.players:
		p.set_meta("spot", Vector2((p.slot + 0.9) * 0.82 * (-1.0 if p.team == 0 else 1.0), -9.0))

func _walk_out(dt: float) -> void:
	intro_t += dt
	for i in 22:
		var at: Vector2 = sim.players[i].get_meta("spot")
		figures[i].pose({"pos": at, "facing": PI / 2.0, "speed": 0.0, "state": SimPlayer.State.MOVE, "state_t": 0.0, "state_dir": Vector2.ZERO,
			"holding": false, "mood": "", "shot": false}, dt)
		figures[i].neck.influence = 0.0
	ball_mesh.position = Vector3(0, BALL_R, 0)
	stadium.near_side.visible = true
	stadium.excite(0.35)
	sfx.set_mood(0.5, dt)
	var shot := 0
	var t := intro_t
	while shot < INTRO.size() and t > INTRO[shot]:
		t -= INTRO[shot]
		shot += 1
	if shot >= INTRO.size() or HumanInput.skip_pressed() and intro_t > 0.4:
		_kick_off()
		return
	var k: float = t / INTRO[shot]
	hud.intro_shot = shot
	var row := -1.0 if side == 0 else 1.0
	match shot:
		0: ## over the rooftops and down to the grass
			var e := k * k * (3.0 - 2.0 * k)
			cam.position = Vector3(84, 47, 70).lerp(Vector3(34, 13, 34), e)
			cam.look_at(Vector3(-14, 4, -22).lerp(Vector3(0, 1, -10), e))
			cam.fov = 48.0
			_focus(60.0, 0.0)
		1: ## along the line, face by face
			var x := row * lerpf(9.6, 1.0, k)
			cam.position = Vector3(x, 1.62, -6.75)
			cam.look_at(Vector3(x - row * 0.75, 1.56, -9.0))
			cam.fov = 34.0
			_focus(2.4, 0.10)
		2:
			var face := star.position + Vector3(0, 1.62, 0)
			cam.position = face + Vector3(lerpf(0.55, 0.32, k), -0.02, lerpf(1.55, 1.35, k))
			cam.look_at(face + Vector3(0.16, -0.05, 0))
			cam.fov = 26.0
			_focus(1.5, 0.12)
	stadium.follow(cam)

func _kick_off() -> void:
	intro_t = -1.0
	hud.intro = false
	stadium.close_up(false)
	human.was["s"] = true
	for f in figures:
		f.neck.influence = 0.75
	hud.wipe()
	_broadcast(1.0)
	sfx.hit("whistle")
	_say("kickoff")
