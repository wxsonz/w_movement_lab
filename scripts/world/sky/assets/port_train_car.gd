extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")
const Hull := preload("res://scripts/world/kit/hull.gd")
const Lathe := preload("res://scripts/world/kit/lathe.gd")

const W := 3.1
const FLOOR := 0.62
const TOP := 3.3
const SKIN := 0.004


static func build(spec: Dictionary) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 1))
	var length: float = (spec.get("size", Vector3(3.1, 3.3, 16.0)) as Vector3).z
	var hero: bool = spec.get("variant", "") == "hero"
	var platform: bool = spec.get("variant", "") == "platform"
	var acc := MeshAcc.new()
	var hl := length * 0.5
	var sec := _section()

	var back := PackedVector3Array()
	var front := PackedVector3Array()
	for p in sec:
		back.append(Vector3(p.x, p.y, -hl))
		var rake := clampf((p.y - 2.0) / (TOP - 2.0), 0.0, 1.0) * 0.45
		front.append(Vector3(p.x, p.y, hl - rake))
	var n := sec.size()
	for i in n:
		var j := (i + 1) % n
		acc.quad("train_body", back[i], back[j], front[j], front[i])
	acc.poly("train_body", _rev(back), Vector3.BACK * -1.0)
	acc.poly("train_body", front, Vector3.BACK)
	var body_pts := PackedVector3Array(back)
	body_pts.append_array(front)
	acc.add_convex(body_pts)

	var n_win := 6 if hero else 5
	for sx: float in [-1.0, 1.0]:
		var x := sx * (W * 0.5 + SKIN)
		_panel(acc, x, sx, 1.02, 1.3, -hl + 0.3, hl - 0.6, "train_stripe")
		for w in n_win:
			var zc := lerpf(-hl + 1.6, hl - 2.0, float(w) / float(n_win - 1))
			var kind := "crystal_glow" if hero and w == 2 and sx > 0.0 else "glass"
			_panel(acc, x, sx, 1.75, 2.6, zc - 0.85, zc + 0.85, kind)
		for d in 2:
			var zc := lerpf(-hl * 0.55, hl * 0.45, float(d))
			_panel(acc, x, sx, 0.7, 2.75, zc - 0.62, zc - 0.58, "metal_dark")
			_panel(acc, x, sx, 0.7, 2.75, zc + 0.58, zc + 0.62, "metal_dark")
			_panel(acc, x, sx, 2.71, 2.75, zc - 0.62, zc + 0.62, "metal_dark")
	var fz := hl + SKIN
	acc.quad("glass", Vector3(-1.15, 2.05, fz - 0.05), Vector3(1.15, 2.05, fz - 0.05), Vector3(1.0, 2.85, fz - 0.42), Vector3(-1.0, 2.85, fz - 0.42))
	for lx: float in [-0.95, 0.95]:
		acc.quad("lantern_glow", Vector3(lx - 0.2, 0.95, fz), Vector3(lx + 0.2, 0.95, fz), Vector3(lx + 0.2, 1.2, fz), Vector3(lx - 0.2, 1.2, fz))

	var n_hvac := 0 if platform else (3 if hero else 2)
	for i in n_hvac:
		var hz := lerpf(-hl * 0.55, hl * 0.4, float(i) / maxf(float(n_hvac - 1), 1.0))
		var r := PackedFloat32Array([0.82, 1.15, 0.82, 1.15])
		var pl := Hull.band(PackedFloat32Array([0.0, PI * 0.5, PI, PI * 1.5]), r, r, TOP + 0.44, TOP - 0.02)
		pl = Hull.bevel(pl, func(_a: Plane, _b: Plane) -> float: return 0.06)
		Hull.solid(acc, pl, func(p: Plane) -> String: return "metal_dark", Transform3D(Basis.IDENTITY, Vector3(0, 0, hz)))
	var pz := hl * 0.2
	var base := Vector3(0, TOP + 0.05, pz)
	var apex := Vector3(0, TOP + 1.1, pz + 0.3)
	if not platform:
		for sx: float in [-0.5, 0.5]:
			_bar(acc, base + Vector3(sx, 0, -0.5), apex + Vector3(sx, 0, 0), 0.025)
			_bar(acc, base + Vector3(sx, 0, 0.6), apex + Vector3(sx, 0, 0), 0.025)
		_bar(acc, apex + Vector3(-0.8, 0, 0), apex + Vector3(0.8, 0, 0), 0.035)

	for bz: float in [-hl + 2.6, hl - 2.6]:
		var fr := PackedFloat32Array([1.05, 1.3, 1.05, 1.3])
		var fpl := Hull.band(PackedFloat32Array([0.0, PI * 0.5, PI, PI * 1.5]), fr, fr, FLOOR, 0.3)
		Hull.solid(acc, Hull.bevel(fpl, func(_a: Plane, _b: Plane) -> float: return 0.04),
			func(_p: Plane) -> String: return "metal_dark", Transform3D(Basis.IDENTITY, Vector3(0, 0, bz)))
		for wz: float in [-0.75, 0.75]:
			for sx: float in [-1.0, 1.0]:
				var wprof := PackedVector2Array([Vector2(0, -0.06), Vector2(0.4, -0.06), Vector2(0.46, 0.0), Vector2(0.4, 0.06), Vector2(0, 0.06)])
				var wb := Basis(Vector3.FORWARD, sx * PI * 0.5)
				Lathe.add(acc, wprof, 14, "metal_dark", Transform3D(wb, Vector3(sx * 1.0, 0.42, bz + wz)))
	var node := acc.to_node("TrainCar")
	node.position = spec.get("at", Vector3.ZERO)
	node.rotation.y = float(spec.get("rot_y", 0.0))
	return node


static func _section() -> PackedVector2Array:
	var hw := W * 0.5
	var r := 0.4
	var pts := PackedVector2Array([Vector2(-hw + 0.12, FLOOR), Vector2(hw - 0.12, FLOOR), Vector2(hw, FLOOR + 0.3)])
	for i in 6:
		var a := float(i) / 5.0 * PI * 0.5
		pts.append(Vector2(hw - r + cos(a) * r, TOP - r + sin(a) * r))
	for i in 6:
		var a := PI * 0.5 + float(i) / 5.0 * PI * 0.5
		pts.append(Vector2(-hw + r + cos(a) * r, TOP - r + sin(a) * r))
	pts.append(Vector2(-hw, FLOOR + 0.3))
	return pts


static func _panel(acc: MeshAcc, x: float, sx: float, y0: float, y1: float, z0: float, z1: float, kind: String) -> void:
	if sx > 0.0:
		acc.quad(kind, Vector3(x, y0, z1), Vector3(x, y0, z0), Vector3(x, y1, z0), Vector3(x, y1, z1))
	else:
		acc.quad(kind, Vector3(x, y0, z0), Vector3(x, y0, z1), Vector3(x, y1, z1), Vector3(x, y1, z0))


static func _bar(acc: MeshAcc, a: Vector3, b: Vector3, r: float) -> void:
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized() * r
	var v := d.cross(u).normalized() * r
	var c := [u + v, -u + v, -u - v, u - v]
	for k in 4:
		var p0: Vector3 = c[k]
		var p1: Vector3 = c[(k + 1) % 4]
		if d.cross(p1 - p0).dot(p0 + p1) >= 0.0:
			acc.quad("metal_dark", a + p0, b + p0, b + p1, a + p1)
		else:
			acc.quad("metal_dark", a + p1, b + p1, b + p0, a + p0)


static func _rev(p: PackedVector3Array) -> PackedVector3Array:
	var o := PackedVector3Array(p)
	o.reverse()
	return o
