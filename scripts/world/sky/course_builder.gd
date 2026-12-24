extends RefCounted

const COURSE_PATH := "res://studio/sky_course/course.json"
const TRAIN_TOP := 3.3
const LIP := 0.14
const WALL_STYLE_MAT := {
	"bamboo": "bamboo", "shrine": "shrine_red", "train": "train_body", "glass": "glass", "aqueduct": "rock_slate",
}

var data: Dictionary = {}
var stats := {"pieces": 0, "fallback": 0, "extras": 0, "lights": 0, "interests": 0}
var calm_points: Array[Vector3] = []


func load_course(path := COURSE_PATH) -> bool:
	var txt := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("SkyCourse: cannot read %s (run tools/sky/make_course.py)" % path)
		return false
	data = parsed
	return true


func build(root: Node3D, interests: Node3D) -> void:
	for p: Dictionary in data.get("pieces", []):
		if p["kind"] == "spawn":
			continue
		_piece(root, interests, p)
	for e: Dictionary in data.get("extras", []):
		_extra(root, e)


func guide_waypoints() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for w: Array in data.get("guide_fish", []):
		out.append(_v3(w))
	return out


func _piece(root: Node3D, interests: Node3D, p: Dictionary) -> void:
	var top := _v3(p["top"])
	var size := Vector2(p["size"][0], p["size"][1])
	var rot: float = p["rot_y"]
	var seed_v: int = 1000 + int(p["id"])
	var kind: String = p["kind"]
	var node: Node3D = null
	match kind:
		"calm_island":
			node = _asset("slab_island", {"top": top, "size": size, "rot_y": rot, "seed": seed_v,
					"depth": clampf((size.x + size.y) * 0.2, 5.0, 12.0), "look": p.get("look", {})})
		"basalt_column":
			var depth := top.y if p["role"] == "onramp" else 2.6
			node = _asset("basalt_column", {"top": top, "size": size, "rot_y": rot, "seed": seed_v, "depth": depth})
		"ruin_slab":
			node = _port("train_car", {"at": top - Vector3(0, TRAIN_TOP, 0), "rot_y": rot, "seed": seed_v,
					"size": Vector3(3.1, TRAIN_TOP, size.y), "variant": "platform"})
		_:
			var spec := {"top": top, "size": size, "rot_y": rot, "seed": seed_v}
			if p.has("look"):
				spec["look"] = p["look"]
			if p.has("depth"):
				spec["depth"] = float(p["depth"])
			node = _asset(kind, spec)
	if node == null:
		node = _grey_box(top, size, rot, 1.4 if kind != "crown" else 8.0)
		stats["fallback"] += 1
	node.name = "%s_%d" % [kind, int(p["id"])]
	for body in node.find_children("*", "StaticBody3D", true, false):
		body.set_meta("no_wallrun", true)
	if node is StaticBody3D:
		node.set_meta("no_wallrun", true)
	root.add_child(node)
	stats["pieces"] += 1
	_props(root, p, top, rot)
	if p.has("calm"):
		_calm(root, interests, p, top, size, rot)


func _props(root: Node3D, p: Dictionary, top: Vector3, rot: float) -> void:
	var basis := Basis(Vector3.UP, rot)
	for k in (p.get("props", []) as Array).size():
		var pr: Dictionary = p["props"][k]
		var kind: String = pr["kind"]
		if not SkyPorts.BUILDERS.has(kind):
			stats["props_missing"] = int(stats.get("props_missing", 0)) + 1
			continue
		var size := _v3(pr["size"])
		if kind == "torii":
			size = Vector3(size.x / 7.3, 1.0, 1.0)
		var n := SkyPorts.build(kind, {"at": top + basis * _v3(pr["at"]), "rot_y": rot + float(pr["rot"]),
				"seed": int(pr["seed"]), "size": size, "variant": String(pr["variant"])})
		n.name = "prop_%d_%d_%s" % [int(p["id"]), k, String(pr["variant"]) if pr["variant"] != "" else kind]
		for body in n.find_children("*", "StaticBody3D", true, false):
			body.set_meta("no_wallrun", true)
		root.add_child(n)
		stats["props"] = int(stats.get("props", 0)) + 1


func _asset(kind: String, spec: Dictionary) -> Node3D:
	if not SkyAssets.BUILDERS.has(kind):
		return null
	return SkyAssets.build(kind, spec)


