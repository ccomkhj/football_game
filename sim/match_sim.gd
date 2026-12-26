class_name MatchSim
extends RefCounted
## One football match with no graphics. Same seed and same commands give the same match.
## Team 0 is home. dir[t] is the X direction team t attacks.

enum Phase { RESTART, PLAY, GOAL, HALF_TIME, FULL_TIME }
enum Restart { KICKOFF, THROW_IN, GOAL_KICK, CORNER, FREE_KICK, PENALTY }

const DT := 1.0 / 60.0
const HALF_MINUTES := 45.0
const BUFFER_SECONDS := 0.35

var rng := RandomNumberGenerator.new()
var sheets: Array[TeamSheet] = []
var players: Array[SimPlayer] = []
var ball := Ball.new()
var ball_prev := Vector3.ZERO
var half_seconds := 180.0
var bump := 0.0 ## how far a poor pitch knocks a rolling ball off line, radians per tick

var phase := Phase.RESTART
var phase_t := 0.0
var half := 1
var clock := 0.0 ## match minutes
var dir: Array[float] = [1.0, -1.0]
var score: Array[int] = [0, 0]
var tick_no := 0
var events: Array[Dictionary] = [] ## things that happened this tick, for sound and camera
var goals: Array[Dictionary] = []

var restart := Restart.KICKOFF
var restart_team := 0
var restart_pos := Vector2.ZERO
var taker: SimPlayer

var owner: SimPlayer
var owner_since := 0.0
var last_touch: SimPlayer
var pass_from: SimPlayer
var pass_to: SimPlayer
var pass_target := Vector2.ZERO
var assist_from: SimPlayer
var shot_by: SimPlayer
var shot_age := 99.0
var kick_age := 99.0
var offside := {} ## idx of players who were offside when the ball was played
var path: Array[Vector3] = [] ## where the free ball will be, every PATH_DT
const PATH_DT := 0.1

var chaser: Array[SimPlayer] = [null, null]
var cover: Array[SimPlayer] = [null, null]

## Human control. A null command means the computer plays that team.
var commands: Array[Command] = [null, null]
var controlled: Array[SimPlayer] = [null, null]
var buffered: Array[Command] = [null, null]
var buffered_t: Array[float] = [0.0, 0.0]

var stats: Array[Dictionary] = []
var led: Array[bool] = [false, false] ## teams with a captain's voice on the pitch

func _init(home: TeamSheet, away: TeamSheet, seed_value: int, half_len := 180.0, roll := 3.2, bumps := 0.0) -> void:
	rng.seed = seed_value
	half_seconds = half_len
	ball.roll = roll
	bump = bumps
	sheets = [home, away]
	for t in 2:
		led[t] = sheets[t].cards.any(func(c: PlayerCard) -> bool: return c.has("leader"))
	for t in 2:
		stats.append({"shots": 0, "on_target": 0, "xg": 0.0, "passes": 0, "completed": 0, "tackles": 0,
			"fouls": 0, "corners": 0, "offsides": 0, "saves": 0, "yellows": 0, "possession": 0})
		for i in 11:
			var p := SimPlayer.new()
			p.idx = players.size()
			p.team = t
			p.slot = i
			p.card = sheets[t].cards[i]
			p.keeper = i == 0
			players.append(p)
	_kickoff(0)

## Pick up a match part-way through the second half. Team `t` has a free kick where the ball last was.
func resume(minute: float, so_far: Array[int], at: Vector2, t: int) -> void:
	half = 2
	dir = [-1.0, 1.0]
	clock = minute
	score = so_far.duplicate()
	_kickoff(t)
	var goal := goal_of(1 - t)
	if in_box(at, 1 - t): ## too close to be a fair free kick, so it comes back to the edge of the area
		at.x = goal.x - signf(goal.x) * (Pitch.BOX_L + 1.5)
	at.x = clampf(at.x, -Pitch.HALF_L + 3.0, Pitch.HALF_L - 3.0)
	at.y = clampf(at.y, -Pitch.HALF_W + 2.0, Pitch.HALF_W - 2.0)
	_begin_restart(Restart.FREE_KICK, t, at)
	for i in 2: ## everybody starts in place instead of walking there
		for p in players:
			TeamAI.set_piece(self, p)
			p.pos = _taker_spot() if p == taker else p.want
			p.prev_pos = p.pos
			p.facing = (at - p.pos).angle()
			p.prev_facing = p.facing

func team(t: int) -> Array[SimPlayer]:
	return players.slice(t * 11, t * 11 + 11)

func keeper(t: int) -> SimPlayer:
	return players[t * 11]

func goal_of(t: int) -> Vector2:
	return Vector2(-dir[t] * Pitch.HALF_L, 0)

func in_box(pos: Vector2, defending: int) -> bool:
	return pos.x * -dir[defending] > Pitch.HALF_L - Pitch.BOX_L and absf(pos.y) < Pitch.BOX_HALF_W

