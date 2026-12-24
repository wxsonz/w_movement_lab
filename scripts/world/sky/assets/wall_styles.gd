extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")
const Hull := preload("res://scripts/world/kit/hull.gd")
const Lathe := preload("res://scripts/world/kit/lathe.gd")

const PROUD := 0.004


static func dress(acc: MeshAcc, rng: RandomNumberGenerator, style: String, size: Vector3, run_side := 1.0) -> void:
	match style:
		"bamboo":
			_bamboo(acc, rng, size)
		"shrine":
			_shrine(acc, rng, size)
		"train":
			_train(acc, rng, size, run_side)
		"glass":
			_glass(acc, rng, size)
		"aqueduct":
			_aqueduct(acc, rng, size)


static func strip(acc: MeshAcc, size: Vector3, sx: float, y0: float, y1: float, z0: float, z1: float, kind: String,
		proud := PROUD) -> void:
	var x := sx * (size.x * 0.5 + proud)
	if sx > 0.0:
		acc.quad(kind, Vector3(x, y0, z1), Vector3(x, y0, z0), Vector3(x, y1, z0), Vector3(x, y1, z1))
	else:
		acc.quad(kind, Vector3(x, y0, z0), Vector3(x, y0, z1), Vector3(x, y1, z1), Vector3(x, y1, z0))


static func box(acc: MeshAcc, c: Vector3, s: Vector3, kind: String, collide := true, bevel := 0.0,
		basis := Basis.IDENTITY) -> void:
	var h := s * 0.5
	var pl: Array[Plane] = [Plane(Vector3.RIGHT, h.x), Plane(Vector3.LEFT, h.x), Plane(Vector3.UP, h.y),
		Plane(Vector3.DOWN, h.y), Plane(Vector3.BACK, h.z), Plane(Vector3.FORWARD, h.z)]
	if bevel > 0.0:
		pl = Hull.bevel(pl, func(_a: Plane, _b: Plane) -> float: return bevel)
	Hull.solid(acc, pl, func(_p: Plane) -> String: return kind, Transform3D(basis, c), collide)


static func culm(acc: MeshAcc, at: Vector3, basis: Basis, len: float, r: float, collide := true) -> void:
	var prof := PackedVector2Array([Vector2(0, 0), Vector2(r, 0)])
	var n := maxi(1, int(len / 0.6))
	for i in n:
		var y0 := len * float(i) / float(n)
		prof.append(Vector2(r * 1.1, y0 + 0.02))
		prof.append(Vector2(r * 0.97, y0 + 0.07))
	prof.append(Vector2(r, len))
	prof.append(Vector2(0, len))
	var pts := Lathe.add(acc, prof, 8, "bamboo", Transform3D(basis, at))
	if collide:
		acc.add_convex(pts)


static func _bamboo(acc: MeshAcc, rng: RandomNumberGenerator, size: Vector3) -> void:
	var h := size * 0.5
	for sx: float in [-1.0, 1.0]:
		var z := -h.z
		var k := 0
		while z < h.z - 0.05:
			var w := rng.randf_range(0.09, 0.13)
			strip(acc, size, sx, -h.y, h.y - 0.14, z, z + 0.012, "metal_dark")
			var y := -h.y + rng.randf_range(0.1, 0.6)
			while y < h.y - 0.3:
				strip(acc, size, sx, y, y + 0.025, z + 0.012, minf(z + w, h.z), "wood")
				y += 0.9
			z += w
			k += 1
		for f: float in [0.18, 0.5, 0.82]:
			var yy := -h.y + (size.y - 0.14) * f
			strip(acc, size, sx, yy - 0.04, yy + 0.04, -h.z, h.z, "bamboo", 0.007)
			var kz := -h.z + 0.3
			while kz < h.z:
				strip(acc, size, sx, yy - 0.06, yy + 0.06, kz - 0.03, kz + 0.03, "metal_dark", 0.009)
				kz += 0.9
	for sz: float in [-1.0, 1.0]:
		culm(acc, Vector3(0, -h.y - 0.3, sz * (h.z + 0.14)), Basis.IDENTITY, size.y + 0.75, 0.14)
		culm(acc, Vector3(0, -h.y - 0.3, sz * (h.z + 0.42)), Basis.IDENTITY, size.y * rng.randf_range(0.55, 0.85), 0.09)
	culm(acc, Vector3(0, h.y + 0.08, -h.z - 0.3), Basis(Vector3.RIGHT, PI * 0.5), size.z + 0.6, 0.08)


