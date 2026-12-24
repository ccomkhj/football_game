class_name TeamAI
extends RefCounted
## Decisions for every player no human controls. Both teams use the same code and the same knowledge.

## Nobody can react to an opponent's kick sooner than this.
const REACTION := 0.28

# --- Off the ball -------------------------------------------------------

static func think(m: MatchSim, p: SimPlayer) -> void:
	var t := p.team
	p.close = false
	if m.owner == p:
		return
	if m.kick_age < REACTION and m.last_touch.team != t:
		return
	p.run_t = maxf(0.0, p.run_t - 0.1)
	if m.owner == null:
		if m.chaser[t] == p or m.pass_to == p:
			meet_ball(m, p)
			return
	elif m.owner.team != t:
		if m.chaser[t] == p:
			_press(m, p)
			return
		if m.cover[t] == p:
			_cover(m, p)
			return
	var ours := _ours(m, t)
	var spot := slot_position(m, p, ours)
	if ours:
		spot = _attack_spot(m, p, spot)
	else:
		spot = _mark_spot(m, p, spot)
	p.want = spot
	p.want_sprint = p.run_t > 0.0 or p.pos.distance_to(spot) > 9.0

static func _ours(m: MatchSim, t: int) -> bool:
	if m.owner != null:
		return m.owner.team == t
	return m.last_touch != null and m.last_touch.team == t

static func meet_ball(m: MatchSim, p: SimPlayer) -> void:
	p.want = m.meeting_point(p)
	p.want_sprint = true

## Where the formation wants this player, given the ball.
static func slot_position(m: MatchSim, p: SimPlayer, ours: bool) -> Vector2:
	var s: Array = TeamSheet.FORMATION[p.slot]
	var d := m.dir[p.team]
	var bx := m.ball.pos.x * d
	var bz := m.ball.pos.z * d
	var back: float
	var front: float
	var width: float
	if ours:
		back = clampf(bx - 24.0, -36.0, 8.0)
		front = clampf(bx + 22.0, 2.0, 46.0)
		width = 29.0
	else:
		back = clampf(bx * 0.72 - 17.0, -44.0, -3.0)
		front = back + 31.0
		width = 20.0
	var z: float = s[2] * width + bz * (0.18 if ours else 0.38)
	return Vector2(lerpf(back, front, s[1]) * d, clampf(z, -32.0, 32.0) * d)

static func _attack_spot(m: MatchSim, p: SimPlayer, spot: Vector2) -> Vector2:
	var d := m.dir[p.team]
	var line := m.offside_line(p.team)
	var role := p.card.role
	if role != "DF" and m.owner != null and p.run_t <= 0.0:
		var near_line := p.pos.x * d > line - 9.0
		var chance := 0.14 if role == "FW" else 0.05
		if near_line and m.owner.pos.distance_to(p.pos) < 34.0 and m.rng.randf() < chance:
			p.run_t = 2.0
	if p.run_t > 0.0:
		var inward := -signf(p.pos.y) * minf(5.0, absf(p.pos.y) * 0.3)
		return Vector2(minf(line + (0.0 if m.owner != null else 14.0), 49.0) * d, p.pos.y + inward)
	## Look for the free space near the slot.
	var best := spot
	var best_score := -INF
	for i in 6:
		var at := spot if i == 0 else spot + Vector2.from_angle(i * TAU / 5.0) * 5.0
		if absf(at.y) > 32.5:
			continue
		var space := 12.0
		for q in m.team(1 - p.team):
			space = minf(space, q.pos.distance_to(at))
		var score := space - at.distance_to(spot) * 0.35 - at.distance_to(p.pos) * 0.12
		if score > best_score:
			best_score = score
			best = at
	best.x = minf(best.x * d, line - 0.6) * d
	return best

static func _mark_spot(m: MatchSim, p: SimPlayer, spot: Vector2) -> Vector2:
	var own := m.goal_of(p.team)
	var best: SimPlayer
	var best_d := 9.0 if p.card.role == "DF" else 7.0
	for q in m.team(1 - p.team):
		if q == m.owner or q.keeper:
			continue
		var gap := q.pos.distance_to(spot)
		if gap < best_d:
			best_d = gap
			best = q
	if best == null:
		return spot
	var danger := clampf(1.0 - best.pos.distance_to(own) / 55.0, 0.0, 1.0)
	var goalside := best.pos + (own - best.pos).normalized() * 1.6 + best.vel * 0.25
	return spot.lerp(goalside, 0.35 + 0.6 * danger)