## Chance an average player scores from here. Used by the AI and the match stats.
func xg(from: Vector2, attacking: int) -> float:
	var g := goal_of(1 - attacking)
	var l := (g + Vector2(0, -Pitch.GOAL_HALF) - from).normalized()
	var r := (g + Vector2(0, Pitch.GOAL_HALF) - from).normalized()
	var angle := absf(l.angle_to(r))
	return 1.0 / (1.0 + exp(1.0 - 1.9 * angle + 0.13 * from.distance_to(g)))

func pressure(p: SimPlayer) -> float:
	var best := 3.0
	for q in players:
		if q.team != p.team:
			best = minf(best, q.pos.distance_to(p.pos))
	return 1.0 - best / 3.0

## The last quarter of an hour, when some players come alive.
func late(p: SimPlayer) -> bool:
	return clock >= 75.0 and p.card.has("clutch")

# --- Tick ---------------------------------------------------------------

func tick() -> void:
	tick_no += 1
	phase_t += DT
	events.clear()
	ball_prev = ball.pos
	for p in players:
		p.prev_pos = p.pos
		p.prev_facing = p.facing
	match phase:
		Phase.PLAY:
			_tick_play()
		Phase.RESTART:
			_tick_restart()
		Phase.GOAL:
			ball.step(DT)
			for p in players:
				_advance(p)
				_steer(p, p.want, p.want_sprint)
			if phase_t > 3.2:
				_kickoff(1 - goals.back().team)
		Phase.HALF_TIME:
			if phase_t > 2.5:
				half = 2
				clock = HALF_MINUTES
				dir = [-1.0, 1.0]
				_kickoff(1)

func _tick_play() -> void:
	clock += DT * HALF_MINUTES / half_seconds
	shot_age += DT
	kick_age += DT
	owner_since += DT
	if tick_no % 6 == 0:
		_read_ball()
	_take_commands()
	for p in players:
		_advance(p)
		p.no_touch = maxf(0.0, p.no_touch - DT)
		p.tackle_wait = maxf(0.0, p.tackle_wait - DT)
		if p.keeper:
			TeamAI.keep_goal(self, p)
		elif not _is_human(p) and (tick_no + p.idx) % 6 == 0:
			TeamAI.think(self, p)
		if not _is_human(p):
			_steer(p, p.want, p.want_sprint)
	if owner != null and not _is_human(owner):
		TeamAI.play_ball(self, owner)
	_separate()
	_tackles()
	if phase != Phase.PLAY:
		return
	if owner != null:
		_dribble()
		stats[owner.team].possession += 1
	else:
		ball.step(DT)
		if bump > 0.0 and ball.pos.y < 0.15 and ball.vel.length() > 3.0:
			ball.vel = ball.vel.rotated(Vector3.UP, rng.randfn(0.0, bump))
		if ball.hit_frame:
			events.append({"type": "post"})
		_contacts()
	if phase == Phase.PLAY:
		_boundaries()
	if phase == Phase.PLAY:
		_check_time()

func _check_time() -> void:
	var limit := HALF_MINUTES * half
	if clock < limit:
		return
	var danger := absf(ball.pos.x) > 25.0 or shot_age < 1.5
	if danger and clock < limit + 3.0:
		return
	events.append({"type": "whistle_long"})
	owner = null
	_set_phase(Phase.HALF_TIME if half == 1 else Phase.FULL_TIME)

func _set_phase(next: Phase) -> void:
	phase = next
	phase_t = 0.0

func _is_human(p: SimPlayer) -> bool:
	return commands[p.team] != null and controlled[p.team] == p

# --- Human control ------------------------------------------------------

func _take_commands() -> void:
	for t in 2:
		var c := commands[t]
		if c == null:
			continue
		_pick_controlled(t)
		var p := controlled[t]
		buffered_t[t] = maxf(0.0, buffered_t[t] - DT)
		if c.act != Command.Act.NONE:
			_human_act(t, p, c)
			c.act = Command.Act.NONE
			p = controlled[t]
		p.close = c.close
		_human_move(p, c)

func _pick_controlled(t: int) -> void:
	if owner != null and owner.team == t:
		controlled[t] = owner
	elif controlled[t] == null:
		controlled[t] = chaser[t] if chaser[t] != null else players[t * 11 + 9]

func _human_act(t: int, p: SimPlayer, c: Command) -> void:
	match c.act:
		Command.Act.SWITCH:
			if owner == null or owner.team != t:
				_switch(t)
		Command.Act.TACKLE:
			_start_tackle(p, false)
		Command.Act.SLIDE:
			_start_tackle(p, true)
		_:
			if owner == p:
				kick(p, c.act, c.move, c.power)
			else:
				var b := Command.new()
				b.act = c.act
				b.move = c.move
				b.power = c.power
				buffered[t] = b
				buffered_t[t] = BUFFER_SECONDS

func _switch(t: int) -> void:
	var best: SimPlayer
	var best_cost := INF
	for p in team(t):
		if p.keeper or p == controlled[t] or p.state == SimPlayer.State.DOWN:
			continue
		var goalside := (p.pos.x - ball.pos.x) * dir[t]
		var cost := p.pos.distance_to(ball.flat()) + maxf(0.0, goalside) * 0.8
		if cost < best_cost:
			best_cost = cost
			best = p
	controlled[t] = best

