class_name HumanInput
extends RefCounted
## Turns keys and gamepad into a Command. Key layout follows FC Online.
const CHARGE_SECONDS := 0.75

## act name: [key, gamepad button]
const KEYS := {"s": [KEY_S, JOY_BUTTON_A], "d": [KEY_D, JOY_BUTTON_B], "a": [KEY_A, JOY_BUTTON_X], "w": [KEY_W, JOY_BUTTON_Y]}
const ATTACK := {"s": Command.Act.PASS, "d": Command.Act.SHOOT, "a": Command.Act.LOB, "w": Command.Act.THROUGH}
const DEFEND := {"s": Command.Act.SWITCH, "d": Command.Act.TACKLE, "a": Command.Act.SLIDE}

var charging := ""
var charge := 0.0
var was := {}

static func skip_pressed() -> bool:
	return Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_ENTER) or Input.is_joy_button_pressed(0, JOY_BUTTON_A)

func read(sim: MatchSim, side: int, dt: float) -> void:
	var c := sim.commands[side]
	var move := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	c.move = move
	c.sprint = Input.is_physical_key_pressed(KEY_E) or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.4
	c.close = Input.is_physical_key_pressed(KEY_C) or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) > 0.4
	var attacking := _attacking(sim, side)
	for k: String in KEYS:
		var down := Input.is_physical_key_pressed(KEYS[k][0]) or Input.is_joy_button_pressed(0, KEYS[k][1])
		var before: bool = was.get(k, false)
		was[k] = down
		if down and not before:
			if attacking:
				charging = k
				charge = 0.0
			elif DEFEND.has(k):
				c.act = DEFEND[k]
		if charging == k:
			if not attacking:
				charging = ""
			elif down and charge < 1.0:
				charge = minf(1.0, charge + dt / CHARGE_SECONDS)
			else:
				c.act = ATTACK[k]
				c.power = charge
				charging = ""

static func _attacking(sim: MatchSim, side: int) -> bool:
	if sim.phase == MatchSim.Phase.RESTART:
		return sim.restart_team == side
	if sim.owner != null:
		return sim.owner.team == side
	return sim.last_touch != null and sim.last_touch.team == side
