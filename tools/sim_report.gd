extends SceneTree
## Plays computer-only matches and prints totals. Run it through tools/report.py.
## godot --headless --path . -s tools/sim_report.gd -- <matches> <home level> <away level> <first seed>
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() > 0 else 6
	var levels: Array[float] = [float(args[1]) if args.size() > 1 else 65.0, float(args[2]) if args.size() > 2 else 65.0]
	var first := int(args[3]) if args.size() > 3 else 1
	var sum := {}
	var goals := [0, 0]
	var points := [0, 0]
	var t0 := Time.get_ticks_msec()
	var ticks := 0
	for i in n:
		var m := MatchSim.new(MakeTeam.even("H", levels[0]), MakeTeam.even("A", levels[1], 100), first + i)
		while m.phase != MatchSim.Phase.FULL_TIME:
			m.tick()
			ticks += 1
			if ticks > (i + 1) * 80000:
				print("STUCK seed ", first + i, " phase ", m.phase, " restart ", m.restart)
				quit(1)
				return
		for t in 2:
			goals[t] += m.score[t]
			points[t] += 3 if m.score[t] > m.score[1 - t] else (1 if m.score[0] == m.score[1] else 0)
			for key: String in m.stats[t]:
				sum[key] = sum.get(key, 0.0) + m.stats[t][key]
	print("SUMS ", JSON.stringify({"matches": n, "goals": goals, "points": points, "sum": sum,
		"ms": Time.get_ticks_msec() - t0, "ticks": ticks}))
	quit()
