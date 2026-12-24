class_name SkyPorts
extends RefCounted

const BUILDERS := {
	"crystal": preload("res://scripts/world/sky/assets/port_crystal.gd"),
	"stone": preload("res://scripts/world/sky/assets/port_stone.gd"),
	"toadstool": preload("res://scripts/world/sky/assets/port_toadstool.gd"),
	"torii": preload("res://scripts/world/kit/port_torii.gd"),
	"train_car": preload("res://scripts/world/sky/assets/port_train_car.gd"),
	"lantern": preload("res://scripts/world/sky/assets/prop_lantern.gd"),
	"shrine": preload("res://scripts/world/kit/prop_shrine.gd"),
	"station": preload("res://scripts/world/kit/prop_station.gd"),
	"ruin": preload("res://scripts/world/sky/assets/prop_ruin.gd"),
	"tree": preload("res://scripts/world/kit/prop_tree.gd"),
}

const DEMOS := {
	"p_mana_crystal": ["crystal", {"variant": "mana", "seed": 2}, Vector3(2.2, 1.4, 2.6), Vector3(0, 0.8, 0)],
	"p_crystal_spire": ["crystal", {"variant": "spire", "seed": 3}, Vector3(6, 3.0, 7), Vector3(0, 2.4, 0)],
	"p_star_shard": ["crystal", {"variant": "shard", "seed": 4}, Vector3(1.8, 1.3, 2.4), Vector3(0, 0.9, 0)],
	"p_rock": ["stone", {"variant": "rock", "seed": 5}, Vector3(2.4, 1.5, 2.8), Vector3(0, 0.4, 0)],
	"p_ember_rock": ["stone", {"variant": "ember_rock", "seed": 6}, Vector3(2.2, 1.4, 2.6), Vector3(0, 0.5, 0)],
	"p_standing_stone": ["stone", {"variant": "standing_stone", "seed": 7}, Vector3(3, 2.2, 4), Vector3(0, 1.7, 0)],
	"p_floatstone": ["stone", {"variant": "floatstone", "seed": 8, "at": Vector3(0, 2, 0)}, Vector3(2.6, 1.0, 3.2), Vector3(0, 0.9, 0)],
	"p_toadstool": ["toadstool", {"seed": 9}, Vector3(2.0, 1.8, 2.6), Vector3(0, 1.1, 0)],
	"p_torii": ["torii", {"seed": 10}, Vector3(5, 3.0, 8), Vector3(0, 2.7, 0)],
	"p_train_car": ["train_car", {"seed": 11, "variant": "hero"}, Vector3(8, 4.0, 12), Vector3(0, 1.6, 0)],
	"p_kasuga": ["lantern", {"variant": "kasuga", "seed": 21}, Vector3(1.6, 1.8, 2.6), Vector3(0, 1.1, 0)],
	"p_yukimi": ["lantern", {"variant": "yukimi", "seed": 22}, Vector3(1.8, 1.4, 2.6), Vector3(0, 0.6, 0)],
	"p_pillar_lamp": ["lantern", {"variant": "pillar_lamp", "seed": 23}, Vector3(1.0, 1.2, 1.8), Vector3(0, 0.7, 0)],
	"p_hokora": ["shrine", {"variant": "hokora", "seed": 24}, Vector3(1.8, 1.6, 2.8), Vector3(0, 0.8, 0)],
	"p_stele": ["shrine", {"variant": "stele", "seed": 25}, Vector3(1.2, 1.5, 2.6), Vector3(0, 1.0, 0)],
	"p_basin": ["shrine", {"variant": "basin", "seed": 26}, Vector3(1.4, 1.3, 2.0), Vector3(0, 0.4, 0)],
	"p_lamp": ["station", {"variant": "lamp", "seed": 27}, Vector3(2.0, 2.4, 4.0), Vector3(0, 1.8, 0)],
	"p_bench": ["station", {"variant": "bench", "seed": 28}, Vector3(2.0, 1.4, 2.6), Vector3(0, 0.4, 0)],
	"p_sign": ["station", {"variant": "sign", "seed": 29}, Vector3(2.4, 2.0, 3.6), Vector3(0, 1.6, 0)],
	"p_vending": ["station", {"variant": "vending", "seed": 30}, Vector3(1.6, 1.6, 2.8), Vector3(0, 1.0, 0)],
	"p_planter": ["station", {"variant": "planter", "seed": 31}, Vector3(1.4, 1.2, 2.0), Vector3(0, 0.3, 0)],
	"p_pillar": ["ruin", {"variant": "pillar", "seed": 32}, Vector3(1.6, 1.8, 3.0), Vector3(0, 1.2, 0)],
	"p_drum": ["ruin", {"variant": "drum", "seed": 33}, Vector3(1.8, 1.4, 2.6), Vector3(0, 0.4, 0)],
	"p_arch": ["ruin", {"variant": "arch", "seed": 34}, Vector3(3.0, 2.4, 5.0), Vector3(0, 1.5, 0)],
	"p_rubble": ["ruin", {"variant": "rubble", "seed": 35}, Vector3(1.6, 1.2, 2.2), Vector3(0, 0.2, 0)],
	"p_pine": ["tree", {"variant": "pine", "seed": 36}, Vector3(3.5, 3.0, 6.0), Vector3(0, 2.2, 0)],
	"p_bonsai": ["tree", {"variant": "bonsai", "seed": 37}, Vector3(1.6, 1.6, 2.4), Vector3(0, 0.7, 0)],
	"p_snag": ["tree", {"variant": "snag", "seed": 38}, Vector3(2.4, 2.2, 4.0), Vector3(0, 1.3, 0)],
}


static func kinds() -> PackedStringArray:
	return PackedStringArray(DEMOS.keys())


static func build(name: String, spec: Dictionary) -> Node3D:
	var kind := name
	if DEMOS.has(name):
		kind = DEMOS[name][0]
	if not BUILDERS.has(kind):
		push_error("SkyPorts: unknown kind %s" % name)
		return Node3D.new()
	SkyMaterials.add_own()
	var s: Script = BUILDERS[kind]
	return s.call("build", spec)


static func demo_spec(name: String) -> Dictionary:
	return DEMOS[name][1]


static func demo_cam(name: String) -> Vector3:
	return DEMOS[name][2]


static func demo_look(name: String) -> Vector3:
	return DEMOS[name][3]