static func _press(m: MatchSim, p: SimPlayer) -> void:
	var foe := m.owner
	var own := m.goal_of(p.team)
	var gap := p.pos.distance_to(foe.pos)
	var ahead := foe.pos + foe.vel * clampf(gap / 9.0, 0.0, 0.7)
	p.want = ahead + (own - ahead).normalized() * (1.1 if gap > 2.2 else 0.5)
	p.want_sprint = gap > 3.0 or foe.vel.length() > 5.0
	if foe.keeper and foe.hold_t > 0.0:
		p.want = p.pos
		return
	var to_ball := p.pos.distance_to(m.ball.flat())
	if to_ball < 1.7 and m.rng.randf() < lerpf(0.16, 0.34, p.a("defending")):
		m._start_tackle(p, false)
	elif to_ball > 1.6 and to_ball < 2.6 and foe.vel.length() > 5.5 and m.rng.randf() < 0.05:
		m._start_tackle(p, true)

static func _cover(m: MatchSim, p: SimPlayer) -> void:
	var own := m.goal_of(p.team)
	var foe := m.owner.pos
	p.want = foe + (own - foe).normalized() * clampf(foe.distance_to(own) * 0.3, 2.5, 8.0)
	p.want_sprint = p.pos.distance_to(p.want) > 5.0

# --- On the ball --------------------------------------------------------

static func play_ball(m: MatchSim, p: SimPlayer) -> void:
	if p.keeper:
		p.hold_t -= MatchSim.DT
		if p.hold_t > 0.0:
			p.want = p.pos
			return
	if (m.tick_no + p.idx) % 8 != 0 or p.state == SimPlayer.State.DOWN:
		return
	var goal := m.goal_of(1 - p.team)
	var here := position_value(m, p.pos, p.team)
	var press := m.pressure(p)

	var shot := shot_value(m, p)
	var carry := _best_carry(m, p)
	var carry_value: float = carry.value
	var best := _best_pass(m, p)
	var pass_value: float = best.value + m.rng.randfn(0.0, 0.012)
	var settle := clampf(m.owner_since / 1.4, 0.25, 1.0)

	if shot > 0.03 and shot > maxf(carry_value, pass_value) * 0.3:
		_shoot(m, p, goal)
		return
	if best.mate != null and (pass_value * settle > carry_value or press > 0.62 and pass_value > here * 0.7):
		m.play_to(p, best.mate, best.at, best.lofted)
		return
	if press > 0.6 and p.pos.distance_to(m.goal_of(p.team)) < 24.0:
		var up := p.pos + Vector2(m.dir[p.team] * 36.0, signf(p.pos.y + 0.01) * 10.0)
		m.play_to(p, null, up, true)
		return
	if p.keeper:
		if m.owner_since > 3.0:
			m.play_to(p, m.players[p.team * 11 + 9], m.players[p.team * 11 + 9].pos, true)
		p.want = p.pos
		return
	p.close = press > 0.35
	p.want = p.pos + carry.dir * 5.0
	p.want_sprint = press < 0.25 and carry.space > 4.5

## How good it is to have the ball here: progress up the pitch plus the chance to score.
static func position_value(m: MatchSim, at: Vector2, t: int) -> float:
	var up := clampf((at.x * m.dir[t] + Pitch.HALF_L) / 105.0, 0.0, 1.0)
	return 0.004 + 0.16 * pow(up, 2.6) + 0.6 * m.xg(at, t)

static func shot_value(m: MatchSim, p: SimPlayer) -> float:
	var goal := m.goal_of(1 - p.team)
	if p.pos.distance_to(goal) > 30.0:
		return 0.0
	var v := m.xg(p.pos, p.team) * lerpf(0.7, 1.35, p.a("shooting")) * (1.0 - 0.35 * m.pressure(p))
	for q in m.team(1 - p.team):
		if q.keeper:
			continue
		var near := Geometry2D.get_closest_point_to_segment(q.pos, p.pos, goal)
		if near.distance_to(q.pos) < 0.7:
			v *= 0.6
	return v

static func _best_carry(m: MatchSim, p: SimPlayer) -> Dictionary:
	var best := {"value": -1.0, "dir": Vector2(m.dir[p.team], 0), "space": 0.0}
	for i in 9:
		var way := Vector2(m.dir[p.team], 0).rotated((i - 4) * 0.42)
		var at := p.pos + way * 5.0
		if absf(at.x) > 51.5 or absf(at.y) > 33.0:
			continue
		var space := 12.0
		for q in m.team(1 - p.team):
			var near := Geometry2D.get_closest_point_to_segment(q.pos + q.vel * 0.2, p.pos + way * 0.8, at)
			space = minf(space, near.distance_to(q.pos))
		var keep := clampf(0.5 + space * 0.17, 0.0, 0.98) * lerpf(0.88, 1.0, p.a("dribbling"))
		var turn := absf(way.angle_to(p.dir())) * 0.02
		var v := position_value(m, at, p.team) * (keep - turn)
		if v > best.value:
			best = {"value": v, "dir": way, "space": space}
	return best

