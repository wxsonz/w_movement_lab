class_name Face
extends RefCounted
## She blinks.

const SHUT := 0.07      ## s
const OPEN := 0.13

var _lids: Array[Array] = []
var _next := 2.0
var _t := 9.0


func take(model: Node) -> void:
	_lids.clear()
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in m.get_blend_shape_count():
			if String((m.mesh as ArrayMesh).get_blend_shape_name(i)).begins_with("SK_Blink"):
				_lids.append([m, i])


func tick(dt: float) -> void:
	_t += dt
	_next -= dt
	if _next <= 0.0:
		_t = 0.0
		_next = randf_range(1.6, 5.0) if randf() > 0.15 else 0.3
	var shut := _t / SHUT if _t < SHUT else 1.0 - smoothstep(0.0, OPEN, _t - SHUT)
	for l in _lids:
		(l[0] as MeshInstance3D).set_blend_shape_value(l[1], shut)