func _human_move(p: SimPlayer, c: Command) -> void:
	if p.keeper:
		return
	if c.move.length() < 0.15:
		if owner == null and (pass_to == p or chaser[p.team] == p):
			TeamAI.meet_ball(self, p)
			_steer(p, p.want, true)
		else:
			_steer(p, p.pos, false)
		return
	var jockey := c.close and owner != p
	var speed := (4.6 if jockey else p.top_speed(c.sprint, owner == p)) * minf(1.0, c.move.length())
	_drive(p, c.move.normalized() * speed, c.sprint and not jockey)
	if jockey:
		p.facing = rotate_toward(p.facing, (ball.flat() - p.pos).angle(), 12.0 * DT)

# --- Movement -----------------------------------------------------------

func _advance(p: SimPlayer) -> void:
	if p.state == SimPlayer.State.MOVE:
		return
	p.state_t -= DT
	if p.state_t <= 0.0:
		if p.state == SimPlayer.State.SLIDE:
			p.enter(SimPlayer.State.DOWN, 0.45)
		elif p.state == SimPlayer.State.DIVE:
			p.enter(SimPlayer.State.DOWN, 0.5)
		elif p.state == SimPlayer.State.TACKLE and not p.tackle_done:
			p.enter(SimPlayer.State.DOWN, 0.28)
		else:
			p.enter(SimPlayer.State.MOVE, 0.0)

func _steer(p: SimPlayer, target: Vector2, sprinting: bool) -> void:
	var d := target - p.pos
	var dist := d.length()
	if dist < 0.25:
		_drive(p, Vector2.ZERO, false)
		return
	var speed := minf(p.top_speed(sprinting, owner == p), dist * 3.0)
	_drive(p, d / dist * speed, sprinting)

func _drive(p: SimPlayer, wanted: Vector2, sprinting: bool) -> void:
	match p.state:
		SimPlayer.State.DOWN:
			wanted = Vector2.ZERO
		SimPlayer.State.SLIDE, SimPlayer.State.DIVE:
			p.vel = p.state_dir * maxf(0.0, p.state_t / 0.5) if p.state == SimPlayer.State.SLIDE else p.state_dir
			p.pos += p.vel * DT
			return
		SimPlayer.State.TACKLE:
			wanted = p.state_dir
		SimPlayer.State.KICK:
			wanted *= 0.7
	var grip := lerpf(17.0, 25.0, p.a("pace") * 0.5 + p.a("dribbling") * 0.5)
	p.vel = p.vel.move_toward(wanted, grip * DT)
	p.pos += p.vel * DT
	p.pos.x = clampf(p.pos.x, -Pitch.HALF_L - 3.0, Pitch.HALF_L + 3.0)
	p.pos.y = clampf(p.pos.y, -Pitch.HALF_W - 3.0, Pitch.HALF_W + 3.0)
	var speed := p.vel.length()
	var look := p.vel.angle()
	if speed < 1.2:
		look = (ball.flat() - p.pos).angle() if owner != p else p.facing
	if p.state != SimPlayer.State.KICK:
		p.facing = rotate_toward(p.facing, look, 14.0 * DT)
	if sprinting and speed > 5.6:
		var tired := lerpf(0.022, 0.012, p.a("physical")) * 150.0 / half_seconds
		if p.card.has("engine"):
			tired *= 0.5
		if led[p.team]:
			tired *= 0.8
		if late(p):
			tired = 0.0
		p.stamina = maxf(0.0, p.stamina - tired * DT)
		p.tally.run += speed * DT
	else:
		p.stamina = minf(1.0, p.stamina + 0.004 * DT)

func _separate() -> void:
	for i in 22:
		var p := players[i]
		for j in range(i + 1, 22):
			var q := players[j]
			var d := q.pos - p.pos
			var gap := d.length_squared()
			if gap < 0.5 and gap > 0.0001:
				gap = sqrt(gap)
				var share := 0.5 + 0.35 * (p.a("physical") - q.a("physical"))
				var push := d / gap * (0.707 - gap) * 0.5
				p.pos -= push * (1.0 - share)
				q.pos += push * share

# --- Ball and bodies ----------------------------------------------------

func _dribble() -> void:
	var p := owner
	var speed := p.vel.length()
	var lead := 0.5 + speed * lerpf(0.11, 0.065, p.a("dribbling")) * (0.55 if p.close else 1.0)
	lead *= 1.0 + 0.28 * sin(tick_no * 0.2) * minf(1.0, speed / 4.0)
	var target := p.pos + p.dir() * lead
	var spot := ball.flat().lerp(target, 1.0 - exp(-24.0 * DT))
	if p.keeper and owner_since < 5.0 and in_box(p.pos, p.team) and p.hold_t > 0.0:
		ball.pos = Vector3(p.pos.x + p.dir().x * 0.35, 1.1, p.pos.y + p.dir().y * 0.35)
	else:
		ball.pos = Vector3(spot.x, Pitch.BALL_R, spot.y)
	ball.vel = Vector3(p.vel.x, 0, p.vel.y)
	ball.spin = 0.0
	p.tally.carry += speed * DT

