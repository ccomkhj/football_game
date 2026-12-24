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
var skin := 0
var hair := 0
var homegrown := false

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
		"potential": potential, "skin": skin, "hair": hair, "homegrown": homegrown}

static func from_dict(d: Dictionary) -> PlayerCard:
	var c := PlayerCard.new()
	c.id = int(d.id); c.name = d.name; c.age = int(d.age); c.number = int(d.number); c.role = d.role
	c.potential = int(d.potential); c.skin = int(d.skin); c.hair = int(d.hair); c.homegrown = d.homegrown
	for key in ATTRS:
		c.attrs[key] = float(d.attrs[key])
	return c
