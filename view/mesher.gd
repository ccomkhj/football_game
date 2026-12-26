class_name Mesher
## Small mesh builders.

## A smooth tube through rings of [y, radius x, radius z, optional z offset].
static func loft(rings: Array, sides := 14) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for r: Array in rings:
		for i in sides:
			var a := TAU * i / sides
			var off: float = r[3] if r.size() > 3 else 0.0
			st.add_vertex(Vector3(cos(a) * r[1], r[0], sin(a) * r[2] + off))
	for y in rings.size() - 1:
		for i in sides:
			var a := y * sides + i
			var b := y * sides + (i + 1) % sides
			for v: int in [a, b, a + sides, b, b + sides, a + sides]:
				st.add_index(v)
	for cap: int in [0, rings.size() - 1]:
		var base := cap * sides
		for i in range(1, sides - 1):
			var tri := [base, base + i + 1, base + i] if cap == 0 else [base, base + i, base + i + 1]
			for v: int in tri:
				st.add_index(v)
	st.generate_normals()
	return st.commit()

static func paint(color: Color, rough := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m

static func add(parent: Node3D, mesh: Mesh, mat: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = mat
	i.position = at
	parent.add_child(i)
	return i

static func block(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return add(parent, b, mat, at)

static var _eye: StandardMaterial3D

static func eye_material() -> StandardMaterial3D:
	if _eye == null:
		_eye = StandardMaterial3D.new()
		_eye.albedo_texture = load("res://assets/players/eyes.jpg")
		_eye.roughness = 0.08
		_eye.metallic_specular = 0.6
	return _eye
