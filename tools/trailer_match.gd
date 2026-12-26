class_name TrailerMatch
## Builds the same match for the scout and the trailer, from a seed.
static func club() -> Club:
	var c := Club.found("Riverside FC", "c8102e")
	for p in c.squad:
		for key: String in p.attrs:
			if key != "keeping" or p.role == "GK":
				p.attrs[key] = minf(92.0, p.attrs[key] + 24.0)
	return c

static func sim(c: Club, at_seed: int, level: int) -> MatchSim:
	Settings.level = 1 ## opponents depend on the difficulty, so film at the one the scout used
	return MatchSim.new(c.sheet(), c.opponent_sheet(1 + at_seed % 7), at_seed, 180.0, Facilities.ROLL[level - 1], Facilities.BUMPS[level - 1])
