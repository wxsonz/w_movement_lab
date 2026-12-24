class_name Body
extends Node3D
## How she moves: every frame her whole pose is worked out from what Runner does. No animation clips.
## Everything is in her skeleton's own space: x to her left, y up, z ahead.

signal stepped(ground: Vector3, left: bool)

const SIDES := ["Left", "Right"]
const AHEAD := Vector3(0.0, 0.0, 1.0)
## How thick she is round these bones, as shares of her size: what touches the ground in a roll.
const PARTS := {"Neck": 0.14, "Chest": 0.25, "Spine": 0.23, "Hips": 0.25, "LeftLowerLeg": 0.1, "RightLowerLeg": 0.1, "LeftFoot": 0.15, "RightFoot": 0.15}

var mood: Dictionary = Moods.ALL[0]
var now := {}                            ## what she does this frame, for the menu: steps, feet, angles
var model: Node3D
var sk: Skeleton3D

var _runner: Runner
var _springs := Springs.new()
var _blend := Blend.new()
var _state := -1
var _face := Face.new()
var _rest: Array[Transform3D] = []
var _in_model := Transform3D.IDENTITY    # her skeleton within the model
var _leg := 0.8                          # her leg, m in her own space
var _scale := 1.0
var _knees := 1.0
var _head: Array = [0.12, 0.125]
var _toe := 0.15                         # ankle to the ball of her foot
var _g := {}                             # her gait at this speed (Gaits)
var _phase := 0.0
var _was := [0.0, 0.5]
var _rate := 0.0                         # strides a second
var _down := [true, true]                # which foot stands on the ground
var _clock := 0.0
var _go := 0.0                           # 0 standing .. 1 moving
var _fast := 0.0                         # 0 walk .. 1 jog or faster
var _air := 0.0
var _leap := 0.0                         # 0 a jump on the spot .. 1 out of a run
var _lead := 0                           # the leg that goes ahead in this jump or move
var _push := 0.0                         # m/s² she speeds up (+) or brakes (-) with
var _turn_to := Basis.IDENTITY           # the way she faces
var _move := &""
var _in := 0.0                           # how much of her the move has, 0..1
var _shape := Moves.STAND                # the move's shape now
var _spin := 0.0
var _side := 0.0
var _lift := 0.0                         # m
var _low := 0.0                          # 1: her lowest part lies on the ground
var _hold := [0.0, 0.0]
var _wall := [0.0, 0.0]                  # a hand on the wall she runs on
var _look := Vector2.ZERO                # rad her head is turned: to her left, down
var _roll := 0.0
var _tilt := 0.0
var _squash := 0.0
var _squash_v := 0.0
var _speed := 0.0
var _ground := [0.0, 0.0]


func _ready() -> void:
	_runner = get_parent() as Runner
	_runner.landed.connect(func(speed: float) -> void: _squash_v -= clampf(speed * 0.2, 0.0, 2.8))
	process_priority = 10


func wear(who: Dictionary) -> void:
	if model:
		model.queue_free()
	model = (load(who.model) as PackedScene).instantiate()
	_scale = who.scale
	_knees = who.knees
	_head = who.head
	model.scale = Vector3.ONE * _scale
	model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(model)
	sk = model.find_child("GeneralSkeleton", true, false)
	_in_model = model.global_transform.affine_inverse() * sk.global_transform
	_in = 0.0
	_rest.clear()
	for b in sk.get_bone_count():
		_rest.append(sk.get_bone_global_rest(b))
	_leg = _at("LeftUpperLeg").y - _at("LeftFoot").y
	_toe = _at("LeftToes").z - _at("LeftFoot").z if sk.find_bone("LeftToes") >= 0 else 0.18 * _leg
	_g = Gaits.at(_runner.gaits, 0.0)
	_springs.take(sk, who)
	_blend.take(sk)
	_face.take(model)


