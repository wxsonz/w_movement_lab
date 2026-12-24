extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")
const Hull := preload("res://scripts/world/kit/hull.gd")
const Roots := preload("res://scripts/world/sky/assets/roots.gd")
const Crystal := preload("res://scripts/world/sky/assets/crystal.gd")
const LIP_H := 0.14
const STEP := 0.5


static func rim_r(size: Vector2, rim: Dictionary, a: float) -> float:
	var r := Hull.ellipse_r(a, size.x * 0.5, size.y * 0.5) + 0.06
	if rim.is_empty():
		return r
	var w := 1.0
	for k: Variant in rim.get("keep", []):
		w = minf(w, smoothstep(0.30, 0.60, absf(angle_difference(a, float(k)))))
	return r + w * (float(rim.get("amp", 0.0)) * pow(_wave(rim.get("waves", []), a), 2.0)
			+ float(rim.get("jag_m", 0.0)) * _wave(rim.get("jag", []), a))


static func _wave(waves: Array, a: float) -> float:
	var s := 0.0
	var tot := 0.0
	for w: Array in waves:
		s += float(w[1]) * sin(float(w[0]) * a + float(w[2]))
		tot += float(w[1])
	return 0.5 + 0.5 * s / maxf(tot, 1e-6)


static func outline(size: Vector2, rim: Dictionary) -> PackedVector2Array:
	var n := clampi(int(PI * (size.x + size.y) * 0.5 / STEP), 20, 128)
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		out.append(Vector2(cos(a), sin(a)) * rim_r(size, rim, a))
	return out


const MAX_LEAN := deg_to_rad(18.0)


static func add(acc: MeshAcc, rng: RandomNumberGenerator, size: Vector2, thick: float, depth: float,
		look: Dictionary, xf := Transform3D.IDENTITY) -> void:
	var top := outline(size, look.get("rim", {}))
	var n := top.size()
	var lean := deg_to_rad(float(look.get("lean", 12.0)))
	var lip_h := minf(LIP_H, thick * 0.4)
	var strata: Array = look.get("strata", ["rock_slate", "rock_underside"])
	var hard := String(strata[0])
	var soft := String(strata[1])
	var lip := PackedVector2Array()
	var bot := PackedVector2Array()
	for i in n:
		var r := top[i].length()
		var d := top[i] / r
		lip.append(d * (r - lip_h * tan(lean * 0.4)))
		bot.append(d * maxf(r - thick * tan(minf(lean * rng.randf_range(0.6, 1.4), MAX_LEAN)), r * 0.5))
	var faces := PackedVector3Array()
	var up := (xf.basis * Vector3.UP).normalized()
	var c_top := xf * Vector3.ZERO
	var c_bot := xf * Vector3(0, -thick, 0)
	for i in n:
		var j := (i + 1) % n
		_tri(acc, String(look.get("top_kind", "moss_top")), c_top, xf * _v(top[i], 0.0), xf * _v(top[j], 0.0), up, faces)
		_tri(acc, hard, c_bot, xf * _v(bot[i], -thick), xf * _v(bot[j], -thick), -up, faces)
	_band(acc, top, 0.0, lip, -lip_h, "lip_cyan", xf, faces)
	_band(acc, lip, -lip_h, bot, -thick, hard, xf, faces)
	acc.add_concave(faces)
	if depth > thick + 0.3:
		_underside(acc, rng, bot, -thick, depth - thick, look, hard, soft, xf)


static func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


static func _tri(acc: MeshAcc, kind: String, a: Vector3, b: Vector3, c: Vector3, want: Vector3,
		faces: PackedVector3Array) -> void:
	var nn := (b - a).cross(c - a)
	if nn.length_squared() < 1e-12:
		return
	if nn.dot(want) < 0.0:
		var t := b
		b = c
		c = t
		nn = -nn
	nn = nn.normalized()
	acc.tri(kind, a, b, c, nn, nn, nn)
	faces.append(a)
	faces.append(c)
	faces.append(b)


static func _band(acc: MeshAcc, ra: PackedVector2Array, ya: float, rb: PackedVector2Array, yb: float, kind: String,
		xf: Transform3D, faces: PackedVector3Array) -> void:
	var n := ra.size()
	for i in n:
		var j := (i + 1) % n
		var a0 := xf * _v(ra[i], ya)
		var a1 := xf * _v(ra[j], ya)
		var b0 := xf * _v(rb[i], yb)
		var b1 := xf * _v(rb[j], yb)
		var mid := (ra[i] + ra[j] + rb[i] + rb[j]) * 0.25
		var out := (xf.basis * Vector3(mid.x, 0.0, mid.y)).normalized()
		_tri(acc, kind, a0, a1, b1, out, faces)
		_tri(acc, kind, a0, b1, b0, out, faces)


