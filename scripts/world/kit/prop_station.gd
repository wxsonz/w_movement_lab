extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")
const Hull := preload("res://scripts/world/kit/hull.gd")
const Lathe := preload("res://scripts/world/kit/lathe.gd")

const SIZES := {"lamp": Vector3(0.5, 3.2, 0.9), "bench": Vector3(1.8, 0.85, 0.6),
	"sign": Vector3(2.2, 2.4, 0.2), "vending": Vector3(0.95, 1.85, 0.75), "planter": Vector3(1.2, 0.6, 0.5)}


static func build(spec: Dictionary) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 1))
	var variant: String = spec.get("variant", "lamp")
	if not SIZES.has(variant):
		variant = "lamp"
	var ref: Vector3 = SIZES[variant]
	var size: Vector3 = spec.get("size", ref)
	var k := size / ref
	var t := Transform3D(Basis.from_scale(k), Vector3.ZERO)
	var acc := MeshAcc.new()
	match variant:
		"bench":
			_bench(acc, rng, t)
		"sign":
			_sign(acc, rng, t)
		"vending":
			_vending(acc, t)
		"planter":
			_planter(acc, rng, t)
		_:
			_lamp(acc, t)
	var node := acc.to_node("Station_" + variant)
	node.position = spec.get("at", Vector3.ZERO)
	node.rotation.y = float(spec.get("rot_y", 0.0))
	return node


static func _lamp(acc: MeshAcc, t: Transform3D) -> void:
	_box(acc, _k("metal_dark"), Vector3(0.25, 0.06, 0.26), Vector3(0, 0.06, 0), t, 0.02, false)
	Lathe.add(acc, PackedVector2Array([Vector2(0.075, 0.12), Vector2(0.075, 0.2), Vector2(0.06, 0.22)]), 10,
		"metal_dark", t)
	var pole := Lathe.add(acc, PackedVector2Array([Vector2(0.06, 0.12), Vector2(0.045, 2.95)]), 10, "metal_dark", t)
	acc.add_convex(pole)
	_box(acc, _k("metal_dark"), Vector3(0.025, 0.025, 0.25), Vector3(0, 2.98, -0.25), t, 0.0, false)
	var head := Vector3(0, 2.98, -0.5)
	_box(acc, _k("metal_dark"), Vector3(0.13, 0.12, 0.14), head, t, 0.015, false)
	var cap := Hull.band(_ang4(), _r4(0.02, 0.02), _r4(0.15, 0.17), 0.22, 0.10)
	Hull.solid(acc, cap, _k("metal_dark"), t * Transform3D(Basis.IDENTITY, head), false)
	_box(acc, _k("lantern_glow"), Vector3(0.095, 0.075, 0.006), Vector3(0, 2.98, -0.645), t, 0.0, false)


static func _bench(acc: MeshAcc, rng: RandomNumberGenerator, t: Transform3D) -> void:
	var j := rng.randf_range(-0.015, 0.015)
	for sx: float in [-1.0, 1.0]:
		_box(acc, _k("metal_dark"), Vector3(0.03, 0.2, 0.3), Vector3(sx * 0.87, 0.2, 0.0), t, 0.0, false)
		_box(acc, _k("metal_dark"), Vector3(0.03, 0.22, 0.03), Vector3(sx * 0.84, 0.63 + j, 0.27), t, 0.0, false)
	for z: float in [-0.21, 0.0, 0.21]:
		_box(acc, _k("wood"), Vector3(0.9, 0.04, 0.09), Vector3(0, 0.42, z), t, 0.008, false)
	_box(acc, _k("wood"), Vector3(0.9, 0.04, 0.03), Vector3(0, 0.58 + j, 0.27), t, 0.0, false)
	_box(acc, _k("wood"), Vector3(0.9, 0.04, 0.03), Vector3(0, 0.74 + j, 0.27), t, 0.0, false)
	_box(acc, _k(""), Vector3(0.87, 0.04, 0.3), Vector3(0, 0.42, 0), t, 0.0, true)


