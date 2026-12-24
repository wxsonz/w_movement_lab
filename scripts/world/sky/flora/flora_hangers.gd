extends RefCounted

const FloraPlace := preload("res://scripts/world/sky/flora/flora_place.gd")
const FloraMeshes := preload("res://scripts/world/sky/flora/flora_meshes.gd")

const STEM := Color("2f5c58")
const LEAF := Color("3f7f7a")
const LEAF_ALT := Color("4f8f88")
const MOSS := Color("24504c")
const MOSS_TIP := Color("3f7a6e")
const BARK := Color("4a4f6a")
const BARK_TIP := Color("6a7296")
const BARE_ANGLE := 0.61


static func build(p: Dictionary, dirs: Array, lines: Array, scale: float, mat: Material) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5000 + int(p["id"])
	var size := Vector2(p["size"][0], p["size"][1])
	var mean_r := (size.x + size.y) * 0.25
	var thick := clampf(mean_r * 0.16, 0.45, 1.2)
	var depth: float = float(p.get("depth", mean_r * 1.1))
	var top := FloraPlace.v3(p["top"])
	var perim := PI * (size.x + size.y) * 0.5
	var n := int(perim * 0.9 * scale)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var made := 0
	for i in n:
		var a := TAU * (float(i) + rng.randf_range(-0.35, 0.35)) / float(maxi(n, 1))
		var d := Vector2(cos(a), sin(a))
		var r := _ellipse_r(a, size.x * 0.5, size.y * 0.5)
		var pick := rng.randf()
		if pick < 0.5:
			if FloraPlace.near_link(dirs, d, BARE_ANGLE):
				continue
			var at := FloraPlace.top_point(p, d * (r + 0.04))
			var drop := FloraPlace.clear_drop(lines, at, rng.randf_range(1.0, 3.6))
			if drop > 0.4:
				_vine(st, rng, at, _out(p, d), drop)
				made += 1
		elif pick < 0.82:
			var at := FloraPlace.top_point(p, d * (r * 0.96)) + Vector3.DOWN * thick
			var drop := FloraPlace.clear_drop(lines, at, rng.randf_range(0.3, 1.2))
			if drop > 0.2:
				_moss(st, rng, at, _out(p, d), drop, rng.randf_range(0.22, 0.45))
				made += 1
		else:
			var f := rng.randf_range(0.2, 0.55)
			var at := FloraPlace.top_point(p, d * r * (1.0 - f) * 0.7) + Vector3.DOWN * (thick + f * depth * 0.6)
			var drop := FloraPlace.clear_drop(lines, at, rng.randf_range(2.0, 4.5))
			if drop > 0.8:
				_root(st, rng, at, drop, rng.randf_range(0.04, 0.07))
				made += 1
	if made == 0:
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 200.0
	mi.visibility_range_end_margin = 10.0
	mi.name = "Hangers_%d" % int(p["id"])
	mi.set_meta("strands", made)
	return mi


static func _ellipse_r(a: float, rx: float, rz: float) -> float:
	var c := cos(a)
	var s := sin(a)
	return 1.0 / sqrt((c * c) / (rx * rx) + (s * s) / (rz * rz))


static func _out(p: Dictionary, d: Vector2) -> Vector3:
	return Basis(Vector3.UP, float(p["rot_y"])) * Vector3(d.x, 0.0, d.y)


static func _vine(st: SurfaceTool, rng: RandomNumberGenerator, at: Vector3, out: Vector3, drop: float) -> void:
	var side := out.cross(Vector3.UP).normalized()
	var seg := maxi(int(drop / 0.25), 3)
	var phase := rng.randf() * TAU
	var pts: Array[Vector3] = []
	for i in seg + 1:
		var t := float(i) / seg
		var curl := side * sin(phase + t * 4.0) * 0.08 * t
		pts.append(at + out * (0.10 * sqrt(t)) + Vector3.DOWN * drop * t + curl)
	for i in seg:
		var t0 := float(i) / seg
		var t1 := float(i + 1) / seg
		var w0 := lerpf(0.025, 0.012, t0)
		var w1 := lerpf(0.025, 0.012, t1)
		_quad(st, pts[i] - side * w0, pts[i] + side * w0, pts[i + 1] + side * w1, pts[i + 1] - side * w1,
				out, STEM, t0, t1)
		var lw := lerpf(0.11, 0.07, t0)
		var s := -1.0 if i % 2 == 0 else 1.0
		var lp := pts[i] + side * s * lw * 0.8
		var ln := (out * 0.8 + Vector3.UP * 0.2).normalized()
		var col := LEAF.lerp(LEAF_ALT, rng.randf())
		var tip := lp + side * s * lw + Vector3.DOWN * lw * 0.6
		var mid_a := lp + side * s * lw * 0.5 + out * lw * 0.35 + Vector3.DOWN * lw * 0.15
		var mid_b := lp + side * s * lw * 0.5 - out * lw * 0.10 + Vector3.DOWN * lw * 0.40
		_tri(st, [pts[i], mid_a, tip], ln, col, [t0, t0, t0])
		_tri(st, [pts[i], tip, mid_b], ln, col, [t0, t0, t0])


