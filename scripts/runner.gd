class_name Runner
extends CharacterBody3D
## Where she goes: running, turning, jumping, dashing, rolling, sliding, wall runs, vaults and climbing. How it looks is Body's.

signal landed(speed: float)

enum State { GROUND, AIR, WALL, CLIMB, SLIDE, DASH, ROLL, TURN, VAULT }

@export var jump_height := 1.7          ## m
@export var gravity := 22.0             ## m/s²
@export var grip := 30.0                ## m/s², how fast she takes up speed
@export var air_grip := 13.0
@export var brake := 9.0                ## m/s², how hard she stops when the keys are let go

const LATE_JUMP := 0.12                 ## s after an edge a jump still counts
const EARLY_JUMP := 0.12                ## s before landing it is remembered
const EARLY_ROLL := 0.2
const WALL_TIME := 1.4                  ## s on one wall
const SLIDE_TIME := 0.7
const ROLL_TIME := 0.75
const ROLL_OUT := 0.72                  ## of a roll: from here she can run or jump out of it
const TAP := 0.2                        ## s: sprint let go sooner than this is a roll
const LAND_TIME := 0.6
const HARD_FALL := 2.0                  ## m: landing on the spot from here up, she goes down low

var state := State.GROUND
var facing := Vector3.FORWARD
var wall := Vector3.ZERO                ## the wall she runs on, its normal
var move := &""                         ## the move she is in (Moves), and how far through it, 0..1
var clock := 0.0
var holds: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]   ## where her left and right hand can take hold
var bar := 0.0                          ## m: how high the bar is that she vaults
var wade := 0.0                         ## m of water she stands in
var walking := false                    ## Caps Lock: walk instead of jog
var gaits: Array = []                   ## her walk, jog and sprint (Gaits)
var body: Body
var who := 0

var _start := Vector3.ZERO
var _off_floor := 9.0
var _asked := 9.0
var _time := 0.0
var _long := 1.0                        # s this vault, climb or turn takes
var _roll_asked := 9.0
var _shift := 9.0                       # s since sprint was pressed
var _dash_ready := true
var _against := 0.0                     # s the keys have pointed back at where she comes from
var _way := Vector3.FORWARD             # where a dash, roll, turn or vault goes
var _pace := 0.0                        # m/s she went into it with
var _near := 0.0                        # m to the bar
var _far := 0.0                         # m from the bar to where she lands
var _last_vault := &""
var _top := 0.0                         # the highest she was in this jump
var _down := 9.0                        # s since a hard landing
var _last_wall := Vector3.ZERO
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _wall_foot := Vector3.ZERO          # close to the wall she climbs
var _fall := 0.0
var _shape: CapsuleShape3D
var _dust := DustFX.new()
var _dust_in := 0.0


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
	add_child(_dust)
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
	elif e.is_action_pressed(&"dash"):
		if _dash_ready and (state in [State.GROUND, State.AIR, State.SLIDE, State.TURN] or (state == State.ROLL and clock > 0.5)):
			_start_dash()
	elif e.is_action_pressed(&"roll"):
		_roll_asked = 0.0
	elif e.is_action_pressed(&"sprint"):
		_shift = 0.0
	elif e.is_action_released(&"sprint"):
		if _shift < TAP:
			_roll_asked = 0.0
	elif e.is_action_pressed(&"walk"):
		walking = not walking
	elif e.is_action_pressed(&"start_again"):
		back_to_start()
	elif e.is_action_pressed(&"change_who"):
		be(who + 1)


func _physics_process(dt: float) -> void:
	_asked += dt
	_roll_asked += dt
	_shift += dt
	_down += dt
	_time += dt
	var want := _want()
	match state:
		State.CLIMB:
			_climb(dt)
		State.VAULT:
			_vault(dt, want)
		State.WALL:
			_on_wall(dt, want)
		State.DASH:
			_dash(want)
		State.ROLL:
			_roll(dt, want)
		State.TURN:
			_turn_round(want)
		_:
			_run(dt, want)
	if not state in [State.CLIMB, State.VAULT]:
		_step(want)
	_tell(want)


