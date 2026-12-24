class_name MapMaterials
extends RefCounted

const TOON := preload("res://shaders/world/world_toon.gdshader")
const ROCK := "res://shaders/world/rock.gdshader"
const BUILT := "res://shaders/world/built.gdshader"
const GLASS := "res://shaders/world/glass.gdshader"
const LANTERN := "res://shaders/world/lantern.gdshader"

const KINDS := {
	"rock_slate": [ROCK, {
		"col_a": Color("56688a"), "col_b": Color("3e4b69"), "wear_col": Color("8094b4"),
		"detail_amount": 0.55, "moss_amount": 0.30,
	}],
	"rock_tuff": [ROCK, {
		"col_a": Color("6c7089"), "col_b": Color("4f5571"), "wear_col": Color("969ab2"),
		"strata_col": Color("3f4662"), "strata_amount": 0.55, "strata_scale": 1.3,
		"detail_scale": 0.8, "detail_amount": 0.6, "moss_amount": 0.25,
	}],
	"moss_top": [ROCK, {
		"col_a": Color("56688a"), "col_b": Color("3e4b69"), "wear_col": Color("8094b4"),
		"moss_amount": 0.92, "moss_slope": 0.55, "moss_drip": 0.55,
		"moss_lit": Color("3f7f7a"), "moss_dark": Color("285a5c"),
	}],
	"rock_rune": [ROCK, {
		"col_a": Color("4a5a7c"), "col_b": Color("36425f"), "wear_col": Color("7a8eb0"),
		"moss_amount": 0.15, "rune_glow": 1.6, "rune_scale": 4.0, "rune_density": 0.22, "vein_glow": 0.6, "vein_scale": 0.7,
	}],
	"wood": [BUILT, {
		"pattern": 1, "col_a": Color("6d5c5a"), "col_b": Color("483d45"), "wear_col": Color("8c7d76"),
		"scale_b": 4.0, "wear_amount": 0.45,
	}],
	"shrine_red": [BUILT, {
		"pattern": 2, "col_a": Color("b23a3e"), "col_b": Color("8c2b36"), "wear_col": Color("3f2f33"),
		"scale_b": 4.0, "wear_amount": 0.6, "wear_width": 0.05, "roughness": 0.4, "spec_strength": 0.3,
	}],
	"roof_tile": [BUILT, {
		"pattern": 3, "col_a": Color("4c5874"), "col_b": Color("2d3651"), "wear_col": Color("6a7896"),
		"wear_amount": 0.3, "spec_strength": 0.2,
	}],
	"metal_dark": [BUILT, {
		"pattern": 4, "col_a": Color("3b4356"), "col_b": Color("2d3444"), "col_c": Color("6b7992"),
		"wear_col": Color("5b677d"), "scale_b": 0.8, "roughness": 0.5, "spec_strength": 0.3,
	}],
	"train_body": [BUILT, {
		"pattern": 5, "col_a": Color("5f7d8e"), "col_b": Color("4b6677"), "col_c": Color("aac5db"),
		"wear_col": Color("5b4b50"), "scale_a": 0.1, "scale_b": 0.45, "roughness": 0.55, "spec_strength": 0.25,
	}],
	"glass": [GLASS, {}],
	"lantern_glow": [LANTERN, {}],
}

static var _made: Dictionary[String, Material] = {}
static var _added := {}


static func add_kinds(kinds: Dictionary) -> void:
	_added.merge(kinds)


static func give(kind: String, mat: Material) -> void:
	_made[kind] = mat


static func is_made(kind: String) -> bool:
	return _made.has(kind)


static func get_mat(kind: String) -> Material:
	if not _made.has(kind):
		_made[kind] = _make(kind)
	return _made[kind]


static func _make(kind: String) -> Material:
	var spec: Array = KINDS.get(kind, _added.get(kind, []))
	if spec.is_empty():
		push_warning("MapMaterials: unknown kind '%s' (magenta)" % kind)
		var bad := StandardMaterial3D.new()
		bad.albedo_color = Color(1.0, 0.0, 1.0)
		bad.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		return bad
	var mat := ShaderMaterial.new()
	mat.shader = load(String(spec[0])) as Shader
	var params: Dictionary = spec[1]
	for key: String in params:
		mat.set_shader_parameter(key, params[key])
	mat.resource_name = kind
	return mat


static func toon(lit: Color, shade: Color, rim := 0.2, streaks := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("lit_color", lit)
	m.set_shader_parameter("shade_color", shade)
	m.set_shader_parameter("moss_top", 0.0)
	m.set_shader_parameter("moss_base", 0.0)
	m.set_shader_parameter("panel_strength", 0.0)
	m.set_shader_parameter("rain_streaks", streaks)
	m.set_shader_parameter("rim_color", Color(0.55, 0.76, 1.0))
	m.set_shader_parameter("rim_amount", rim)
	return m


static func set_box(mi: GeometryInstance3D, size: Vector3, lip_width := 0.0) -> void:
	mi.set_instance_shader_parameter("half_ext", size * 0.5)
	mi.set_instance_shader_parameter("lip_width", lip_width)


static func set_moon_dir(dir: Vector3) -> void:
	(get_mat("glass") as ShaderMaterial).set_shader_parameter("moon_dir", dir.normalized())