static func _shrine(acc: MeshAcc, rng: RandomNumberGenerator, size: Vector3) -> void:
	var h := size * 0.5
	for sx: float in [-1.0, 1.0]:
		var z := -h.z + 0.32
		while z < h.z - 0.1:
			strip(acc, size, sx, -h.y + 0.45, h.y - 0.3, z - 0.012, z + 0.012, "wood")
			z += rng.randf_range(0.28, 0.36)
		strip(acc, size, sx, -h.y, -h.y + 0.45, -h.z, h.z, "rock_slate")
		strip(acc, size, sx, h.y - 0.3, h.y - 0.14, -h.z, h.z, "metal_dark")
	var cap_w := size.x * 0.5 + 0.16
	var cap_h := 0.32
	var pl: Array[Plane] = [Plane(Vector3.DOWN, -h.y), Plane(Vector3.BACK, h.z + 0.18), Plane(Vector3.FORWARD, h.z + 0.18)]
	for sx: float in [-1.0, 1.0]:
		var n := Vector3(sx * cap_h, cap_w, 0.0).normalized()
		pl.append(Plane(n, n.dot(Vector3(sx * cap_w, h.y, 0.0))))
	pl = Hull.bevel(pl, func(a: Plane, b: Plane) -> float: return 0.03 if absf(a.normal.z) < 0.5 and absf(b.normal.z) < 0.5 else 0.0)
	Hull.solid(acc, pl, func(p: Plane) -> String: return "roof_tile" if p.normal.y > 0.3 else "metal_dark")
	box(acc, Vector3(0, h.y + cap_h + 0.02, 0), Vector3(0.12, 0.1, size.z + 0.5), "metal_dark", true, 0.02)
	for sz: float in [-1.0, 1.0]:
		box(acc, Vector3(0, -0.15, sz * (h.z + 0.13)), Vector3(0.26, size.y + 0.3, 0.26), "shrine_red", true, 0.02)
		box(acc, Vector3(0, h.y + 0.05, sz * (h.z + 0.13)), Vector3(0.32, 0.1, 0.32), "metal_dark", true, 0.02)


