extends RefCounted
## The Sky Course: it is built whole, she starts on the ground, and every bar on it can be vaulted.


func test_the_course(check: Check) -> void:
	var map: Node3D = (load("res://scenes/sky_course.tscn") as PackedScene).instantiate()
	check.tree.root.add_child(map)
	var her: Runner = map.get_node("Player")
	await check.ticks(60)
	var data: Dictionary = map.course.data
	var pieces := (data.pieces as Array).filter(func(p: Dictionary) -> bool: return p.kind != "spawn")
	check.that(map.course.stats.pieces == pieces.size(), "every piece is built")
	check.that(map.course.stats.fallback == 0, "none of them is only a grey box")
	check.that(her.is_on_floor(), "she starts on the ground")
	for e: Dictionary in data.extras:
		if e.kind == "vault_bar":
			await _over(check, her, e)
	map.free()


func _over(check: Check, her: Runner, bar: Dictionary) -> void:
	var turn := Basis(Vector3.UP, bar.rot_y)
	var at := Vector3(bar.pos[0], bar.pos[1] - bar.size[1] * 0.5, bar.pos[2])
	her.global_position = at + turn * Vector3(0, 0.05, 1.6)
	her.velocity = turn * Vector3(0, 0, -4)
	her.facing = turn * Vector3(0, 0, -1)
	her.state = Runner.State.GROUND
	await check.ticks(4)
	check.keys(["jump"])
	check.that(await check.comes_to(her, Runner.State.VAULT, 30), "the bar at %s can be vaulted" % at)
	check.keys([])
	await check.ticks(60)
