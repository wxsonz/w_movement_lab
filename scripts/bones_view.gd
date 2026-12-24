class_name BonesView
extends MeshInstance3D
## Her skeleton drawn over her: body white, hair and skirt springs blue. F4.

var her: Runner
var _lines := ImmediateMesh.new()


func _ready() -> void:
	mesh = _lines
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = 20
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.vertex_color_use_as_albedo = true
	ink.no_depth_test = true
	ink.render_priority = 10
	material_override = ink


func _process(_dt: float) -> void:
	_lines.clear_surfaces()
	if not visible or her.body.sk == null:
		return
	var sk := her.body.sk
	var world := sk.get_global_transform_interpolated()
	global_transform = Transform3D.IDENTITY
	_lines.surface_begin(Mesh.PRIMITIVE_LINES)
	for b in sk.get_bone_count():
		var up := sk.get_bone_parent(b)
		if up < 0:
			continue
		var bone := sk.get_bone_name(b)
		_lines.surface_set_color(Color("4fc3ff") if bone.begins_with("hair_") or bone.begins_with("skirt_") else Color.WHITE)
		_lines.surface_add_vertex(world * sk.get_bone_global_pose(up).origin)
		_lines.surface_add_vertex(world * sk.get_bone_global_pose(b).origin)
	_lines.surface_end()