func _gain(p: SimPlayer) -> void:
	owner = p
	owner_since = 0.0
	p.hold_t = 0.0
	ball.spin = 0.0
	if commands[p.team] != null:
		controlled[p.team] = p
		var b := buffered[p.team]
		if b != null and buffered_t[p.team] > 0.0:
			buffered[p.team] = null
			kick(p, b.act, commands[p.team].move, b.power)

## Every meeting of a player and the ball goes through here.
func _touch(p: SimPlayer) -> bool:
	if offside.has(p.idx):
		stats[p.team].offsides += 1
		events.append({"type": "whistle", "text": "Offside"})
		_begin_restart(Restart.FREE_KICK, 1 - p.team, p.pos)
		return false
	offside.clear()
	if pass_from != null and pass_from != p:
		if pass_from.team == p.team:
			stats[p.team].completed += 1
			pass_from.tally.pass += 1
			assist_from = pass_from
		else:
			assist_from = null
		pass_from = null
		pass_to = null
	elif last_touch != null and last_touch.team != p.team:
		assist_from = null
	last_touch = p
	return true

func _contacts() -> void:
	var b := ball.flat()
	var speed := ball.vel.length()
	var best: SimPlayer
	var best_d := INF
	for p in players:
		if p.no_touch > 0.0 or p.state == SimPlayer.State.DOWN:
			continue
		if p.keeper and in_box(p.pos, p.team) and last_touch != null and last_touch.team != p.team:
			if _try_save(p):
				return
		var top := 2.45 if not p.keeper else 2.6
		if ball.pos.y > top:
			continue
		var seg := Geometry2D.get_closest_point_to_segment(p.pos, Vector2(ball_prev.x, ball_prev.z), b)
		var d := seg.distance_to(p.pos)
		var reach := 1.05 if p == pass_to else (0.8 if speed < 9.0 else 0.5)
		if ball.pos.y > 1.2:
			reach = 0.75
		if d < reach and d < best_d:
			best_d = d
			best = p
	if best == null:
		return
	if ball.pos.y > 1.25 and (best != pass_to or pressure(best) > 0.45 or ball.pos.y > 2.0):
		if best == pass_to and pressure(best) <= 0.45:
			return ## Unmarked, so wait for it to drop.
		_header(best)
		return
	if not _touch(best):
		return
	var rel := (Vector2(ball.vel.x, ball.vel.z) - best.vel).length()
	var can := 15.0 + 13.0 * best.a("dribbling") + (6.0 if best == pass_to else 0.0) + (8.0 if best.card.has("magnet") else 0.0)
	if rel <= can * rng.randf_range(0.85, 1.15):
		shot_age = 99.0
		_gain(best)
		return
	events.append({"type": "kick", "power": 0.3})
	var out := Vector2(ball.vel.x, ball.vel.z) * rng.randf_range(0.15, 0.4) * (1.7 if shot_age < 2.0 else 1.0)
	out = out.rotated(rng.randf_range(-1.6, 1.6))
	ball.vel = Vector3(out.x, rng.randf_range(0.0, 3.0), out.y)
	best.no_touch = 0.25

func _header(p: SimPlayer) -> void:
	if not _touch(p):
		return
	p.no_touch = 0.4
	p.enter(SimPlayer.State.KICK, 0.3, Vector2.UP) ## a direction here marks a header
	events.append({"type": "kick", "power": 0.4})
	var g := goal_of(1 - p.team)
	var here := p.pos
	if here.distance_to(g) < 13.0:
		var aim := Vector3(g.x, rng.randf_range(0.3, 2.2), rng.randf_range(-3.2, 3.2))
		_count_shot(p, 0.45)
		var tower := p.card.has("tower")
		var v := Ball.launch(ball.pos, aim, lerpf(11.0, 16.0, p.a("physical")) * (1.15 if tower else 1.0))
		ball.vel = v.rotated(Vector3.UP, rng.randfn(0.0, lerpf(0.16, 0.07, p.a("shooting")) * (0.6 if tower else 1.0)))
		return
	var mate := TeamAI.header_mate(self, p)
	if mate != null and here.distance_to(goal_of(p.team)) > 22.0:
		var to := mate.pos + mate.vel * 0.5
		_mark_pass(p, mate, to)
		ball.vel = Ball.launch(ball.pos, Vector3(to.x, 0.3, to.y), 9.0)
		return
	var away := (here - goal_of(p.team)).normalized().rotated(rng.randf_range(-0.5, 0.5))
	ball.vel = Vector3(away.x * 12.0, 6.0, away.y * 12.0)

