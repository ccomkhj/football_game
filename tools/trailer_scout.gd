extends SceneTree
## Lists goals worth filming. godot --headless --path . -s tools/trailer_scout.gd -- <pitch level> <first seed> <last seed>
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var c := TrailerMatch.club()
	for s in range(int(a[1]), int(a[2])):
		var m := TrailerMatch.sim(c, s, int(a[0]))
		var tick := 0
		var from := Vector2.ZERO
		var at := 0
		var headed := false
		while m.phase != MatchSim.Phase.FULL_TIME:
			m.tick()
			tick += 1
			for e in m.events:
				if e.type == "kick" and e.has("player") and e.player.team == 0:
					from = m.ball.flat()
					at = tick
					headed = m.ball.pos.y > 1.2
				if e.type == "goal" and e.team == 0 and not m.goals.back().own:
					var goal := m.goal_of(1)
					print("seed %d tick %d  %-14s dist %.0f flight %d speed %.0f high %.1f wide %.1f%s%s" % [s, tick, e.scorer.card.name, from.distance_to(goal), tick - at, m.ball.vel.length(), m.ball.pos.y, m.ball.pos.z, " HEADER" if headed else "", "  from " + m.goals.back().assist])
	quit()
