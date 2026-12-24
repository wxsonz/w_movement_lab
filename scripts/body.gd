class_name Body
extends Node3D
## How she moves: every frame her whole pose is worked out from what Runner does. No animation clips.
## Everything is in her skeleton's own space: x to her left, y up, z ahead.

signal stepped(ground: Vector3, left: bool)

const SIDES := ["Left", "Right"]
const AHEAD := Vector3(0.0, 0.0, 1.0)

var mood: Dictionary = Moods.ALL[0]
var now := {}                            ## what she does this frame, for the menu: steps, feet, angles
var model: Node3D
var sk: Skeleton3D

var _runner: Runner
var _springs := Springs.new()
var _face := Face.new()
var _rest: Array[Transform3D] = []
var _leg := 0.8                          # her leg, m in her own space
var _scale := 1.0
var _knees := 1.0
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
var _climb := 0.0
var _slide := 0.0
var _roll := 0.0
var _tilt := 0.0
var _squash := 0.0
var _squash_v := 0.0
var _speed := 0.0
var _thighs: Array[Vector3] = [Vector3.DOWN, Vector3.DOWN]
var _ground := [0.0, 0.0]


func _ready() -> void:
	_runner = get_parent() as Runner
	_runner.landed.connect(func(speed: float) -> void: _squash_v -= clampf(speed * 0.09, 0.0, 1.3))
	process_priority = 10


func wear(who: Dictionary) -> void:
	if model:
		model.queue_free()
	model = (load(who.model) as PackedScene).instantiate()
	_scale = who.scale
	_knees = who.knees
	model.scale = Vector3.ONE * _scale
	add_child(model)
	sk = model.find_child("GeneralSkeleton", true, false)
	_rest.clear()
	for b in sk.get_bone_count():
		_rest.append(sk.get_bone_global_rest(b))
	_leg = _at("LeftUpperLeg").y - _at("LeftFoot").y
	_toe = _at("LeftToes").z - _at("LeftFoot").z if sk.find_bone("LeftToes") >= 0 else 0.18 * _leg
	_g = Gaits.at(_runner.gaits, 0.0)
	_springs.take(sk)
	_face.take(model)


func _process(dt: float) -> void:
	if sk == null or dt <= 0.0:
		return
	_read(dt)
	sk.reset_bone_poses()
	_trunk()
	_legs(dt)
	_arms()
	_springs.tick(dt, _thighs)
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
	_speed = lerpf(_speed, flat.length(), 1.0 - exp(-12.0 * dt))
	var turn := Basis(Vector3.UP, atan2(_runner.facing.x, _runner.facing.z))
	var before := model.basis.orthonormalized()
	var now := before.slerp(turn, 1.0 - exp(-16.0 * dt)).orthonormalized()
	var turned := before.z.signed_angle_to(now.z, Vector3.UP) / dt
	model.basis = now.scaled(Vector3.ONE * _scale)
	var on_wall := _runner.state == Runner.State.WALL
	var flying := _runner.state == Runner.State.AIR
	_go = _ease(_go, smoothstep(0.1, 0.6, _speed), 10.0, dt)
	_g = Gaits.at(_runner.gaits, _speed)
	_fast = 1.0 - Gaits.shares(_runner.gaits, _speed).x
	_air = _ease(_air, 1.0 if flying else 0.0, 13.0, dt)
	_climb = _ease(_climb, 1.0 if _runner.state == Runner.State.CLIMB else 0.0, 18.0, dt)
	_slide = _ease(_slide, 1.0 if _runner.state == Runner.State.SLIDE else 0.0, 14.0, dt)
	var lean := clampf(-turned * _speed * 0.014, -0.38, 0.38)
	if on_wall:
		lean = -0.42 * signf(now.x.dot(_runner.wall))
	_roll = _ease(_roll, lean, 9.0, dt)
	_tilt = _ease(_tilt, deg_to_rad(_g.lean) * _go, 9.0, dt)
	_squash_v += (-_squash * 190.0 - _squash_v * 19.0) * dt
	_squash = clampf(_squash + _squash_v * dt, -0.3, 0.12)


