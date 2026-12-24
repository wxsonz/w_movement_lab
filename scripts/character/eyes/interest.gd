class_name Interest
extends Node3D

enum Level { LOW, MID, HIGH }
const IMPORTANCE := [0.25, 0.6, 1.0]

@export var level := Level.MID
@export_range(-1.0, 1.0) var importance_override := -1.0
@export var reach := 12.0

var velocity := Vector3.ZERO
var _last := Vector3.INF


func _ready() -> void:
	add_to_group(&"interest")


func _physics_process(delta: float) -> void:
	var p := global_position
	if _last != Vector3.INF and delta > 0.0:
		velocity = velocity.lerp((p - _last) / delta, 1.0 - exp(-delta * 8.0))
	_last = p


func importance() -> float:
	return importance_override if importance_override >= 0.0 else float(IMPORTANCE[level])
