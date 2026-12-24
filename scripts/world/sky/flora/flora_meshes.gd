extends RefCounted

const LEAF_LIT := Color("3f7f7a")
const LEAF_DARK := Color("27525a")
const LEAF_ALT := Color("4f8f88")
const BAMBOO_LEAF := Color("5e9e86")

static var _cache: Dictionary = {}


static func tuft(blades := 6) -> ArrayMesh:
	var key := "tuft_%d" % blades
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + blades
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in blades:
		var yaw := TAU * float(b) / float(blades) + rng.randf_range(-0.4, 0.4)
		var root := Vector2(cos(yaw), sin(yaw)) * rng.randf_range(0.0, 0.07)
		var h := rng.randf_range(0.6, 1.0)
		var lean := rng.randf_range(0.15, 0.45)
		var w := rng.randf_range(0.020, 0.032)
		var dir := Vector3(cos(yaw), 0.0, sin(yaw))
		var side := Vector3(-dir.z, 0.0, dir.x)
		var pts: Array[Vector3] = []
		for i in 4:
			var t := float(i) / 3.0
			pts.append(Vector3(root.x, 0.0, root.y) + dir * lean * h * t * t + Vector3.UP * h * t * (1.0 - 0.18 * t * t))
		var n := dir.cross(side).normalized()
		if n.y < 0.0:
			n = -n
		for i in 3:
			var t0 := float(i) / 3.0
			var t1 := float(i + 1) / 3.0
			var w0 := w * (1.0 - t0)
			var w1 := w * (1.0 - t1)
			var a := pts[i] - side * w0
			var bq := pts[i] + side * w0
			var c := pts[i + 1] - side * w1
			var d := pts[i + 1] + side * w1
			if i < 2:
				_tri(st, [a, bq, d], [Vector2(0, t0), Vector2(1, t0), Vector2(1, t1)], n)
				_tri(st, [a, d, c], [Vector2(0, t0), Vector2(1, t1), Vector2(0, t1)], n)
			else:
				_tri(st, [a, bq, pts[3]], [Vector2(0, t0), Vector2(1, t0), Vector2(0.5, 1.0)], n)
	var m := st.commit()
	_cache[key] = m
	return m


static func bush(variant: int) -> ArrayMesh:
	var key := "bush_%d" % variant
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 101 + variant * 31
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centre := Vector3(0, 0.38, 0)
	var blobs: Array[Vector4] = []
	for i in rng.randi_range(3, 5):
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.0, 0.28)
		var rad := rng.randf_range(0.26, 0.40)
		blobs.append(Vector4(cos(a) * r, rad * 0.85 + rng.randf_range(0.0, 0.12), sin(a) * r, rad))
	for bl in blobs:
		var c := Vector3(bl.x, bl.y, bl.z)
		_blob_core(st, c, bl.w * 0.82, centre)
		for k in 22:
			var d := Vector3(rng.randfn(), absf(rng.randfn()) * 0.9 + 0.1, rng.randfn()).normalized()
			var p := c + d * bl.w * rng.randf_range(0.85, 1.05)
			if p.y < 0.03:
				continue
			var n := (d * 0.7 + (p - centre).normalized() * 0.3).normalized()
			var col := LEAF_LIT.lerp(LEAF_ALT, rng.randf()) if d.y > 0.2 else LEAF_LIT.lerp(LEAF_DARK, 0.5)
			_diamond(st, p, d, rng.randf() * TAU, rng.randf_range(0.10, 0.15), rng.randf_range(0.05, 0.08), n, col,
					clampf(p.y / 0.75, 0.0, 1.0))
	var m := st.commit()
	_cache[key] = m
	return m