func _try_save(k: SimPlayer) -> bool:
	var b := ball.flat()
	var speed := ball.vel.length()
	var seg := Geometry2D.get_closest_point_to_segment(k.pos, Vector2(ball_prev.x, ball_prev.z), b)
	var off := seg - k.pos
	var reach := 0.85
	var stretch := 0.0 ## 0 straight at the keeper, 1 at full length
	if k.state == SimPlayer.State.DIVE:
		var side := k.state_dir.normalized()
		var along := clampf(off.dot(side), 0.0, 1.25)
		off -= side * along
		stretch = along / 1.25
		reach = 0.55
	if off.length() > reach or ball.pos.y > 2.55:
		return false
	var hard := clampf((speed - 12.0) / 22.0, 0.0, 1.0)
	var miss := lerpf(0.10, 0.02, k.a("keeping")) + hard * (0.04 + 0.42 * stretch)
	if rng.randf() < miss * (0.75 if k.card.has("hands") else 1.0):
		k.no_touch = 0.5
		events.append({"type": "kick", "power": 0.3})
		ball.vel *= 0.75
		last_touch = k
		return true
	var was_shot := shot_age < 3.0
	if not _touch(k):
		return true
	if was_shot:
		stats[k.team].saves += 1
		stats[1 - k.team].on_target += 1
		k.tally.save += 1
		events.append({"type": "save"})
	shot_age = 99.0
	if speed < lerpf(15.0, 24.0, k.a("keeping")) * rng.randf_range(0.8, 1.2):
		_gain(k)
		k.hold_t = 1.4
		if k.state == SimPlayer.State.DIVE:
			k.vel = Vector2.ZERO
		return true
	k.no_touch = 0.5
	var side := signf(seg.y - k.pos.y)
	if side == 0.0:
		side = signf(ball.vel.z) if ball.vel.z != 0.0 else 1.0
	ball.vel = Vector3(dir[k.team] * rng.randf_range(-10.0, 5.0), rng.randf_range(1.0, 4.0), side * rng.randf_range(6.0, 11.0))
	return true

# --- Kicking ------------------------------------------------------------

## Play the ball. `aim` is a world direction, `power` runs 0 to 1.
func kick(p: SimPlayer, act: Command.Act, aim: Vector2, power: float) -> void:
	if aim.length() < 0.15:
		aim = p.dir()
	aim = aim.normalized()
	match act:
		Command.Act.SHOOT:
			var side := clampf(aim.y * 1.5, -1.0, 1.0)
			var at := Vector3(goal_of(1 - p.team).x, lerpf(0.3, 2.9, power * power), side * 3.3)
			shoot(p, at, power, p.close)
		Command.Act.PASS, Command.Act.THROUGH, Command.Act.LOB:
			var mate := _receiver(p, aim, power, act)
			if mate == null:
				var free := p.pos + aim * lerpf(8.0, 34.0, power)
				play_to(p, null, free, act == Command.Act.LOB)
				return
			var lead := 0.45
			var to := mate.pos + mate.vel * lead
			if act == Command.Act.THROUGH:
				to = mate.pos + mate.vel * 0.6 + Vector2(dir[p.team], aim.y * 0.35) * lerpf(6.0, 14.0, power)
			play_to(p, mate, to, act == Command.Act.LOB)

func _receiver(p: SimPlayer, aim: Vector2, power: float, act: Command.Act) -> SimPlayer:
	var wanted := lerpf(7.0, 38.0, power) if power > 0.12 else 12.0
	if act == Command.Act.LOB:
		wanted = maxf(wanted, 22.0)
	var best: SimPlayer
	var best_cost := 1.35
	for q in team(p.team):
		if q == p or q.keeper and act != Command.Act.PASS:
			continue
		var d := q.pos - p.pos
		var off := absf(aim.angle_to(d))
		if off > 0.85:
			continue
		var cost := off * 1.5 + absf(d.length() - wanted) / 45.0
		if cost < best_cost:
			best_cost = cost
			best = q
	return best

func _mark_pass(p: SimPlayer, mate: SimPlayer, to: Vector2) -> void:
	stats[p.team].passes += 1
	pass_from = p
	pass_to = mate
	pass_target = to
	_flag_offside(p)
	if commands[p.team] != null and mate != null and not mate.keeper:
		controlled[p.team] = mate

func _release(p: SimPlayer, power: float) -> void:
	owner = null
	p.no_touch = 0.4
	p.hold_t = 0.0
	last_touch = p
	kick_age = 0.0
	p.enter(SimPlayer.State.KICK, 0.22)
	events.append({"type": "kick", "power": power, "player": p})
	if phase == Phase.RESTART:
		_set_phase(Phase.PLAY)
	path.clear()

func play_to(p: SimPlayer, mate: SimPlayer, to: Vector2, lofted: bool) -> void:
	to.x = clampf(to.x, -Pitch.HALF_L + 1.0, Pitch.HALF_L - 1.0)
	to.y = clampf(to.y, -Pitch.HALF_W + 1.0, Pitch.HALF_W - 1.0)
	var from := ball.pos
	var thrown := phase == Phase.RESTART and restart == Restart.THROW_IN
	_mark_pass(p, mate, to)
	if phase == Phase.RESTART and restart in [Restart.THROW_IN, Restart.GOAL_KICK, Restart.CORNER]:
		offside.clear()
	var d := to - Vector2(from.x, from.z)
	var dist := maxf(d.length(), 1.0)
	p.facing = d.angle()
	var wobble := lerpf(0.075, 0.018, p.a("passing")) * (1.0 + pressure(p) * (0.0 if p.card.has("vision") else 1.0))
	if thrown:
		from.y = 2.0
		ball.pos.y = 2.0
		ball.vel = Ball.launch(from, Vector3(to.x, 0.4, to.y), clampf(dist * 0.9, 6.0, 13.0))
	elif lofted:
		var high := clampf(dist * 0.55 + 4.0, 11.0, 24.0)
		ball.vel = Ball.launch(from, Vector3(to.x, 0.9, to.y), high)
	else:
		var v := minf(ball.roll_speed(dist, 6.5), 27.0) * (1.0 + rng.randfn(0.0, wobble * 0.7))
		ball.vel = Vector3(d.x / dist * v, 0.0, d.y / dist * v)
	ball.vel = ball.vel.rotated(Vector3.UP, rng.randfn(0.0, wobble))
	_release(p, clampf(dist / 40.0, 0.2, 0.8))

