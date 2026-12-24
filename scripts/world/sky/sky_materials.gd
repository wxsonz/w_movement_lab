class_name SkyMaterials
extends RefCounted

const KINDS := {
	"rock_underside": [MapMaterials.ROCK, {
		"col_a": Color("2c3858"), "col_b": Color("1f2a45"), "wear_col": Color("4a5c80"),
		"strata_col": Color("1b2440"), "strata_amount": 0.35, "strata_scale": 0.9,
		"under_col": Color("1c5562"), "under_amount": 1.0, "under_depth": 8.0, "under_glow": 0.12,
		"moss_amount": 0.0, "wear_amount": 0.3, "rim_amount": 0.45,
	}],
	"basalt": [MapMaterials.ROCK, {
		"col_a": Color("3b4661"), "col_b": Color("2b344b"), "wear_col": Color("6a7fa2"),
		"detail_scale": 0.9, "detail_amount": 0.35, "wear_amount": 0.7, "wear_width": 0.06,
		"moss_amount": 0.25, "spec_strength": 0.18,
	}],
	"lip_cyan": [MapMaterials.BUILT, {
		"pattern": 0, "col_a": Color("9cc8ff"), "col_b": Color("7eaee6"), "variation": 0.2,
		"glow": 0.22, "wear_amount": 0.0, "curvature_wear": 0.0, "rim_amount": 0.3, "spec_mask": 0.6,
	}],
	"bamboo": [MapMaterials.BUILT, {
		"pattern": 6, "col_a": Color("70ab93"), "col_b": Color("4e8977"), "col_c": Color("a6d6be"),
		"scale_b": 2.6, "wear_amount": 0.0, "curvature_wear": 0.0, "roughness": 0.5, "spec_strength": 0.2,
	}],
	"crystal_glow": ["res://shaders/sky/sky_crystal.gdshader", {}],
	"ground_tideflat": ["res://shaders/sky/sky_tideflat.gdshader", {}],
}
const PAINTED := {
	"train_stripe": [Color("c24a3e"), Color("441b2d")],
	"mushroom_cap": [Color("b0566a"), Color("3e1c3a")],
	"mushroom_stem": [Color("cfc4b8"), Color("4a4660")],
}

static var _clock: float = 0.0


static func add_own() -> void:
	if MapMaterials.is_made("train_stripe"):
		return
	MapMaterials.add_kinds(KINDS)
	for kind: String in PAINTED:
		var colours: Array = PAINTED[kind]
		MapMaterials.give(kind, MapMaterials.toon(colours[0], colours[1], 0.24, 0.04))


static func get_mat(kind: String) -> Material:
	add_own()
	return MapMaterials.get_mat(kind)


static func ground() -> ShaderMaterial:
	return get_mat("ground_tideflat") as ShaderMaterial


static func set_moon_dir(dir: Vector3) -> void:
	ground().set_shader_parameter("moon_dir", dir.normalized())
	MapMaterials.set_moon_dir(dir)


static func update_player(pos: Vector3, speed: float, delta: float) -> void:
	_clock += delta
	var g := ground()
	g.set_shader_parameter("player_pos", pos)
	g.set_shader_parameter("player_speed", speed)
	g.set_shader_parameter("elapsed_time", _clock)


static func clock() -> float:
	return _clock


static func set_wade_rings(rings: PackedVector4Array) -> void:
	ground().set_shader_parameter("wade_rings", rings)


static func ripple_at(pos: Vector3, strength := 1.0) -> void:
	var g := ground()
	g.set_shader_parameter("shockwave_pos", pos)
	g.set_shader_parameter("shockwave_time", _clock)
	g.set_shader_parameter("shockwave_strength", strength)
