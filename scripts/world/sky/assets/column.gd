extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")
const Hull := preload("res://scripts/world/kit/hull.gd")


static func add(acc: MeshAcc, rng: RandomNumberGenerator, ang: PackedFloat32Array, rad: PackedFloat32Array,
		y_top: float, y_bot: float, bands: int, width: Callable, kinds: Array, xf := Transform3D.IDENTITY) -> void:
	var w := PackedFloat32Array()
	var wsum := 0.0
	for b in bands:
		var wb := (1.3 if b % 2 == 0 else 0.6) * rng.randf_range(0.8, 1.2)
		w.append(wb)
		wsum += wb
	var t0 := 0.0
	var y0 := y_top
	for b in bands:
		var t1 := t0 + w[b] / wsum
		var y1 := lerpf(y_top, y_bot, t1)
		var inset := 1.0 if b % 2 == 0 else 0.93
		var a := PackedFloat32Array()
		var rt := PackedFloat32Array()
		var rb := PackedFloat32Array()
		var wt: float = width.call(t0)
		var wbt: float = width.call(t1)
		for i in ang.size():
			a.append(ang[i] + rng.randf_range(-0.05, 0.05))
			rt.append(rad[i] * wt * inset * rng.randf_range(0.97, 1.03))
			rb.append(rad[i] * wbt * inset * rng.randf_range(0.97, 1.03))
		var kind: String = kinds[b % 2]
		var first := b == 0
		var soft := b % 2 == 1
		var last := b == bands - 1
		var kind_of := func(p: Plane) -> String:
			if p.normal.y > 0.99 and (first or soft):
				return ""
			if p.normal.y < -0.99 and (last or soft):
				return ""
			return kind
		Hull.solid(acc, Hull.band(a, rt, rb, y0, y1), kind_of, xf)
		y0 = y1
		t0 = t1
