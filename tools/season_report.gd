extends SceneTree
## Plays seasons with the computer on both sides, to check money and growth.
## godot --headless --path . -s tools/season_report.gd -- <club name>
func _init() -> void:
	var c := Club.found(OS.get_cmdline_user_args()[0], "c8102e")
	var began := c.rating()
	var money := []
	while not c.league.finished():
		var f := c.league.my_fixture()
		var home: bool = f[0] == 0
		var foe := c.opponent_sheet(f[1] if home else f[0])
		var side := 0 if home else 1
		var m := MatchSim.new(c.sheet() if home else foe, foe if home else c.sheet(), hash([c.name, c.league.round_no]), 180.0, 4.3, 0.012)
		while m.phase != MatchSim.Phase.FULL_TIME:
			m.tick()
		var tallies := {}
		for p in m.team(side):
			tallies[p.card.id] = p.tally
		c.apply_result({"season": 1, "round": c.league.round_no, "gf": m.score[side], "ga": m.score[1 - side], "tallies": tallies})
		for k: String in ["training", "pitch", "stadium", "academy"]:
			if c.levels[k] == c.levels.values().min() and c.upgrade(k):
				money.append("%s %d after match %d" % [k, c.levels[k], c.league.round_no])
	var row := c.league.clubs[0]
	print("SEASON %s: place %d, W%d D%d L%d, goals %d-%d, rating %d to %d, fans %d, cash %d, built %s" % [c.name, c.league.position(),
		row.w, row.d, row.l, row.gf, row.ga, began, c.rating(), c.fans, c.cash, ", ".join(money)])
	quit()
