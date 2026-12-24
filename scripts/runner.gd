class_name Runner
extends CharacterBody3D
## Where she goes: running, jumping, dashing, sliding, wall runs and climbing. How it looks is Body's.

signal landed(speed: float)

enum State { GROUND, AIR, WALL, CLIMB, SLIDE }

@export var jump_height := 1.7          ## m
@export var gravity := 22.0             ## m/s²
@export var grip := 30.0                ## m/s², how fast she takes up speed
@export var air_grip := 13.0

const LATE_JUMP := 0.12                 ## s after an edge a jump still counts
const EARLY_JUMP := 0.12                ## s before landing it is remembered
const REACH := 2.3                      ## m over her feet: the highest ledge she climbs
const STEP := 0.45                      ## m: lower than this is no ledge
const WALL_TIME := 1.4                  ## s on one wall
const SLIDE_TIME := 0.7

var state := State.GROUND
var facing := Vector3.FORWARD
var wall := Vector3.ZERO                ## the wall she runs on, its normal
var climb := 0.0                        ## 0..1 through a climb
var wade := 0.0                         ## m of water she stands in
var walking := false                    ## Caps Lock: walk instead of jog
var gaits: Array = []                   ## her walk, jog and sprint (Gaits)
var body: Body
var who := 0

var _start := Vector3.ZERO
var _off_floor := 9.0
var _asked := 9.0
var _time := 0.0
var _dash := 0.0
var _dash_ready := true
var _last_wall := Vector3.ZERO
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _fall := 0.0
var _shape: CapsuleShape3D


func _ready() -> void:
	Keys.make()
	_start = global_position
	_shape = CapsuleShape3D.new()
	_shape.radius = 0.28
	var at := CollisionShape3D.new()
	at.shape = _shape
	at.name = "Shape"
	add_child(at)
	_stand(1.5)
	floor_snap_length = 0.35
	body = Body.new()
	add_child(body)
	be(who)


## Changes who she is.
func be(i: int) -> void:
	who = posmod(i, People.ALL.size())
	gaits = Gaits.of(People.ALL[who].gaits)
	body.wear(People.ALL[who])


func back_to_start() -> void:
	global_position = _start
	velocity = Vector3.ZERO
	state = State.AIR
	facing = Vector3.FORWARD
	reset_physics_interpolation()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"jump"):
		_asked = 0.0
	elif e.is_action_pressed(&"dash") and _dash_ready and state in [State.GROUND, State.AIR]:
		_dash = People.ALL[who].dash[1]
		_dash_ready = false
	elif e.is_action_pressed(&"walk"):
		walking = not walking
	elif e.is_action_pressed(&"start_again"):
		back_to_start()
	elif e.is_action_pressed(&"change_who"):
		be(who + 1)


func _physics_process(dt: float) -> void:
	_asked += dt
	_time += dt
	var want := _want()
	match state:
		State.CLIMB:
			_climb(dt)
			return
		State.WALL:
			_on_wall(dt, want)
		_:
			_run(dt, want)
	_fall = velocity.y
	var was_down := is_on_floor()
	move_and_slide()
	if is_on_floor():
		_off_floor = 0.0
		_dash_ready = _dash <= 0.0
		_last_wall = Vector3.ZERO
		if not was_down:
			landed.emit(-_fall)
		if state in [State.AIR, State.WALL]:
			_be(State.GROUND)
	else:
		_off_floor += dt
		if state == State.SLIDE:
			_stand(1.5)
		if state != State.WALL and _off_floor > 0.05:
			_be(State.AIR)
			_look_for_walls(want)


## Where the player wants to go, on the ground, length 0..1.
func _want() -> Vector3:
	var stick := Input.get_vector(&"left", &"right", &"forward", &"back")
	var cam := get_viewport().get_camera_3d()
	var turn := cam.global_rotation.y if cam else 0.0
	return Vector3(stick.x, 0.0, stick.y).rotated(Vector3.UP, turn).limit_length()