static func _best_pass(m: MatchSim, p: SimPlayer) -> Dictionary:
	var best := {"value": -1.0, "mate": null, "at": Vector2.ZERO, "lofted": false}
	var line := m.offside_line(p.team)
	for q in m.team(p.team):
		if q == p:
			continue
		var gap := q.pos.distance_to(p.pos)
		if gap < 4.0 or gap > 48.0:
			continue
		if q.pos.x * m.dir[p.team] > line + 0.1 + m.rng.randf_range(-0.3, 0.7):
			continue
		var running := q.run_t > 0.0
		var spots: Array[Vector2] = [q.pos + q.vel * 0.45]
		if running:
			spots.append(q.pos + Vector2(m.dir[p.team] * 10.0, q.vel.y * 0.6))
		for at in spots:
			if absf(at.x) > 50.0 or absf(at.y) > 32.5:
				continue
			for lofted: bool in [false, true]:
				if lofted and gap < 18.0:
					continue
				var safe := _pass_safety(m, p, q, at, lofted)
				var v := position_value(m, at, p.team) * safe - 0.03 * (1.0 - safe)
				if q.keeper:
					v *= 0.5
				if (at.x - p.pos.x) * m.dir[p.team] < 3.0:
					v *= 0.86
				if v > best.value:
					best = {"value": v, "mate": q, "at": at, "lofted": lofted}
	return best

static func _pass_safety(m: MatchSim, p: SimPlayer, q: SimPlayer, at: Vector2, lofted: bool) -> float:
	var from := p.pos
	var dist := maxf(from.distance_to(at), 1.0)
	var speed := 13.0 if lofted else 14.0
	var safe := lerpf(0.9, 0.99, p.a("passing")) - dist * lerpf(0.006, 0.002, p.a("passing"))
	if lofted:
		safe -= 0.5
	var mate_t := q.pos.distance_to(at) / 7.5
	for foe in m.team(1 - p.team):
		var near := Geometry2D.get_closest_point_to_segment(foe.pos, from, at)
		if lofted and near.distance_to(at) > 7.0:
			continue
		var ball_t := near.distance_to(from) / speed
		var foe_t := maxf(0.0, foe.pos.distance_to(near) - 0.8) / 7.0 + REACTION
		if near.distance_to(at) < 1.0:
			ball_t = maxf(ball_t, mate_t)
		var margin := foe_t - ball_t
		safe *= clampf(0.72 + margin * 0.75, 0.08, 1.0)
	return clampf(safe, 0.0, 1.0)

static func _shoot(m: MatchSim, p: SimPlayer, goal: Vector2) -> void:
	var k := m.keeper(1 - p.team)
	var side := -signf(k.pos.y - p.pos.y * 0.1 + m.rng.randf_range(-0.6, 0.6))
	var dist := p.pos.distance_to(goal)
	var placed := dist < 18.0 and m.rng.randf() < 0.45
	var at := Vector3(goal.x, m.rng.randf_range(0.2, 1.9), side * m.rng.randf_range(2.2, 3.3))
	m.shoot(p, at, clampf(0.45 + dist / 45.0, 0.4, 1.0), placed)

static func header_mate(m: MatchSim, p: SimPlayer) -> SimPlayer:
	var best: SimPlayer
	var best_d := 16.0
	for q in m.team(p.team):
		var d := q.pos.distance_to(p.pos)
		if q != p and d > 3.0 and d < best_d and m.pressure(q) < 0.4:
			best_d = d
			best = q
	return best

# --- Goalkeeper ---------------------------------------------------------