func _process(dt: float) -> void:
	if sk == null or dt <= 0.0:
		return
	_read(dt)
	sk.reset_bone_poses()
	_trunk()
	_legs(dt)
	_arms()
	var kind := _runner.state * 100 + Moves.ALL.keys().find(_runner.move)
	_blend.tick(sk, kind != _state, dt)
	_state = kind
	_place()
	_hands()
	_springs.tick(_runner.get_global_transform_interpolated().origin + _runner.lag(), _runner.velocity, dt)
	_face.tick(dt)
	_tell()


## What the data panel shows (DataView).
func _tell() -> void:
	var hips := sk.get_bone_global_pose(sk.find_bone("Hips")).origin.y
	now = {"speed": _speed, "steps": _rate * 120.0 * _go, "stride": _speed / maxf(_rate, 0.01) * _go, "ground": _g.ground, "mix": Gaits.shares(_runner.gaits, _speed),
		"hips": hips * _scale, "lean": rad_to_deg(_tilt), "turn_lean": rad_to_deg(_roll), "down": _down.duplicate(), "thigh": [], "knee": [], "elbow": []}
	for side: String in SIDES:
		now.thigh.append(rad_to_deg(atan2(_way(side + "UpperLeg", side + "LowerLeg").z, -_way(side + "UpperLeg", side + "LowerLeg").y)))
		now.knee.append(rad_to_deg(_way(side + "UpperLeg", side + "LowerLeg").angle_to(_way(side + "LowerLeg", side + "Foot"))))
		now.elbow.append(rad_to_deg(_way(side + "UpperArm", side + "LowerArm").angle_to(_way(side + "LowerArm", side + "Hand"))))


func _way(from: String, to: String) -> Vector3:
	return sk.get_bone_global_pose(sk.find_bone(to)).origin - sk.get_bone_global_pose(sk.find_bone(from)).origin


func spring_count() -> int:
	return _springs.count()


## What Runner does, eased.
func _read(dt: float) -> void:
	_clock += dt
	var v := _runner.velocity
	var flat := Vector3(v.x, 0.0, v.z)
	var was := _speed
	_speed = lerpf(_speed, flat.length(), 1.0 - exp(-12.0 * dt))
	var turn := Basis(Vector3.UP, atan2(_runner.facing.x, _runner.facing.z))
	var before := _turn_to
	_turn_to = before.slerp(turn, 1.0 - exp(-40.0 * dt)).orthonormalized()
	var turned := before.z.signed_angle_to(_turn_to.z, Vector3.UP) / dt
	var on_wall := _runner.state == Runner.State.WALL
	var flying := _runner.state == Runner.State.AIR
	var runs := _runner.state == Runner.State.GROUND
	_go = _ease(_go, smoothstep(0.1, 0.6, _speed), 10.0, dt)
	_g = Gaits.at(_runner.gaits, _speed)
	_fast = 1.0 - Gaits.shares(_runner.gaits, _speed).x
	_push = _ease(_push, clampf((_speed - was) / dt, -12.0, 12.0) if runs else 0.0, 9.0, dt)
	if flying and _air < 0.05:
		_lead = _swinging()
		_leap = smoothstep(0.2, 0.7, _speed / _runner.gaits[1].speed)
	elif not flying and _air > 0.6 and _leap > 0.5 and (runs or on_wall):
		_phase = 0.5 * _lead                # the leg that was ahead lands first
	_air = _ease(_air, 1.0 if flying else 0.0, 13.0 if flying else 20.0, dt)
	var lean := clampf(-turned * _speed * 0.014, -0.38, 0.38)
	if on_wall:
		lean = -0.42 * signf(_turn_to.x.dot(_runner.wall))
	elif not (runs or flying):
		lean = 0.0
	_roll = _ease(_roll, lean, 9.0, dt)
	for i in 2:
		var near := on_wall and (_turn_to.x.dot(_runner.wall) < 0.0) == (i == 0)
		_wall[i] = _ease(_wall[i], 0.9 if near else 0.0, 12.0, dt)
	_tilt = _ease(_tilt, deg_to_rad(_g.lean) * _go, 9.0, dt)
	_squash_v += (-_squash * 190.0 - _squash_v * 19.0) * dt
	_squash = clampf(_squash + _squash_v * dt, -0.3, 0.12)
	_read_look(dt)
	_read_move(dt)


