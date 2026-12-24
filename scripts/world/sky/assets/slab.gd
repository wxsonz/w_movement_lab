extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")
const Hull := preload("res://scripts/world/kit/hull.gd")

const LIP_H := 0.14


static func add(acc: MeshAcc, rng: RandomNumberGenerator, size: Vector2, thick: float, opts := {}) -> Dictionary:
	var mean := (size.x + size.y) * 0.25
	var sides: int = opts.get("sides", clampi(6 + int(mean / 1.5), 6, 16))
	var lean := deg_to_rad(float(opts.get("lean_deg", 12.0)))
	var lip: bool = opts.get("lip", true)
	var side_kind: String = opts.get("side_kind", "rock_slate")
	var top_kind: String = opts.get("top_kind", "moss_top")
	var draw_bottom: bool = opts.get("bottom", true)
	var xf: Transform3D = opts.get("xf", Transform3D.IDENTITY)
	var rough: float = opts.get("rough", 0.04)

	var ang := PackedFloat32Array()
	var rt := PackedFloat32Array()
	var rb := PackedFloat32Array()
	var off := rng.randf() * TAU
	var ex := size.x * 0.5
	var ez := size.y * 0.5
	for i in sides:
		var t := off + (float(i) + rng.randf_range(-0.22, 0.22)) * TAU / float(sides)
		var n := Vector2(cos(t) / maxf(ex, 0.01), sin(t) / maxf(ez, 0.01)).normalized()
		ang.append(atan2(n.y, n.x))
		var r := n.dot(Vector2(ex * cos(t), ez * sin(t))) * rng.randf_range(1.0, 1.0 + rough) + 0.06
		rt.append(r)
		rb.append(maxf(r - thick * tan(lean * rng.randf_range(0.6, 1.4)), r * 0.5))
	var pl := Hull.band(ang, rt, rb, 0.0, -thick)
	var w_side := clampf(mean * 0.03, 0.05, 0.22)
	var w_of := func(a: Plane, b: Plane) -> float:
		if a.normal.y > 0.99 or b.normal.y > 0.99:
			return 0.05
		if a.normal.y < -0.99 or b.normal.y < -0.99:
			return 0.0
		return w_side
	pl = Hull.bevel(pl, w_of)

	Hull.solid(acc, pl, func(_p: Plane) -> String: return "", xf)
	var lip_h := minf(LIP_H, thick * 0.4)
	var lip_pl: Array[Plane] = pl.duplicate()
	lip_pl.append(Plane(Vector3.DOWN, lip_h))
	var lip_kind := func(p: Plane) -> String:
		if p.normal.y > 0.99:
			return top_kind
		if p.normal.y < -0.99:
			return ""
		return "lip_cyan" if lip else side_kind
	Hull.solid(acc, lip_pl, lip_kind, xf, false)
	var body_pl: Array[Plane] = pl.duplicate()
	body_pl.append(Plane(Vector3.UP, -lip_h))
	var body_kind := func(p: Plane) -> String:
		if p.normal.y > 0.99:
			return ""
		if p.normal.y < -0.99:
			return side_kind if draw_bottom else ""
		return side_kind
	Hull.solid(acc, body_pl, body_kind, xf, false)
	var rin := PackedFloat32Array()
	for r in rb:
		rin.append(r * 0.97)
	return {"ang": ang, "rad": rin, "y": -thick}


static func place(node: Node3D, spec: Dictionary) -> Node3D:
	node.position = spec.get("top", Vector3.ZERO)
	node.rotation.y = float(spec.get("rot_y", 0.0))
	node.set_meta("spec", spec)
	return node


static func warn_dead_zone(what: String, h: float) -> void:
	if (h > 1.0 and h < 1.4) or (h > 2.0 and h < 2.5):
		push_warning("%s: top %.2f m over the ground is in a ledge dead zone (1.0-1.4 / 2.0-2.5 m)" % [what, h])


static func rng_for(spec: Dictionary) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 1))
	return rng
