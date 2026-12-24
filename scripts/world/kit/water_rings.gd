class_name WaterRings
extends RefCounted

const COUNT := 16
const SPEED := 1.6
const WIDTH := 0.22
const RIPPLE := 18.0
const DECAY := 1.6
const LIFE := 2.2

var all := PackedVector4Array()
var _next := 0


func _init() -> void:
	clear()


func clear() -> void:
	all.resize(COUNT)
	all.fill(Vector4(0.0, 0.0, -100.0, 0.0))


func emit(x: float, z: float, strength: float, now: float) -> void:
	all[_next] = Vector4(x, z, now, strength)
	_next = (_next + 1) % COUNT


func live(now: float) -> int:
	var n := 0
	for r in all:
		if r.w > 0.0 and now - r.z >= 0.0 and now - r.z < LIFE:
			n += 1
	return n


func height_at(x: float, z: float, now: float) -> float:
	var h := 0.0
	for r in all:
		var age := now - r.z
		if r.w <= 0.0 or age < 0.0 or age >= LIFE:
			continue
		var d := Vector2(x - r.x, z - r.y).length() - age * SPEED
		h += cos(d * RIPPLE) * exp(-pow(d / WIDTH, 2.0)) * exp(-age * DECAY) * r.w
	return h
