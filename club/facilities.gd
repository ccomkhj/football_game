class_name Facilities
## The four things a club can build. Each one must change what happens in a match.
const MAX_LEVEL := 5
const INFO := {
	"stadium": {"title": "Stadium", "cost": [18000, 60000, 170000, 420000],
		"levels": ["One old stand", "Main stand and terraces", "Four stands", "Covered ground, closed corners", "Two-tier arena"]},
	"pitch": {"title": "Pitch", "cost": [10000, 28000, 70000, 160000],
		"levels": ["Bumpy and slow", "Levelled turf", "Drained turf", "Hybrid grass", "Perfect carpet"]},
	"training": {"title": "Training ground", "cost": [14000, 40000, 100000, 240000],
		"levels": ["Shared park", "Own field", "Gym and coaches", "Performance centre", "Elite campus"]},
	"academy": {"title": "Academy", "cost": [12000, 36000, 90000, 220000],
		"levels": ["Local trials", "Youth team", "Regional scouts", "Boarding academy", "Famous academy"]},
}
const CAPACITY: Array[int] = [800, 2400, 6500, 15000, 32000]
const ROLL: Array[float] = [4.3, 3.8, 3.4, 3.1, 2.8]
const BUMPS: Array[float] = [0.012, 0.006, 0.002, 0.0, 0.0]

static func effect(kind: String, level: int) -> String:
	match kind:
		"stadium": return "%s seats" % UiKit.commas(CAPACITY[level - 1])
		"pitch": return "Ball slows %.1f m/s each second" % ROLL[level - 1]
		"training": return "Growth x%.1f" % growth(level)
		"academy": return "Prospects reach %d to %d" % [potential_floor(level), potential_floor(level) + 14]
	assert(false, "unknown facility " + kind)
	return ""

static func growth(level: int) -> float:
	return 0.7 + 0.3 * level

static func potential_floor(level: int) -> int:
	return 54 + level * 6
