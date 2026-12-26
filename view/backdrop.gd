class_name Backdrop
extends Node3D
## Your real ground behind the menus. It can also put a player on the grass, for their profile and their scenes.
var stadium := Stadium.new()
var cam := Camera3D.new()
var lens := CameraAttributesPractical.new()
var orbit := 0.6
var guest: Footballer
var guest_id := -1
var shift := 0.0 ## where the guest stands on screen, metres to the left of the middle
var near := 3.3
var key_light := SpotLight3D.new()
var close := false
var t := 0.0
const SPOT := Vector2(6.0, 4.0)

func build(levels: Dictionary, shirt: String, fill: float, title: String, weather := "afternoon", town := {}) -> void:
	add_child(stadium)
	stadium.build(levels, Color(shirt), Color.WHITE, fill, title, weather, town)
	stadium.near_side.visible = true
	add_child(cam)
	cam.far = 3000.0
	cam.attributes = lens
	cam.make_current()
	key_light.light_color = Color("ffe8cc")
	key_light.light_energy = 1.7
	key_light.spot_range = 9.0
	key_light.spot_angle = 32.0
	key_light.visible = false
	add_child(key_light)
	_process(0.0)

## Someone stands in front of the camera. `offset` moves them left on the screen.
func stage(card: PlayerCard, kit: Kit, pose := "idle", offset := 0.0, distance := 3.3) -> void:
	shift = offset
	near = distance
	close = true
	if card == null:
		dismiss_guest()
	elif guest == null or guest_id != card.id:
		dismiss_guest()
		guest = Footballer.new()
		guest_id = card.id
		add_child(guest)
		guest.dress(card, kit, card.role == "GK")
		guest.set_wet(0.15)
		guest.pose({"pos": SPOT, "facing": PI / 2.0, "speed": 0.0, "state": SimPlayer.State.MOVE, "state_t": 0.0, "state_dir": Vector2.ZERO, "holding": false, "mood": "", "shot": false}, 0.1)
	if guest != null:
		if pose == "idle":
			guest.stop()
		else:
			guest.start(pose, 0.0, true)
	stadium.close_up(true)
	key_light.visible = true

func dismiss_guest() -> void:
	if guest != null:
		guest.queue_free()
	guest = null
	guest_id = -1

func wide() -> void:
	dismiss_guest()
	close = false
	key_light.visible = false
	stadium.close_up(false)

func _process(dt: float) -> void:
	t += dt
	var spot := Vector3(SPOT.x, 0, SPOT.y)
	if close:
		cam.position = spot + Vector3(0.5 + sin(t * 0.23) * 0.12, 1.55, near)
		cam.look_at(spot + Vector3(0, 1.42 - (near - 1.8) * 0.16, 0))
		cam.position -= cam.basis.x * -shift
		cam.h_offset = 0.0
		cam.fov = 34.0
		lens.dof_blur_far_enabled = Settings.quality > 0
		lens.dof_blur_far_distance = near + 1.4
		lens.dof_blur_far_transition = 6.0
		lens.dof_blur_amount = 0.11
		key_light.position = spot + Vector3(-1.9, 2.9, 3.4)
		key_light.look_at(spot + Vector3(0, 1.3, 0))
	else:
		orbit += dt * 0.035
		cam.position = Vector3(sin(orbit) * 112.0, 36.0, cos(orbit) * 92.0)
		cam.look_at(Vector3(0, 2, 0))
		cam.h_offset = -22.0 ## the ground sits to the right of the menu
		cam.fov = 42.0
		lens.dof_blur_far_enabled = false
	stadium.follow(cam)
	if guest != null:
		guest._advance(dt)
