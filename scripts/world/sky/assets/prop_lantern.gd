extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")
const Hull := preload("res://scripts/world/kit/hull.gd")
const Lathe := preload("res://scripts/world/kit/lathe.gd")

const SIZES := {"kasuga": Vector3(0.75, 2.1, 0.75), "yukimi": Vector3(1.3, 1.05, 1.3),
	"pillar_lamp": Vector3(0.45, 1.3, 0.45)}


static func build(spec: Dictionary) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 1))
	var variant: String = spec.get("variant", "kasuga")
	var size: Vector3 = spec.get("size", SIZES.get(variant, SIZES["kasuga"]))
	var acc := MeshAcc.new()
	match variant:
		"yukimi":
			_yukimi(acc, rng, size)
		"pillar_lamp":
			_pillar(acc, rng, size)
		_:
			_kasuga(acc, rng, size)
	var node := acc.to_node("Lantern_" + variant)
	node.position = spec.get("at", Vector3.ZERO)
	node.rotation.y = float(spec.get("rot_y", 0.0))
	return node


static func _kasuga(acc: MeshAcc, rng: RandomNumberGenerator, s: Vector3) -> void:
	var w := s.x
	var h := s.y
	var d := s.z
	var stone := func(p: Plane) -> String: return "moss_top" if p.normal.y > 0.8 else "rock_slate"
	var bev := func(a: Plane, b: Plane) -> float: return 0.012 * w if (a.normal.y > 0.9 or b.normal.y > 0.9) else 0.0
	var a6 := _ang(6, 0.0)
	var a4 := _ang(4, 0.0)
	var p1 := Hull.bevel(Hull.band(a6, _radii(a6, 0.5 * w, 0.5 * d, 1.0), _radii(a6, 0.5 * w, 0.5 * d, 1.0),
		0.12 * h, 0.0), bev)
	Hull.solid(acc, p1, stone)
	var p2 := Hull.bevel(Hull.band(a6, _radii(a6, 0.42 * w, 0.42 * d, 1.0), _radii(a6, 0.42 * w, 0.42 * d, 1.0),
		0.2 * h, 0.12 * h), bev)
	Hull.solid(acc, p2, stone)
	var post := Lathe.add(acc, PackedVector2Array([Vector2(0.14 * w, 0.0), Vector2(0.125 * w, 0.2 * h),
		Vector2(0.095 * w, 0.4 * h)]), 12, "rock_slate", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.2 * h, 0.0)))
	acc.add_convex(post)
	var plat := Hull.bevel(Hull.band(a6, _radii(a6, 0.42 * w, 0.42 * d, 1.0), _radii(a6, 0.42 * w, 0.42 * d, 1.0),
		0.65 * h, 0.6 * h), bev)
	Hull.solid(acc, plat, stone, Transform3D.IDENTITY, false)
	var box := Hull.bevel(Hull.band(a4, _radii(a4, 0.3 * w, 0.3 * d, 1.0), _radii(a4, 0.3 * w, 0.3 * d, 1.0),
		0.82 * h, 0.65 * h), bev)
	Hull.solid(acc, box, stone)
	_box_panels(acc, 0.3 * w, 0.3 * d, 0.65 * h, 0.82 * h)
	var roof := Hull.bevel(Hull.band(a6, _radii(a6, 0.36 * w, 0.36 * d, 1.0), _radii(a6, 0.5 * w, 0.5 * d, 1.0),
		0.88 * h, 0.82 * h), bev)
	Hull.solid(acc, roof, stone)
	for i in 6:
		var b := (float(i) + 0.5) * TAU / 6.0
		var dir := Vector3(cos(b), 0.0, sin(b))
		var corner := dir * 0.2 * (w + d) + Vector3(0.0, 0.82 * h, 0.0)
		var tip := Hull.band(_ang(3, 0.0), _fill(3, 0.015 * w), _fill(3, 0.035 * w), 0.05 * h, 0.0)
		Hull.solid(acc, tip, stone, Transform3D(Basis(Vector3(-sin(b), 0.0, cos(b)), -0.25), corner), false)
	_onion(acc, 0.1 * w, 0.12 * h, 0.88 * h)


