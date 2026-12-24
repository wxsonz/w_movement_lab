class_name SkyFlora
extends RefCounted

const FloraPlace := preload("res://scripts/world/sky/flora/flora_place.gd")
const FloraBatch := preload("res://scripts/world/kit/flora_batch.gd")
const FloraTops := preload("res://scripts/world/sky/flora/flora_tops.gd")
const FloraHangers := preload("res://scripts/world/sky/flora/flora_hangers.gd")
const FloraBamboo := preload("res://scripts/world/sky/flora/flora_bamboo.gd")
const FloraCalm := preload("res://scripts/world/sky/flora/flora_calm.gd")
const FlowerMesh := preload("res://scripts/world/kit/flower_mesh.gd")

const SHADER_GRASS := "res://shaders/sky/flora_grass.gdshader"
const SHADER_LEAF := "res://shaders/world/flora_leaf.gdshader"
const SHADER_STEM := "res://shaders/sky/flora_stem.gdshader"
const HEADLESS_SCALE := 0.05

static var last_stats: Dictionary = {}


static var scale_override := -1.0
static var last_groups := {}


static func dress(root: Node3D, course: Dictionary) -> void:
	var t0 := Time.get_ticks_msec()
	var scale := HEADLESS_SCALE if DisplayServer.get_name() == "headless" else 1.0
	if scale_override > 0.0:
		scale = scale_override
	var flora := Node3D.new()
	flora.name = "Flora"
	root.add_child(flora)
	var mats := _materials()
	var pieces := FloraPlace.by_id(course)
	var dirs := FloraPlace.link_dirs(course, pieces)
	var lines := FloraPlace.jump_lines(course, pieces)
	var batch := FloraBatch.new()
	var blossoms := FlowerMesh.all()
	var stats := {"tufts": 0, "hangers": 0, "strands": 0, "culms": 0, "bushes": 0, "flowers": 0}

	for p: Dictionary in pieces.values():
		var kind: String = p["kind"]
		var pd: Array = dirs.get(int(p["id"]), [])
		if kind in FloraPlace.GRASS_KINDS:
			stats["tufts"] += FloraTops.dress(p, pd, batch, scale, mats["grass"])
		if kind in FloraPlace.HANG_KINDS:
			var near := _near_lines(lines, FloraPlace.v3(p["top"]), float(p["size"][0]) + float(p["size"][1]) + 6.0,
					int(p["id"]))
			var mi := FloraHangers.build(p, pd, near, scale, mats["hang"])
			if mi:
				flora.add_child(mi)
				stats["hangers"] += 1
				stats["strands"] += int(mi.get_meta("strands", 0))
		if p.has("calm"):
			var bf := FloraCalm.dress(p, pd, batch, scale, mats["bush"], mats["flower"], blossoms)
			stats["bushes"] += bf.x
			stats["flowers"] += bf.y
	for e: Dictionary in course.get("extras", []):
		if e.get("kind", "") == "wall" and e.get("style", "") == "bamboo":
			stats["culms"] += FloraBamboo.grove(e, pieces, batch, maxf(scale, 0.2), mats["stem"], mats["fan"])
	stats["fans"] = batch.count("fan")
	batch.keep = scale_override > 0.0
	stats["multimeshes"] = batch.flush(flora)
	last_groups = batch.kept
	stats["build_ms"] = Time.get_ticks_msec() - t0
	last_stats = stats
	print("SkyFlora: %s" % str(stats))


static func _near_lines(lines: Array, at: Vector3, reach: float, own_id: int) -> Array:
	var out := []
	for s: Array in lines:
		if int(s[2]) == own_id or int(s[3]) == own_id:
			continue
		var a: Vector3 = s[0]
		var b: Vector3 = s[1]
		var lo := Vector2(minf(a.x, b.x), minf(a.z, b.z)) - Vector2.ONE * reach
		var hi := Vector2(maxf(a.x, b.x), maxf(a.z, b.z)) + Vector2.ONE * reach
		if at.x >= lo.x and at.x <= hi.x and at.z >= lo.y and at.z <= hi.y:
			out.append(s)
	return out


static func _materials() -> Dictionary:
	var grass := ShaderMaterial.new()
	grass.shader = load(SHADER_GRASS)
	var leaf_shader: Shader = load(SHADER_LEAF)
	var bush := ShaderMaterial.new()
	bush.shader = leaf_shader
	bush.set_shader_parameter("wind_amp", 0.07)
	bush.set_shader_parameter("flutter", 0.02)
	var flower := ShaderMaterial.new()
	flower.shader = leaf_shader
	flower.set_shader_parameter("wind_amp", 0.10)
	flower.set_shader_parameter("glow", 0.35)
	flower.set_shader_parameter("tint_amount", 0.1)
	var fan := ShaderMaterial.new()
	fan.shader = leaf_shader
	fan.set_shader_parameter("culm_follow", true)
	fan.set_shader_parameter("wind_amp", 0.06)
	var hang := ShaderMaterial.new()
	hang.shader = leaf_shader
	hang.set_shader_parameter("use_instance", false)
	hang.set_shader_parameter("wind_amp", 0.30)
	hang.set_shader_parameter("flutter", 0.04)
	hang.set_shader_parameter("rim_amount", 0.35)
	var stem := ShaderMaterial.new()
	stem.shader = load(SHADER_STEM)
	return {"grass": grass, "bush": bush, "flower": flower, "fan": fan, "hang": hang, "stem": stem}