## Her head turns before she does, and looks where the player looks.
func _read_look(dt: float) -> void:
	var to := Vector2.ZERO
	if _runner.state in [Runner.State.GROUND, Runner.State.AIR]:
		if _runner.wants.length() > 0.1:
			to.x = clampf(_turn_to.z.signed_angle_to(_runner.wants.normalized(), Vector3.UP) * 0.4, -0.6, 0.6)
		var cam := get_viewport().get_camera_3d()
		if cam:
			var see := -cam.global_basis.z
			var side := _turn_to.z.signed_angle_to(Vector3(see.x, 0.0, see.z), Vector3.UP)
			var much := 1.0 - smoothstep(1.4, 2.4, absf(side))
			to += Vector2(clampf(side * 0.5, -0.7, 0.7), -asin(clampf(see.y, -1.0, 1.0)) * 0.3) * much
	to.x = clampf(to.x, -0.9, 0.9)
	_look = _look.lerp(to, 1.0 - exp(-9.0 * dt))


## The move Runner is in, eased into her and out of her again.
func _read_move(dt: float) -> void:
	var on := _runner.move != &""
	if on:
		if _runner.move != _move and _in < 0.4:
			_lead = _swinging()
		var to := Moves.at(_runner.move, _runner.clock)
		_shape = to if _in < 0.02 else Moves.mix(_shape, to, 1.0 - exp(-30.0 * dt))
	_move = _runner.move
	_in = _ease(_in, 1.0 if on else 0.0, 24.0 if on else 11.0, dt)
	var now_in: Dictionary = _shape if on else Moves.STAND
	var fast := 1.0 - exp(-34.0 * dt)
	_spin = lerp_angle(_spin, deg_to_rad(now_in.spin), fast)
	_side = lerp_angle(_side, deg_to_rad(now_in.side), fast)
	_lift = lerpf(_lift, now_in.lift[0] * _runner.bar + now_in.lift[1] * _leg * _scale, fast)
	_low = _ease(_low, 1.0 if _move in Moves.ON_GROUND else 0.0, 14.0, dt)
	for i in 2:
		_hold[i] = _ease(_hold[i], now_in.hold[0 if i == _lead else 1], 26.0, dt)


## The leg that is on its way ahead.
func _swinging() -> int:
	return 1 if fposmod(_phase, 1.0) < 0.5 else 0