func _port(name: String, spec: Dictionary) -> Node3D:
	if not SkyPorts.BUILDERS.has(name):
		return null
	return SkyPorts.build(name, spec)


func _grey_box(top: Vector3, size: Vector2, rot: float, depth: float) -> Node3D:
	var body := _box_body(Vector3(size.x, depth, size.y), "rock_slate", LIP)
	body.position = top - Vector3(0, depth * 0.5, 0)
	body.rotation.y = rot
	return body


func _calm(root: Node3D, interests: Node3D, p: Dictionary, top: Vector3, size: Vector2, rot: float) -> void:
	calm_points.append(top)
	var basis := Basis(Vector3.UP, rot)
	var back := basis * Vector3(size.x * 0.33, 0, 0)
	var along := basis * Vector3(0, 0, 1.0)
	var lm: String = p.get("landmark", "")
	_landmark = lm
	var seed_v: int = 2000 + int(p["id"])
	match lm:
		"bell_tower":
			_add(root, _port("crystal", {"at": top, "rot_y": rot, "seed": seed_v, "variant": "spire",
					"size": Vector3(5.0, 16.0, 5.0)}))
			for i in 6:
				var a := TAU * i / 6.0
				_add(root, _port("stone", {"at": top + Vector3(cos(a), 0, sin(a)) * 6.5, "rot_y": a, "seed": seed_v + i,
						"variant": "standing_stone"}))
			var beacon := OmniLight3D.new()
			beacon.light_color = Color(0.55, 0.85, 1.0)
			beacon.light_energy = 3.0
			beacon.omni_range = 26.0
			beacon.shadow_enabled = false
			beacon.position = top + Vector3(0, 13.0, 0)
			root.add_child(beacon)
			stats["lights"] += 1
			back = basis * Vector3(size.x * 0.38, 0, 0)
		_:
			pass
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.30)
	l.light_energy = 2.4 if p["kind"] != "crown" else 4.0
	l.omni_range = 12.0 if p["kind"] != "crown" else 22.0
	l.omni_attenuation = 1.6
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 90.0
	l.distance_fade_length = 30.0
	l.position = top + back + Vector3(0, 2.2, 0)
	root.add_child(l)
	stats["lights"] += 1
	var it := Interest.new()
	var crown: bool = p["kind"] == "crown"
	it.level = Interest.Level.HIGH if crown else Interest.Level.MID
	it.reach = 30.0 if crown else 16.0
	it.name = ("High_" if crown else "Mid_") + str(p["calm"]).replace(" ", "")
	interests.add_child(it, true)
	it.global_position = top + back + Vector3(0, 1.6, 0)
	stats["interests"] += 1


var _landmark := ""


func _add(root: Node3D, n: Node3D) -> void:
	if n != null:
		n.name = "landmark_" + _landmark
		for body in n.find_children("*", "StaticBody3D", true, false):
			body.set_meta("no_wallrun", true)
		root.add_child(n, true)


func _extra(root: Node3D, e: Dictionary) -> void:
	var pos := _v3(e["pos"])
	var size := _v3(e["size"])
	var kind: String = e["kind"]
	var mat_kind := "rock_slate"
	var lip := 0.0
	if kind == "wall" and SkyAssets.BUILDERS.has("wall_run"):
		var w := SkyAssets.build("wall_run", {"pos": pos, "size": size, "rot_y": float(e["rot_y"]),
				"seed": 3000 + int(stats["extras"]), "style": e.get("style", "")})
		w.name = "wall_%d" % stats["extras"]
		root.add_child(w)
		stats["extras"] += 1
		return
	match kind:
		"wall":
			mat_kind = WALL_STYLE_MAT.get(e.get("style", ""), "rock_slate")
			lip = LIP
		"vault_bar":
			mat_kind = "rock_slate"
			lip = LIP
		"girder":
			mat_kind = "metal_dark"
	var body := _box_body(size, mat_kind, lip)
	body.position = pos
	body.rotation.y = float(e["rot_y"])
	body.name = "%s_%d" % [kind, stats["extras"]]
	root.add_child(body)
	stats["extras"] += 1


func _box_body(size: Vector3, mat_kind: String, lip: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = SkyMaterials.get_mat(mat_kind)
	mi.mesh = bm
	body.add_child(mi)
	MapMaterials.set_box(mi, size, lip)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	body.add_child(cs)
	return body


static func _v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))
