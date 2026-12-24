extends RefCounted

const STEM := Color("2f5c58")
const PETALS: Array[Color] = [Color("d8e6ff"), Color("b9a6e8"), Color("9fe3e0")]


static func all() -> Array[ArrayMesh]:
	var out: Array[ArrayMesh] = []
	for i in PETALS.size() * 2:
		out.append(_clump(i))
	return out


static func _clump(variant: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 501 + variant * 17
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var petal_col := PETALS[variant % PETALS.size()]
	for f in rng.randi_range(5, 7):
		var a := rng.randf() * TAU
		var base := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.0, 0.18)
		var h := rng.randf_range(0.22, 0.48)
		var head := base + Vector3(rng.randf_range(-0.05, 0.05), h, rng.randf_range(-0.05, 0.05))
		var side := Vector3(cos(a + 1.57), 0, sin(a + 1.57)) * 0.008
		_stem(st, base, head, side, Vector3(cos(a), 0.4, sin(a)).normalized())
		var petals := 5
		var tilt := rng.randf_range(0.2, 0.6)
		var pr := rng.randf_range(0.045, 0.07)
		for p in petals:
			var pa := TAU * float(p) / float(petals) + a
			var out := Vector3(cos(pa), tilt, sin(pa)).normalized()
			var tip := head + out * pr
			var l := head + Vector3(cos(pa + 0.5), tilt * 0.5, sin(pa + 0.5)) * pr * 0.45
			var r := head + Vector3(cos(pa - 0.5), tilt * 0.5, sin(pa - 0.5)) * pr * 0.45
			var n := (Vector3.UP * 0.7 + out * 0.3).normalized()
			for v: Vector3 in [head, l, tip, head, tip, r]:
				_put(st, v, n, petal_col, Vector2(1.0, 1.0))
	return st.commit()


static func _stem(st: SurfaceTool, base: Vector3, head: Vector3, side: Vector3, n: Vector3) -> void:
	for v: Vector3 in [base - side, base + side, head + side, base - side, head + side, head - side]:
		_put(st, v, n, STEM, Vector2(0.0, 1.0 if v == head + side or v == head - side else 0.0))


static func _put(st: SurfaceTool, v: Vector3, n: Vector3, col: Color, uv: Vector2) -> void:
	st.set_normal(n)
	st.set_color(col)
	st.set_uv(uv)
	st.add_vertex(v)
