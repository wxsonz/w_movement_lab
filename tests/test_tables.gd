extends RefCounted
## The numbers she moves by: complete, within the menu's range, and smooth in between.


func test_every_gait_has_every_number(check: Check) -> void:
	for who: String in Gaits.TUNED:
		var rows := Gaits.of(who)
		check.that(rows.size() == 3, "%s has a walk, a jog and a sprint" % who)
		for i in rows.size():
			for k: String in Gaits.KNOBS:
				var knob: Array = Gaits.KNOBS[k]
				check.that(rows[i].has(k) and rows[i][k] >= knob[2] and rows[i][k] <= knob[3], "%s, %s: %s is within the slider" % [who, Gaits.NAMES[i], k])
		check.that(rows[0].speed < rows[1].speed and rows[1].speed < rows[2].speed, "%s gets faster from walk to sprint" % who)


func test_gaits_mix_without_a_jump(check: Check) -> void:
	for who: String in Gaits.TUNED:
		var rows := Gaits.of(who)
		var was := Gaits.at(rows, 0.0)
		for i in range(1, 1000):
			var now := Gaits.at(rows, i * 0.01)
			for k: String in Gaits.KNOBS:
				var most: float = (Gaits.KNOBS[k][3] - Gaits.KNOBS[k][2]) * 0.02
				if absf(now[k] - was[k]) > most:
					check.that(false, "%s: %s jumps at %.2f m/s" % [who, k, i * 0.01])
			was = now
		var shares := Gaits.shares(rows, rows[1].speed)
		check.that(shares.is_equal_approx(Vector3(0, 1, 0)), "%s at jogging speed only jogs" % who)


func test_a_copy_is_her_own(check: Check) -> void:
	var rows := Gaits.of("claude")
	rows[0].speed = 99.0
	check.that(Gaits.of("claude")[0].speed != 99.0, "changing her copy leaves the table alone")


func test_moves_go_from_start_to_end(check: Check) -> void:
	for move: StringName in Moves.ALL:
		var shapes: Array = Moves.ALL[move]
		check.that(shapes[0].at == 0.0 and shapes[-1].at == 1.0, "%s runs from 0 to 1" % move)
		for i in range(1, shapes.size()):
			check.that(shapes[i].at > shapes[i - 1].at, "%s: shape %d comes after the one before it" % [move, i])
		for s: Dictionary in shapes:
			for k: String in s:
				check.that(k == "at" or Moves.STAND.has(k), "%s: %s is something a shape has" % [move, k])


func test_the_same_vault_never_comes_twice(check: Check) -> void:
	var last := &""
	for i in 200:
		var now := Moves.pick_vault(1.0, last)
		check.that(now != last and Moves.ALL.has(now), "after %s comes another vault, not %s" % [last, now])
		last = now


func test_tuned_numbers_come_back(check: Check) -> void:
	var path := "user://test_tuned.json"
	var mine := Tuned.new(path)
	mine.world = {"gravity": 25.0}
	mine.gaits = {}
	mine.set_gait("claude", 1, "lean", 9.0)
	mine.set_gait("claude", 1, "gone", 1.0)
	mine.set_gait("claude", 2, "lean", 900.0)
	mine.save()
	var again := Tuned.new(path)
	var rows := again.gaits_of("claude")
	check.that(is_equal_approx(rows[1].lean, 9.0), "a changed number is kept")
	check.that(rows[1].speed == Gaits.of("claude")[1].speed, "what was not changed is still hers")
	check.that(not rows[1].has("gone"), "a number that no longer exists is left out")
	check.that(rows[2].lean == Gaits.KNOBS.lean[3], "a number out of range is brought back into it")
	check.that(again.world.gravity == 25.0, "the gravity is kept")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
