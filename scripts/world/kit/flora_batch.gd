extends RefCounted

const CELL := 48.0

var _groups: Dictionary = {}
var _cell := CELL


func _init(cell := CELL) -> void:
	_cell = cell


func add(name: String, mesh: Mesh, mat: Material, xf: Transform3D, custom: Color, vis_end: float) -> void:
	var cell := Vector2i(floori(xf.origin.x / _cell), floori(xf.origin.z / _cell))
	var key := "%s_%d_%d" % [name, cell.x, cell.y]
	if not _groups.has(key):
		_groups[key] = {"mesh": mesh, "mat": mat, "xfs": [], "cust": PackedColorArray(), "end": vis_end, "name": name}
	var g: Dictionary = _groups[key]
	g["xfs"].append(xf)
	g["cust"].append(custom)


func count(name_prefix := "") -> int:
	var n := 0
	for g: Dictionary in _groups.values():
		if name_prefix == "" or String(g["name"]).begins_with(name_prefix):
			n += (g["xfs"] as Array).size()
	return n


var keep := false
var kept := {}


func flush(parent: Node3D) -> int:
	var made := 0
	for key: String in _groups:
		var g: Dictionary = _groups[key]
		var xfs: Array = g["xfs"]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = g["mesh"]
		mm.instance_count = xfs.size()
		var cust: PackedColorArray = g["cust"]
		for i in xfs.size():
			mm.set_instance_transform(i, xfs[i])
			mm.set_instance_custom_data(i, cust[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Flora_" + key
		mmi.multimesh = mm
		mmi.material_override = g["mat"]
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = g["end"]
		mmi.visibility_range_end_margin = 8.0
		parent.add_child(mmi)
		made += 1
	kept = _groups.duplicate() if keep else {}
	_groups.clear()
	return made
