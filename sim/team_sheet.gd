class_name TeamSheet
extends RefCounted
## The eleven a team sends out. cards[i] plays slot i of FORMATION.
var name := ""
var shirt := Color.RED
var shorts := Color.WHITE
var cards: Array[PlayerCard] = []

## Slot = role, depth (0 back line, 1 front line), width (-1 left, 1 right).
const FORMATION: Array = [
	["GK", 0.0, 0.0],
	["DF", 0.06, -0.85], ["DF", 0.0, -0.3], ["DF", 0.0, 0.3], ["DF", 0.06, 0.85],
	["MF", 0.38, 0.0], ["MF", 0.55, -0.42], ["MF", 0.55, 0.42],
	["FW", 0.92, -0.8], ["FW", 1.0, 0.0], ["FW", 0.92, 0.8],
]