func shoot(p: SimPlayer, at: Vector3, power: float, placed: bool) -> void:
	var from := ball.flat()
	p.facing = (Vector2(at.x, at.z) - from).angle()
	_count_shot(p, 1.0)
	var speed := lerpf(17.0, lerpf(26.0, 33.0, p.a("shooting")), power)
	var wobble := lerpf(0.115, 0.04, p.a("shooting")) * (1.0 + pressure(p) * 0.8) * lerpf(0.8, 1.3, power)
	var far := from.distance_to(goal_of(1 - p.team)) > 17.0
	if p.card.has("finisher") and not far:
		wobble *= 0.65
	if p.card.has("long_shot") and far:
		speed *= 1.08
		wobble *= 0.7
	if late(p):
		wobble *= 0.7
	if placed:
		speed *= 0.82
		wobble *= 0.75
	at.y *= 1.0 + rng.randfn(0.0, wobble * 4.0)
	ball.vel = Ball.launch(ball.pos, at, speed).rotated(Vector3.UP, rng.randfn(0.0, wobble))
	if placed:
		## Start the ball wide of the target and let the curl bring it back.
		var bend := 0.3 * signf(at.z if at.z != 0.0 else 1.0) * signf(ball.vel.x)
		var flight := from.distance_to(Vector2(at.x, at.z)) / speed
		ball.spin = bend
		ball.vel = ball.vel.rotated(Vector3.UP, bend * flight * 0.5)
	_flag_offside(p)
	_release(p, 1.0)

func _count_shot(p: SimPlayer, quality: float) -> void:
	stats[p.team].shots += 1
	stats[p.team].xg += xg(p.pos, p.team) * quality
	p.tally.shot += 1
	shot_by = p
	shot_age = 0.0
	keeper(1 - p.team).react_t = 0.0

func offside_line(attacking: int) -> float:
	var deepest := -INF
	var second := -INF
	for q in team(1 - attacking):
		var x := q.pos.x * dir[attacking]
		if x > deepest:
			second = deepest
			deepest = x
		elif x > second:
			second = x
	return maxf(maxf(second, ball.pos.x * dir[attacking]), 0.0)

func _flag_offside(p: SimPlayer) -> void:
	offside.clear()
	var line := offside_line(p.team)
	for q in team(p.team):
		if q != p and q.pos.x * dir[p.team] > line + 0.25:
			offside[q.idx] = true

# --- Tackling -----------------------------------------------------------

func _start_tackle(p: SimPlayer, slide: bool) -> void:
	if p.state != SimPlayer.State.MOVE or p.tackle_wait > 0.0 or p.keeper or owner == p:
		return
	var to := ball.flat() + Vector2(ball.vel.x, ball.vel.z) * 0.12 - p.pos
	var toward := to.normalized() if to.length() < 5.0 else p.dir()
	p.tackle_done = false
	p.tackle_wait = 0.9
	p.facing = toward.angle()
	if slide:
		p.enter(SimPlayer.State.SLIDE, 0.5, toward * 10.5)
	else:
		p.enter(SimPlayer.State.TACKLE, 0.22, toward * 6.5)

func _tackles() -> void:
	for p in players:
		var slide := p.state == SimPlayer.State.SLIDE
		if p.tackle_done or not (slide or p.state == SimPlayer.State.TACKLE):
			continue
		var victim := owner
		if victim == null or victim.team == p.team or (victim.keeper and victim.hold_t > 0.0):
			continue
		var to_ball := p.pos.distance_to(ball.flat())
		var to_man := p.pos.distance_to(victim.pos)
		if to_ball < (1.25 if slide else 1.1):
			p.tackle_done = true
			var skill := 0.52 + 0.5 * (p.a("defending") - victim.a("dribbling")) + 0.1 * (p.a("physical") - victim.a("physical"))
			var behind := (p.pos - victim.pos).normalized().dot(victim.dir()) < -0.4
			if behind:
				skill -= 0.22
			if victim.close:
				skill -= 0.08
			if slide:
				skill += 0.12
			if p.card.has("wall"):
				skill += 0.08
			if victim.card.has("dancer"):
				skill -= 0.10
			if rng.randf() < skill:
				_win_ball(p, victim, slide)
			elif rng.randf() < ((0.4 if slide else 0.07) + (0.15 if behind else 0.0)) * (0.5 if p.card.has("wall") else 1.0):
				_foul(p, victim, slide)
				return
		elif slide and to_man < 0.75:
			p.tackle_done = true
			_foul(p, victim, true)
			return

