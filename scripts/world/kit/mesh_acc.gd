extends RefCounted

var _v := {}
var _n := {}
var shapes: Array[Dictionary] = []


func poly(kind: String, pts: PackedVector3Array, n: Vector3) -> void:
	for i in range(1, pts.size() - 1):
		tri(kind, pts[0], pts[i], pts[i + 1], n, n, n)


func tri(kind: String, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
	if not _v.has(kind):
		_v[kind] = PackedVector3Array()
		_n[kind] = PackedVector3Array()
	var v: PackedVector3Array = _v[kind]
	var n: PackedVector3Array = _n[kind]
	v.append(a); v.append(c); v.append(b)
	n.append(na); n.append(nc); n.append(nb)
	_v[kind] = v
	_n[kind] = n


func quad(kind: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-12:
		n = (c - a).cross(d - a)
	n = n.normalized()
	tri(kind, a, b, c, n, n, n)
	tri(kind, a, c, d, n, n, n)


func add_convex(points: PackedVector3Array, xf := Transform3D.IDENTITY) -> void:
	if points.size() < 4:
		return
	var s := ConvexPolygonShape3D.new()
	s.points = points
	shapes.append({"shape": s, "xf": xf})


func add_concave(faces: PackedVector3Array, xf := Transform3D.IDENTITY) -> void:
	if faces.size() < 3:
		return
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = false
	s.set_faces(faces)
	shapes.append({"shape": s, "xf": xf})


func add_box(size: Vector3, xf: Transform3D) -> void:
	var s := BoxShape3D.new()
	s.size = size
	shapes.append({"shape": s, "xf": xf})


func to_mesh() -> ArrayMesh:
	return _paint(_bare())


func done() -> Array:
	return [_bare(), shapes]


func to_node(node_name: String, shadows := true) -> Node3D:
	return stand(done(), node_name, shadows)


static func stand(made: Array, node_name: String, shadows := true) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = _paint(made[0])
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	if not (made[1] as Array).is_empty():
		var body := StaticBody3D.new()
		body.name = "Body"
		for s: Dictionary in made[1]:
			var cs := CollisionShape3D.new()
			cs.shape = s["shape"]
			cs.transform = s["xf"]
			body.add_child(cs)
		root.add_child(body)
	var tris := 0
	for i in mi.mesh.get_surface_count():
		@warning_ignore("integer_division")
		tris += (mi.mesh as ArrayMesh).surface_get_array_len(i) / 3
	root.set_meta("tris", tris)
	root.set_meta("surfaces", mi.mesh.get_surface_count())
	root.set_meta("shapes", (made[1] as Array).size())
	return root


func _bare() -> ArrayMesh:
	var m := ArrayMesh.new()
	var kinds: Array = _v.keys()
	kinds.sort()
	for kind: String in kinds:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		var v: PackedVector3Array = _v[kind]
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = _n[kind]
		var uv := PackedVector2Array()
		uv.resize(v.size())
		for i in v.size():
			uv[i] = Vector2(v[i].x + v[i].y * 0.5, v[i].z + v[i].y * 0.5)
		arr[Mesh.ARRAY_TEX_UV] = uv
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.surface_set_name(m.get_surface_count() - 1, kind)
	return m


static func _paint(m: ArrayMesh) -> ArrayMesh:
	for i in m.get_surface_count():
		m.surface_set_material(i, MapMaterials.get_mat(m.surface_get_name(i)))
	return m
