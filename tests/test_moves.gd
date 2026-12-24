extends RefCounted
## Each move on an empty floor, by the keys, for both characters.


func test_running(check: Check) -> void:
	for who in People.ALL.size():
		var her := await check.stage(who)
		var top: float = her.gaits[2].speed
		check.keys(["forward"])
		await check.ticks(90)
		check.that(absf(_pace(her) - her.gaits[1].speed) < 0.3, "%s jogs at %.1f m/s, not %.1f" % [_name(who), her.gaits[1].speed, _pace(her)])
		check.keys(["forward", "sprint"])
		await check.ticks(120)
		check.that(absf(_pace(her) - top) < 0.5, "%s sprints at %.1f m/s, not %.1f" % [_name(who), top, _pace(her)])
		check.keys([])
		await check.ticks(150)
		check.that(_pace(her) < 0.05, "%s stands still when the keys are let go" % _name(who))


func test_jumping(check: Check) -> void:
	for who in People.ALL.size():
		var her := await check.stage(who)
		check.keys(["jump"])
		var high := 0.0
		for i in 90:
			await check.ticks(1)
			high = maxf(high, her.global_position.y)
		check.that(absf(high - her.jump_height) < 0.35, "%s jumps %.1f m, not %.2f" % [_name(who), her.jump_height, high])
		check.that(her.state == Runner.State.GROUND, "%s lands again" % _name(who))


func test_sliding_rolling_dashing(check: Check) -> void:
	for who in People.ALL.size():
		for key: String in {"slide": 0, "roll": 0, "dash": 0}:
			var her := await check.stage(who)
			check.keys(["forward", "sprint"])
			await check.ticks(90)
			check.keys(["forward", "sprint", key])
			var state: Runner.State = {"slide": Runner.State.SLIDE, "roll": Runner.State.ROLL, "dash": Runner.State.DASH}[key]
			check.that(await check.comes_to(her, state, 20), "%s: the %s begins" % [_name(who), key])
			check.keys(["forward"])
			await check.ticks(150)
			check.that(her.state == Runner.State.GROUND, "%s runs on after the %s" % [_name(who), key])


func test_vaulting(check: Check) -> void:
	for who in People.ALL.size():
		var her := await check.stage(who)
		check.solid(Vector3(6, 1.0, 0.3), Vector3(0, 0.5, -10))
		check.keys(["forward"])
		await _until(check, her, -8.6)
		check.keys(["forward", "jump"])
		check.that(await check.comes_to(her, Runner.State.VAULT, 40), "%s vaults the bar" % _name(who))
		await check.ticks(90)
		check.that(her.global_position.z < -10.3 and her.state == Runner.State.GROUND, "%s runs on behind it" % _name(who))


func test_climbing(check: Check) -> void:
	for who in People.ALL.size():
		var her := await check.stage(who)
		check.solid(Vector3(6, 2, 6), Vector3(0, 1, -8))
		check.keys(["forward"])
		await _until(check, her, -4.5)
		check.keys(["forward", "jump"])
		check.that(await check.comes_to(her, Runner.State.CLIMB, 40), "%s takes hold of the ledge" % _name(who))
		check.keys([])
		await check.ticks(120)
		check.that(absf(her.global_position.y - 2.0) < 0.05, "%s stands on top" % _name(who))


func test_running_on_a_wall(check: Check) -> void:
	for who in People.ALL.size():
		var her := await check.stage(who)
		check.solid(Vector3(0.4, 8, 60), Vector3(0.75, 4, -34))
		check.keys(["forward", "sprint"])
		await check.ticks(90)
		check.keys(["forward", "sprint", "jump"])
		check.that(await check.comes_to(her, Runner.State.WALL, 60), "%s runs along the wall" % _name(who))


## Until she has run this far, or ten seconds are over.
static func _until(check: Check, her: Runner, z: float) -> void:
	for i in 600:
		if her.global_position.z <= z:
			return
		await check.ticks(1)


static func _pace(her: Runner) -> float:
	return Vector2(her.velocity.x, her.velocity.z).length()


static func _name(who: int) -> String:
	return People.ALL[who].name
