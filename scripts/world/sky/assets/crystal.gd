extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")
const Hull := preload("res://scripts/world/kit/hull.gd")


static func planes(rng: RandomNumberGenerator, r: float, len: float, tip: float, sides := 6) -> Array[Plane]:
	var ang := Hull.ring_angles(rng, sides, 0.18)
	var pl: Array[Plane] = [Plane(Vector3.DOWN, 0.0)]
	for a in ang:
		var rr := r * rng.randf_range(0.85, 1.1)
		pl.append(Hull.ring_side(a, rr, len, rr * 0.92, 0.0))
		pl.append(Hull.ring_side(a + rng.randf_range(-0.12, 0.12), rr, len, 0.0, len + tip * rng.randf_range(0.85, 1.1)))
	return Hull.bevel(pl, func(_a: Plane, _b: Plane) -> float: return r * 0.06, 30.0)


static func add(acc: MeshAcc, rng: RandomNumberGenerator, xf: Transform3D, r: float, len: float, tip: float,
		kind := "crystal_glow", collide := true) -> void:
	Hull.solid(acc, planes(rng, r, len, tip), func(_p: Plane) -> String: return kind, xf, collide)


static func basis_along(dir: Vector3, spin: float) -> Basis:
	var y := dir.normalized()
	var x := Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.FORWARD
	var z := x.cross(y).normalized()
	x = y.cross(z).normalized()
	return Basis(x, y, z) * Basis(Vector3.UP, spin)