static func _underside(acc: MeshAcc, rng: RandomNumberGenerator, ring: PackedVector2Array, y0: float, depth: float,
		look: Dictionary, hard: String, soft: String, xf: Transform3D) -> void:
	var base := PackedVector2Array()
	for i in range(0, ring.size(), 2):
		base.append(ring[i] * 0.96)
	var m := base.size()
	var mean := 0.0
	for p in base:
		mean += p.length()
	mean /= float(m)
	var sc := clampf(mean / 4.0, 0.4, 3.0)
	var taper: float = look.get("taper", 0.75)
	var tip_a: Array = look.get("tip", [0.0, 0.0])
	var tip_off := Vector2(float(tip_a[0]), float(tip_a[1])) * mean
	var nz := FastNoiseLite.new()
	nz.seed = rng.randi()
	nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nz.fractal_octaves = 2
	nz.frequency = 1.0 / maxf(mean * 0.9, 0.8)
	var bands := clampi(int(depth / (0.7 * sqrt(sc))), 4, 12)
	var w := PackedFloat32Array()
	var wsum := 0.0
	for b in bands:
		w.append((1.35 if b % 2 == 0 else 0.65) * rng.randf_range(0.8, 1.2))
		wsum += w[b]
	var faces := PackedVector3Array()
	var ring_at := func(t: float, inset: float, y: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		var prof := pow(maxf(1.0 - t, 0.0), taper)
		for p in base:
			var d := p.normalized()
			var wob := 1.0 + 0.22 * nz.get_noise_3d(d.x * mean, y * 1.3, d.y * mean)
			out.append(p * maxf(prof * inset * wob, 0.04) + tip_off * t)
		return out
	var prev := base
	var prev_y := y0
	var t0 := 0.0
	var beds: Array = []
	for b in bands:
		var t1 := t0 + w[b] / wsum
		var inset := 1.0 if b % 2 == 0 else 0.88
		var kind := hard if b % 2 == 0 else soft
		var yt := y0 - depth * t0
		var yb := y0 - depth * t1
		var rt: PackedVector2Array = ring_at.call(t0, inset, yt)
		var rbt: PackedVector2Array = ring_at.call(t1, inset, yb)
		_band(acc, prev, prev_y, rt, yt, soft, xf, faces)
		_band(acc, rt, yt, rbt, yb, kind, xf, faces)
		if b % 2 == 0 and b < bands - 1:
			beds.append([rbt, yb])
		prev = rbt
		prev_y = yb
		t0 = t1
	var tip := Vector3(tip_off.x, y0 - depth - 0.05, tip_off.y)
	var cen := Vector2.ZERO
	for p in prev:
		cen += p
	cen /= float(m)
	for i in m:
		var j := (i + 1) % m
		_tri(acc, soft, xf * _v(prev[i], prev_y), xf * _v(prev[j], prev_y), xf * tip,
			(xf.basis * Vector3((prev[i].x - cen.x), -0.5, (prev[i].y - cen.y))).normalized(), faces)
	acc.add_concave(faces)

	for i in clampi(int(sc * 3.0), 2, 7):
		if beds.is_empty():
			break
		var bed: Array = beds[rng.randi_range(0, beds.size() - 1)]
		var rg: PackedVector2Array = bed[0]
		var p: Vector2 = rg[rng.randi_range(0, m - 1)] * 0.9
		var bs := sc * rng.randf_range(0.6, 1.2)
		var bpl := Hull.boulder(rng, Vector3(bs * 1.3, bs, bs * 1.1), 3, bs * 0.06)
		Hull.solid(acc, bpl, func(_p: Plane) -> String: return hard,
			xf * Transform3D(Basis(Vector3.UP, rng.randf() * TAU).rotated(Vector3(1, 0, 0), rng.randf_range(-0.4, 0.4)),
				Vector3(p.x, float(bed[1]) - bs * 0.45, p.y)), false)
	var n_roots := clampi(int(mean * 1.6 * float(look.get("roots", 1.0))), 2, 20)
	for i in n_roots:
		var src: Array = [base, y0] if i % 2 == 0 or beds.is_empty() else beds[rng.randi_range(0, beds.size() - 1)]
		var rg: PackedVector2Array = src[0]
		var p: Vector2 = rg[rng.randi_range(0, rg.size() - 1)] * rng.randf_range(0.7, 0.92)
		Roots.add(acc, rng, xf * Vector3(p.x, float(src[1]) + 0.05, p.y), rng.randf_range(1.0, 3.2) * sqrt(sc),
			rng.randf_range(0.04, 0.08) * sqrt(sc))
	Crystal.add(acc, rng, xf * Transform3D(Crystal.basis_along(Vector3.DOWN, rng.randf() * TAU), tip + Vector3.UP * 0.3 * sc),
		0.22 * sc, 0.55 * sc, 0.9 * sc)
	for i in int(look.get("drips", 3)) - 1:
		if beds.is_empty():
			break
		var bed: Array = beds[rng.randi_range(0, beds.size() - 1)]
		var rg: PackedVector2Array = bed[0]
		var p: Vector2 = rg[rng.randi_range(0, m - 1)] * 0.55
		var dir := (Vector3.DOWN + Vector3(p.x, 0.0, p.y).normalized() * 0.35).normalized()
		var s := sc * rng.randf_range(0.45, 0.7)
		Crystal.add(acc, rng, xf * Transform3D(Crystal.basis_along(dir, rng.randf() * TAU), Vector3(p.x, float(bed[1]) + 0.1, p.y)),
			0.16 * s, 0.4 * s, 0.6 * s)