static func _yukimi(acc: MeshAcc, rng: RandomNumberGenerator, s: Vector3) -> void:
	var w := s.x
	var h := s.y
	var d := s.z
	var stone := func(p: Plane) -> String: return "moss_top" if p.normal.y > 0.8 else "rock_slate"
	var bev := func(a: Plane, b: Plane) -> float: return 0.012 * w if (a.normal.y > 0.9 or b.normal.y > 0.9) else 0.0
	var a4 := _ang(4, 0.0)
	var legs := PackedFloat32Array([-PI * 0.5, PI / 6.0, PI * 5.0 / 6.0])
	for base_a: float in legs:
		var a: float = base_a + rng.randf_range(-0.12, 0.12)
		var u := Vector3(cos(a), 0.0, sin(a))
		var t := Vector3(-sin(a), 0.0, cos(a))
		var lean: float = 0.34 + rng.randf_range(-0.05, 0.05)
		var leg := Hull.band(_ang(5, 0.0), _fill(5, 0.04 * w), _fill(5, 0.05 * w), 0.44 * h, 0.0)
		Hull.solid(acc, leg, stone, Transform3D(Basis(t, lean), u * 0.42 * w))
	var box := Hull.bevel(Hull.band(a4, _radii(a4, 0.3 * w, 0.3 * d, 1.0), _radii(a4, 0.3 * w, 0.3 * d, 1.0),
		0.7 * h, 0.36 * h), bev)
	Hull.solid(acc, box, stone, Transform3D.IDENTITY, false)
	_box_panels(acc, 0.3 * w, 0.3 * d, 0.36 * h, 0.7 * h)
	var a10 := _ang(10, 0.0)
	var roof := Hull.bevel(Hull.band(a10, _radii(a10, 0.45 * w, 0.45 * d, 1.0), _radii(a10, 0.5 * w, 0.5 * d, 1.0),
		0.76 * h, 0.7 * h), bev)
	Hull.solid(acc, roof, stone)
	_onion(acc, 0.07 * w, 0.29 * h, 0.76 * h)


static func _pillar(acc: MeshAcc, rng: RandomNumberGenerator, s: Vector3) -> void:
	var w := s.x
	var h := s.y
	var d := s.z
	var stone := func(p: Plane) -> String: return "moss_top" if p.normal.y > 0.8 else "rock_slate"
	var bev := func(a: Plane, b: Plane) -> float: return 0.01 * w if (a.normal.y > 0.9 or b.normal.y > 0.9) else 0.0
	var a4 := _ang(4, 0.0)
	var plinth := Hull.bevel(Hull.band(a4, _radii(a4, 0.5 * w, 0.5 * d, 1.0), _radii(a4, 0.5 * w, 0.5 * d, 1.0),
		0.08 * h, 0.0), bev)
	Hull.solid(acc, plinth, stone)
	var post := Hull.band(a4, _radii(a4, 0.18 * w, 0.18 * d, 1.0), _radii(a4, 0.22 * w, 0.22 * d, 1.0),
		0.7 * h, 0.08 * h)
	Hull.solid(acc, post, stone)
	var glow := func(p: Plane) -> String: return "lantern_glow" if absf(p.normal.y) < 0.5 else "rock_slate"
	var box := Hull.band(a4, _radii(a4, 0.2 * w, 0.2 * d, 1.0), _radii(a4, 0.2 * w, 0.2 * d, 1.0), 0.84 * h, 0.7 * h)
	Hull.solid(acc, box, glow, Transform3D.IDENTITY, false)
	var cap := Hull.band(a4, _radii(a4, 0.02 * w, 0.02 * d, 1.0), _radii(a4, 0.26 * w, 0.26 * d, 1.0), h, 0.84 * h)
	Hull.solid(acc, cap, func(_p: Plane) -> String: return "roof_tile", Transform3D.IDENTITY, false)


static func _box_panels(acc: MeshAcc, rx: float, rz: float, y0: float, y1: float) -> void:
	var yc := 0.5 * (y0 + y1)
	var hh := 0.35 * (y1 - y0)
	for i in 4:
		var a := float(i) * PI * 0.5
		var n := Vector3(cos(a), 0.0, sin(a))
		var ap: float = rx if i % 2 == 0 else rz
		_panel(acc, "lantern_glow", n * (ap + 0.004) + Vector3(0.0, yc, 0.0), n, 0.6 * ap, hh)


static func _panel(acc: MeshAcc, kind: String, c: Vector3, n: Vector3, hw: float, hh: float) -> void:
	var r := Vector3(n.z, 0.0, -n.x).normalized()
	var up := Vector3.UP
	acc.quad(kind, c - r * hw - up * hh, c + r * hw - up * hh, c + r * hw + up * hh, c - r * hw + up * hh)


static func _onion(acc: MeshAcc, rad: float, hgt: float, y0: float) -> void:
	var prof := PackedVector2Array([Vector2(0.0, 0.0), Vector2(rad * 0.7, hgt * 0.08), Vector2(rad, hgt * 0.45),
		Vector2(rad * 0.8, hgt * 0.75), Vector2(rad * 0.35, hgt * 0.93), Vector2(0.0, hgt)])
	Lathe.add(acc, prof, 12, "metal_dark", Transform3D(Basis.IDENTITY, Vector3(0.0, y0, 0.0)))


static func _ang(n: int, off: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	for i in n:
		a.append(off + TAU * float(i) / float(n))
	return a


static func _fill(n: int, v: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	for i in n:
		a.append(v)
	return a


static func _radii(angles: PackedFloat32Array, rx: float, rz: float, k: float) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	for a: float in angles:
		r.append(Hull.ellipse_r(a, rx, rz) * k)
	return r
