class_name KitPrint
## Prints name, number and sponsor onto a shirt. Drawn once off screen, then kept as a texture with mipmaps.
const SIZE := Vector2i(1024, 512)

static func make(host: Node, mat: ShaderMaterial, surname: String, number: int, sponsor: String) -> void:
	var port := SubViewport.new()
	port.size = SIZE
	port.transparent_bg = true
	port.disable_3d = true
	port.render_target_update_mode = SubViewport.UPDATE_ONCE
	host.add_child(port)
	_text(port, sponsor.to_upper(), 46, Rect2(130, 222, 252, 60))
	_text(port, str(number), 58, Rect2(150, 142, 60, 60))
	_crest(port, Vector2(322, 172))
	_text(port, surname.to_upper(), 52, Rect2(600, 100, 336, 60))
	_text(port, str(number), 236, Rect2(588, 142, 360, 240))
	if not host.is_inside_tree():
		await host.tree_entered
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(port):
		return
	var img := port.get_texture().get_image()
	port.queue_free()
	if img == null or img.is_empty():
		return ## no renderer, as in headless tests
	img.generate_mipmaps()
	mat.set_shader_parameter("print_map", ImageTexture.create_from_image(img))

static func _text(port: Node, text: String, size: int, box: Rect2) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", UiKit.head(800))
	var fit := UiKit.head(800).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	l.add_theme_font_size_override("font_size", int(size * minf(1.0, box.size.x / maxf(fit, 1.0))))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = box.position
	l.size = box.size
	port.add_child(l)

static func _crest(port: Node, at: Vector2) -> void:
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([Vector2(-20, -24), Vector2(20, -24), Vector2(20, 4), Vector2(0, 26), Vector2(-20, 4)])
	p.position = at
	port.add_child(p)
