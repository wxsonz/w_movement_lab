extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")


static func add(acc: MeshAcc, rng: RandomNumberGenerator, top: Vector3, drop: float, r0: float, seg := 7,
		kind := "wood") -> void:
	var drift := Vector3(rng.randf_range(-1, 1), 0.0, rng.randf_range(-1, 1)).normalized() * drop * 0.22
	var phase := rng.randf() * TAU
	var spine := PackedVector3Array()
	for i in seg + 1:
		var t := float(i) / float(seg)
		var wig := Vector3(sin(phase + t * 5.0), 0.0, cos(phase * 1.3 + t * 4.0)) * 0.08 * drop * t
		spine.append(top + Vector3.DOWN * drop * t + drift * t * t + wig)
	var sides := 4
	var rings: Array[PackedVector3Array] = []
	var facing: Array[PackedVector3Array] = []
	for i in spine.size():
		var t := float(i) / float(seg)
		var fwd := (spine[mini(i + 1, seg)] - spine[maxi(i - 1, 0)]).normalized()
		var side := fwd.cross(Vector3.RIGHT).normalized()
		var up := fwd.cross(side).normalized()
		var r := lerpf(r0, r0 * 0.12, t)
		var ring := PackedVector3Array()
		var out := PackedVector3Array()
		for s in sides:
			var a := TAU * float(s) / float(sides)
			out.append(side * cos(a) + up * sin(a))
			ring.append(spine[i] + (side * cos(a) + up * sin(a)) * r)
		rings.append(ring)
		facing.append(out)
	for i in seg:
		var a := rings[i]
		var d := rings[i + 1]
		var an := facing[i]
		var dn := facing[i + 1]
		for s in sides:
			var s2 := (s + 1) % sides
			acc.tri(kind, a[s], d[s], d[s2], an[s], dn[s], dn[s2])
			acc.tri(kind, a[s], d[s2], a[s2], an[s], dn[s2], an[s2])
