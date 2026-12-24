extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")
const Hull := preload("res://scripts/world/kit/hull.gd")
const Lathe := preload("res://scripts/world/kit/lathe.gd")

const SIZES := {"hokora": Vector3(1.1, 1.5, 1.0), "stele": Vector3(0.8, 1.9, 0.3),
	"basin": Vector3(0.9, 0.7, 0.9)}


static func build(spec: Dictionary) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 1))
	var variant: String = spec.get("variant", "hokora")
	var size: Vector3 = spec.get("size", SIZES.get(variant, SIZES["hokora"]))
	var acc := MeshAcc.new()
	match variant:
		"stele":
			_stele(acc, rng, size)
		"basin":
			_basin(acc, rng, size)
		_:
			_hokora(acc, size)
	var node := acc.to_node("Shrine_" + variant)
	node.position = spec.get("at", Vector3.ZERO)
	node.rotation.y = float(spec.get("rot_y", 0.0))
	return node


static func _hokora(acc: MeshAcc, s: Vector3) -> void:
	var w := s.x
	var h := s.y
	var d := s.z
	var stone := func(_p: Plane) -> String: return "rock_slate"
	var bev := func(a: Plane, b: Plane) -> float: return 0.02 * w if (a.normal.y > 0.9 or b.normal.y > 0.9) else 0.0
	var a4 := _ang(4, 0.0)
	var slab1 := Hull.bevel(Hull.band(a4, _radii(a4, 0.5 * w, 0.5 * d, 1.0), _radii(a4, 0.5 * w, 0.5 * d, 1.0),
		0.12 * h, 0.0), bev)
	Hull.solid(acc, slab1, stone)
	var slab2 := Hull.bevel(Hull.band(a4, _radii(a4, 0.42 * w, 0.42 * d, 1.0), _radii(a4, 0.42 * w, 0.42 * d, 1.0),
		0.2 * h, 0.12 * h), bev)
	Hull.solid(acc, slab2, stone)
	var y0 := 0.2 * h
	var y1 := 0.56 * h
	var hx := 0.3 * w
	var hz := 0.3 * d
	var body := Hull.band(a4, _radii(a4, hx, hz, 1.0), _radii(a4, hx, hz, 1.0), y1, y0)
	var body_kind := func(p: Plane) -> String: return "" if p.normal.z < -0.9 else "wood"
	Hull.solid(acc, body, body_kind)
	_panel(acc, "wood", Vector3(0.0, 0.5 * (y0 + y1), hz - 0.012), Vector3.FORWARD, hx - 0.04 * w,
		0.5 * (y1 - y0) - 0.02 * h)
	var red := func(_p: Plane) -> String: return "shrine_red"
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var post := Hull.band(_ang(6, 0.0), _fill(6, 0.035 * w), _fill(6, 0.035 * w), y1, y0)
			Hull.solid(acc, post, red, Transform3D(Basis.IDENTITY, Vector3(sx * hx, 0.0, sz * hz)), false)
	var yr := 0.92 * h
	var rx := 0.5 * w
	var rz := 0.5 * d
	var rise := yr - y1
	var nr := Vector3(rise, rx, 0.0).normalized()
	var nl := Vector3(-rise, rx, 0.0).normalized()
	var dr := yr * nr.y
	var roof_planes: Array[Plane] = [Plane(Vector3.DOWN, -y1), Plane(nr, dr), Plane(nl, dr),
		Plane(Vector3.FORWARD, rz), Plane(Vector3.BACK, rz)]
	var roof := Hull.bevel(roof_planes, bev)
	Hull.solid(acc, roof, func(_p: Plane) -> String: return "roof_tile")
	var beam: Array[Plane] = [Plane(Vector3.UP, yr + 0.02), Plane(Vector3.DOWN, -(yr - 0.02)),
		Plane(Vector3.RIGHT, 0.035 * w), Plane(Vector3.LEFT, 0.035 * w), Plane(Vector3.BACK, rz + 0.02),
		Plane(Vector3.FORWARD, rz + 0.02)]
	Hull.solid(acc, beam, func(_p: Plane) -> String: return "wood", Transform3D.IDENTITY, false)


