extends RefCounted

const SIDES := 9
const COLOUR := Color(0.048, 0.092, 0.185)

var _mat := StandardMaterial3D.new()


func _init() -> void:
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.albedo_color = COLOUR


func add(root: Node, at: Vector3, radius: float, height: float, rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_peak(st, Vector2(0.0, 0.0), radius * 1.15, height, rng)
	_peak(st, Vector2(-radius * 0.62, radius * 0.08), radius * 0.78, height * 0.68, rng)
	_peak(st, Vector2(radius * 0.58, -radius * 0.06), radius * 0.84, height * 0.76, rng)
	var mesh := st.commit()
	mesh.surface_set_material(0, _mat)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func _peak(st: SurfaceTool, off: Vector2, r: float, h: float, rng: RandomNumberGenerator) -> void:
	var apex := Vector3(off.x + rng.randf_range(-r * 0.08, r * 0.08), h, off.y + rng.randf_range(-r * 0.06, r * 0.06))
	var foot: Array[Vector3] = []
	for k in SIDES:
		var ang := TAU * float(k) / float(SIDES)
		var out := r * rng.randf_range(0.84, 1.16)
		foot.append(Vector3(off.x + cos(ang) * out * 1.35, 0.0, off.y + sin(ang) * out * 0.68))
	for k in SIDES:
		var p0 := foot[k]
		var p1 := foot[(k + 1) % SIDES]
		var n := (p1 - p0).cross(apex - p0).normalized()
		if n.y < 0.0:
			n = -n
		st.set_normal(n)
		st.add_vertex(p0)
		st.add_vertex(p1)
		st.add_vertex(apex)