static func _sign(acc: MeshAcc, rng: RandomNumberGenerator, t: Transform3D) -> void:
	var by := 2.1 + rng.randf_range(-0.04, 0.04)
	var post_h := (by - 0.28) * 0.5
	for sx: float in [-1.0, 1.0]:
		_box(acc, _k("metal_dark"), Vector3(0.045, post_h, 0.045), Vector3(sx * 0.8, post_h, 0.0), t, 0.0, true)
		_box(acc, _k("metal_dark"), Vector3(0.12, 0.03, 0.12), Vector3(sx * 0.8, 0.03, 0.0), t, 0.0, false)
	_box(acc, _k("train_body"), Vector3(1.1, 0.3, 0.1), Vector3(0, by, 0.0), t, 0.02, true)
	_box(acc, _k("metal_dark"), Vector3(1.12, 0.015, 0.012), Vector3(0, by + 0.3, -0.11), t, 0.0, false)
	_box(acc, _k("metal_dark"), Vector3(1.12, 0.015, 0.012), Vector3(0, by - 0.3, -0.11), t, 0.0, false)
	_box(acc, _k("metal_dark"), Vector3(0.015, 0.3, 0.012), Vector3(-1.11, by, -0.11), t, 0.0, false)
	_box(acc, _k("metal_dark"), Vector3(0.015, 0.3, 0.012), Vector3(1.11, by, -0.11), t, 0.0, false)


static func _vending(acc: MeshAcc, t: Transform3D) -> void:
	_box(acc, _k("train_body"), Vector3(0.475, 0.925, 0.375), Vector3(0, 0.925, 0), t, 0.04, true)
	_box(acc, _k("lantern_glow"), Vector3(0.33, 0.36, 0.004), Vector3(0, 1.3, -0.374), t, 0.0, false)
	_box(acc, _k("glass"), Vector3(0.345, 0.375, 0.004), Vector3(0, 1.3, -0.385), t, 0.0, false)
	_box(acc, _k("metal_dark"), Vector3(0.04, 0.08, 0.02), Vector3(0.4, 1.3, -0.395), t, 0.0, false)
	_box(acc, _k("metal_dark"), Vector3(0.22, 0.09, 0.02), Vector3(0, 0.25, -0.395), t, 0.0, false)


static func _planter(acc: MeshAcc, rng: RandomNumberGenerator, t: Transform3D) -> void:
	var top_moss := func(p: Plane) -> String: return "moss_top" if p.normal.y > 0.8 else "rock_tuff"
	_box(acc, top_moss, Vector3(0.6, 0.3, 0.25), Vector3(0, 0.3, 0), t, 0.025, true)
	var clumps: int = 3 + rng.randi() % 2
	for i in clumps:
		var x := lerpf(-0.42, 0.42, float(i) / float(clumps - 1)) + rng.randf_range(-0.05, 0.05)
		var c := Vector3(x, 0.59, rng.randf_range(-0.1, 0.1))
		var pl := Hull.boulder(rng, Vector3(0.3, 0.1, 0.22), 2, 0.02)
		Hull.solid(acc, pl, _k("moss_top"), t * Transform3D(Basis.IDENTITY, c), false)


static func _box(acc: MeshAcc, kind_of: Callable, half: Vector3, pos: Vector3, t: Transform3D, bevel_w: float,
		collide: bool) -> void:
	var pl: Array[Plane] = Hull.band(_ang4(), _r4(half.x, half.z), _r4(half.x, half.z), half.y, -half.y)
	if bevel_w > 0.0:
		pl = Hull.bevel(pl, func(_a: Plane, _b: Plane) -> float: return bevel_w)
	Hull.solid(acc, pl, kind_of, t * Transform3D(Basis.IDENTITY, pos), collide)


static func _k(kind: String) -> Callable:
	return func(_p: Plane) -> String: return kind


static func _ang4() -> PackedFloat32Array:
	return PackedFloat32Array([0.0, PI * 0.5, PI, PI * 1.5])


static func _r4(a: float, b: float) -> PackedFloat32Array:
	return PackedFloat32Array([a, b, a, b])
