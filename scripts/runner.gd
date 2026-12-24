class_name Runner
extends CharacterBody3D
## Where she goes: running, turning, jumping, dashing, rolling, sliding, wall runs, vaults and climbing. How it looks is Body's.

signal landed(speed: float)
signal jolted(wide: float, dip: float)      ## for the camera: ° wider for a moment, and how hard it dips

enum State { GROUND, AIR, WALL, CLIMB, SLIDE, DASH, ROLL, TURN, VAULT }

@export var jump_height := 1.7          ## m
@export var gravity := 20.0             ## m/s²
@export var quick := 18.0               ## 1/s, how fast she answers the keys
@export var brake := 9.0                ## m/s², how hard she stops when the keys are let go
@export var air_grip := 20.0            ## m/s², how hard she steers in the air

const LATE_JUMP := 0.12                 ## s after an edge a jump still counts
const EARLY := 0.15                     ## s a key pressed too soon is remembered
const TOP := 0.8                        ## of gravity at the top of a jump: she hangs a moment
const FALL := 1.35                      ## of gravity on the way down
const SKID := 32.0                      ## m/s², turning back
const STEP_UP := 0.35                   ## m: she runs up a step this high
const EARLY_ROLL := 0.2
const WALL_TIME := 1.4                  ## s on one wall
const SLIDE_TIME := 1.2                 ## s until she lies in it
const SLIDE_LEAST := 0.3
const SLIDE_TURN := 2.6                 ## rad/s
const DASH_REST := 0.3                  ## s before the next dash
const TWIRL := 0.55                     ## s round, off a wall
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
var wants := Vector3.ZERO               ## where the keys point, length 0..1
var body: Body
var who := 0

var _start := Vector3.ZERO
var _off_floor := 9.0
var _asked := 9.0
var _time := 0.0
var _long := 1.0                        # s this vault, climb or turn takes
var _roll_asked := 9.0
var _dash_asked := 9.0
var _slide_asked := 9.0
var _shift := 9.0                       # s since sprint was pressed
var _stands := false
var _air_dash := true                   # one for each jump
var _dash_rest := 0.0
var _kicked := 9.0                      # s since she kicked off a wall
var _twirls := false
var _steer := Steer.new()
var _lag := Vector3.ZERO                # how far her body is behind her place after a step up or down
var _lag_was := Vector3.ZERO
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
	body.stepped.connect(_on_step)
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
	_stands = false
	facing = Vector3.FORWARD
	_steer.now_at(Vector3.ZERO)
	_lag = Vector3.ZERO
	_lag_was = Vector3.ZERO
	reset_physics_interpolation()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"jump"):
		_asked = 0.0
	elif e.is_action_pressed(&"dash"):
		_dash_asked = 0.0
	elif e.is_action_pressed(&"slide"):
		_slide_asked = 0.0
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
	_dash_asked += dt
	_slide_asked += dt
	_dash_rest -= dt
	_kicked += dt
	_shift += dt
	_down += dt
	_time += dt
	var want := _steer.steady(_want(), dt)
	wants = want
	_lag_was = _lag
	_lag *= exp(-14.0 * dt)
	if _dash_asked < EARLY and _may_dash():
		_start_dash(want)
	match state:
		State.CLIMB:
			_climb(dt)
		State.VAULT:
			_vault(dt, want)
		State.WALL:
			_on_wall(dt, want)
		State.DASH:
			_dash(dt, want)
		State.ROLL:
			_roll(dt, want)
		State.TURN:
			_turn_round(dt, want)
		State.SLIDE:
			_slide(dt, want)
		_:
			_run(dt, want)
	if not state in [State.CLIMB, State.VAULT]:
		_step(want)
	_tell(want)


## Moves her, and sees whether she stands or falls.
func _step(want: Vector3) -> void:
	_fall = velocity.y
	var was_down := _stands
	if was_down:
		_step_up()
	var high := global_position.y
	move_and_slide()
	_stands = is_on_floor() or (was_down and velocity.y <= 0.0 and _on_next_step())
	if _stands:
		if was_down:
			_step_down(high - global_position.y)
		_off_floor = 0.0
		_air_dash = true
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