func _trunk() -> void:
	var turn := TAU * _phase
	var bob := 0.0
	var step := cos(2.0 * turn - TAU * (_g.ground as float))
	bob += _g.bob * step * _go * mood.bounce
	bob -= _g.crouch * _go + 0.08 * _braking()
	bob += _squash + sin(_clock * 1.9) * 0.003
	bob -= 0.10 * smoothstep(8.0, 30.0, mood.hunch)
	bob += minf(minf(_ground[0], _ground[1]), 0.0) * (1.0 - _air)
	bob *= maxf(1.0 - _air, 0.25)
	bob = lerpf(bob, _shape.hips[0], _in)
	var hips := sk.find_bone("Hips")
	var twist := sin(turn) * _go * deg_to_rad(_g.twist)
	var back := sin(turn) * _go * deg_to_rad(_g.chest)
	var sway := cos(turn) * _go * 0.045 * (mood.sway as float) * (1.0 - 0.5 * _fast)
	var rising := smoothstep(-5.0, 4.0, _runner.velocity.y)
	var pitch := _tilt + clampf(_push * 0.036, -0.4, 0.14) - _squash * 1.1 + _air * lerpf(0.2, -0.02, rising)
	var base := Basis(AHEAD, _roll)
	var hip_turn := base * Basis(Vector3.UP, twist) * Basis(AHEAD, sway) * Basis(Vector3.RIGHT, pitch * lerpf(0.4, 1.0, _fast))
	var hunch := deg_to_rad(mood.hunch)
	var spine := base * Basis(Vector3.UP, twist * 0.2) * Basis(Vector3.RIGHT, pitch + hunch * 0.5)
	_chest = base * Basis(Vector3.UP, -back) * Basis(AHEAD, -sway * 0.6) * Basis(Vector3.RIGHT, pitch + hunch + sin(_clock * 1.9) * 0.012)
	var nod := Basis(AHEAD, _roll * 0.35) * Basis(Vector3.UP, _look.x) * Basis(Vector3.RIGHT, _look.y + (pitch - _tilt) * 0.25 + deg_to_rad(_g.head) * _go + deg_to_rad(mood.head) + sin(2.0 * turn) * 0.02 * _go)
	var away := -1.0 if _lead == 0 else 1.0
	var t: Array = _shape.trunk.map(deg_to_rad)
	var leans := Basis(AHEAD, away * t[3])
	hip_turn = hip_turn.slerp(leans * Basis(Vector3.RIGHT, t[0]), _in)
	spine = spine.slerp(leans * Basis(Vector3.UP, away * t[2] * 0.4) * Basis(Vector3.RIGHT, t[0] + t[1] * 0.5), _in)
	_chest = _chest.slerp(leans * Basis(Vector3.UP, away * t[2]) * Basis(Vector3.RIGHT, t[0] + t[1]), _in).orthonormalized()
	nod = nod.slerp(_chest * Basis(Vector3.RIGHT, deg_to_rad(_shape.head)), _in).orthonormalized()
	var at := _rest[hips].origin + Vector3(sway * 0.25 * (1.0 - _in), bob * _leg, _shape.hips[1] * _leg * _in)
	sk.set_bone_global_pose(hips, Transform3D(hip_turn * _rest[hips].basis, at))
	_turn("Spine", spine)
	_turn("Chest", _chest)
	_turn("Neck", nod.slerp(_chest, 0.5).orthonormalized())
	_turn("Head", nod)

var _chest := Basis.IDENTITY


