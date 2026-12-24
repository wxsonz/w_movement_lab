extends RefCounted
## Every script compiles, also the ones no other test touches.


func test_every_script_compiles(check: Check) -> void:
	for path in _under("res://scripts") + _under("res://tools"):
		var script := load(path) as GDScript
		check.that(script != null and script.can_instantiate(), "%s has an error" % path)


func _under(folder: String) -> PackedStringArray:
	var out := PackedStringArray()
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			out.append(folder.path_join(file))
	for sub in DirAccess.get_directories_at(folder):
		out.append_array(_under(folder.path_join(sub)))
	return out
