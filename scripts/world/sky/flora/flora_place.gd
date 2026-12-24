extends RefCounted

const GRASS_KINDS := ["slab_island", "calm_island", "basalt_column", "hoodoo", "crown"]
const HANG_KINDS := ["slab_island", "calm_island", "crown"]
const TUBE_RADIUS := 2.5
const LINE_LIFT := 1.0


static func v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


static func by_id(course: Dictionary) -> Dictionary:
	var out := {}
	for p: Dictionary in course.get("pieces", []):
		out[int(p["id"])] = p
	return out


static func link_dirs(course: Dictionary, pieces: Dictionary) -> Dictionary:
	var out := {}
	for l: Dictionary in course.get("links", []):
		var a: int = int(l["from"])
		var b: int = int(l["to"])
		if not pieces.has(a) or not pieces.has(b):
			continue
		var pa := v3(pieces[a]["top"])
		var pb := v3(pieces[b]["top"])
		_add_dir(out, pieces[a], pb - pa, false)
		_add_dir(out, pieces[b], pa - pb, true)
	return out


static func _add_dir(out: Dictionary, p: Dictionary, world_d: Vector3, incoming: bool) -> void:
	var local := Basis(Vector3.UP, -float(p["rot_y"])) * world_d
	var d := Vector2(local.x, local.z)
	if d.length() < 1e-3:
		return
	var id: int = int(p["id"])
	if not out.has(id):
		out[id] = []
	out[id].append({"dir": d.normalized(), "incoming": incoming})


static func near_link(dirs: Array, d: Vector2, half_angle: float) -> bool:
	var c := cos(half_angle)
	for e: Dictionary in dirs:
		if (e["dir"] as Vector2).dot(d) > c:
			return true
	return false


static func top_point(p: Dictionary, local: Vector2) -> Vector3:
	var b := Basis(Vector3.UP, float(p["rot_y"]))
	return v3(p["top"]) + b * Vector3(local.x, 0.0, local.y)


static func jump_lines(course: Dictionary, pieces: Dictionary) -> Array:
	var out := []
	for l: Dictionary in course.get("links", []):
		var a: int = int(l["from"])
		var b: int = int(l["to"])
		if pieces.has(a) and pieces.has(b):
			out.append([v3(pieces[a]["top"]) + Vector3.UP * LINE_LIFT, v3(pieces[b]["top"]) + Vector3.UP * LINE_LIFT, a, b])
	return out


static func tube_dist(lines: Array, q: Vector3) -> float:
	var best := INF
	for s: Array in lines:
		var a: Vector3 = s[0]
		var b: Vector3 = s[1]
		var ab := b - a
		var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
		best = minf(best, q.distance_to(a + ab * t))
	return best


static func clear_drop(lines: Array, top: Vector3, drop: float) -> float:
	var steps := 8
	for i in steps + 1:
		var d := drop * float(i) / steps
		if tube_dist(lines, top + Vector3.DOWN * d) < TUBE_RADIUS:
			return maxf(d - drop / steps, 0.0)
	return drop