func _run(dt: float, want: Vector3) -> void:
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var gait := 2 if Input.is_action_pressed(&"sprint") else (0 if walking else 1)
	var pace: float = gaits[gait].speed * body.mood.pace * clampf(1.3 - wade * 0.8, 0.45, 1.0)
	if state == State.SLIDE:
		flat = flat.move_toward(facing * 2.0, 5.0 * dt)
		if _time > SLIDE_TIME and not test_move(global_transform, Vector3.UP * 0.8):
			_stand(1.5)
			_be(State.GROUND)
	else:
		flat = flat.move_toward(want * pace, (grip if is_on_floor() else air_grip) * dt)
		if is_on_floor() and flat.length() > (gaits[1].speed as float) * 0.6 and Input.is_action_just_pressed(&"slide"):
			_stand(0.7)
			_be(State.SLIDE)
			flat = flat.normalized() * maxf(flat.length(), (gaits[2].speed as float))
	if _dash > 0.0:
		_dash -= dt
		flat = (want.normalized() if want.length() > 0.2 else facing) * (People.ALL[who].dash[0] as float)
		velocity.y = 0.0
		if _dash <= 0.0:
			flat = flat.normalized() * (gaits[2].speed as float)
	if flat.length() > 0.4:
		var turn := lerp_angle(atan2(facing.x, facing.z), atan2(flat.x, flat.z), 1.0 - exp(-14.0 * dt))
		facing = Vector3(sin(turn), 0.0, cos(turn))
	velocity = Vector3(flat.x, velocity.y - gravity * dt * (0.0 if _dash > 0.0 else 1.0), flat.z)
	if _asked < EARLY_JUMP and _off_floor < LATE_JUMP:
		if is_on_floor() and _find_ledge(facing):
			return
		_jump()
	elif velocity.y > 3.0 and not Input.is_action_pressed(&"jump"):
		velocity.y -= gravity * dt          # let go early: a lower jump


func _jump() -> void:
	velocity.y = sqrt(2.0 * gravity * jump_height)
	_asked = 9.0
	_off_floor = 9.0
	_stand(1.5)
	_be(State.AIR)


func _look_for_walls(want: Vector3) -> void:
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var ahead := want.normalized() if want.length() > 0.2 else Vector3.ZERO
	if ahead != Vector3.ZERO and velocity.y < 4.0 and _find_ledge(ahead):
		return
	if flat.length() < (gaits[1].speed as float) * 0.6 or _ray(global_position + Vector3.UP * 0.1, Vector3.DOWN * 0.7):
		return
	var side := flat.normalized().cross(Vector3.UP)
	for s: float in [-1.0, 1.0]:
		var hit := _ray(global_position + Vector3.UP * 0.9, (side * s + flat.normalized() * 0.25) * 0.75)
		if hit and absf(hit.normal.y) < 0.3 and hit.normal.dot(_last_wall) < 0.8:
			wall = Vector3(hit.normal.x, 0.0, hit.normal.z).normalized()
			_last_wall = wall
			velocity.y = clampf(velocity.y, 0.5, 4.0)
			_be(State.WALL)
			return


func _on_wall(dt: float, want: Vector3) -> void:
	var along := velocity.slide(wall)
	along.y = 0.0
	along = along.normalized()
	var hit := _ray(global_position + Vector3.UP * 0.9, -wall * 0.9)
	if not hit or _time > WALL_TIME or want.dot(wall) > 0.7:
		_be(State.AIR)
		return
	wall = Vector3(hit.normal.x, 0.0, hit.normal.z).normalized()
	var pace := maxf(Vector2(velocity.x, velocity.z).length(), (gaits[1].speed as float))
	facing = along
	velocity = along * move_toward(pace, (gaits[2].speed as float), 6.0 * dt) - wall * 1.5 + Vector3.UP * (velocity.y - gravity * 0.22 * dt)
	if _asked < EARLY_JUMP:
		velocity = along * (gaits[2].speed as float) * 0.8 + wall * 5.0
		_jump()


## Is there a ledge she can climb this way? Then she starts.
func _find_ledge(ahead: Vector3) -> bool:
	var front := _ray(global_position + Vector3.UP * 0.5, ahead * 0.75)
	if not front:
		front = _ray(global_position + Vector3.UP * 1.2, ahead * 0.75)
	if not front or front.normal.y > 0.5:
		return false
	var over: Vector3 = front.position + ahead * 0.3
	var top := _ray(Vector3(over.x, global_position.y + REACH + 0.1, over.z), Vector3.DOWN * REACH)
	if not top or top.normal.y < 0.7 or top.position.y - global_position.y < STEP:
		return false
	if _ray(top.position + Vector3.UP * 0.1, Vector3.UP * 1.3):
		return false
	_from = global_position
	_to = top.position + Vector3.UP * 0.02
	facing = ahead
	climb = 0.0
	_asked = 9.0
	_be(State.CLIMB)
	return true


func _climb(dt: float) -> void:
	var high := _to.y - _from.y
	climb = minf(climb + dt / (0.22 + 0.16 * high), 1.0)
	var up := smoothstep(0.0, 0.75, climb)
	var over := smoothstep(0.55, 1.0, climb)
	global_position = Vector3(lerpf(_from.x, _to.x, over), lerpf(_from.y, _to.y, up), lerpf(_from.z, _to.z, over))
	if climb >= 1.0:
		velocity = facing * (gaits[1].speed as float) * 0.7
		_be(State.GROUND)


func _be(what: State) -> void:
	if state != what:
		state = what
		_time = 0.0


func _stand(tall: float) -> void:
	_shape.height = tall
	(get_node("Shape") as Node3D).position.y = tall * 0.5


func _ray(from: Vector3, way: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way, collision_mask, [get_rid()]))
