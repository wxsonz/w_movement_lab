extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")
const Hull := preload("res://scripts/world/kit/hull.gd")
const Crystal := preload("res://scripts/world/sky/assets/crystal.gd")
const Roots := preload("res://scripts/world/sky/assets/roots.gd")


static func add(acc: MeshAcc, rng: RandomNumberGenerator, ang: PackedFloat32Array, rad: PackedFloat32Array,
		y0: float, depth: float, opts := {}) -> Vector3:
	var hard: String = opts.get("hard", "rock_slate")
	var soft: String = opts.get("soft", "rock_underside")
	var n_roots: int = opts.get("roots", 6)
	var n_drips: int = opts.get("drips", 3)
	var taper: float = opts.get("taper", 0.75)
	var tip_off: Vector2 = opts.get("tip", Vector2.ZERO)
	var xf: Transform3D = opts.get("xf", Transform3D.IDENTITY)
	var mean_r := 0.0
	for r in rad:
		mean_r += r
	mean_r /= float(rad.size())
	var sc := clampf(mean_r / 4.0, 0.4, 3.0)
	var ang2 := PackedFloat32Array()
	var rad2 := PackedFloat32Array()
	for i in ang.size():
		var j := (i + 1) % ang.size()
		var a1 := ang[j] if j > i else ang[j] + TAU
		ang2.append(ang[i])
		rad2.append(rad[i])
		ang2.append((ang[i] + a1) * 0.5 + rng.randf_range(-0.1, 0.1))
		rad2.append((rad[i] + rad[j]) * 0.5 * rng.randf_range(0.86, 1.0))
	ang = ang2
	rad = rad2

	var bands := clampi(int(depth / (0.7 * sqrt(sc))), 4, 10)
	var w := PackedFloat32Array()
	var wsum := 0.0
	for b in bands:
		var wb := (1.35 if b % 2 == 0 else 0.65) * rng.randf_range(0.8, 1.2)
		w.append(wb)
		wsum += wb
	var t0 := 0.0
	var y_top := y0
	var band_bottoms: Array = []
	var shift := func(t: float) -> Vector3: return Vector3(tip_off.x, 0.0, tip_off.y) * mean_r * t
	for b in bands:
		var t1 := t0 + w[b] / wsum
		var y_bot := y0 - depth * t1
		var inset := 1.0 if b % 2 == 0 else 0.88
		var tip_r := maxf(0.12, mean_r * 0.07)
		var a := PackedFloat32Array()
		var rt := PackedFloat32Array()
		var rb := PackedFloat32Array()
		for i in ang.size():
			var jit := rng.randf_range(-0.09, 0.09)
			a.append(ang[i] + jit)
			var ft := _profile(t0, taper)
			var fb := _profile(t1, taper)
			rt.append(maxf(rad[i] * ft * inset * rng.randf_range(0.9, 1.04), tip_r))
			rb.append(maxf(rad[i] * fb * inset * rng.randf_range(0.9, 1.04), tip_r if b == bands - 1 else tip_r * 1.5))
		var kind := hard if b % 2 == 0 else soft
		var first := b == 0
		var pl := Hull.band(a, rt, rb, y_top, y_bot)
		var is_soft := b % 2 == 1
		var last := b == bands - 1
		var kind_of := func(p: Plane) -> String:
			if p.normal.y > 0.99:
				return "" if first or is_soft else soft
			if p.normal.y < -0.99:
				return "" if is_soft and not last else soft
			return kind
		var off: Vector3 = shift.call((t0 + t1) * 0.5)
		Hull.solid(acc, pl, kind_of, xf * Transform3D(Basis.IDENTITY, off))
		band_bottoms.append([y_bot, rb, a, off])
		y_top = y_bot
		t0 = t1
	var tip: Vector3 = Vector3(0.0, y0 - depth, 0.0) + shift.call(1.0)

	for i in clampi(int(sc * 4.0), 3, 9):
		var bi := rng.randi_range(0, bands - 2)
		var row: Array = band_bottoms[bi]
		var k := rng.randi_range(0, ang.size() - 1)
		var r: float = (row[1] as PackedFloat32Array)[k]
		var aa: float = (row[2] as PackedFloat32Array)[k]
		var bs := sc * rng.randf_range(0.7, 1.3)
		var at := Vector3(cos(aa) * r * 0.86, float(row[0]) - bs * 0.45, sin(aa) * r * 0.86) + (row[3] as Vector3)
		var bpl := Hull.boulder(rng, Vector3(bs * 1.3, bs, bs * 1.1), 3, bs * 0.06)
		Hull.solid(acc, bpl, func(_p: Plane) -> String: return hard,
			xf * Transform3D(Basis(Vector3.UP, rng.randf() * TAU).rotated(Vector3(1, 0, 0), rng.randf_range(-0.4, 0.4)), at))

	for i in n_roots:
		var bi := 0 if i % 2 == 0 else rng.randi_range(0, bands - 2)
		var row: Array = band_bottoms[bi]
		var k := rng.randi_range(0, ang.size() - 1)
		var r: float = (row[1] as PackedFloat32Array)[k] * rng.randf_range(0.65, 0.9)
		var aa: float = (row[2] as PackedFloat32Array)[k] + rng.randf_range(-0.2, 0.2)
		var at := Vector3(cos(aa) * r, float(row[0]) + 0.05, sin(aa) * r) + (row[3] as Vector3)
		Roots.add(acc, rng, xf * at, rng.randf_range(1.0, 3.2) * sqrt(sc), rng.randf_range(0.04, 0.08) * sqrt(sc))

	Crystal.add(acc, rng, xf * Transform3D(Crystal.basis_along(Vector3.DOWN, rng.randf() * TAU), tip + Vector3.UP * 0.3 * sc),
		0.22 * sc, 0.55 * sc, 0.9 * sc)
	for i in n_drips - 1:
		var bi := rng.randi_range(1, bands - 1)
		var row: Array = band_bottoms[bi]
		var k := rng.randi_range(0, ang.size() - 1)
		var r: float = (row[1] as PackedFloat32Array)[k] * 0.55
		var aa: float = (row[2] as PackedFloat32Array)[k]
		var at := Vector3(cos(aa) * r, float(row[0]) + 0.1, sin(aa) * r) + (row[3] as Vector3)
		var dir := (Vector3.DOWN + Vector3(cos(aa), 0.0, sin(aa)) * 0.35).normalized()
		var s := sc * rng.randf_range(0.45, 0.7)
		Crystal.add(acc, rng, xf * Transform3D(Crystal.basis_along(dir, rng.randf() * TAU), at), 0.16 * s, 0.4 * s, 0.6 * s)
	return tip


static func _profile(t: float, taper := 0.75) -> float:
	return pow(maxf(1.0 - t, 0.0), taper)