## Moves her, and sees whether she stands or falls.
func _step(want: Vector3) -> void:
	_fall = velocity.y
	var was_down := is_on_floor()
	move_and_slide()
	if is_on_floor():
		_off_floor = 0.0
		_dash_ready = _dash_ready or state != State.DASH
		_last_wall = Vector3.ZERO
		if not was_down:
			_land(want)
		if state in [State.AIR, State.WALL]:
			_be(State.GROUND)
		_top = global_position.y
	else:
		_off_floor += get_physics_process_delta_time()
		_top = maxf(_top, global_position.y)
		if state in [State.SLIDE, State.ROLL]:
			_stand(1.5)
		if not state in [State.WALL, State.DASH] and _off_floor > 0.05:
			_be(State.AIR)
			_look_for_walls(want)


func _land(want: Vector3) -> void:
	landed.emit(-_fall)
	var flat := Vector2(velocity.x, velocity.z).length()
	if _fall < -4.0:
		_dust.puff(global_position, clampf(-_fall * 0.09, 0.4, 1.4))
	if state != State.AIR:
		return
	if _roll_asked < EARLY_ROLL and flat > 1.0:
		_be(State.GROUND)
		_start_roll(want)
	elif want.length() < 0.1 and flat < (gaits[1].speed as float) * 0.6 and _top - global_position.y > HARD_FALL:
		_down = 0.0


## What Body is told: the move and its clock.
func _tell(want: Vector3) -> void:
	if want.length() > 0.1 or state != State.GROUND:
		_down = 9.0
	match state:
		State.CLIMB: move = &"climb"
		State.VAULT: move = _last_vault
		State.DASH: move = &"dash"
		State.ROLL: move = &"roll"
		State.SLIDE: move = &"slide"
		State.TURN: move = &"turn"
		_: move = &"land" if _down < LAND_TIME else &""
	match state:
		State.DASH: clock = _time / (People.ALL[who].dash[1] as float)
		State.ROLL: clock = _time / ROLL_TIME
		State.SLIDE: clock = _time / SLIDE_TIME
		State.CLIMB, State.VAULT, State.TURN: clock = _time / _long
		_: clock = _down / LAND_TIME
	clock = clampf(clock, 0.0, 1.0)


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
		if _time > SLIDE_TIME and _can_stand():
			_stand(1.5)
			_be(State.GROUND)
	else:
		flat = flat.move_toward(want * pace, _hold_on(flat, want, pace) * dt)
		if is_on_floor() and flat.length() > (gaits[1].speed as float) * 0.6 and Input.is_action_just_pressed(&"slide"):
			_stand(0.7)
			_be(State.SLIDE)
			flat = flat.normalized() * maxf(flat.length(), (gaits[2].speed as float))
	if flat.length() > 0.4:
		_face(flat, 14.0 * dt)
	velocity = Vector3(flat.x, velocity.y - gravity * dt, flat.z)
	var back := is_on_floor() and state == State.GROUND and flat.length() > (gaits[1].speed as float) * 0.85 and want.dot(flat.normalized()) < -0.5
	_against = _against + dt if back else 0.0
	if _roll_asked < EARLY_ROLL and is_on_floor():
		_start_roll(want)
	elif _asked < EARLY_JUMP and _off_floor < LATE_JUMP:
		if is_on_floor() and (_find_bar(want) or _find_ledge(facing)):
			return
		_jump()
	elif _against > 0.05:
		_way = flat.normalized()
		_pace = flat.length()
		_long = _pace / 30.0 + 0.16
		_be(State.TURN)
	elif velocity.y > 3.0 and not Input.is_action_pressed(&"jump"):
		velocity.y -= gravity * dt          # let go early: a lower jump


## m/s² with which her speed follows the keys: quick to start and turn, longer to stop, softly at first.
func _hold_on(flat: Vector3, want: Vector3, pace: float) -> float:
	if not is_on_floor():
		return air_grip
	if want.length() < 0.1:
		return brake * lerpf(1.35, 0.8, clampf(flat.length() / (gaits[2].speed as float), 0.0, 1.0))
	if want.dot(flat.normalized()) < -0.5 and flat.length() > (gaits[1].speed as float) * 0.85:
		return brake                        # until she turns round (TURN)
	if want.dot(flat.normalized()) > 0.7 and flat.length() > pace + 0.3:
		return brake * 1.4
	return grip


func _face(way: Vector3, share: float) -> void:
	var turn := lerp_angle(atan2(facing.x, facing.z), atan2(way.x, way.z), 1.0 - exp(-share))
	facing = Vector3(sin(turn), 0.0, cos(turn))