static func _train(acc: MeshAcc, _rng: RandomNumberGenerator, size: Vector3, s: float) -> void:
	var h := size * 0.5
	var depth := 2.6
	var z := -h.z + 0.6
	while z < h.z - 0.3:
		strip(acc, size, s, -h.y + 0.2, h.y - 0.2, z - 0.025, z + 0.025, "metal_dark")
		z += 1.2
	for y: float in [-h.y + 0.1, h.y - 0.24]:
		strip(acc, size, s, y - 0.04, y + 0.04, -h.z, h.z, "metal_dark")
	var bh := size.y - 0.3
	var back := -s * (h.x + depth)
	box(acc, Vector3(-s * (h.x + depth * 0.5), 0, 0), Vector3(depth, bh, size.z - 0.1), "train_body", true, 0.1)
	var yt := bh * 0.5 + PROUD
	var w := -h.z + 0.5
	while w < h.z - 1.2:
		_flat_y(acc, yt, -s * (h.x + 0.7), -s * (h.x + 1.75), w, w + 0.9, "glass")
		w += 1.2
	_flat_y(acc, yt, -s * (h.x + 2.05), -s * (h.x + 2.2), -h.z + 0.1, h.z - 0.1, "train_stripe")
	for bz: float in [-h.z + 2.0, h.z - 2.0]:
		box(acc, Vector3(back - s * 0.3, 0, bz), Vector3(0.6, 2.2, 2.4), "metal_dark", true, 0.04)
		for wz: float in [-0.75, 0.75]:
			for wy: float in [-1.15, 1.15]:
				var wprof := PackedVector2Array([Vector2(0, -0.06), Vector2(0.4, -0.06), Vector2(0.46, 0.0), Vector2(0.4, 0.06), Vector2(0, 0.06)])
				Lathe.add(acc, wprof, 14, "metal_dark", Transform3D(Basis.IDENTITY, Vector3(back - s * 0.45, wy, bz + wz)))
	var nose_c := -s * depth * 0.5
	for sz: float in [-1.0, 1.0]:
		box(acc, Vector3(nose_c, 0, sz * (h.z + 0.25)), Vector3(size.x + depth, bh, 0.5), "train_body", true, 0.1)
		var fz := sz * (h.z + 0.5 + PROUD)
		var x0 := -s * (h.x + 0.4)
		var x1 := -s * (h.x + 2.2)
		var a := Vector3(x0, -bh * 0.3, fz)
		var b := Vector3(x0, bh * 0.3, fz)
		var c := Vector3(x1, bh * 0.3, fz)
		var d := Vector3(x1, -bh * 0.3, fz)
		if (d - a).cross(b - a).z * sz > 0.0:
			acc.quad("glass", a, d, c, b)
		else:
			acc.quad("glass", a, b, c, d)


static func _flat_y(acc: MeshAcc, y: float, x0: float, x1: float, z0: float, z1: float, kind: String) -> void:
	var lo := minf(x0, x1)
	var hi := maxf(x0, x1)
	acc.quad(kind, Vector3(lo, y, z0), Vector3(lo, y, z1), Vector3(hi, y, z1), Vector3(hi, y, z0))


static func _glass(acc: MeshAcc, _rng: RandomNumberGenerator, size: Vector3) -> void:
	var h := size * 0.5
	for sx: float in [-1.0, 1.0]:
		strip(acc, size, sx, -h.y, -h.y + 0.3, -h.z, h.z, "rock_slate")
		strip(acc, size, sx, -h.y + 0.3, h.y - 0.14, -h.z, -h.z + 0.08, "metal_dark")
		strip(acc, size, sx, -h.y + 0.3, h.y - 0.14, h.z - 0.08, h.z, "metal_dark")
		var n := maxi(2, int(round(size.z / 1.1)))
		for i in range(1, n):
			var z := -h.z + size.z * float(i) / float(n)
			strip(acc, size, sx, -h.y + 0.3, h.y - 0.14, z - 0.025, z + 0.025, "metal_dark")
		for f: float in [0.34, 0.67]:
			var y := -h.y + 0.3 + (size.y - 0.44) * f
			strip(acc, size, sx, y - 0.02, y + 0.02, -h.z, h.z, "metal_dark")
	for sz: float in [-1.0, 1.0]:
		var c := Vector3(0, 0.1, sz * (h.z + 0.09))
		box(acc, c, Vector3(0.2, size.y + 0.2, 0.18), "metal_dark", true, 0.02)
		var fin := Hull.band(PackedFloat32Array([PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]),
			PackedFloat32Array([0.13, 0.13, 0.13, 0.13]), PackedFloat32Array([0.13, 0.13, 0.13, 0.13]), 0.06, 0.0)
		Hull.solid(acc, fin, func(_p: Plane) -> String: return "metal_dark",
			Transform3D(Basis.IDENTITY, Vector3(0, h.y + 0.2, c.z)))
		var tip: Array[Plane] = [Plane(Vector3.DOWN, 0.0)]
		for k in 4:
			var a := PI * 0.25 + PI * 0.5 * float(k)
			tip.append(Hull.ring_side(a, 0.08, 0.0, 0.0, 0.28))
		Hull.solid(acc, tip, func(_p: Plane) -> String: return "metal_dark",
			Transform3D(Basis.IDENTITY, Vector3(0, h.y + 0.26, c.z)))