func _win_ball(p: SimPlayer, victim: SimPlayer, slide: bool) -> void:
	stats[p.team].tackles += 1
	p.tally.tackle += 1
	victim.no_touch = 0.55
	victim.enter(SimPlayer.State.DOWN, 0.4)
	events.append({"type": "tackle"})
	owner = null
	if not _touch(p):
		return
	if slide:
		var out := p.dir().rotated(rng.randf_range(-0.7, 0.7)) * rng.randf_range(4.0, 8.0)
		ball.vel = Vector3(out.x, 0.5, out.y)
		p.no_touch = 0.3
	else:
		p.enter(SimPlayer.State.MOVE, 0.0)
		_gain(p)

func _foul(p: SimPlayer, victim: SimPlayer, slide: bool) -> void:
	stats[p.team].fouls += 1
	victim.enter(SimPlayer.State.DOWN, 1.0)
	var text := "Foul"
	if slide and not p.booked and rng.randf() < 0.45:
		p.booked = true
		stats[p.team].yellows += 1
		text = "Yellow card, " + p.card.name
	events.append({"type": "whistle", "text": text})
	if in_box(victim.pos, p.team):
		events.append({"type": "whistle", "text": "Penalty"})
		_begin_restart(Restart.PENALTY, victim.team, Vector2(-dir[p.team] * (Pitch.HALF_L - Pitch.SPOT), 0))
	else:
		_begin_restart(Restart.FREE_KICK, victim.team, victim.pos)

# --- Rules and restarts -------------------------------------------------

func _boundaries() -> void:
	var b := ball.pos
	if absf(b.x) > Pitch.HALF_L + Pitch.BALL_R:
		var f := (signf(b.x) * Pitch.HALF_L - ball_prev.x) / (b.x - ball_prev.x) if absf(ball_prev.x) < Pitch.HALF_L else 0.0
		var cross := ball_prev.lerp(b, f)
		var defending := 0 if signf(b.x) == -dir[0] else 1
		if absf(cross.z) < Pitch.GOAL_HALF and cross.y < Pitch.GOAL_H:
			_goal(1 - defending)
		elif last_touch != null and last_touch.team == defending:
			stats[1 - defending].corners += 1
			_begin_restart(Restart.CORNER, 1 - defending, Vector2(signf(b.x) * (Pitch.HALF_L - 0.3), signf(cross.z) * (Pitch.HALF_W - 0.3)))
		else:
			_begin_restart(Restart.GOAL_KICK, defending, Vector2(signf(b.x) * (Pitch.HALF_L - 5.5), signf(cross.z) * 5.0))
	elif absf(b.z) > Pitch.HALF_W + Pitch.BALL_R:
		var to := 1 - last_touch.team if last_touch != null else 0
		_begin_restart(Restart.THROW_IN, to, Vector2(clampf(b.x, -51.0, 51.0), signf(b.z) * Pitch.HALF_W))

func _goal(t: int) -> void:
	score[t] += 1
	stats[t].on_target += 1
	var scorer := last_touch
	var own := scorer.team != t
	if own and shot_by != null and shot_by.team == t and shot_age < 3.0:
		scorer = shot_by
		own = false
	if own and shot_by == null:
		shot_by = scorer
	var helper: SimPlayer = assist_from if not own and assist_from != scorer else null
	if not own:
		scorer.tally.goal += 1
	if helper != null:
		helper.tally.assist += 1
	goals.append({"team": t, "half": half, "minute": int(clock) + 1, "scorer": scorer.card.name, "scorer_id": scorer.card.id, "own": own,
		"assist": helper.card.name if helper != null else ""})
	events.append({"type": "goal", "team": t, "scorer": scorer})
	owner = null
	offside.clear()
	_set_phase(Phase.GOAL)
	var corner := Vector2(signf(ball.pos.x) * 46.0, signf(scorer.pos.y + 0.01) * 29.0)
	for p in players:
		if p.team == t and not p.keeper:
			p.want = corner + Vector2.from_angle(p.idx * 2.4) * (0.0 if p == scorer else 2.5)
			p.want_sprint = p == scorer
		else:
			p.want = p.pos + (Vector2.ZERO - p.pos).limit_length(6.0)
			p.want_sprint = false

func _kickoff(t: int) -> void:
	for p in players:
		var s: Array = TeamSheet.FORMATION[p.slot]
		var x := -49.0 if p.keeper else lerpf(-36.0, -1.5, s[1])
		p.pos = Vector2(x * dir[p.team], s[2] * 26.0 * dir[p.team])
		if p.team != t and p.pos.length() < Pitch.CIRCLE + 0.5:
			p.pos = Vector2(-dir[p.team] * (Pitch.CIRCLE + 0.5), p.pos.y)
		p.vel = Vector2.ZERO
		p.facing = 0.0 if dir[p.team] > 0.0 else PI
		p.prev_pos = p.pos
		p.prev_facing = p.facing
		p.want = p.pos
		p.enter(SimPlayer.State.MOVE, 0.0)
	_begin_restart(Restart.KICKOFF, t, Vector2.ZERO)
	taker.pos = Vector2(-dir[t] * 0.6, 0)
	taker.prev_pos = taker.pos
	ball_prev = ball.pos
	events.append({"type": "kickoff"})