func _legs(dt: float) -> void:
	var rate: float = _g.steps / 120.0 * sqrt(minf(_speed / _runner.gaits[0].speed, 1.0) + 0.02)
	var share: float = _g.ground
	var reach := _speed * share / rate / _scale
	if reach > 1.15 * _leg:                 # longer than her legs: quicker steps
		rate *= reach / (1.15 * _leg)
		reach = 1.15 * _leg
	_rate = rate
	if _runner.state != Runner.State.AIR:
		_phase = fposmod(_phase + rate * dt * _go, 1.0)
	var way := _turn_to.inverse() * Vector3(_runner.velocity.x, 0.0, _runner.velocity.z)
	way = way.normalized() if way.length() > 0.3 else AHEAD
	var side_way := Basis(AHEAD, _roll).x
	for i in 2:
		var p := fposmod(_phase + 0.5 * i, 1.0)
		var foot := _at(SIDES[i] + "Foot")
		var toe := deg_to_rad(_g.toe)
		var push := minf(toe, 0.9)          # how far the heel is up when the toes leave the ground
		var along: float = _g.ahead * reach + 0.14 * _leg * _braking()
		var high := 0.0
		var pitch := 0.0
		if p < share:
			var q := p / share
			along -= q * reach
			pitch = push * smoothstep(0.55, 1.0, q) - 0.2 * (1.0 - smoothstep(0.0, 0.2, q))
		else:
			var q := (p - share) / (1.0 - share)
			along += (smoothstep(0.0, 1.0, q) - 1.0) * reach
			along -= _g.trail * _leg * sin(PI * minf(q * 2.2, 1.0))
			along += _g.front * _leg * sin(PI * clampf((q - 0.5) * 2.0, 0.0, 1.0))
			high = _g.lift * _leg * pow(sin(PI * sqrt(q)), 2.6) * mood.lift * (1.0 - _g.drop * smoothstep(0.35, 0.7, q))
			pitch = lerpf(push, toe, smoothstep(0.0, 0.3, q)) if q < 0.3 else lerpf(toe, -0.2, smoothstep(0.3, 0.9, q))
		if pitch > 0.0 and high < _toe:     # the heel comes up round the ball of the foot
			var on := 1.0 - high / _toe
			along += (_toe * (1.0 - cos(pitch)) + foot.y * sin(pitch)) * on
			high += maxf(_toe * sin(pitch) - foot.y * (1.0 - cos(pitch)), 0.0) * on
		var at := foot + (way * along + Vector3.UP * high) * _go
		at.x = lerpf(at.x, foot.x * 0.45, 0.6 * _fast * _go)
		pitch *= _go
		_ground[i] = _under(i, at, dt)
		at.y += _ground[i]
		var fly := _flying(i)
		at = at.lerp(foot + Vector3(fly.x, fly.y, fly.z) * _leg * _knees, _air)
		pitch = lerpf(pitch, fly.w, _air)
		at = Basis(AHEAD, _roll) * at
		var m: Array = _shape.a if i == _lead else _shape.b
		at = at.lerp(foot + Vector3(m[0] * (1.0 if i == 0 else -1.0), m[1], m[2]) * _leg, _in)
		pitch = lerpf(pitch, deg_to_rad(m[3]), _in)
		_leg_to(i, at, side_way, pitch)
		if p < share and _was[i] >= share and _go > 0.4 and _in < 0.5 and _runner.state in [Runner.State.GROUND, Runner.State.WALL]:
			stepped.emit(_world() * at - Vector3.UP * foot.y * _scale, i == 0)
		_was[i] = p
		_down[i] = (p < share or _go < 0.5) and _runner.state in [Runner.State.GROUND, Runner.State.WALL]


## A foot in the air, from its place under her, in legs, and how far its toes point down (w). Out of a run she keeps the
## stride open, one leg ahead; on the spot both hang. Falling, they reach for the ground.
func _flying(i: int) -> Vector4:
	var up := smoothstep(-5.0, 4.0, _runner.velocity.y)
	var ahead := i == _lead
	var run := Vector4(0.0, 0.03, 0.40, -0.1).lerp(Vector4(0.0, 0.30, 0.44, 0.15), up) if ahead else Vector4(0.0, 0.32, -0.42, 0.9).lerp(Vector4(0.0, 0.26, -0.62, 1.15), up)
	var spot := Vector4(0.0, 0.10, 0.12, 0.1).lerp(Vector4(0.0, 0.10, 0.02, 0.9), up) if ahead else Vector4(0.0, 0.16, -0.02, 0.3).lerp(Vector4(0.0, 0.20, -0.14, 1.0), up)
	return spot.lerp(run, _leap)


## 0..1: how hard she brakes.
func _braking() -> float:
	return clampf(-_push / 9.0, 0.0, 1.0) * _go * (1.0 - _air)