static func _moss(st: SurfaceTool, rng: RandomNumberGenerator, at: Vector3, out: Vector3, drop: float,
		width: float) -> void:
	var side := out.cross(Vector3.UP).normalized()
	var teeth := maxi(int(width / 0.07), 3)
	for k in teeth:
		var u0 := (float(k) / teeth - 0.5) * width
		var u1 := (float(k + 1) / teeth - 0.5) * width
		var len := drop * rng.randf_range(0.25, 1.0) * (0.6 + 0.4 * sin(float(k) * 2.1 + width * 9.0))
		var a := at + side * u0
		var b := at + side * u1
		var tip := at + side * (u0 + u1) * 0.5 + Vector3.DOWN * len + out * 0.03
		var n := (out * 0.85 + Vector3.UP * 0.15).normalized()
		for q: Array in [[a, 0.0, MOSS], [b, 0.0, MOSS], [tip, 1.0, MOSS_TIP]]:
			st.set_normal(n)
			st.set_color(q[2])
			st.set_uv(Vector2(0.0, q[1]))
			st.add_vertex(q[0])


static func _root(st: SurfaceTool, rng: RandomNumberGenerator, at: Vector3, drop: float, r0: float) -> void:
	var seg := 7
	var drift := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized() * drop * 0.15
	var phase := rng.randf() * TAU
	var spine: Array[Vector3] = []
	for i in seg + 1:
		var t := float(i) / seg
		spine.append(at + Vector3.DOWN * drop * t + drift * t * t
				+ Vector3(sin(phase + t * 5.0), 0, cos(phase + t * 4.0)) * 0.07 * drop * t)
	for i in seg:
		var t0 := float(i) / seg
		var t1 := float(i + 1) / seg
		var ra := lerpf(r0, r0 * 0.15, t0)
		var rb := lerpf(r0, r0 * 0.15, t1)
		for s in 4:
			var a0 := TAU * s / 4.0
			var a1 := TAU * (s + 1) / 4.0
			var n0 := Vector3(cos(a0), 0, sin(a0))
			var n1 := Vector3(cos(a1), 0, sin(a1))
			var c0 := BARK.lerp(BARK_TIP, t0)
			var c1 := BARK.lerp(BARK_TIP, t1)
			var p00 := spine[i] + n0 * ra
			var p01 := spine[i] + n1 * ra
			var p10 := spine[i + 1] + n0 * rb
			var p11 := spine[i + 1] + n1 * rb
			for v: Array in [[p00, n0, c0, t0], [p11, n1, c1, t1], [p01, n1, c0, t0],
					[p00, n0, c0, t0], [p10, n0, c1, t1], [p11, n1, c1, t1]]:
				st.set_normal(v[1])
				st.set_color(v[2])
				st.set_uv(Vector2(0.0, v[3]))
				st.add_vertex(v[0])


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color,
		t0: float, t1: float) -> void:
	var ps := [a, b, c, d]
	var ws := [t0, t0, t1, t1]
	for idx: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(n)
		st.set_color(col)
		st.set_uv(Vector2(0.0, ws[idx]))
		st.add_vertex(ps[idx])


static func _tri(st: SurfaceTool, ps: Array, n: Vector3, col: Color, ws: Array) -> void:
	for i in 3:
		st.set_normal(n)
		st.set_color(col)
		st.set_uv(Vector2(0.0, ws[i]))
		st.add_vertex(ps[i])