## A step in her way: onto it, and her body comes up after her.
func _step_up() -> void:
	var way := _flat().normalized()
	var ahead := way * maxf(_flat().length() * get_physics_process_delta_time(), 0.03)
	var hit := KinematicCollision3D.new()
	if _flat().length() < 0.2 or not test_move(global_transform, ahead, hit) or hit.get_normal().y > 0.7 or test_move(global_transform, Vector3.UP * STEP_UP):
		return
	var on := global_transform.translated(Vector3.UP * STEP_UP)
	if test_move(on, way * 0.3) or not test_move(on.translated(way * 0.3), Vector3.DOWN * STEP_UP, hit) or hit.get_normal().y < 0.7:
		return
	var by := Vector3.UP * (STEP_UP + hit.get_travel().y) + way * 0.12
	global_position += by
	_lag -= by


## Over the edge of a step with the next one close below: down onto it, no fall.
func _on_next_step() -> bool:
	var hit := KinematicCollision3D.new()
	if not Ways.ray(self, global_position + Vector3.UP * 0.1, Vector3.DOWN * (STEP_UP + 0.1)) or not test_move(global_transform, Vector3.DOWN * STEP_UP, hit):
		return false
	global_position += hit.get_travel()
	velocity.y = 0.0
	return true


## A step down: more than the slope takes her down.
func _step_down(by: float) -> void:
	var n := get_floor_normal()
	by -= _flat().length() * get_physics_process_delta_time() * Vector2(n.x, n.z).length() / maxf(n.y, 0.7)
	if by > 0.04:
		_lag.y += by


## How far her body is off her place, this frame.
func lag() -> Vector3:
	return _lag_was.lerp(_lag, Engine.get_physics_interpolation_fraction())


func _flat() -> Vector3:
	return Vector3(velocity.x, 0.0, velocity.z)


func _land(want: Vector3) -> void:
	landed.emit(-_fall)
	var flat := Vector2(velocity.x, velocity.z).length()
	if _fall < -4.0:
		jolted.emit(0.0, clampf((-_fall - 3.0) * 0.025, 0.0, 0.2))
		_dust.puff(global_position, clampf(-_fall * 0.09, 0.4, 1.4))
	if state != State.AIR:
		return
	if _roll_asked < EARLY_ROLL and flat > 1.0:
		_be(State.GROUND)
		_start_roll(want)
	elif Input.is_action_pressed(&"slide") and flat > (gaits[1].speed as float) * 0.6:
		_start_slide(flat)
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
		State.AIR: move = &"twirl" if _twirls and _kicked < TWIRL else &""
		_: move = &"land" if _down < LAND_TIME else &""
	match state:
		State.DASH: clock = _time / (People.ALL[who].dash[1] as float)
		State.ROLL: clock = _time / ROLL_TIME
		State.SLIDE: clock = _time / SLIDE_TIME
		State.CLIMB, State.VAULT: clock = _time / _long
		State.TURN: clock = 1.05 - _flat().length() / _pace
		State.AIR: clock = _kicked / TWIRL
		_: clock = _down / LAND_TIME
	clock = clampf(clock, 0.0, 1.0)


## Where the player wants to go, on the ground, length 0..1.
func _want() -> Vector3:
	var stick := Input.get_vector(&"left", &"right", &"forward", &"back")
	var cam := get_viewport().get_camera_3d()
	var turn := cam.global_rotation.y if cam else 0.0
	return Vector3(stick.x, 0.0, stick.y).rotated(Vector3.UP, turn).limit_length()


func _run(dt: float, want: Vector3) -> void:
	var flat := _flat()
	var pace := _pace_of(2 if Input.is_action_pressed(&"sprint") else (0 if walking else 1))
	var goal := want * pace
	var on_ground := _stands
	if on_ground and _turns_back(flat, want):
		_way = flat.normalized()
		_pace = flat.length()
		_be(State.TURN)
		_turn_round(dt, want)
		return
	if on_ground:
		flat = _steer.run(flat, goal, maxf(pace, _pace_of(2)), quick, brake, dt)
	else:
		flat = _steer.fly(flat, goal, air_grip * smoothstep(0.0, 0.35, _kicked), dt)
	facing = _steer.face(facing, flat, goal, dt)
	velocity = Vector3(flat.x, _falling(dt), flat.z)
	if _roll_asked < EARLY_ROLL and on_ground:
		_start_roll(want)
	elif _slide_asked < EARLY and on_ground and flat.length() > (gaits[1].speed as float) * 0.6:
		_start_slide(maxf(flat.length(), _pace_of(2)))
	elif _asked < EARLY:
		if _off_floor < LATE_JUMP:
			if on_ground and (_find_bar(want) or _find_ledge(facing) or _kick_off(want)):
				return
			_jump()
		else:
			_kick_off(want)
	elif velocity.y > 3.0 and _kicked > 0.4 and not Input.is_action_pressed(&"jump"):
		velocity.y -= gravity * dt          # let go early: a lower jump


