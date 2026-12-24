class_name FollowCamera
extends Node3D
## Behind her, turned by the mouse or the right stick. Walls bring it nearer, and what still hides her opens up.

@export var target_path: NodePath
@export var away := 4.2           ## m
@export var high := 1.15          ## m over her feet it looks at
@export var mouse := 0.0028       ## rad a pixel
@export var stick := 2.8          ## rad/s

var _her: Runner
var _turn := 0.0
var _tilt := -0.22
var _at := Vector3.ZERO
var _arm := 4.2
var _wide := 0.0                  # ° wider for a moment
var _dip := Vector2.ZERO          # m lower for a moment, and how fast that changes
var _roll := 0.0

@onready var _lens: Camera3D = $Camera3D


func _ready() -> void:
	_her = get_node(target_path)
	_at = _her.global_position
	_her.jolted.connect(func(wide: float, dip: float) -> void:
		_wide = minf(_wide + wide, 10.0)
		_dip.y += dip * 16.0)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(e.relative * mouse)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			away = maxf(away - 0.4, 1.6)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			away = minf(away + 0.4, 9.0)


func _look(by: Vector2) -> void:
	_turn -= by.x
	_tilt = clampf(_tilt - by.y, -1.3, 0.6)


func _process(dt: float) -> void:
	var s := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if s.length() > 0.15:
		_look(s * stick * dt)
	var her := _her.get_global_transform_interpolated().origin + _her.lag()
	if her.distance_to(_at) > 8.0:
		_at = her
	_at.x = lerpf(_at.x, her.x, 1.0 - exp(-18.0 * dt))
	_at.z = lerpf(_at.z, her.z, 1.0 - exp(-18.0 * dt))
	_at.y = lerpf(_at.y, her.y, 1.0 - exp(-7.0 * dt))
	_jolts(dt)
	var eye := _at + Vector3.UP * (high - _dip.x)
	var back := Basis(Vector3.UP, _turn) * Basis(Vector3.RIGHT, _tilt) * Vector3.BACK
	var ball := SphereShape3D.new()
	ball.radius = 0.18
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = ball
	ask.transform.origin = eye
	ask.motion = back * away
	ask.exclude = [_her.get_rid()]
	var free := away * get_world_3d().direct_space_state.cast_motion(ask)[0]
	_arm = free if free < _arm else lerpf(_arm, free, 1.0 - exp(-5.0 * dt))
	_lens.global_transform = Transform3D(Basis(Vector3.UP, _turn) * Basis(Vector3.RIGHT, _tilt) * Basis(Vector3.BACK, _roll), eye + back * _arm)
	RenderingServer.global_shader_parameter_set("see_her", Vector4(her.x, her.y, her.z, 1.0))
	RenderingServer.global_shader_parameter_set("see_lens", Vector4(_lens.global_position.x, _lens.global_position.y, _lens.global_position.z, 1.3))
	_lens.fov = lerpf(_lens.fov, 52.0 + clampf(_her.velocity.length() - 5.0, 0.0, 6.0) + _wide, 1.0 - exp(-9.0 * dt))


## A dash widens the view, a landing dips it, a wall run tips it away from the wall.
func _jolts(dt: float) -> void:
	_wide *= exp(-7.0 * dt)
	dt = minf(dt, 0.03)
	_dip.y += (-_dip.x * 400.0 - _dip.y * 32.0) * dt
	_dip.x = clampf(_dip.x + _dip.y * dt, -0.05, 0.3)
	var side := signf(_lens.global_basis.x.dot(_her.wall)) if _her.state == Runner.State.WALL else 0.0
	_roll = lerpf(_roll, -0.12 * side, 1.0 - exp(-9.0 * dt))
