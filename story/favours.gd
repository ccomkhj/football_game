class_name Favours
## Small things people ask of you before a match. You never have to. If it happens, they are pleased, and it is worth a little.
## `did` reads the finished match from your side: gf, ga, stats, goals (minute, mine, helped, scorer_id), first (did you score first).
const ALL := [
	{"id": "clean", "who": "comfort", "after": "laundry", "ask": "No sliding about, please. Do you know what grass does to white?", "task": "Give away fewer than 3 fouls", "cash": 400},
	{"id": "early", "who": "tove", "after": "eleven", "ask": "Get us one early! We've got a song that only works before half past three!", "task": "Score in the first 20 minutes", "fans": 25},
	{"id": "ground", "who": "wim", "after": "count", "ask": "Keep it on the grass. I didn't cut it for you to kick over it.", "task": "Complete 70 passes", "cash": 400},
	{"id": "late", "who": "juno", "after": "roof", "ask": "Half my listeners don't tune in till after tea. Save something for them?", "task": "Score after the 70th minute", "fans": 25},
	{"id": "shut", "who": "captain", "after": "", "if": "captain_plays", "ask": "The back four have got a bet on, boss. I'm not supposed to say what about.", "task": "Do not concede a goal", "fans": 20},
	{"id": "pies", "who": "gus", "after": "wick", "ask": "If they're happy at half time, they eat. I'm only telling you what I've noticed.", "task": "Lead at half time", "cash": 500},
	{"id": "three", "who": "tove", "after": "eleven", "ask": "We've got a song for three goals and we've NEVER got to use it!", "task": "Score 3 goals", "fans": 30},
	{"id": "shots", "who": "juno", "after": "roof", "ask": "Just shoot a lot. It gives me something to do with my voice.", "task": "Take 8 shots", "fans": 20},
	{"id": "goose", "who": "wim", "after": "count", "ask": "Every time you're offside, that goose goes on about it till Tuesday. I have to live with it. You don't.", "task": "Do not be caught offside", "cash": 350},
	{"id": "nervous", "who": "gus", "after": "wick", "ask": "You know what's good for business? Nerves. Don't make it comfortable.", "task": "Win by exactly one goal", "cash": 600},
	{"id": "helped", "who": "captain", "after": "", "if": "captain_plays", "ask": "I've told them nobody scores by themselves today. Everybody gets a pass from somebody.", "task": "Score from a team-mate's pass", "fans": 20},
	{"id": "mum", "who": "kid", "after": "two_buses", "if": "kid_here", "ask": "My mum's listening. On the radio. She's put a chair next to it.", "task": "Win", "fans": 25},
	{"id": "tackles", "who": "wim", "after": "count", "ask": "Win it back tidy. Standing up. A man can take the ball off somebody without ploughing.", "task": "Win 9 tackles", "cash": 400},
]

static func today(club: Club) -> Dictionary:
	if club.league.finished():
		return {}
	var open := ALL.filter(func(f: Dictionary) -> bool: return (f.after == "" or f.after in club.story.seen) and club.story.holds(f.get("if", ""), club))
	if club.story.seen.size() < 3 or open.is_empty():
		return {}
	return open[hash("%s/favour/%d/%d" % [club.name, club.league.season, club.league.round_no]) % open.size()]

static func did(id: String, m: MatchSim, side: int) -> bool:
	var mine := m.goals.filter(func(g: Dictionary) -> bool: return g.team == side)
	var s := m.stats[side]
	var gf := m.score[side]
	var ga := m.score[1 - side]
	match id:
		"clean": return s.fouls < 3
		"early": return mine.any(func(g: Dictionary) -> bool: return g.minute <= 20)
		"ground": return s.completed >= 70
		"late": return mine.any(func(g: Dictionary) -> bool: return g.minute > 70)
		"shut": return ga == 0
		"pies":
			var ours := mine.filter(func(g: Dictionary) -> bool: return g.half == 1).size()
			return ours > m.goals.filter(func(g: Dictionary) -> bool: return g.half == 1).size() - ours
		"three": return gf >= 3
		"shots": return s.shots >= 8
		"goose": return s.offsides == 0
		"nervous": return gf - ga == 1
		"helped": return mine.any(func(g: Dictionary) -> bool: return g.assist != "")
		"mum": return gf > ga
		"tackles": return s.tackles >= 9
	assert(false, "no favour called " + id)
	return false

## Favours grow with the division, like the prizes do.
static func _amount(club: Club, favour: Dictionary) -> int:
	return int((favour.cash if favour.has("cash") else favour.fans) * (1.0 + 0.8 * (League.LOWEST - club.league.division)))

static func worth(club: Club, favour: Dictionary) -> String:
	return UiKit.money(_amount(club, favour)) if favour.has("cash") else "%d fans" % _amount(club, favour)

## Pay for a favour that came off. Returns a line for the match report.
static func settle(club: Club, favour: Dictionary, m: MatchSim, side: int) -> Dictionary:
	if favour.is_empty():
		return {}
	var who: String = club.story.name_of(favour.who).split(" ")[0]
	if not did(favour.id, m, side):
		return {"done": false, "text": "%s wanted: %s. Another day." % [who, favour.task.to_lower()]}
	var got := "+" + worth(club, favour)
	if favour.has("cash"):
		club.cash += _amount(club, favour)
	else:
		club.fans += _amount(club, favour)
	return {"done": true, "text": "%s wanted: %s. Done. %s" % [who, favour.task.to_lower(), got]}
