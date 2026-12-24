class_name DustFXNumbers
extends RefCounted

const PATH := "res://studio/motion_numbers/dust_fx.json"
const TABLE: JSON = preload("res://studio/motion_numbers/dust_fx.json")

var puff_count_base: float
var puff_count_per_size: float
var puff_life_scale_big: float
var puff_out_speed_max: float
var puff_out_speed_min: float
var puff_size_max_m: float
var puff_size_min_m: float
var puff_spawn_r_max_m: float
var puff_spawn_r_min_m: float
var puff_swell_gain: float
var puff_swell_start: float
var puff_up_speed_max: float
var puff_up_speed_min: float


func _init() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	for k: String in d:
		assert(k in self, "%s: %s is not a field" % [PATH, k])
		set(k, float(d[k]["value"]))
	for p in get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			assert(p["name"] in d, "%s has no %s" % [PATH, p["name"]])


static func n(k: String) -> float:
	return float(TABLE.data[k]["value"])
