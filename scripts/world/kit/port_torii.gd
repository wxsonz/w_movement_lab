extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")
const Hull := preload("res://scripts/world/kit/hull.gd")
const Lathe := preload("res://scripts/world/kit/lathe.gd")


static func build(spec: Dictionary) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 1))
	var sc: float = (spec.get("size", Vector3.ONE) as Vector3).x
	var broken: bool = spec.get("variant", "") == "broken"
	var acc := MeshAcc.new()
	var half_w := 2.45 * sc
	var col_h := 4.8 * sc
	var lean := 0.025
	for sx: float in [-1.0, 1.0]:
		var foot := Vector3(sx * half_w, 0, 0)
		var pl := Hull.band(_ang(8), _const(8, 0.5 * sc), _const(8, 0.56 * sc), 0.62 * sc, 0.0)
		pl = Hull.bevel(pl, func(p: Plane, q: Plane) -> float: return 0.05 * sc if p.normal.y > 0.9 or q.normal.y > 0.9 else 0.0)
		Hull.solid(acc, pl, func(_p: Plane) -> String: return "rock_slate", Transform3D(Basis.IDENTITY, foot))
		var b := Basis(Vector3.FORWARD, sx * lean)
		var base := foot + Vector3.UP * 0.62 * sc
		var p_h := col_h - 0.62 * sc
		var prof := PackedVector2Array([Vector2(0.3 * sc, 0), Vector2(0.3 * sc, p_h * 0.5), Vector2(0.26 * sc, p_h)])
		var pts := Lathe.add(acc, prof, 20, "shrine_red", Transform3D(b, base))
		acc.add_convex(pts)
		var band := PackedVector2Array([Vector2(0.315 * sc, 0), Vector2(0.315 * sc, 0.32 * sc)])
		Lathe.add(acc, band, 20, "metal_dark", Transform3D(b, base))
	_beam(acc, -3.1 * sc, 3.1 * sc, 3.85 * sc, Vector2(0.32, 0.28) * sc, 0.0, "shrine_red", true, 6)
	for sx: float in [-1.0, 1.0]:
		var w := Hull.band(_ang(4, PI * 0.25), _const(4, 0.07 * sc), _const(4, 0.07 * sc), 0.2 * sc, -0.2 * sc)
		Hull.solid(acc, w, func(_p: Plane) -> String: return "wood",
			Transform3D(Basis.IDENTITY, Vector3(sx * (half_w + 0.42 * sc), 3.85 * sc, 0.0)), false)
	var end_l := -3.55 * sc
	var end_r := 3.55 * sc if not broken else 2.2 * sc
	_beam(acc, end_l, end_r, 4.72 * sc, Vector2(0.48, 0.3) * sc, 0.22 * sc, "shrine_red", true, 14)
	_beam(acc, end_l - 0.1 * sc, end_r + (0.1 * sc if not broken else 0.0), 4.98 * sc, Vector2(0.62, 0.2) * sc,
		0.3 * sc, "metal_dark", true, 14)
	if not broken:
		var r := PackedFloat32Array([0.24 * sc, 0.09 * sc, 0.24 * sc, 0.09 * sc])
		var post := Hull.band(_ang(4), r, r, 4.62 * sc, 3.98 * sc)
		Hull.solid(acc, post, func(_p: Plane) -> String: return "metal_dark", Transform3D.IDENTITY, false)
	var node := acc.to_node("Torii")
	node.position = spec.get("at", Vector3.ZERO)
	node.rotation.y = float(spec.get("rot_y", 0.0))
	return node


static func _beam(acc: MeshAcc, x0: float, x1: float, y: float, cs: Vector2, rise: float, kind: String,
		collide: bool, seg: int) -> void:
	var span := maxf(absf(x0), absf(x1))
	var prev := PackedVector3Array()
	for i in seg + 1:
		var x := lerpf(x0, x1, float(i) / float(seg))
		var yy := y + rise * pow(absf(x) / span, 2.2)
		var hz := cs.x * 0.5
		var hy := cs.y * 0.5
		var ring := PackedVector3Array([Vector3(x, yy - hy, -hz), Vector3(x, yy - hy, hz), Vector3(x, yy + hy, hz), Vector3(x, yy + hy, -hz)])
		if i > 0:
			var pts := PackedVector3Array()
			for k in 4:
				var a := prev[k]
				var b := prev[(k + 1) % 4]
				var c := ring[(k + 1) % 4]
				var d := ring[k]
				acc.quad(kind, a, d, c, b)
				pts.append(a)
				pts.append(d)
			if collide:
				acc.add_convex(pts)
		if i == 0:
			acc.quad(kind, ring[0], ring[1], ring[2], ring[3])
		if i == seg:
			acc.quad(kind, ring[0], ring[3], ring[2], ring[1])
		prev = ring


static func _ang(n: int, off := 0.0) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	for i in n:
		a.append(off + TAU * float(i) / float(n))
	return a


static func _const(n: int, v: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	for i in n:
		a.append(v)
	return a
