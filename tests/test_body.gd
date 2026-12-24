extends RefCounted
## Her body: nothing flies apart, whatever the keys do and however slowly the game runs.

const KEYS := ["forward", "back", "left", "right", "sprint", "jump", "slide", "dash", "roll"]


func test_any_keys_at_all(check: Check) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for who in People.ALL.size():
		var her := await check.stage(who)
		check.solid(Vector3(6, 1, 0.3), Vector3(0, 0.5, -6))
		check.solid(Vector3(6, 2, 6), Vector3(8, 1, 0))
		var tall := _tall(her)
		for i in 250:
			check.keys(KEYS.filter(func(_k: String) -> bool: return rng.randf() < 0.3))
			await check.ticks(7)
			var sk := her.body.sk
			for b in sk.get_bone_count():
				var at := sk.get_bone_global_pose(b)
				if not at.is_finite() or at.origin.length() > tall * 2.0:
					check.that(false, "%s: %s is at %s in tick %d" % [People.ALL[who].name, sk.get_bone_name(b), at.origin, i * 7])
					return
		check.that(her.global_position.is_finite(), "%s is still somewhere" % People.ALL[who].name)


func test_standing_still_is_still(check: Check) -> void:
	for who in People.ALL.size():
		var her := await check.stage(who)
		await check.ticks(180)
		var sk := her.body.sk
		var most := 0.0
		for i in 60:
			var was := _places(sk)
			await check.ticks(1)
			var now := _places(sk)
			for b in was.size():
				most = maxf(most, was[b].distance_to(now[b]) * 60.0)
		check.that(most < 0.1, "%s: nothing trembles faster than 0.1 m/s, but something does %.2f" % [People.ALL[who].name, most])


func test_feet_stand_on_the_ground(check: Check) -> void:
	for who in People.ALL.size():
		var her := await check.stage(who)
		await check.ticks(60)
		var sk := her.body.sk
		for side: String in ["Left", "Right"]:
			var b := sk.find_bone(side + "Foot")
			var high := (sk.global_transform * sk.get_bone_global_pose(b)).origin.y
			var rest := (sk.global_transform * sk.get_bone_global_rest(b)).origin.y
			check.that(absf(high - rest) < 0.03, "%s: her %s foot is %.3f m off its height" % [People.ALL[who].name, side.to_lower(), high - rest])


static func _tall(her: Runner) -> float:
	return her.body.sk.get_bone_global_rest(her.body.sk.find_bone("Head")).origin.y


static func _places(sk: Skeleton3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for b in sk.get_bone_count():
		out.append(sk.global_transform * sk.get_bone_global_pose(b).origin)
	return out
