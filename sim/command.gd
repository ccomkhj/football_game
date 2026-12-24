class_name Command
extends RefCounted
## What a human asks of the player they control, for one tick.
enum Act { NONE, PASS, THROUGH, LOB, SHOOT, TACKLE, SLIDE, SWITCH }

var move := Vector2.ZERO ## world direction, length 0 to 1
var sprint := false
var close := false ## close control with the ball, jockey without it
var act := Act.NONE
var power := 0.0