func _pace_of(gait: int) -> float:
	return gaits[gait].speed * body.mood.pace * clampf(1.3 - wade * 0.8, 0.45, 1.0)


## Up slower at the top, down faster.
func _falling(dt: float) -> float:
	var much := 1.0
	if not _stands:
		much = TOP if absf(velocity.y) < 1.2 else (FALL if velocity.y < 0.0 else 1.0)
	return velocity.y - gravity * much * dt


func _turns_back(flat: Vector3, want: Vector3) -> bool:
	return want.length() > 0.2 and flat.length() > (gaits[1].speed as float) * 0.6 and want.normalized().dot(flat.normalized()) < -0.6


## The other way: she digs in, turns round low and drives off. Any other key, and she goes there.
func _turn_round(dt: float, want: Vector3) -> void:
	var flat := _flat().move_toward(Vector3.ZERO, SKID * dt)
	velocity = Vector3(flat.x, -1.0, flat.z)
	_steer.now_at(flat)
	_puff_along(_way * 0.35, 0.7)
	if flat.length() < _pace * 0.7:
		facing = _steer.face(facing, Vector3.ZERO, want * _pace, dt)
	if _asked < EARLY:
		_jump()
	elif flat.length() < 1.0 or not _turns_back(_way * _pace, want):
		_be(State.GROUND)


func _can_stand() -> bool:
	return not test_move(global_transform, Vector3.UP * 0.8)


func _may_dash() -> bool:
	if _dash_rest > 0.0 or state in [State.CLIMB, State.VAULT, State.DASH] or (state == State.ROLL and clock < 0.5):
		return false
	return (_stands or _air_dash) and (_shape.height > 1.0 or _can_stand())


func _start_dash(want: Vector3) -> void:
	_way = want.normalized() if want.length() > 0.2 else facing
	_dash_asked = 9.0
	_air_dash = _stands
	_dash_rest = DASH_REST + (People.ALL[who].dash[1] as float)
	_stand(1.5)
	_dust.puff(global_position - _way * 0.2, 0.9, -_way)
	jolted.emit(6.0, 0.0)
	_be(State.DASH)


func _dash(dt: float, want: Vector3) -> void:
	var fast: float = People.ALL[who].dash[0]
	var share := clampf(_time / (People.ALL[who].dash[1] as float), 0.0, 1.0)
	var after: float = gaits[2].speed * 1.1 if want.length() > 0.2 else gaits[1].speed
	var flat := _way * lerpf(fast, minf(after, fast), share * share)
	facing = _steer.face(facing, flat, flat, dt)
	velocity = Vector3(flat.x, 0.0 if not _stands else -1.0, flat.z)
	_steer.now_at(flat)
	if share > 0.5 and _asked < EARLY and _off_floor < LATE_JUMP:
		_jump()
	elif share > 0.5 and _slide_asked < EARLY and _stands:
		_start_slide(flat.length())
	elif share >= 1.0:
		_be(State.GROUND if _stands else State.AIR)


func _start_slide(fast: float) -> void:
	_slide_asked = 9.0
	velocity = _flat().normalized() * fast
	_stand(0.7)
	jolted.emit(2.5, 0.0)
	_be(State.SLIDE)