static func culm() -> ArrayMesh:
	if _cache.has("culm"):
		return _cache["culm"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 6
	var rings := 8
	for i in rings:
		var y0 := float(i) / rings
		var y1 := float(i + 1) / rings
		var r0 := lerpf(1.0, 0.65, y0)
		var r1 := lerpf(1.0, 0.65, y1)
		for s in sides:
			var a0 := TAU * float(s) / sides
			var a1 := TAU * float(s + 1) / sides
			var n0 := Vector3(cos(a0), 0, sin(a0))
			var n1 := Vector3(cos(a1), 0, sin(a1))
			var p00 := n0 * r0 + Vector3.UP * y0
			var p01 := n1 * r0 + Vector3.UP * y0
			var p10 := n0 * r1 + Vector3.UP * y1
			var p11 := n1 * r1 + Vector3.UP * y1
			for v: Array in [[p00, n0], [p11, n1], [p01, n1], [p00, n0], [p10, n0], [p11, n1]]:
				var p: Vector3 = v[0]
				st.set_normal(v[1])
				st.set_uv(Vector2(0, p.y))
				st.add_vertex(p)
	var m := st.commit()
	_cache["culm"] = m
	return m


static func leaf_fan(variant: int) -> ArrayMesh:
	var key := "fan_%d" % variant
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 901 + variant * 13
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:
		var a := (float(k) - 2.0) * 0.45 + rng.randf_range(-0.15, 0.15)
		var dir := Vector3(sin(a), rng.randf_range(-0.55, -0.15), cos(a)).normalized()
		var len := rng.randf_range(0.30, 0.48)
		var tip := dir * len
		var mid := dir * len * 0.4
		var side := dir.cross(Vector3.UP).normalized() * len * 0.09
		var n := (Vector3.UP * 0.6 + dir * 0.4).normalized()
		var col := BAMBOO_LEAF.lerp(LEAF_DARK, rng.randf() * 0.35)
		_tri_w(st, [Vector3.ZERO, mid + side, tip], [0.0, 0.5, 1.0], n, col)
		_tri_w(st, [Vector3.ZERO, tip, mid - side], [0.0, 1.0, 0.5], n, col)
	var m := st.commit()
	_cache[key] = m
	return m


static func _tri(st: SurfaceTool, p: Array, uv: Array, n: Vector3) -> void:
	for i in 3:
		st.set_normal(n)
		st.set_uv(uv[i])
		st.add_vertex(p[i])


static func _tri_w(st: SurfaceTool, p: Array, w: Array, n: Vector3, col: Color) -> void:
	for i in 3:
		st.set_normal(n)
		st.set_color(col)
		st.set_uv(Vector2(0.0, w[i]))
		st.add_vertex(p[i])


static func _diamond(st: SurfaceTool, p: Vector3, d: Vector3, spin: float, l: float, w: float, n: Vector3,
		col: Color, bend: float) -> void:
	var t := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized()
	var b := d.cross(t).normalized()
	var u := (t * cos(spin) + b * sin(spin))
	var v := d.cross(u).normalized()
	var a := p - u * l
	var c := p + u * l
	var e := p + v * w
	var f := p - v * w
	for tri: Array in [[a, e, c], [a, c, f]]:
		for q: Vector3 in tri:
			st.set_normal(n)
			st.set_color(col)
			st.set_uv(Vector2(0.0, bend))
			st.add_vertex(q)


static func _blob_core(st: SurfaceTool, c: Vector3, r: float, centre: Vector3) -> void:
	var segs := 8
	var rings := 5
	var pts := []
	for i in rings + 1:
		var v := float(i) / rings
		var phi := v * PI
		var row := []
		for s in segs + 1:
			var th := TAU * float(s) / segs
			row.append(Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th)))
		pts.append(row)
	for i in rings:
		for s in segs:
			var quad := [pts[i][s], pts[i + 1][s], pts[i + 1][s + 1], pts[i][s + 1]]
			for idx: int in [0, 2, 1, 0, 3, 2]:
				var d: Vector3 = quad[idx]
				var p := c + d * r
				if p.y < 0.0:
					p.y = 0.0
				var n := (d * 0.7 + (p - centre).normalized() * 0.3).normalized()
				st.set_normal(n)
				st.set_color(LEAF_DARK.lerp(LEAF_LIT, clampf(d.y * 0.5 + 0.5, 0.0, 1.0)))
				st.set_uv(Vector2(0.0, clampf(p.y / 0.75, 0.0, 1.0)))
				st.add_vertex(p)
