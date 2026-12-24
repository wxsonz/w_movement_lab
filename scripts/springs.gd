class_name Springs
extends RefCounted
## What hangs from her and swings: Hair and Skirt. Here is what both must know: how she moves, and where her body is in their way.
## Lengths are counted from the ground under her, so running fast shakes nothing.

const TUCK := 1.8                        ## rad, as far as a thigh lifts her skirt

var near := Transform3D.IDENTITY         ## from her skeleton to the space both live in
var speed := Vector3.ZERO                ## m/s
var kick := Vector3.ZERO                 ## m/s her speed changed by since the last frame
var fresh := true                        ## she was put somewhere else: start again from her pose
var size := 1.0
var lap := Quaternion.IDENTITY           ## how far both thighs are lifted together, once they are lifted high
var skull := Vector2(0.12, 0.1)          ## m over her neck, and how big

var _sk: Skeleton3D
var _hair := Hair.new()
var _skirt := Skirt.new()
var _thigh := 0.07
var _seat := 0.11
var _last := Vector3.INF
var _legs: Array[Vector3] = []           # hip and knee, both sides; and a frame ago
var _legs_were: Array[Vector3] = []
var _swung: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]   # how far each thigh is from hanging straight
var _now: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _down := Vector3.DOWN                 # down her own hips
var _arms: Array[Vector3] = []           # shoulder and elbow
var _middle := Vector3.ZERO
var _chest := Vector3.ZERO


func take(sk: Skeleton3D, who: Dictionary) -> void:
	_sk = sk
	_thigh = who.thigh
	_seat = who.seat
	size = who.scale
	skull = Vector2(who.head[0], who.head[1] * 0.76)
	_hair.take(sk)
	_skirt.take(sk)
	_last = Vector3.INF


func count() -> int:
	return _hair.count() + _skirt.count()


## <at>: the ground under her.
func tick(at: Vector3, velocity: Vector3, dt: float) -> void:
	dt = minf(dt, 0.05)
	near = _sk.get_global_transform_interpolated()
	near.origin -= at
	fresh = _last == Vector3.INF or _last.distance_to(at) > 2.0
	_last = at
	velocity = Vector3(velocity.x, clampf(velocity.y, -5.0, 5.0), velocity.z).limit_length(14.0)
	kick = Vector3.ZERO if fresh else velocity - speed
	speed = velocity
	_legs_were = _legs.duplicate()
	_legs.clear()
	_arms.clear()
	for bone: String in ["LeftUpperLeg", "LeftLowerLeg", "RightUpperLeg", "RightLowerLeg"]:
		_legs.append(_at(bone))
	for bone: String in ["LeftUpperArm", "LeftLowerArm", "RightUpperArm", "RightLowerArm"]:
		_arms.append(_at(bone))
	if fresh:
		_legs_were = _legs.duplicate()
	_chest = _at("Chest").lerp(_at("Neck"), 0.45)
	var hips := _sk.find_bone("Hips")
	_down = -(near.basis * _sk.get_bone_global_pose(hips).basis * _sk.get_bone_global_rest(hips).basis.inverse()).y.normalized()
	var thighs := ((_legs[1] - _legs[0]).normalized() + (_legs[3] - _legs[2]).normalized()).normalized()
	lap = Quaternion.IDENTITY.slerp(Quaternion(_down, thighs), smoothstep(0.7, 1.7, _down.angle_to(thighs)))
	_skirt.tick(_sk, self, dt)
	_hair.tick(_sk, self, dt)


func _at(bone: String) -> Vector3:
	return near * _sk.get_bone_global_pose(_sk.find_bone(bone)).origin


## Where her thighs are, a share of this frame on from the last one.
func legs_at(share: float) -> void:
	for i in 4:
		_now[i] = _legs_were[i].lerp(_legs[i], share)
	_middle = (_now[0] + _now[2]) * 0.5
	for side in 2:
		var along := _now[side * 2 + 1] - _now[side * 2]
		var swing := Quaternion(_down, along.normalized())
		if swing.get_angle() > TUCK:        # knees at her chest: cloth does not follow all the way
			swing = Quaternion(swing.get_axis(), TUCK)
			_now[side * 2 + 1] = _now[side * 2] + swing * _down * along.length()
		_swung[side] = swing


## A point of the skirt, moved out of her seat and her thighs. <out> is the side of her it hangs on: cloth from the front
## stays in front of a thigh, or on top of it when it lifts, however fast the leg comes.
func off_legs(p: Vector3, out: Vector3) -> Vector3:
	var seat := _seat * size
	var from := p - _middle
	if from.length() < seat:
		var in_seat := from.dot(out)
		p += out * (sqrt(maxf(seat * seat - (from - out * in_seat).length_squared(), 0.0)) - in_seat)
	for side in 2:
		var hip := _now[side * 2]
		var along := _now[side * 2 + 1] - hip
		var share := (p - hip).dot(along) / along.length_squared()
		if share < 0.0 or share > 1.2:
			continue
		var thick := _thigh * lerpf(1.0, 0.75, share) * size
		var by := p - hip - along * share
		var over := _swung[side] * out
		over = (over - along * over.dot(along) / along.length_squared()).normalized()
		var deep := by.dot(over)
		var beside := (by - over * deep).length()
		if beside < thick:
			p += over * maxf(sqrt(thick * thick - beside * beside) - deep, 0.0) * smoothstep(0.0, 0.15, share)
	return p


## A point of her hair, moved off her shoulders and her chest.
func off_shoulders(p: Vector3) -> Vector3:
	for i: int in [0, 2]:
		p = _off_limb(p, _arms[i], _arms[i + 1], 0.055 * size, 0.035 * size)
	return _off_ball(p, _chest, 0.085 * size)


static func _off_ball(p: Vector3, middle: Vector3, r: float) -> Vector3:
	var by := p - middle
	var far := by.length()
	return middle + by / far * r if far < r and far > 1e-5 else p


static func _off_limb(p: Vector3, a: Vector3, b: Vector3, thick: float, thin: float) -> Vector3:
	var along := b - a
	var share := clampf((p - a).dot(along) / along.length_squared(), 0.0, 1.0)
	return _off_ball(p, a + along * share, lerpf(thick, thin, share))