## Down for as long as the key is held. The keys steer it; pulling back digs her heels in.
func _slide(dt: float, want: Vector3) -> void:
	var fast := _flat().length()
	var way := _flat().normalized() if fast > 0.1 else facing
	var keys := want.length() > 0.2
	var back := keys and want.normalized().dot(way) < -0.3
	if keys and not back:
		way = way.rotated(Vector3.UP, clampf(way.signed_angle_to(want.normalized(), Vector3.UP), -SLIDE_TURN * dt, SLIDE_TURN * dt))
	fast = move_toward(fast, 0.0, (18.0 if back else 2.2) * dt)
	var room := _can_stand()
	if not room and fast < 2.2:             # under something low: on along it, any way she likes
		way = want.normalized() if keys else way
		fast = 2.0 if keys else 0.0
	velocity = Vector3(way.x * fast, velocity.y - gravity * dt, way.z * fast)
	facing = _steer.face(facing, way * 5.0, way * 5.0, dt)
	_steer.now_at(way * fast)
	_puff_along(way * 0.4, 0.5)
	if not room or not _stands:
		return
	if _asked < EARLY:
		var hop := clampf(fast * 1.15, gaits[1].speed, gaits[2].speed * 1.25)
		way = want.normalized() if keys else way
		velocity = way * hop
		_jump()
		jolted.emit(3.0, 0.0)
	elif fast < 1.6 or (_time > SLIDE_LEAST and not Input.is_action_pressed(&"slide")):
		_stand(1.5)
		_be(State.GROUND)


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
	facing = _steer.face(facing, _way, _way, dt)
	var flat := _way * _pace * (0.92 if keys else lerpf(1.0, 0.15, share))
	velocity = Vector3(flat.x, velocity.y - gravity * dt, flat.z)
	_steer.now_at(flat)
	if share < ROLL_OUT or not _can_stand():
		if share >= 1.0:                    # no room to stand up: on under it
			_be(State.SLIDE)
		return
	if _asked < EARLY and _stands:
		_jump()
	elif share >= 1.0 or keys and share > 0.85:
		_stand(1.5)
		_be(State.GROUND)


## Dust from under a foot that slides, every few frames.
func _puff_along(ahead: Vector3, size: float) -> void:
	_dust_in -= get_physics_process_delta_time()
	if _dust_in < 0.0 and Vector2(velocity.x, velocity.z).length() > 1.5:
		_dust_in = 0.05
		_dust.puff(global_position + ahead, size)


## Dust at every step of a run.
func _on_step(ground: Vector3, _left: bool) -> void:
	var fast := velocity.length() / (gaits[2].speed as float)
	if fast > 0.4 and wade < 0.02:
		_dust.puff(ground + Vector3.UP * 0.04, 0.55 * fast, -_flat() * 0.08)


func _jump() -> void:
	var flat := _flat().limit_length((gaits[2].speed as float) * 1.3)
	velocity = Vector3(flat.x, sqrt(2.0 * gravity * jump_height), flat.z)
	_stands = false
	_steer.now_at(flat)
	jolted.emit(1.5, 0.0)
	_asked = 9.0
	_off_floor = 9.0
	_stand(1.5)
	_be(State.AIR)


## A tall wall ahead or beside her, and Space: off it again, now and then with a twirl.
func _kick_off(want: Vector3) -> bool:
	var ahead := want.normalized() if want.length() > 0.2 else facing
	var hit := Ways.tall_wall(self, ahead, _last_wall)
	if not hit and not _stands:
		hit = Ways.wall(self, ahead, _last_wall)
	if not hit or _kicked < 0.25:
		return false
	wall = Vector3(hit.normal.x, 0.0, hit.normal.z).normalized()
	_last_wall = wall
	velocity = _flat().slide(wall) * 0.9
	_leave_wall()
	return true


func _leave_wall() -> void:
	velocity += wall * 5.0
	_jump()
	_kicked = 0.0
	_twirls = randf() < 0.5
	_air_dash = true
	_dust.puff(global_position + Vector3.UP * 0.4 - wall * 0.25, 1.0, wall)
	jolted.emit(4.0, 0.0)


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
		jolted.emit(3.0, 0.05)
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
	_steer.now_at(_flat())
	if _asked < EARLY:
		velocity = along * (gaits[2].speed as float) * 0.8
		_leave_wall()


## Is there a bar ahead to vault? Then she starts.
func _find_bar(want: Vector3) -> bool:
	var ahead := want.normalized() if want.length() > 0.2 else facing
	var speed := maxf(Vector2(velocity.x, velocity.z).length(), gaits[1].speed)
	var past := clampf(speed * 0.3, 1.15, 1.9)
	var found := Ways.bar(self, ahead, 1.0 + speed * 0.25, past)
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
	facing = _steer.face(facing, _way, _way, dt)
	_steer.now_at(_way * _pace)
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
		_steer.now_at(velocity)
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