func _can_stand() -> bool:
	return not test_move(global_transform, Vector3.UP * 0.8)


func _start_dash() -> void:
	var want := _want()
	_way = want.normalized() if want.length() > 0.2 else facing
	_dash_ready = false
	_stand(1.5)
	_dust.puff(global_position - _way * 0.2, 0.9, -_way)
	_be(State.DASH)


func _dash(want: Vector3) -> void:
	var fast: float = People.ALL[who].dash[0]
	var share := clampf(_time / (People.ALL[who].dash[1] as float), 0.0, 1.0)
	var after: float = gaits[2].speed if want.length() > 0.2 else gaits[1].speed
	var flat := _way * lerpf(fast, minf(after, fast), share * share)
	_face(_way, 0.45)
	velocity = Vector3(flat.x, 0.0 if not is_on_floor() else -1.0, flat.z)
	if share >= 1.0:
		_be(State.GROUND if is_on_floor() else State.AIR)
	elif share > 0.5 and _asked < EARLY_JUMP and _off_floor < LATE_JUMP:
		_jump()


func _start_roll(want: Vector3) -> void:
	_roll_asked = 9.0
	_way = want.normalized() if want.length() > 0.2 else facing
	_pace = maxf(Vector2(velocity.x, velocity.z).length(), (gaits[1].speed as float) * 0.85)
	_stand(0.7)
	_be(State.ROLL)


## Over her shoulder and up again. With the keys held she keeps her speed.
func _roll(dt: float, want: Vector3) -> void:
	var share := _time / ROLL_TIME
	var keys := want.length() > 0.2
	if keys:
		_way = _way.slerp(want.normalized(), 1.0 - exp(-3.0 * dt)) if _way.dot(want.normalized()) > -0.9 else _way
	_way = Vector3(_way.x, 0.0, _way.z).normalized()
	_face(_way, 18.0 * dt)
	var flat := _way * _pace * (0.92 if keys else lerpf(1.0, 0.15, share))
	velocity = Vector3(flat.x, velocity.y - gravity * dt, flat.z)
	if share < ROLL_OUT or not _can_stand():
		if share >= 1.0:                    # no room to stand up: on under it
			_be(State.SLIDE)
		return
	if _asked < EARLY_JUMP and is_on_floor():
		_jump()
	elif share >= 1.0 or keys and share > 0.85:
		_stand(1.5)
		_be(State.GROUND)


## She runs one way and the keys say the other: she digs in, turns round low and drives off.
func _turn_round(want: Vector3) -> void:
	var share := _time / _long
	if want.length() < 0.2 or want.dot(_way) > 0.3:
		_be(State.GROUND)
		return
	var off := want * (gaits[1].speed as float) * 0.7 * smoothstep(0.72, 1.0, share)
	var flat := _way * _pace * maxf(1.0 - share / 0.72, 0.0) + off
	velocity = Vector3(flat.x, -1.0, flat.z)
	_puff_along(_way * 0.35, 0.7)
	var from := atan2(_way.x, _way.z)
	var turn := lerp_angle(from, atan2(want.x, want.z), smoothstep(0.45, 1.0, share) * 0.999)
	facing = Vector3(sin(turn), 0.0, cos(turn))
	if _asked < EARLY_JUMP:
		_jump()
	elif share >= 1.0:
		_be(State.GROUND)


## Dust from under a foot that slides, every few frames.
func _puff_along(ahead: Vector3, size: float) -> void:
	_dust_in -= get_physics_process_delta_time()
	if _dust_in < 0.0 and Vector2(velocity.x, velocity.z).length() > 1.5:
		_dust_in = 0.05
		_dust.puff(global_position + ahead, size)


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
	if flat.length() < (gaits[1].speed as float) * 0.6 or Ways.ray(self, global_position + Vector3.UP * 0.1, Vector3.DOWN * 0.7):
		return
	var hit := Ways.wall(self, flat.normalized(), _last_wall)
	if hit:
		wall = Vector3(hit.normal.x, 0.0, hit.normal.z).normalized()
		_last_wall = wall
		velocity.y = clampf(velocity.y, 0.5, 4.0)
		_be(State.WALL)