## How much higher or lower the ground is under this foot than under her.
func _under(i: int, at: Vector3, dt: float) -> float:
	var high := 0.0
	if _runner.state == Runner.State.GROUND and _in < 0.5:
		var world := _world() * Vector3(at.x, 0.0, at.z)
		var ask := PhysicsRayQueryParameters3D.create(world + Vector3.UP * 0.45, world + Vector3.DOWN * 0.45, _runner.collision_mask, [_runner.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(ask)
		if hit:
			high = clampf((hit.position.y - world.y) / _scale, -0.3 * _leg, 0.35 * _leg)
	return _ease(_ground[i], high, 16.0, dt)


## Two bones to a point, the knee ahead.
func _leg_to(i: int, at: Vector3, across: Vector3, pitch: float) -> void:
	var hip := sk.find_bone(SIDES[i] + "UpperLeg")
	var knee := sk.find_bone(SIDES[i] + "LowerLeg")
	var foot := sk.find_bone(SIDES[i] + "Foot")
	var from := sk.get_bone_global_pose(hip).origin
	var a := _rest[hip].origin.distance_to(_rest[knee].origin)
	var b := _rest[knee].origin.distance_to(_rest[foot].origin)
	var to := at - from
	var d := clampf(to.length(), absf(a - b) + 0.01, (a + b) * 0.9995)
	to = to.normalized()
	var bend := acos(clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0))
	var thigh := to.rotated(across, -bend)
	var shin := (from + to * d - from - thigh * a).normalized()
	_point(hip, knee, thigh, across)
	_point(knee, foot, shin, across)
	var flat := Basis(AHEAD, _roll) * Basis(Vector3.RIGHT, pitch)
	sk.set_bone_global_pose(foot, Transform3D(flat * _rest[foot].basis, sk.get_bone_global_pose(foot).origin))


func _arms() -> void:
	var turn := TAU * _phase
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var beat := -cos(turn - PI * (_g.ground as float)) * side * _go
		var swing := deg_to_rad(_g.arm_center * _go + _g.arm_swing * beat * mood.swing)
		var elbow := deg_to_rad(lerpf(14.0, _g.elbow + _g.pump * (0.5 + 0.5 * beat), _go) + mood.elbow)
		var out := lerpf(0.29, deg_to_rad(_g.arm_out), _go)
		out += -_squash * 1.6 + 0.16 * _braking()
		var fly := _arm_flying(i)
		var m: Array = (_shape.arm_a if i == _lead else _shape.arm_b).map(deg_to_rad)
		swing = lerpf(lerpf(swing, fly.x, _air), m[0], _in)
		out = lerpf(lerpf(out, fly.y, _air), m[1], _in)
		elbow = lerpf(lerpf(elbow, fly.z, _air), m[2], _in)
		var hang := Vector3(side * sin(out), -cos(out), 0.0)
		var upper := sk.find_bone(SIDES[i] + "UpperArm")
		var lower := sk.find_bone(SIDES[i] + "LowerArm")
		var hand := sk.find_bone(SIDES[i] + "Hand")
		_swing(upper, lower, hang, swing)
		_swing(lower, hand, hang, swing + maxf(elbow, 0.05))


## An arm in the air: ahead, out, elbow, rad. Out of a run the arms go on as they swung, wider as she falls.
func _arm_flying(i: int) -> Vector3:
	var up := smoothstep(-5.0, 4.0, _runner.velocity.y)
	var run := Vector3(-0.35, 0.75, 0.5).lerp(Vector3(-0.8, 0.35, 0.65), up) if i == _lead else Vector3(0.5, 0.7, 0.7).lerp(Vector3(1.0, 0.25, 1.2), up)
	var spot := Vector3(0.25, 0.95, 0.5).lerp(Vector3(0.6, 0.75, 1.1), up)
	return spot.lerp(run, _leap)


## Puts her whole body where it is: turned over in a roll or a handstand, lifted over a bar, lying on the ground.
func _place() -> void:
	var middle := Vector3.UP * (_at("Hips").y + (_shape.hips[0] as float) * _leg * _in) * _scale
	var away := 1.0 if _lead == 0 else -1.0
	var turn := _turn_to * Basis(Vector3.RIGHT, _spin) * Basis(Vector3.UP, away * _side)
	var at := middle - turn * middle + Vector3.UP * _lift
	if _low > 0.01:
		var put := Transform3D(turn.scaled(Vector3.ONE * _scale), at) * _in_model
		var skull := sk.get_bone_global_pose(sk.find_bone("Head"))
		var up := skull.basis * _rest[sk.find_bone("Head")].basis.inverse() * Vector3.UP
		var low: float = (put * (skull.origin + up * _head[0])).y - (_head[1] as float) * _scale
		for bone: String in PARTS:
			if sk.find_bone(bone) >= 0:
				low = minf(low, (put * sk.get_bone_global_pose(sk.find_bone(bone)).origin).y - PARTS[bone] * (0.5 * _leg + _head[1]) * _scale)
		at.y -= low * _low
	at += _runner.lag()
	model.transform = Transform3D(turn.scaled(Vector3.ONE * _scale), at)


## Her hands on what she holds: a bar, a ledge, the wall she runs on.
func _hands() -> void:
	for i in 2:
		var much: float = maxf(_hold[i], _wall[i])
		if much > 0.01:
			_hand_to(i, _world().affine_inverse() * _runner.holds[i], much)


## Two bones to a point, the elbow where the arm has it already.
func _hand_to(i: int, at: Vector3, much: float) -> void:
	var upper := sk.find_bone(SIDES[i] + "UpperArm")
	var lower := sk.find_bone(SIDES[i] + "LowerArm")
	var hand := sk.find_bone(SIDES[i] + "Hand")
	var from := sk.get_bone_global_pose(upper).origin
	var elbow := sk.get_bone_global_pose(lower).origin
	var palm := sk.get_bone_global_pose(hand).origin
	var a := from.distance_to(elbow)
	var b := elbow.distance_to(palm)
	much *= 1.0 - smoothstep(1.4, 2.0, from.distance_to(at) / (a + b))   # out of reach: she lets go
	var to := palm.lerp(at, much) - from
	var d := clampf(to.length(), absf(a - b) + 0.01, (a + b) * 0.998)
	to = to.normalized()
	var bent := (elbow - from) - to * to.dot(elbow - from)
	if bent.length() < 0.01:
		bent = _chest * Vector3(0.3 if i == 0 else -0.3, -0.2, -1.0)
		bent -= to * to.dot(bent)
	var share := (a * a + d * d - b * b) / (2.0 * d)
	var new_elbow := from + to * share + bent.normalized() * sqrt(maxf(a * a - share * share, 0.0))
	_aim(upper, elbow - from, new_elbow - from)
	_aim(lower, sk.get_bone_global_pose(hand).origin - sk.get_bone_global_pose(lower).origin, from + to * d - new_elbow)


## Turns a bone from one way to another.
func _aim(bone: int, was: Vector3, to: Vector3) -> void:
	var pose := sk.get_bone_global_pose(bone)
	sk.set_bone_global_pose(bone, Transform3D(Basis(Quaternion(was.normalized(), to.normalized())) * pose.basis, pose.origin))


## Her skeleton in the world, this frame.
func _world() -> Transform3D:
	return _runner.get_global_transform_interpolated() * model.transform * _in_model


func _swing(bone: int, next: int, hang: Vector3, ahead: float) -> void:
	var was := (_rest[next].origin - _rest[bone].origin).normalized()
	var r := _chest * Basis(Vector3.RIGHT, -ahead) * Basis(Quaternion(was, hang))
	sk.set_bone_global_pose(bone, Transform3D(r * _rest[bone].basis, sk.get_bone_global_pose(bone).origin))


## Turns a bone so that it points at the next one along `way`, without rolling about it.
func _point(bone: int, next: int, way: Vector3, across: Vector3) -> void:
	var was := _frame((_rest[next].origin - _rest[bone].origin).normalized(), Vector3.RIGHT)
	var r := _frame(way, across) * was.inverse()
	sk.set_bone_global_pose(bone, Transform3D(r * _rest[bone].basis, sk.get_bone_global_pose(bone).origin))


static func _frame(way: Vector3, across: Vector3) -> Basis:
	var x := (across - way * across.dot(way)).normalized()
	return Basis(x, way, x.cross(way))


func _turn(bone: String, r: Basis) -> void:
	var b := sk.find_bone(bone)
	sk.set_bone_global_pose(b, Transform3D(r * _rest[b].basis, sk.get_bone_global_pose(b).origin))


func _at(bone: String) -> Vector3:
	return _rest[sk.find_bone(bone)].origin


static func _ease(from: float, to: float, pace: float, dt: float) -> float:
	return lerpf(from, to, 1.0 - exp(-pace * dt))
