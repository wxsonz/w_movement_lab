class_name Tuned
extends RefCounted
## What was changed in the menu, kept for the next time she is played. Only what differs from hers is written.

const PATH := "user://tuned.json"

var path := PATH
var world := {}      ## jump height and the like: name to number
var gaits := {}      ## for each character: her walk, jog and sprint


func _init(from := PATH) -> void:
	path = from
	if not FileAccess.file_exists(path):
		return
	var all: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not all is Dictionary:
		push_warning("%s cannot be read, so hers are used" % path)
		return
	world = all.get("world", {})
	gaits = all.get("gaits", {})


## Her three gaits: as shipped, with what was changed on top. Numbers that no longer exist are left out.
func gaits_of(who: String) -> Array:
	var rows := Gaits.of(who)
	var mine: Array = gaits.get(who, [])
	for i in mini(rows.size(), mine.size()):
		for k: String in mine[i]:
			if Gaits.KNOBS.has(k):
				rows[i][k] = clampf(mine[i][k], Gaits.KNOBS[k][2], Gaits.KNOBS[k][3])
	return rows


func set_gait(who: String, i: int, knob: String, value: float) -> void:
	if not gaits.has(who):
		gaits[who] = [{}, {}, {}]
	gaits[who][i][knob] = value


func forget(who: String) -> void:
	gaits.erase(who)
	save()


func as_text() -> String:
	return JSON.stringify({"world": world, "gaits": gaits}, "\t")


func save() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("%s cannot be written" % path)
		return
	f.store_string(as_text())
