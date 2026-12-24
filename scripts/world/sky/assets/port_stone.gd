extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")
const Hull := preload("res://scripts/world/kit/hull.gd")
const Underside := preload("res://scripts/world/sky/assets/underside.gd")

const SIZES := {"rock": Vector3(1.67, 1.05, 1.71), "ember_rock": Vector3(1.49, 1.15, 1.63),
	"standing_stone": Vector3(0.94, 3.6, 1.01), "floatstone": Vector3(1.4, 2.15, 1.52)}


static func build(spec: Dictionary) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 1))
	var variant: String = spec.get("variant", "rock")
	var size: Vector3 = spec.get("size", SIZES.get(variant, Vector3.ONE))
	var acc := MeshAcc.new()
	var mossy := func(p: Plane) -> String: return "moss_top" if p.normal.y > 0.8 else "rock_slate"
	match variant:
		"standing_stone":
			var pl := Hull.boulder(rng, size, 5, 0.0, false, 5)
			var cut := Vector3(0.7, 0.7, 0.1).normalized()
			pl.append(Plane(cut, cut.dot(Vector3(size.x * 0.2, size.y * 0.9, 0.0))))
			pl = Hull.bevel(pl, func(_a: Plane, _b: Plane) -> float: return 0.035)
			Hull.solid(acc, pl, func(_p: Plane) -> String: return "rock_slate")
		"ember_rock":
			var half := Vector3(size.x * 0.52, size.y, size.z)
			for side: float in [-1.0, 1.0]:
				var pl := Hull.boulder(rng, half, 4, size.y * 0.04)
				Hull.solid(acc, pl, func(_p: Plane) -> String: return "rock_tuff",
					Transform3D(Basis(Vector3.FORWARD, -side * 0.06), Vector3(side * size.x * 0.25, 0, 0)))
			var seam := Hull.band(PackedFloat32Array([0.0, PI * 0.5, PI, PI * 1.5]),
				PackedFloat32Array([0.05, size.z * 0.3, 0.05, size.z * 0.3]),
				PackedFloat32Array([0.06, size.z * 0.36, 0.06, size.z * 0.36]), size.y * 0.75, 0.0)
			Hull.solid(acc, seam, func(_p: Plane) -> String: return "lantern_glow", Transform3D.IDENTITY, false)
		"floatstone":
			var top_h := size.y * 0.42
			var pl := Hull.boulder(rng, Vector3(size.x, top_h, size.z), 4, top_h * 0.06, true, 7)
			var base_y := size.y - top_h
			Hull.solid(acc, pl, mossy, Transform3D(Basis.IDENTITY, Vector3(0, base_y, 0)))
			var ang := Hull.ring_angles(rng, 7, 0.2)
			var rad := PackedFloat32Array()
			for a in ang:
				rad.append(Hull.ellipse_r(a, size.x * 0.4, size.z * 0.4))
			Underside.add(acc, rng, ang, rad, base_y + 0.02, base_y - 0.02, {"roots": 3, "drips": 1})
		_:
			var pl := Hull.boulder(rng, size, 6, size.y * 0.05)
			Hull.solid(acc, pl, mossy)
			var chip := Hull.boulder(rng, size * 0.32, 3, size.y * 0.02)
			var a := rng.randf() * TAU
			Hull.solid(acc, chip, mossy, Transform3D(Basis(Vector3.UP, a),
				Vector3(cos(a) * size.x * 0.55, 0, sin(a) * size.z * 0.55)))
	var node := acc.to_node("Stone_" + variant)
	node.position = spec.get("at", Vector3.ZERO)
	node.rotation.y = float(spec.get("rot_y", 0.0))
	return node