func _on_wall(dt: float, want: Vector3) -> void:
	var along := velocity.slide(wall)
	along.y = 0.0
	along = along.normalized()
	var hit := Ways.ray(self, global_position + Vector3.UP * 0.9, -wall * 0.9)
	if not hit or _time > WALL_TIME or want.dot(wall) > 0.7:
		_be(State.AIR)
		return
	wall = Vector3(hit.normal.x, 0.0, hit.normal.z).normalized()
	var pace := maxf(Vector2(velocity.x, velocity.z).length(), (gaits[1].speed as float))
	facing = along
	holds.fill(hit.position + along * 0.28 + Vector3.UP * 0.32)
	velocity = along * move_toward(pace, (gaits[2].speed as float), 6.0 * dt) - wall * 1.5 + Vector3.UP * (velocity.y - gravity * 0.22 * dt)
	if _asked < EARLY_JUMP:
		velocity = along * (gaits[2].speed as float) * 0.8 + wall * 5.0
		_jump()


## Is there a bar ahead to vault? Then she starts.
func _find_bar(want: Vector3) -> bool:
	var ahead := want.normalized() if want.length() > 0.2 else facing
	var speed := maxf(Vector2(velocity.x, velocity.z).length(), gaits[1].speed)
	var past := clampf(speed * 0.3, 1.15, 1.9)
	var found := Ways.bar(self, ahead, 0.8 + speed * 0.25, past)
	if not found:
		return false
	_asked = 9.0
	_way = found.way
	_pace = speed
	_from = global_position
	_to = found.ground
	_near = (found.front - _from).dot(_way)
	_far = past
	bar = found.top.y - _from.y
	_last_vault = Moves.pick_vault(speed / (gaits[2].speed as float), _last_vault) if People.ALL[who].tricks else &"vault"
	_long = clampf((_near + _far) / (speed * 0.75), 0.9 if _last_vault in [&"cartwheel", &"handstand"] else 0.62, 1.0)
	_take_hold(found.top + _way * 0.06)
	_be(State.VAULT)
	return true


func _vault(dt: float, want: Vector3) -> void:
	var share := minf(_time / _long, 1.0)
	var on := _near * share / Moves.AT_BAR if share < Moves.AT_BAR else _near + _far * (share - Moves.AT_BAR) / (1.0 - Moves.AT_BAR)
	var at := _from + _way * on
	at.y = lerpf(_from.y, _to.y, smoothstep(Moves.AT_BAR, 1.0, share))
	velocity = (at - global_position) / dt
	global_position = at
	_face(_way, 14.0 * dt)
	if share >= 1.0:
		velocity = _way * maxf(_pace * (0.9 if want.length() > 0.2 else 0.6), (gaits[1].speed as float) * 0.7)
		landed.emit(6.0)
		_dust.puff(global_position, 0.7)
		_be(State.GROUND)


## Is there a ledge she can climb this way? Then she starts.
func _find_ledge(ahead: Vector3) -> bool:
	var found := Ways.ledge(self, ahead)
	if not found:
		return false
	_from = global_position
	_to = found.top + Vector3.UP * 0.02
	_way = ahead
	facing = ahead
	_long = 0.22 + 0.16 * (_to.y - _from.y)
	_asked = 9.0
	_wall_foot = found.edge - ahead * 0.24
	_take_hold(found.edge + ahead * 0.05)
	_be(State.CLIMB)
	return true


func _climb(_dt: float) -> void:
	var share := minf(_time / _long, 1.0)
	var up := smoothstep(0.1, 0.8, share)
	var at := _from.lerp(_wall_foot, smoothstep(0.0, 0.25, share)).lerp(_to, smoothstep(0.5, 1.0, share))
	global_position = Vector3(at.x, lerpf(_from.y, _to.y, up), at.z)
	if share >= 1.0:
		velocity = facing * (gaits[1].speed as float) * 0.7
		_be(State.GROUND)


## Both hands on an edge, a little apart.
func _take_hold(at: Vector3) -> void:
	var left := Vector3.UP.cross(_way) * 0.17
	holds[0] = at + left
	holds[1] = at - left


func _be(what: State) -> void:
	if state != what:
		state = what
		_time = 0.0


func _stand(tall: float) -> void:
	_shape.height = tall
	(get_node("Shape") as Node3D).position.y = tall * 0.5
