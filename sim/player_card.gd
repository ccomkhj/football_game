class_name PlayerCard
extends RefCounted
## A footballer as the club knows them. Attributes run 1 to 99.
const ATTRS: Array[String] = ["pace", "passing", "shooting", "dribbling", "defending", "physical", "keeping"]

var id := 0
var name := ""
var age := 18
var number := 1
var role := "MF" ## GK, DF, MF or FW
var attrs := {}
var potential := 60
var look := 0 ## which face, 0 to 19
var hair := 0
var homegrown := false
var traits: Array[String] = [] ## see Cast.TRAITS
var story := "" ## whose chapters this player has: a key in Cast, or "new:<index>"
var step := 0 ## chapters finished
var told := false ## the current chapter's scene has been read
var progress := 0.0 ## towards the current quest
var record := {"games": 0, "goals": 0, "assists": 0}

func has(key: String) -> bool:
	return key in traits

## Which attributes define how good a player is in each role.
const WEIGHTS := {
	"GK": {"keeping": 0.85, "passing": 0.1, "physical": 0.05},
	"DF": {"defending": 0.45, "physical": 0.2, "pace": 0.2, "passing": 0.15},
	"MF": {"passing": 0.4, "dribbling": 0.2, "defending": 0.2, "pace": 0.1, "shooting": 0.1},
	"FW": {"shooting": 0.4, "pace": 0.25, "dribbling": 0.25, "passing": 0.1},
}

func overall() -> int:
	var total := 0.0
	for key: String in WEIGHTS[role]:
		total += attrs[key] * WEIGHTS[role][key]
	return roundi(total)

func to_dict() -> Dictionary:
	return {"id": id, "name": name, "age": age, "number": number, "role": role, "attrs": attrs.duplicate(),
		"potential": potential, "look": look, "hair": hair, "homegrown": homegrown,
		"traits": traits.duplicate(), "story": story, "step": step, "told": told, "progress": progress, "record": record.duplicate()}

static func from_dict(d: Dictionary) -> PlayerCard:
	var c := PlayerCard.new()
	c.id = int(d.id); c.name = d.name; c.age = int(d.age); c.number = int(d.number); c.role = d.role
	c.potential = int(d.potential); c.look = int(d.look); c.hair = int(d.hair); c.homegrown = d.homegrown
	c.traits.assign(d.traits)
	c.story = d.story; c.step = int(d.step); c.told = d.told; c.progress = float(d.progress)
	for key: String in c.record:
		c.record[key] = int(d.record[key])
	for key in ATTRS:
		c.attrs[key] = float(d.attrs[key])
	return c
