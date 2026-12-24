extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")
const Lathe := preload("res://scripts/world/kit/lathe.gd")
const Hull := preload("res://scripts/world/kit/hull.gd")

const SEG := 28


static func build(spec: Dictionary) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 1))
	var size: Vector3 = spec.get("size", Vector3(1.4, 1.85, 1.4))
	var h := size.y
	var rc := (size.x + size.z) * 0.25
	var acc := MeshAcc.new()
	var lean := Basis(Vector3(1, 0, 0), rng.randf_range(-0.05, 0.05))

	var rs := rc * 0.24
	var y_gill := h * 0.72
	var stem := PackedVector2Array([Vector2(0, -0.05), Vector2(rs * 1.55, -0.05), Vector2(rs * 1.6, h * 0.05),
		Vector2(rs * 1.3, h * 0.12), Vector2(rs * 1.0, h * 0.25), Vector2(rs * 0.92, h * 0.45),
		Vector2(rs * 0.95, h * 0.6), Vector2(rs * 0.9, y_gill + 0.02)])
	var stem_pts := Lathe.add(acc, stem, SEG, "mushroom_stem", Transform3D(lean, Vector3.ZERO))
	acc.add_convex(stem_pts)
	var skirt := PackedVector2Array([Vector2(rs * 0.96, h * 0.56), Vector2(rs * 1.75, h * 0.5),
		Vector2(rs * 1.8, h * 0.52), Vector2(rs * 0.96, h * 0.6)])
	Lathe.add(acc, skirt, SEG, "mushroom_stem", Transform3D(lean, Vector3.ZERO))

	var y_rim := h * 0.74
	var flat := rc * 0.42
	var cap := PackedVector2Array([Vector2(0, y_gill), Vector2(rs * 1.0, y_gill), Vector2(rc * 0.7, y_rim - h * 0.015),
		Vector2(rc * 0.98, y_rim), Vector2(rc, y_rim + h * 0.03), Vector2(rc * 0.96, y_rim + h * 0.09),
		Vector2(rc * 0.82, y_rim + h * 0.17), Vector2(rc * 0.62, h * 0.97), Vector2(flat, h), Vector2(0, h)])
	var cap_pts := Lathe.add(acc, cap, SEG, "mushroom_cap", Transform3D(lean, Vector3.ZERO))
	acc.add_convex(cap_pts)
	for i in 14:
		var a := TAU * float(i) / 14.0
		var o := Vector3(cos(a), 0, sin(a))
		var p0 := lean * (o * rs * 1.05 + Vector3.UP * (y_gill - 0.01))
		var p1 := lean * (o * rc * 0.92 + Vector3.UP * (y_rim - 0.01))
		var side := lean * Vector3(-o.z, 0, o.x) * 0.012
		acc.quad("rock_underside", p0 - side, p1 - side, p1 + side, p0 + side)
	for i in rng.randi_range(6, 9):
		var a := rng.randf() * TAU
		var t := rng.randf_range(0.25, 0.85)
		var r := lerpf(rc * 0.62, rc * 0.96, t)
		var y := lerpf(h * 0.97, y_rim + h * 0.09, t)
		var nrm := Vector3(cos(a) * (h * 0.12), rc * 0.34, sin(a) * (h * 0.12)).normalized()
		var c := lean * (Vector3(cos(a) * r, y, sin(a) * r) + nrm * 0.02)
		var ns := lean * nrm
		var s := rc * rng.randf_range(0.06, 0.11)
		var tu := ns.cross(Vector3.UP).normalized()
		var tv := ns.cross(tu)
		var hexp := PackedVector3Array()
		for k in 6:
			var ka := TAU * float(k) / 6.0
			hexp.append(c + (tu * cos(ka) + tv * sin(ka)) * s)
		if (hexp[1] - hexp[0]).cross(hexp[2] - hexp[0]).dot(ns) < 0.0:
			hexp.reverse()
		acc.poly("mushroom_stem", hexp, ns)
	var node := acc.to_node("Toadstool")
	node.position = spec.get("at", Vector3.ZERO)
	node.rotation.y = float(spec.get("rot_y", 0.0))
	return node
