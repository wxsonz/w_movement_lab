extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")
const Hull := preload("res://scripts/world/kit/hull.gd")

const SIZES := {"pillar": Vector3(0.7, 2.4, 0.7), "drum": Vector3(1.6, 0.75, 0.75),
	"arch": Vector3(3.2, 3.0, 0.7), "rubble": Vector3(1.4, 0.45, 1.2)}


static func build(spec: Dictionary) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 1))
	var variant: String = spec.get("variant", "pillar")
	var size: Vector3 = spec.get("size", SIZES.get(variant, Vector3.ONE))
	var acc := MeshAcc.new()
	match variant:
		"drum":
			_drum(acc, rng, size)
		"arch":
			_arch(acc, rng, size)
		"rubble":
			_rubble(acc, rng, size)
		_:
			_pillar(acc, rng, size)
	var node := acc.to_node("Ruin_" + variant)
	var at: Vector3 = spec.get("at", Vector3.ZERO)
	node.position = at
	node.rotation.y = float(spec.get("rot_y", 0.0))
	return node


static func _pillar(acc: MeshAcc, rng: RandomNumberGenerator, size: Vector3) -> void:
	var bh := size.y * 0.1
	Hull.solid(acc, _box(size.x * 0.5, bh * 0.5, size.z * 0.5, 0.03), _top_kind("rock_tuff"),
		Transform3D(Basis.IDENTITY, Vector3(0.0, bh * 0.5, 0.0)))
	var rr := size.x * 0.36
	var kz := rng.randf_range(0.86, 1.0)
	var ang := Hull.ring_angles(rng, 12, 0.08)
	var rt := PackedFloat32Array()
	var rb := PackedFloat32Array()
	var rf := PackedFloat32Array()
	for a in ang:
		rt.append(Hull.ellipse_r(a, rr * 0.88, rr * kz * 0.88))
		rb.append(Hull.ellipse_r(a, rr, rr * kz))
		rf.append(Hull.ellipse_r(a, rr * 1.16, rr * kz * 1.16))
	Hull.solid(acc, Hull.band(ang, rf, rf, bh + size.y * 0.035, bh), func(_p: Plane) -> String: return "rock_tuff",
		Transform3D.IDENTITY, false)
	var shaft := Hull.band(ang, rt, rb, size.y * 0.96, bh)
	for _c in rng.randi_range(2, 3):
		var dir := Vector3(rng.randf_range(-0.5, 0.5), 1.0, rng.randf_range(-0.5, 0.5)).normalized()
		_cut(shaft, dir, size.y * rng.randf_range(0.06, 0.2))
	Hull.solid(acc, shaft, func(p: Plane) -> String: return "moss_top" if p.normal.y > 0.8 else "rock_rune")


static func _drum(acc: MeshAcc, rng: RandomNumberGenerator, size: Vector3) -> void:
	var span := size.x
	var ang := Hull.ring_angles(rng, 12, 0.1)
	var r := PackedFloat32Array()
	for a in ang:
		r.append(Hull.ellipse_r(a, size.y * 0.5, size.z * 0.5) * rng.randf_range(0.96, 1.0))
	var pl := Hull.band(ang, r, r, span * 0.5, -span * 0.5)
	var end := 1.0 if rng.randf() < 0.5 else -1.0
	var dir := Vector3(rng.randf_range(-0.4, 0.4), end, rng.randf_range(-0.4, 0.4)).normalized()
	_cut(pl, dir, size.y * rng.randf_range(0.16, 0.26))
	pl = Hull.bevel(pl, func(_a: Plane, _b: Plane) -> float: return 0.02)
	var xf := Transform3D(Basis(Vector3.BACK, -PI * 0.5) * Basis(Vector3.UP, rng.randf() * TAU),
		Vector3(0.0, size.y * 0.5 - size.y * 0.04, 0.0))
	Hull.solid(acc, pl, func(p: Plane) -> String: return "rock_tuff" if absf(p.normal.y) > 0.8 else "rock_rune", xf)


static func _arch(acc: MeshAcc, rng: RandomNumberGenerator, size: Vector3) -> void:
	var hw := size.x * 0.5
	var pw := size.x * 0.1875
	var px := hw - pw
	var lt := size.y * 0.14
	var ph := size.y - lt
	var hz := size.z * 0.5
	for sx: float in [-1.0, 1.0]:
		Hull.solid(acc, _box(pw, ph * 0.5, hz, 0.03), _top_kind("rock_rune"),
			Transform3D(Basis.IDENTITY, Vector3(sx * px, ph * 0.5, 0.0)))
	if rng.randf() < 0.5:
		Hull.solid(acc, _box(hw, lt * 0.5, hz, 0.03), _top_kind("rock_rune"),
			Transform3D(Basis.IDENTITY, Vector3(0.0, ph + lt * 0.5, 0.0)))
		return
	var cut_x := size.x * 0.0625
	var lh := (hw - cut_x) * 0.5
	Hull.solid(acc, _box(lh, lt * 0.5, hz, 0.03), _top_kind("rock_rune"),
		Transform3D(Basis.IDENTITY, Vector3(-(hw + cut_x) * 0.5, ph + lt * 0.5, 0.0)))
	var a := 0.5
	var hl := hw * 0.5
	var ht := lt * 0.5
	var cx := size.x * 0.0625
	var cy := hl * sin(a) + ht * cos(a) - 0.02
	Hull.solid(acc, _box(hl, ht, hz, 0.03), _top_kind("rock_tuff"),
		Transform3D(Basis(Vector3.BACK, a), Vector3(cx, cy, 0.0)))


static func _rubble(acc: MeshAcc, rng: RandomNumberGenerator, size: Vector3) -> void:
	var kind := _top_kind("rock_tuff")
	var big := Hull.boulder(rng, Vector3(size.x * 0.5, size.y * 0.85, size.z * 0.4), 2, size.y * 0.04)
	Hull.solid(acc, big, kind, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3.ZERO))
	for i in rng.randi_range(2, 5):
		var bs := Vector3(size.x * rng.randf_range(0.2, 0.3), size.y * rng.randf_range(0.4, 0.6),
			size.z * rng.randf_range(0.22, 0.32))
		var a := rng.randf() * TAU
		var spot := Vector3(cos(a) * size.x * 0.36, 0.0, (1.0 if i % 2 == 0 else -1.0) * size.z * 0.4)
		var blk := Hull.boulder(rng, bs, 1, size.y * 0.03)
		Hull.solid(acc, blk, kind, Transform3D(Basis(Vector3.UP, a), spot), false)


static func _box(hx: float, hy: float, hz: float, bev: float) -> Array[Plane]:
	var pl: Array[Plane] = [Plane(Vector3.RIGHT, hx), Plane(Vector3.LEFT, hx), Plane(Vector3.UP, hy),
		Plane(Vector3.DOWN, hy), Plane(Vector3.BACK, hz), Plane(Vector3.FORWARD, hz)]
	return Hull.bevel(pl, func(_a: Plane, _b: Plane) -> float: return bev)


static func _cut(pl: Array[Plane], dir: Vector3, depth: float) -> void:
	var top := -INF
	for p in Hull.points(pl):
		top = maxf(top, dir.dot(p))
	pl.append(Plane(dir, top - depth))


static func _top_kind(side: String) -> Callable:
	return func(p: Plane) -> String: return "moss_top" if p.normal.y > 0.8 else side
