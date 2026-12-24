extends SceneTree
## Fires unopposed shots at the keeper and prints how many go in, by distance, aim and power.
## godot --headless --path . -s tools/shot_lab.gd -- <level> <running speed>
func _init() -> void:
	var level := float(OS.get_cmdline_user_args()[0])
	var pace := float(OS.get_cmdline_user_args()[1])
	for dist: float in [11.0, 18.0, 25.0]:
		var line := "LAB level %d run %d, %2d m: " % [level, pace, dist]
		for aim: float in [-0.6, 0.0, 0.6]:
			for power: float in [0.3, 0.55, 0.85]:
				var goals := 0
				var n := 60
				for i in n:
					var m := MatchSim.new(MakeTeam.even("H", level), MakeTeam.even("A", level, 100), i + 1)
					m.phase = MatchSim.Phase.PLAY
					for q in m.players:
						if not q.keeper:
							q.pos = Vector2(-40 + q.slot, 30)
					var p := m.players[9]
					var at := Vector2(Pitch.HALF_L - dist, 0)
					p.pos = at
					p.vel = Vector2(pace, 0)
					p.facing = 0.0
					m.ball.pos = Vector3(at.x + 0.7, 0.11, 0)
					m.owner = p
					m.last_touch = p
					m.keeper(1).pos = Vector2(Pitch.HALF_L - clampf(dist * 0.13, 1.0, 5.0), 0)
					m.kick(p, Command.Act.SHOOT, Vector2(1, aim), power)
					for t in 150:
						m.tick()
						if m.phase != MatchSim.Phase.PLAY or m.owner != null:
							break
					goals += m.score[0]
				line += "%3d%% " % (100 * goals / n)
			line += "| "
		print(line)
	quit()