static func keep_goal(m: MatchSim, k: SimPlayer) -> void:
	if m.owner == k or k.state == SimPlayer.State.DIVE or k.state == SimPlayer.State.DOWN:
		return
	var own := m.goal_of(k.team)
	var out := m.dir[k.team]
	var b := m.ball.flat()
	var coming := m.ball.vel.x * -out
	if m.owner == null and coming > 7.0 and m.shot_age < 3.0:
		k.react_t += MatchSim.DT
		if k.react_t < lerpf(0.34, 0.19, k.a("keeping")):
			k.want = k.pos
			return
		var gap_x := maxf(0.0, (k.pos.x - b.x) * -out)
		var t := (exp(Ball.DRAG * gap_x) - 1.0) / (Ball.DRAG * coming)
		var z := b.y + m.ball.vel.z * t
		var y := m.ball.pos.y + m.ball.vel.y * t - 4.9 * t * t
		if t < 1.8 and absf(z) < Pitch.GOAL_HALF + 1.0 and y < 3.2:
			var need := z - k.pos.y
			## Move across while there is time. Dive only at the last moment.
			if absf(need) > 0.75 and t < 0.36:
				var pace := clampf((absf(need) - 0.8) / maxf(t, 0.08), 1.5, lerpf(3.8, 6.2, k.a("keeping")))
				k.enter(SimPlayer.State.DIVE, 0.5, Vector2(0, signf(need) * pace))
				return
			k.want = Vector2(k.pos.x, z)
			k.want_sprint = true
			return
	if m.owner == null and m.in_box(m.meeting_point(k), k.team):
		var foe := m.chaser[1 - k.team]
		if foe != null and k.reach_t < foe.reach_t - 0.1 and m.path.size() > 0:
			meet_ball(m, k)
			return
	## Narrow the angle. Come out when an attacker is through on goal.
	var gap := b.distance_to(own)
	var step := clampf(gap * 0.13, 1.0, 5.0)
	if m.owner != null and m.owner.team != k.team and gap < 20.0:
		var free := true
		for q in m.team(k.team):
			if q != k and q.pos.distance_to(own) < gap - 0.5 and q.pos.distance_to(b) < 6.0:
				free = false
		if free:
			step = clampf(gap * 0.45, 2.0, 7.0)
	k.want = own + (b - own).normalized() * step
	k.want_sprint = k.pos.distance_to(k.want) > 3.0

# --- Dead balls ---------------------------------------------------------

static func set_piece(m: MatchSim, p: SimPlayer) -> void:
	var ours := p.team == m.restart_team
	var d := m.dir[p.team]
	if m.restart == MatchSim.Restart.KICKOFF:
		return
	p.want_sprint = false
	if p.keeper:
		p.want = m.goal_of(p.team) + Vector2(d * 0.6, 0)
		return
	if m.restart == MatchSim.Restart.PENALTY:
		var s: Array = TeamSheet.FORMATION[p.slot]
		p.want = Vector2(signf(m.restart_pos.x) * (32.0 + (1.5 if ours else 0.0)), s[2] * 17.0 + p.slot * 0.5 - 2.5 + p.team)
		return
	if m.restart == MatchSim.Restart.CORNER:
		var end := signf(m.restart_pos.x)
		if ours and p.card.role == "DF" and absf(TeamSheet.FORMATION[p.slot][2]) > 0.5:
			p.want = Vector2(end * 8.0, TeamSheet.FORMATION[p.slot][2] * 14.0)
			return
		if not ours and p.slot == 9:
			p.want = Vector2(end * 12.0, 0)
			return
		var row := (p.slot % 3) * 3.0
		p.want = Vector2(end * (46.5 - row + (0.0 if ours else 1.2)), (p.slot - 5.5) * 1.9)
		return
	var spot := slot_position(m, p, ours)
	if ours:
		spot.x = minf(spot.x * d, maxf(m.offside_line(p.team) - 0.6, 0.0)) * d
	else:
		spot = _mark_spot(m, p, spot)
		var room := 2.5 if m.restart == MatchSim.Restart.THROW_IN else Pitch.CIRCLE
		var off := spot - m.restart_pos
		if off.length() < room:
			spot = m.restart_pos + (m.goal_of(p.team) - m.restart_pos).normalized().rotated((p.slot - 5) * 0.12) * room
	p.want = spot
	p.want_sprint = p.pos.distance_to(spot) > 12.0

static func take_restart(m: MatchSim, p: SimPlayer) -> void:
	var goal := m.goal_of(1 - p.team)
	match m.restart:
		MatchSim.Restart.PENALTY:
			_shoot(m, p, goal)
			return
		MatchSim.Restart.CORNER:
			var target := Vector2(goal.x - signf(goal.x) * m.rng.randf_range(5.0, 11.0), m.rng.randf_range(-4.0, 4.0))
			var near: SimPlayer
			for q in m.team(p.team):
				if q != p and (near == null or q.pos.distance_to(target) < near.pos.distance_to(target)):
					near = q
			m.play_to(p, near, target, true)
			return
		MatchSim.Restart.FREE_KICK:
			if p.pos.distance_to(goal) < 25.0:
				_shoot(m, p, goal)
				return
	var best := _best_pass(m, p)
	if best.mate == null:
		var mate := m.players[p.team * 11 + 6]
		m.play_to(p, mate, mate.pos, m.restart != MatchSim.Restart.THROW_IN)
		return
	m.play_to(p, best.mate, best.at, best.lofted)