static func _aqueduct(acc: MeshAcc, rng: RandomNumberGenerator, size: Vector3) -> void:
	var h := size * 0.5
	var course := 0.55
	for sx: float in [-1.0, 1.0]:
		var span := size.z * 0.62
		var r_in := span * 0.5
		var spring := -h.y + size.y * 0.18
		var seg := 14
		for i in seg:
			var a0 := PI * float(i) / float(seg)
			var a1 := PI * float(i + 1) / float(seg)
			_face_quad(acc, size, sx, Vector2(cos(a0) * r_in, spring + sin(a0) * r_in), Vector2(cos(a1) * r_in, spring + sin(a1) * r_in),
				Vector2(cos(a1) * (r_in + 0.45), spring + sin(a1) * (r_in + 0.45)), Vector2(cos(a0) * (r_in + 0.45), spring + sin(a0) * (r_in + 0.45)), "rock_tuff", 0.006)
			_face_quad(acc, size, sx, Vector2(0, spring), Vector2(cos(a1) * r_in, spring + sin(a1) * r_in),
				Vector2(cos(a0) * r_in, spring + sin(a0) * r_in), Vector2(0, spring), "rock_underside", 0.005)
		strip(acc, size, sx, -h.y, spring, -r_in, r_in, "rock_underside", 0.005)
		var y := -h.y + course
		var row := 0
		while y < h.y - 0.2:
			strip(acc, size, sx, y - 0.015, y + 0.015, -h.z, h.z, "rock_underside")
			var z := -h.z + (0.55 if row % 2 == 0 else 1.1)
			while z < h.z - 0.2:
				strip(acc, size, sx, y - course + 0.015, y - 0.015, z - 0.015, z + 0.015, "rock_underside")
				z += 1.1
			y += course
			row += 1
	box(acc, Vector3(0, h.y + 0.1, 0), Vector3(size.x + 0.22, 0.2, size.z + 0.3), "rock_tuff", true, 0.04)
	for sz: float in [-1.0, 1.0]:
		var depth := rng.randf_range(4.0, 7.0)
		var pr := PackedFloat32Array([size.x * 0.75, 0.75, size.x * 0.75, 0.75])
		var pb := PackedFloat32Array([size.x * 0.95, 0.95, size.x * 0.95, 0.95])
		var pier := Hull.band(PackedFloat32Array([0.0, PI * 0.5, PI, PI * 1.5]), pr, pb, -h.y, -h.y - depth)
		Hull.solid(acc, Hull.bevel(pier, func(_a: Plane, _b: Plane) -> float: return 0.05), func(_p: Plane) -> String: return "rock_slate",
			Transform3D(Basis.IDENTITY, Vector3(0, 0, sz * (h.z - 0.75))))


static func _face_quad(acc: MeshAcc, size: Vector3, sx: float, a: Vector2, b: Vector2, c: Vector2, d: Vector2,
		kind: String, proud: float) -> void:
	var x := sx * (size.x * 0.5 + proud)
	var pa := Vector3(x, a.y, a.x)
	var pb := Vector3(x, b.y, b.x)
	var pc := Vector3(x, c.y, c.x)
	var pd := Vector3(x, d.y, d.x)
	var n := (pb - pa).cross(pc - pa)
	if n.length_squared() < 1e-10:
		n = (pc - pa).cross(pd - pa)
	if n.x * sx < 0.0:
		acc.quad(kind, pa, pd, pc, pb)
	else:
		acc.quad(kind, pa, pb, pc, pd)
