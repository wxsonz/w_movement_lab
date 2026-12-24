class_name SkyAssets
extends RefCounted

const BUILDERS := {
	"slab_island": preload("res://scripts/world/sky/assets/slab_island.gd"),
	"basalt_column": preload("res://scripts/world/sky/assets/basalt_column.gd"),
	"hoodoo": preload("res://scripts/world/sky/assets/hoodoo.gd"),
	"sea_stack": preload("res://scripts/world/sky/assets/sea_stack.gd"),
	"lantern_float": preload("res://scripts/world/sky/assets/lantern_float.gd"),
	"crown": preload("res://scripts/world/sky/assets/crown.gd"),
	"wall_run": preload("res://scripts/world/sky/assets/wall_run.gd"),
}


static func kinds() -> PackedStringArray:
	return PackedStringArray(BUILDERS.keys())


static func build(kind: String, spec: Dictionary) -> Node3D:
	if not BUILDERS.has(kind):
		push_error("SkyAssets: unknown kind %s" % kind)
		return Node3D.new()
	SkyMaterials.add_own()
	var s: Script = BUILDERS[kind]
	return s.call("build", spec)
