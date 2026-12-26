class_name Faces
extends Node
## Small pictures of players, each photographed once from the real 3D model.
const SIZE := 144
static var studio: Faces
var shots := {}
var queue: Array[Array] = []
var busy := false

func _ready() -> void:
	studio = self

static func of(card: PlayerCard, kit: Kit, px := 48) -> TextureRect:
	var r := TextureRect.new()
	r.custom_minimum_size = Vector2(px, px)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.texture = studio._shot(card, kit)
	return r

static func person(key: String, px := 48) -> TextureRect:
	var r := TextureRect.new()
	var a := AtlasTexture.new()
	a.atlas = load("res://assets/portraits/%s.png" % key)
	a.region = Rect2(120, 110, 360, 360)
	r.texture = a
	r.custom_minimum_size = Vector2(px, px)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

func _shot(card: PlayerCard, kit: Kit) -> Texture2D:
	var key := "%d/%d/%s/%d/%s" % [card.look, card.hair, kit.shirt.to_html(), kit.pattern, card.role == "GK"]
	if not shots.has(key):
		var port := SubViewport.new()
		port.size = Vector2i(SIZE, SIZE)
		port.own_world_3d = true
		port.msaa_3d = Viewport.MSAA_4X
		port.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(port)
		shots[key] = port
		queue.append([port, card, kit])
	return shots[key].get_texture()

func _process(_dt: float) -> void:
	if busy or queue.is_empty():
		return
	busy = true
	var job: Array = queue.pop_front()
	var port: SubViewport = job[0]
	var room := Node3D.new()
	port.add_child(room)
	Studio.light(room, Color("ffb46b"), Color("24352d"))
	var f := Footballer.new()
	room.add_child(f)
	f.dress(job[1], job[2], job[1].role == "GK")
	f.pose({"pos": Vector2.ZERO, "facing": PI / 2.0, "speed": 0.0, "state": SimPlayer.State.MOVE, "state_t": 0.0, "state_dir": Vector2.ZERO, "holding": false, "mood": "", "shot": false}, 0.1)
	var cam := Camera3D.new()
	room.add_child(cam)
	cam.fov = 15.0
	cam.position = Vector3(-0.4, 1.68, 1.75)
	cam.look_at(Vector3(0, 1.62, 0.05))
	cam.make_current()
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in 3:
		await get_tree().process_frame
	port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	room.queue_free()
	busy = false
