extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")
const Hull := preload("res://scripts/world/kit/hull.gd")
const Crystal := preload("res://scripts/world/sky/assets/crystal.gd")

const SIZES := {"mana": Vector3(1.29, 1.75, 1.04), "spire": Vector3(2.85, 5.2, 2.47), "shard": Vector3(0.86, 1.9, 0.76)}


static func build(spec: Dictionary) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 1))
	var variant: String = spec.get("variant", "mana")
	var size: Vector3 = spec.get("size", SIZES.get(variant, Vector3.ONE))
	var acc := MeshAcc.new()
	var foot := minf(size.x, size.z)
	var base_h := minf(size.y * (0.12 if variant != "shard" else 0.08), foot * 0.25)
	var reach := foot * 0.5
	Hull.solid(acc, Hull.boulder(rng, Vector3(size.x * 0.8, base_h, size.z * 0.8), 3, base_h * 0.12),
		func(p: Plane) -> String: return "moss_top" if p.normal.y > 0.9 else "rock_slate")
	match variant:
		"spire":
			_grow(acc, rng, reach, Vector3(0, base_h * 0.5, 0), Vector3(0.05, 1, 0.03), foot * 0.2, size.y * 0.7, size.y * 0.24)
			for i in 6:
				var a := TAU * float(i) / 6.0 + rng.randf_range(-0.3, 0.3)
				var out := Vector3(cos(a), 0, sin(a))
				var s := rng.randf_range(0.3, 0.55)
				_grow(acc, rng, reach, out * foot * 0.22 + Vector3(0, base_h * 0.4, 0), (Vector3.UP + out * rng.randf_range(0.3, 0.7)),
					foot * 0.1 * s * 1.6, size.y * s * 0.55, size.y * s * 0.2)
		"shard":
			_grow(acc, rng, reach, Vector3(0, base_h * 0.4, 0), Vector3(0.12, 1, 0.06), foot * 0.17, size.y * 0.66, size.y * 0.28, 5)
			for i in 2:
				var a := rng.randf() * TAU
				var out := Vector3(cos(a), 0, sin(a))
				_grow(acc, rng, reach, out * foot * 0.2 + Vector3(0, base_h * 0.3, 0), Vector3.UP + out * 0.8,
					foot * 0.07, size.y * 0.18, size.y * 0.1, 5)
		_:
			var n := rng.randi_range(4, 6)
			_grow(acc, rng, reach, Vector3(0, base_h * 0.4, 0), Vector3(0.05, 1, 0.0), foot * 0.16, size.y * 0.58, size.y * 0.22)
			for i in n - 1:
				var a := TAU * float(i) / float(n - 1) + rng.randf_range(-0.4, 0.4)
				var out := Vector3(cos(a), 0, sin(a))
				var s := rng.randf_range(0.45, 0.8)
				_grow(acc, rng, reach, out * foot * 0.15 + Vector3(0, base_h * 0.3, 0), Vector3.UP + out * rng.randf_range(0.35, 0.9),
					foot * 0.12 * s * 1.2, size.y * s * 0.5, size.y * s * 0.18)
	var node := acc.to_node("Crystal_" + variant)
	node.position = spec.get("at", Vector3.ZERO)
	node.rotation.y = float(spec.get("rot_y", 0.0))
	return node


static func _grow(acc: MeshAcc, rng: RandomNumberGenerator, reach: float, at: Vector3, dir: Vector3, r: float,
		len: float, tip: float, sides := 6) -> void:
	var d := dir.normalized()
	var flat := Vector2(d.x, d.z)
	var room := maxf(reach - Vector2(at.x, at.z).length() - r, 0.0)
	var l := len + tip
	if flat.length() * l > room and flat.length() > 1e-4:
		var s := room / l
		var hz := flat.normalized() * s
		d = Vector3(hz.x, sqrt(maxf(1.0 - s * s, 0.0)), hz.y)
	var b := Crystal.basis_along(d, rng.randf() * TAU)
	Hull.solid(acc, Crystal.planes(rng, r, len, tip, sides), func(_p: Plane) -> String: return "crystal_glow",
		Transform3D(b, at - b.y * r * 0.6))
