extends SceneTree
## Runs every tests/test_*.gd and ends with 1 if one of them fails:
## godot --headless --fixed-fps 60 --script tests/run.gd
## One of them alone: add  -- moves

const HOME := "res://tests/"


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var only := OS.get_cmdline_user_args()
	var broken := 0
	for file in DirAccess.get_files_at(HOME):
		if not file.begins_with("test_") or not file.ends_with(".gd"):
			continue
		var name := file.trim_prefix("test_").trim_suffix(".gd")
		if not only.is_empty() and not name in only:
			continue
		var script: GDScript = load(HOME + file)
		if not script.can_instantiate():
			print("FAIL  %s: the script has an error" % name)
			broken += 1
			continue
		var test: RefCounted = script.new()
		for m: Dictionary in script.get_script_method_list():
			if not (m.name as String).begins_with("test_"):
				continue
			var check := Check.new(self)
			await test.call(m.name, check)
			check.clear()
			if check.held == 0:
				check.failed.append("it checked nothing")
			print("%s  %s: %s (%d)" % ["ok  " if check.failed.is_empty() else "FAIL", name, (m.name as String).trim_prefix("test_").replace("_", " "), check.held])
			for f in check.failed:
				print("      ", f)
			broken += mini(check.failed.size(), 1)
	print("all good" if broken == 0 else "%d failed" % broken)
	quit(mini(broken, 1))