func _trunk() -> void:
	var turn := TAU * _phase
	var bob := 0.0
	var step := cos(2.0 * turn - TAU * (_g.ground as float))
	bob += _g.bob * step * _go * mood.bounce
	bob -= _g.crouch * _go + 0.74 * _slide
	bob += _squash * (1.0 - _slide) + sin(_clock * 1.9) * 0.003
	bob -= 0.10 * smoothstep(8.0, 30.0, mood.hunch)
	bob += minf(minf(_ground[0], _ground[1]), 0.0) * (1.0 - _air)
	var grounded := 1.0 - maxf(_air, _climb)
	bob *= maxf(grounded, 0.25)
	var hips := sk.find_bone("Hips")
	var twist := sin(turn) * _go * deg_to_rad(_g.twist)
	var back := sin(turn) * _go * deg_to_rad(_g.chest)
	var sway := cos(turn) * _go * 0.045 * (mood.sway as float) * (1.0 - 0.5 * _fast)
	var pitch := _tilt - 0.75 * _slide + _squash * -0.5 + 0.12 * _air
	var base := Basis(AHEAD, _roll)
	var hip_turn := base * Basis(Vector3.UP, twist) * Basis(AHEAD, sway) * Basis(Vector3.RIGHT, pitch * lerpf(0.4, 1.0, _fast))
	sk.set_bone_global_pose(hips, Transform3D(hip_turn * _rest[hips].basis, _rest[hips].origin + Vector3(sway * 0.25, bob * _leg, 0.0)))
	var hunch := deg_to_rad(mood.hunch)
	_turn("Spine", base * Basis(Vector3.UP, twist * 0.2) * Basis(Vector3.RIGHT, pitch + hunch * 0.5))
	_chest = base * Basis(Vector3.UP, -back) * Basis(AHEAD, -sway * 0.6) * Basis(Vector3.RIGHT, pitch + hunch + sin(_clock * 1.9) * 0.012)
	_turn("Chest", _chest)
	var nod := Basis(AHEAD, _roll * 0.35) * Basis(Vector3.RIGHT, (pitch - _tilt) * 0.25 + deg_to_rad(_g.head) * _go + deg_to_rad(mood.head) + sin(2.0 * turn) * 0.02 * _go)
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
	var way := model.global_basis.orthonormalized().inverse() * Vector3(_runner.velocity.x, 0.0, _runner.velocity.z)
	way = way.normalized() if way.length() > 0.3 else AHEAD
	var side_way := Basis(AHEAD, _roll).x
	for i in 2:
		var p := fposmod(_phase + 0.5 * i, 1.0)
		var foot := _at(SIDES[i] + "Foot")
		var toe := deg_to_rad(_g.toe)
		var push := minf(toe, 0.9)          # how far the heel is up when the toes leave the ground
		var along: float = _g.ahead * reach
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
			high = _g.lift * _leg * pow(sin(PI * sqrt(q)), 2.6) * mood.lift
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
		at = at.lerp(_flying(i, foot), _air)
		at = at.lerp(foot + Vector3(0.0, (0.55 if i == 0 else 0.25) * _leg, (0.32 if i == 0 else 0.05) * _leg) * _knees, _climb)
		at = at.lerp(foot + Vector3(0.0, (0.10 if i == 0 else 0.0) * _leg, (0.95 if i == 0 else 0.45) * _leg), _slide)
		pitch = lerpf(pitch, 0.55 if i == 1 else 0.25, _air)
		pitch = lerpf(pitch, -0.35, _slide)
		at = Basis(AHEAD, _roll) * at
		_leg_to(i, at, side_way, pitch)
		if p < share and _was[i] >= share and _go > 0.4 and _runner.state in [Runner.State.GROUND, Runner.State.WALL]:
			stepped.emit(sk.get_global_transform_interpolated() * at * Vector3(1, 1, 1) - Vector3.UP * foot.y * _scale, i == 0)
		_was[i] = p
		_down[i] = (p < share or _go < 0.5) and _runner.state in [Runner.State.GROUND, Runner.State.WALL]


## A foot in the air: one knee up as she rises, both down for the ground as she falls.
func _flying(i: int, foot: Vector3) -> Vector3:
	var up := smoothstep(-5.0, 4.0, _runner.velocity.y)
	var rising := Vector3(0.0, 0.42, 0.30) if i == 0 else Vector3(0.0, 0.16, -0.34)
	var falling := Vector3(0.0, 0.10, 0.22) if i == 0 else Vector3(0.0, 0.12, -0.02)
	return foot + falling.lerp(rising, up) * _leg * _knees


## How much higher or lower the ground is under this foot than under her.
func _under(i: int, at: Vector3, dt: float) -> float:
	var high := 0.0
	if _runner.state == Runner.State.GROUND:
		var world := sk.get_global_transform_interpolated() * Vector3(at.x, 0.0, at.z)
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
	_thighs[i] = thigh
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
		swing = lerpf(swing, 0.35 if i == 1 else -0.45, _air)
		elbow = lerpf(elbow, 0.7, _air)
		out = lerpf(out, 0.85, _air)
		swing = lerpf(swing, lerpf(2.7, 0.3, smoothstep(0.2, 0.9, _runner.climb)), _climb)
		elbow = lerpf(elbow, lerpf(0.3, 0.9, _runner.climb), _climb)
		swing = lerpf(swing, -0.7 if i == 0 else 0.5, _slide)
		out = lerpf(out, 0.55, _slide)
		var hang := Vector3(side * tan(out), -1.0, 0.0).normalized()
		var upper := sk.find_bone(SIDES[i] + "UpperArm")
		var lower := sk.find_bone(SIDES[i] + "LowerArm")
		var hand := sk.find_bone(SIDES[i] + "Hand")
		_swing(upper, lower, hang, swing)
		_swing(lower, hand, hang, swing + maxf(elbow, 0.05))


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
