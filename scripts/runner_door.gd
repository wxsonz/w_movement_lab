class_name RunnerDoor
extends RefCounted
## What a map may know of her: where she is, each step she takes, how deep she stands in its water.

signal stepped(ground: Vector3, left: bool)

var body: CharacterBody3D
var _runner: Runner


func _init(who: Node) -> void:
	body = who as CharacterBody3D
	_runner = who as Runner
	if _runner:
		_runner.body.stepped.connect(func(ground: Vector3, left: bool) -> void: stepped.emit(ground, left))


func wade(deep: float) -> void:
	if _runner:
		_runner.wade = deep