func _begin_restart(kind: Restart, t: int, at: Vector2) -> void:
	restart = kind
	restart_team = t
	restart_pos = at
	owner = null
	pass_from = null
	pass_to = null
	offside.clear()
	shot_age = 99.0
	buffered = [null, null]
	ball.pos = Vector3(at.x, Pitch.BALL_R, at.y)
	ball.vel = Vector3.ZERO
	ball.spin = 0.0
	taker = _pick_taker(kind, t, at)
	if commands[t] != null:
		controlled[t] = taker
	for p in players:
		p.no_touch = 0.0
	_set_phase(Phase.RESTART)
	events.append({"type": "restart", "kind": kind})

func _pick_taker(kind: Restart, t: int, at: Vector2) -> SimPlayer:
	if kind == Restart.GOAL_KICK:
		return keeper(t)
	if kind == Restart.KICKOFF:
		return players[t * 11 + 9]
	var best: SimPlayer
	var best_cost := INF
	for p in team(t):
		if p.keeper:
			continue
		var cost := p.pos.distance_to(at)
		if kind == Restart.PENALTY:
			cost = -p.a("shooting")
		elif kind == Restart.CORNER:
			cost -= p.a("passing") * 30.0
		if cost < best_cost:
			best_cost = cost
			best = p
	return best

func taker_ready() -> bool:
	return phase == Phase.RESTART and taker.pos.distance_to(_taker_spot()) < 0.4 and phase_t > 0.7

func _taker_spot() -> Vector2:
	var back := Vector2(-dir[restart_team], 0) * 0.6
	if restart in [Restart.THROW_IN, Restart.CORNER]:
		back = restart_pos.normalized() * 0.6
	return restart_pos + back

func _tick_restart() -> void:
	if phase_t > 5.0 and not taker_ready():
		taker.pos = _taker_spot()
	for p in players:
		_advance(p)
		if p == taker:
			p.want = _taker_spot()
			p.want_sprint = p.pos.distance_to(p.want) > 6.0
		elif (tick_no + p.idx) % 6 == 0:
			TeamAI.set_piece(self, p)
		_steer(p, p.want, p.want_sprint)
	_separate()
	if not taker_ready():
		return
	taker.vel = Vector2.ZERO
	var c := commands[restart_team]
	if c == null:
		if phase_t > (1.4 if restart == Restart.KICKOFF else 2.2):
			TeamAI.take_restart(self, taker)
		return
	if c.move.length() > 0.15:
		taker.facing = rotate_toward(taker.facing, c.move.angle(), 8.0 * DT)
	if c.act in [Command.Act.PASS, Command.Act.THROUGH, Command.Act.LOB, Command.Act.SHOOT]:
		var act := c.act
		if act == Command.Act.SHOOT and not restart in [Restart.FREE_KICK, Restart.PENALTY]:
			act = Command.Act.LOB
		if restart == Restart.PENALTY:
			act = Command.Act.SHOOT
		kick(taker, act, c.move, c.power)
	c.act = Command.Act.NONE
	if phase_t > 15.0 and phase == Phase.RESTART:
		TeamAI.take_restart(self, taker)

# --- Reading the game ---------------------------------------------------

## Work out where the ball is going and who gets there first.
func _read_ball() -> void:
	path.clear()
	if owner == null:
		var ghost := Ball.new()
		ghost.pos = ball.pos
		ghost.vel = ball.vel
		ghost.spin = ball.spin
		ghost.roll = ball.roll
		for i in 30:
			path.append(ghost.pos)
			for j in 3:
				ghost.step(PATH_DT / 3.0)
	for t in 2:
		var first: SimPlayer
		var second: SimPlayer
		for p in team(t):
			p.reach_t = _time_to_ball(p)
			if p.keeper or p.state == SimPlayer.State.DOWN and p.state_t > 0.4:
				continue
			if first == null or p.reach_t < first.reach_t:
				second = first
				first = p
			elif second == null or p.reach_t < second.reach_t:
				second = p
		chaser[t] = first
		cover[t] = second

func _time_to_ball(p: SimPlayer) -> float:
	var speed := p.top_speed(true, false)
	if owner != null:
		var goalside := maxf(0.0, (p.pos.x - ball.pos.x) * dir[p.team])
		return (p.pos.distance_to(ball.flat()) + goalside * 0.6) / speed
	for i in path.size():
		var at := path[i]
		if at.y < 1.9 and p.pos.distance_to(Vector2(at.x, at.z)) - 0.7 <= speed * i * PATH_DT:
			return i * PATH_DT
	return 3.0 + p.pos.distance_to(Vector2(path.back().x, path.back().z)) / speed

func meeting_point(p: SimPlayer) -> Vector2:
	if path.is_empty():
		return ball.flat()
	var at := path[mini(int(p.reach_t / PATH_DT), path.size() - 1)]
	return Vector2(at.x, at.z)