static func _stele(acc: MeshAcc, rng: RandomNumberGenerator, s: Vector3) -> void:
	var w := s.x
	var h := s.y
	var d := s.z
	var stone := func(_p: Plane) -> String: return "rock_slate"
	var bev := func(a: Plane, b: Plane) -> float: return 0.012 * w if (a.normal.y > 0.9 or b.normal.y > 0.9) else 0.0
	var a4 := _ang(4, 0.0)
	var base_h := 0.1 * h
	var base := Hull.bevel(Hull.band(a4, _radii(a4, 0.5 * w, 0.5 * d, 1.0), _radii(a4, 0.5 * w, 0.5 * d, 1.0),
		base_h, 0.0), bev)
	Hull.solid(acc, base, stone)
	var rb := PackedFloat32Array([0.5 * w * rng.randf_range(0.9, 1.0), 0.5 * d * rng.randf_range(0.9, 1.0),
		0.5 * w * rng.randf_range(0.9, 1.0), 0.5 * d])
	var rt := PackedFloat32Array([rb[0] * 0.97, rb[1] * 0.97, rb[2] * 0.97, rb[3]])
	var tab := Hull.band(a4, rt, rb, h, base_h)
	var cut := Vector3(-0.6, 0.8, 0.1).normalized()
	tab.append(Plane(cut, cut.dot(Vector3(-0.35 * w, h, 0.0))))
	tab = Hull.bevel(tab, bev)
	Hull.solid(acc, tab, func(_p: Plane) -> String: return "rock_rune")
	for f: float in [0.32, 0.55, 0.78]:
		var yk := base_h + (h - base_h) * f
		var cx := rng.randf_range(-0.08, 0.08) * w
		var hw := rng.randf_range(0.12, 0.26) * w
		_panel(acc, "lantern_glow", Vector3(cx, yk, -0.5 * d - 0.004), Vector3.FORWARD, hw, 0.006 * h)


static func _basin(acc: MeshAcc, rng: RandomNumberGenerator, s: Vector3) -> void:
	var w := s.x
	var h := s.y
	var d := s.z
	var stone := func(_p: Plane) -> String: return "rock_slate"
	var r0 := 0.45 * minf(w, d)
	var bh := 0.3 * h
	var hb := h - bh
	var a6 := _ang(6, 0.0)
	var rb := PackedFloat32Array()
	var rt := PackedFloat32Array()
	for i in 6:
		var k: float = rng.randf_range(0.9, 1.0)
		rb.append(Hull.ellipse_r(a6[i], 0.42 * w, 0.42 * d) * k)
		rt.append(rb[i] * 0.9)
	var base := Hull.bevel(Hull.band(a6, rt, rb, bh, 0.0), func(_a: Plane, _b: Plane) -> float: return 0.015 * w)
	Hull.solid(acc, base, stone)
	var prof := PackedVector2Array([Vector2(0.5 * r0, 0.0), Vector2(0.84 * r0, 0.2 * hb), Vector2(r0, 0.5 * hb),
		Vector2(0.96 * r0, 0.8 * hb), Vector2(0.9 * r0, hb), Vector2(0.8 * r0, 0.9 * hb),
		Vector2(0.62 * r0, 0.45 * hb)])
	Lathe.add(acc, prof, 16, "rock_slate", Transform3D(Basis.IDENTITY, Vector3(0.0, bh, 0.0)))
	var water := Hull.band(_ang(12, 0.0), _fill(12, 0.76 * r0), _fill(12, 0.76 * r0), bh + 0.86 * hb,
		bh + 0.84 * hb)
	Hull.solid(acc, water, func(_p: Plane) -> String: return "glass", Transform3D.IDENTITY, false)
	var stick_len := 0.19
	var lean := 0.82
	var stick_a := Hull.band(_ang(4, 0.0), _fill(4, 0.022 * w), _fill(4, 0.022 * w), stick_len, 0.0)
	Hull.solid(acc, stick_a, func(_p: Plane) -> String: return "wood",
		Transform3D(Basis(Vector3.FORWARD, -lean), Vector3(0.42 * w, 0.0, 0.0)), false)
	var stick_b := Hull.band(_ang(4, 0.0), _fill(4, 0.022 * w), _fill(4, 0.022 * w), stick_len, 0.0)
	Hull.solid(acc, stick_b, func(_p: Plane) -> String: return "wood",
		Transform3D(Basis(Vector3.FORWARD, lean), Vector3(0.62 * w, 0.0, 0.0)), false)
	var spout := Hull.band(_ang(6, 0.0), _fill(6, 0.03 * w), _fill(6, 0.03 * w), 0.26 * w, 0.0)
	Hull.solid(acc, spout, func(_p: Plane) -> String: return "wood",
		Transform3D(Basis(Vector3.FORWARD, -PI * 0.5), Vector3(0.4 * w, 0.14 * h, 0.0)), false)


static func _panel(acc: MeshAcc, kind: String, c: Vector3, n: Vector3, hw: float, hh: float) -> void:
	var r := Vector3(n.z, 0.0, -n.x).normalized()
	var up := Vector3.UP
	acc.quad(kind, c - r * hw - up * hh, c + r * hw - up * hh, c + r * hw + up * hh, c - r * hw + up * hh)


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
