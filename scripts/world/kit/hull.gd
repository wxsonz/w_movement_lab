extends RefCounted

const EPS := 1e-3


static func points(planes: Array[Plane]) -> PackedVector3Array:
	var raw := Geometry3D.compute_convex_mesh_points(planes)
	var out := PackedVector3Array()
	for p in raw:
		var dup := false
		for q in out:
			if p.distance_squared_to(q) < EPS * EPS:
				dup = true
				break
		if not dup:
			out.append(p)
	return out


static func face(pl: Plane, pts: PackedVector3Array) -> PackedVector3Array:
	var on := PackedVector3Array()
	var c := Vector3.ZERO
	for p in pts:
		if absf(pl.distance_to(p)) < EPS * 4.0:
			on.append(p)
			c += p
	if on.size() < 3:
		return PackedVector3Array()
	c /= float(on.size())
	var n := pl.normal
	var u := (on[0] - c).normalized()
	var w := n.cross(u)
	var ang := []
	for i in on.size():
		var d := on[i] - c
		ang.append([atan2(d.dot(w), d.dot(u)), i])
	ang.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var out := PackedVector3Array()
	for a: Array in ang:
		out.append(on[int(a[1])])
	return out


static func solid(acc: RefCounted, planes: Array[Plane], kind_of: Callable, xf := Transform3D.IDENTITY,
		collide := true) -> PackedVector3Array:
	var pts := points(planes)
	var placed := PackedVector3Array()
	for p in pts:
		placed.append(xf * p)
	for pl in planes:
		var kind: String = kind_of.call(pl)
		if kind == "":
			continue
		var f := face(pl, pts)
		if f.is_empty():
			continue
		var fp := PackedVector3Array()
		for p in f:
			fp.append(xf * p)
		acc.call("poly", kind, fp, (xf.basis * pl.normal).normalized())
	if collide:
		acc.call("add_convex", placed)
	return placed


static func chamfer(a: Plane, b: Plane, w: float) -> Plane:
	var s := a.normal + b.normal
	var l := s.length()
	return Plane(s / l, (a.d + b.d) / l - w)


static func bevel(planes: Array[Plane], w_of: Callable, min_deg := 25.0) -> Array[Plane]:
	var pts := points(planes)
	var on := []
	for pl in planes:
		var ids := []
		for i in pts.size():
			if absf(pl.distance_to(pts[i])) < EPS * 4.0:
				ids.append(i)
		on.append(ids)
	var out: Array[Plane] = planes.duplicate()
	var cos_min := cos(deg_to_rad(min_deg))
	for i in planes.size():
		for j in range(i + 1, planes.size()):
			if planes[i].normal.dot(planes[j].normal) > cos_min:
				continue
			var shared := 0
			for id: int in on[i]:
				if (on[j] as Array).has(id):
					shared += 1
			if shared < 2:
				continue
			var w: float = w_of.call(planes[i], planes[j])
			if w > 0.0:
				out.append(chamfer(planes[i], planes[j], w))
	return out


static func ring_side(ang: float, r0: float, y0: float, r1: float, y1: float) -> Plane:
	var u := Vector3(cos(ang), 0.0, sin(ang))
	var h := Vector3(-sin(ang), 0.0, cos(ang))
	var p0 := u * r0 + Vector3.UP * y0
	var p1 := u * r1 + Vector3.UP * y1
	var n := (p1 - p0).cross(h).normalized()
	if n.dot(u) < 0.0:
		n = -n
	return Plane(n, n.dot(p0))


static func band(angles: PackedFloat32Array, r_top: PackedFloat32Array, r_bot: PackedFloat32Array,
		y_top: float, y_bot: float) -> Array[Plane]:
	var pl: Array[Plane] = [Plane(Vector3.UP, y_top), Plane(Vector3.DOWN, -y_bot)]
	for i in angles.size():
		pl.append(ring_side(angles[i], r_top[i], y_top, r_bot[i], y_bot))
	return pl


static func ellipse_r(ang: float, rx: float, rz: float) -> float:
	var c := cos(ang) / maxf(rx, 0.01)
	var s := sin(ang) / maxf(rz, 0.01)
	return 1.0 / sqrt(c * c + s * s)


static func ring_angles(rng: RandomNumberGenerator, n: int, jitter := 0.25) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	var off := rng.randf() * TAU
	for i in n:
		a.append(off + (float(i) + rng.randf_range(-jitter, jitter)) * TAU / float(n))
	return a


static func boulder(rng: RandomNumberGenerator, size: Vector3, cuts: int, bevel_w: float, flat_top := false,
		sides := 6) -> Array[Plane]:
	var ang := ring_angles(rng, sides, 0.3)
	var rt := PackedFloat32Array()
	var rb := PackedFloat32Array()
	for a in ang:
		var r := ellipse_r(a, size.x * 0.5, size.z * 0.5)
		rt.append(r * rng.randf_range(0.72, 0.92))
		rb.append(r * rng.randf_range(0.92, 1.0))
	var pl := band(ang, rt, rb, size.y, 0.0)
	var pts := points(pl)
	for c in cuts:
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 1.0), rng.randf_range(-1, 1)).normalized()
		if flat_top and dir.y > 0.75:
			dir.y = 0.4
			dir = dir.normalized()
		var top := -INF
		for p in pts:
			top = maxf(top, dir.dot(p))
		pl.append(Plane(dir, top - rng.randf_range(0.08, 0.22) * minf(size.x, minf(size.y, size.z))))
		pts = points(pl)
	if bevel_w > 0.0:
		pl = bevel(pl, func(_a: Plane, _b: Plane) -> float: return bevel_w)
	return pl
