class_name Check
extends RefCounted
## What every test is given: a place to say what must hold, a floor to stand on, and hands on the keys.

var tree: SceneTree
var failed: Array[String] = []
var held := 0

var _down := {}
var _stage: Node3D


func _init(on: SceneTree) -> void:
	tree = on


func that(holds: bool, what: String) -> void:
	held += 1
	if not holds:
		failed.append(what)


## An empty floor with her on it, looking away from the camera.
func stage(who: int) -> Runner:
	clear()
	_stage = Node3D.new()
	tree.root.add_child(_stage)
	solid(Vector3(200, 2, 200), Vector3(0, -1, 0))
	var cam := Camera3D.new()
	cam.position = Vector3(0, 3, 12)
	_stage.add_child(cam)
	cam.make_current()
	var her := Runner.new()
	her.who = who
	_stage.add_child(her)
	await ticks(20)
	return her


func solid(size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	_stage.add_child(body)


func clear() -> void:
	keys([])
	if _stage:
		_stage.free()
		_stage = null


## Holds these keys and lets go of all others.
func keys(names: Array) -> void:
	for k: String in _down.keys():
		if not k in names:
			_down.erase(k)
			_send(k, false)
	for k: String in names:
		if not _down.has(k):
			_down[k] = true
			_send(k, true)


func ticks(n: int) -> void:
	for i in n:
		await tree.physics_frame


## Waits until she is in this state; false if it takes longer than n ticks.
func comes_to(her: Runner, state: Runner.State, n: int) -> bool:
	for i in n:
		if her.state == state:
			return true
		await tree.physics_frame
	return false


func _send(k: String, down: bool) -> void:
	if down:
		Input.action_press(k)
	else:
		Input.action_release(k)
	var e := InputEventAction.new()
	e.action = k
	e.pressed = down
	Input.parse_input_event(e)
