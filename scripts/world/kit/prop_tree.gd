extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")
const Hull := preload("res://scripts/world/kit/hull.gd")

const SIZES := {"pine": Vector3(3.2, 4.0, 3.0), "bonsai": Vector3(1.2, 1.3, 1.0), "snag": Vector3(1.6, 2.6, 1.4)}


static func build(spec: Dictionary) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 1))
	var variant: String = spec.get("variant", "pine")
	var size: Vector3 = spec.get("size", SIZES.get(variant, Vector3.ONE))
	var acc := MeshAcc.new()
	match variant:
		"bonsai":
			_bonsai(acc, rng, size)
		"snag":
			_snag(acc, rng, size)
		_:
			_pine(acc, rng, size)
	var node := acc.to_node("Tree_" + variant)
	var at: Vector3 = spec.get("at", Vector3.ZERO)
	node.position = at
	node.rotation.y = float(spec.get("rot_y", 0.0))
	return node


static func _pine(acc: MeshAcc, rng: RandomNumberGenerator, size: Vector3) -> void:
	var k := size.y / 4.0
	var kw := size.x / 3.2
	var joints := _trunk(acc, rng, 3.3 * k, 0.17 * kw, 4, 0.16, 0.3, Transform3D.IDENTITY, true)
	for j: int in [1, 2, 3]:
		var jt: Transform3D = joints[j]
		var phi := float(j - 1) * TAU / 3.0 + rng.randf_range(-0.35, 0.35)
		var tilt := rng.randf_range(1.0, 1.15)
		var blen := rng.randf_range(1.0, 1.25) * kw
		var bxf := Transform3D(Basis(Vector3.UP, phi) * Basis(Vector3.BACK, -tilt), jt.origin)
		_stick(acc, rng, blen, 0.07 * kw, 0.04 * kw, bxf)
		var tip := bxf.origin + bxf.basis * Vector3(0.0, blen, 0.0)
		_pad(acc, rng, rng.randf_range(1.15, 1.4) * kw, 0.36 * k, tip)
	var top: Transform3D = joints.back()
	_pad(acc, rng, rng.randf_range(1.3, 1.6) * kw, 0.4 * k, top.origin + Vector3(0.0, 0.1 * k, 0.0))


static func _bonsai(acc: MeshAcc, rng: RandomNumberGenerator, size: Vector3) -> void:
	var k := size.y / 1.3
	var kw := size.x / 1.2
	var pot_h := size.y * 0.3
	var kz := rng.randf_range(0.85, 1.0)
	var ang := Hull.ring_angles(rng, 6, 0.05)
	var rt := PackedFloat32Array()
	var rb := PackedFloat32Array()
	for a in ang:
		rt.append(Hull.ellipse_r(a, size.x * 0.42, size.z * 0.42 * kz))
		rb.append(Hull.ellipse_r(a, size.x * 0.36, size.z * 0.36 * kz))
	var pot := Hull.bevel(Hull.band(ang, rt, rb, pot_h, 0.0), func(_a: Plane, _b: Plane) -> float: return 0.025)
	Hull.solid(acc, pot, func(p: Plane) -> String: return "moss_top" if p.normal.y > 0.8 else "rock_slate")
	var joints := _trunk(acc, rng, 0.75 * k, 0.09 * kw, 3, 0.25, 0.4,
		Transform3D(Basis.IDENTITY, Vector3(0.0, pot_h - 0.02, 0.0)), true)
	for j: int in [1, 2, 3]:
		var jt: Transform3D = joints[j]
		var c := jt.origin + Vector3(rng.randf_range(-0.14, 0.14) * kw, 0.0, rng.randf_range(-0.14, 0.14) * kw)
		_pad(acc, rng, 0.56 * kw * rng.randf_range(0.9, 1.15), 0.2 * k, c)


static func _snag(acc: MeshAcc, rng: RandomNumberGenerator, size: Vector3) -> void:
	var k := size.y / 2.6
	var kw := size.x / 1.6
	var joints := _trunk(acc, rng, 2.5 * k, 0.2 * kw, 4, 0.22, 0.6, Transform3D.IDENTITY, true)
	for n in rng.randi_range(2, 3):
		var jt: Transform3D = joints[1 + n]
		var phi := float(n) * TAU / 2.5 + rng.randf_range(-0.3, 0.3)
		var tilt := rng.randf_range(1.1, 1.35)
		var blen := rng.randf_range(0.8, 1.1) * k
		var bxf := Transform3D(Basis(Vector3.UP, phi) * Basis(Vector3.BACK, -tilt), jt.origin)
		_stick(acc, rng, blen, 0.07 * kw, 0.03 * kw, bxf)


static func _trunk(acc: MeshAcc, rng: RandomNumberGenerator, h: float, r0: float, nseg: int, bend: float,
		twist: float, root: Transform3D, collide: bool) -> Array[Transform3D]:
	var joints: Array[Transform3D] = []
	var kz := rng.randf_range(0.85, 1.0)
	var pos := Vector3.ZERO
	var b := Basis.IDENTITY
	for i in nseg:
		var seg_h := h / float(nseg) * rng.randf_range(0.9, 1.1)
		var rb := r0 * (1.0 - 0.12 * float(i))
		var rtp := rb * 0.88
		var ang := Hull.ring_angles(rng, 6, 0.06)
		var rt := PackedFloat32Array()
		var rbot := PackedFloat32Array()
		for a in ang:
			rt.append(Hull.ellipse_r(a, rtp, rtp * kz))
			rbot.append(Hull.ellipse_r(a, rb, rb * kz))
		var xf := root * Transform3D(b, pos)
		joints.append(xf)
		Hull.solid(acc, Hull.band(ang, rt, rbot, seg_h, 0.0), func(_p: Plane) -> String: return "wood", xf, collide)
		pos += b * Vector3(0.0, seg_h, 0.0)
		var ax := rng.randf() * TAU
		var flip := 1.0 if rng.randf() < 0.5 else -1.0
		b = b * Basis(Vector3(cos(ax), 0.0, sin(ax)), bend * rng.randf_range(0.5, 1.0) * flip)
		b = b * Basis(Vector3.UP, rng.randf_range(-twist, twist))
	joints.append(root * Transform3D(b, pos))
	return joints


static func _stick(acc: MeshAcc, rng: RandomNumberGenerator, blen: float, r_base: float, r_tip: float,
		xf: Transform3D) -> void:
	var ang := Hull.ring_angles(rng, 6, 0.1)
	var rt := PackedFloat32Array()
	var rb := PackedFloat32Array()
	for a in ang:
		rt.append(r_tip)
		rb.append(r_base)
	Hull.solid(acc, Hull.band(ang, rt, rb, blen, 0.0), func(_p: Plane) -> String: return "wood", xf, false)


static func _pad(acc: MeshAcc, rng: RandomNumberGenerator, w: float, th: float, centre: Vector3) -> void:
	var pl := Hull.boulder(rng, Vector3(w, th, w * rng.randf_range(0.92, 1.0)), 1, th * 0.12, true, 6)
	var ry := rng.randf() * TAU
	var bottom := centre - Vector3.UP * th * 0.5
	Hull.solid(acc, pl, func(_p: Plane) -> String: return "moss_top", Transform3D(Basis(Vector3.UP, ry), bottom), false)
