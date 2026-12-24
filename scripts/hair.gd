class_name Hair
extends RefCounted
## Every lock on its own springs: firm at the root, soft at the tip. Standing she keeps her haircut; once she moves it
## lets go, streams behind her and flutters, and a moment after she stops it falls back into shape.

## speed  swings a second, root and tip     settle  1: no swinging on      bend  ° at most, root and tip
## hang   how much it falls straight down, whatever her head does          loose  how much it lets go
## drag   what the air does to it, 1/s      inertia  how far it is left behind when she starts and stops
const KINDS := {
	"fringe": {"speed": [6.5, 4.5], "settle": 0.85, "bend": [6.0, 16.0], "hang": [0.2, 0.5], "loose": [0.15, 0.45], "drag": 1.0, "inertia": 0.12},
	"long": {"speed": [4.6, 3.0], "settle": 0.8, "bend": [12.0, 28.0], "hang": [0.45, 0.9], "loose": [0.45, 0.95], "drag": 1.2, "inertia": 0.2},
}
const CARRY := 0.9            ## how much of her head's bobbing the locks go along with
const SOFT := 0.06            ## what is left of a spring that has let go
const FAR := 1.2              ## rad it may bend then
const AIR := 0.13             ## s/m, more drag the faster she is
const FLUTTER := 1.0
const NEAR := 0.05            ## m: locks closer than this keep together
const BREEZE := Vector3(0.5, 0.0, 0.3)

class Lock:
	var bones: PackedInt32Array = []
	var first := 0
	var root := Vector3.ZERO
	var kind := {}
	var fringe := false
	var beat := 0.0           # no two flutter or swing alike

var free := 0.0               ## 0 in shape .. 1 streaming

var _locks: Array[Lock] = []
var _end: PackedVector3Array = []        # each joint's end, in her head's space
var _rest: Array[Quaternion] = []
var _stiff: PackedFloat32Array = []
var _damp: PackedFloat32Array = []
var _bend: PackedFloat32Array = []
var _hang: PackedFloat32Array = []
var _loose: PackedFloat32Array = []
var _pairs: Array[Vector2i] = []
var _gaps: PackedFloat32Array = []
var _p: PackedVector3Array = []
var _v: PackedVector3Array = []
var _from: PackedVector3Array = []
var _way: PackedVector3Array = []
var _ahead := Vector3.BACK
var _below := Vector3.DOWN
var _tilt := Quaternion.IDENTITY
var _facing := Quaternion.IDENTITY
var _held := 0.0
var _clock := 0.0


func take(sk: Skeleton3D) -> void:
	for list: Variant in [_locks, _end, _rest, _stiff, _damp, _bend, _hang, _loose, _pairs, _gaps]:
		list.clear()
	var head := sk.find_bone("Head")
	var in_head := sk.get_bone_global_rest(head).affine_inverse()
	_ahead = in_head.basis * Vector3.BACK
	_below = in_head.basis * Vector3.DOWN
	for b in sk.get_bone_children(head):
		if sk.get_bone_name(b).begins_with("hair_"):
			_add(sk, b, in_head)
	for list: PackedVector3Array in [_p, _v, _from, _way]:
		list.resize(_end.size())
	for i in _locks.size():
		for k in range(i + 1, _locks.size()):
			for j in mini(_locks[i].bones.size(), _locks[k].bones.size()):
				var pair := Vector2i(_locks[i].first + j, _locks[k].first + j)
				var gap := _end[pair.x].distance_to(_end[pair.y])
				if _locks[i].fringe == _locks[k].fringe and gap < NEAR and gap > 0.004:
					_pairs.append(pair)
					_gaps.append(gap)


func _add(sk: Skeleton3D, bone: int, in_head: Transform3D) -> void:
	var l := Lock.new()
	l.first = _end.size()
	l.root = in_head * sk.get_bone_global_rest(bone).origin
	l.fringe = sk.get_bone_global_rest(bone).origin.z > sk.get_bone_global_rest(sk.find_bone("Head")).origin.z + 0.065
	l.kind = KINDS["fringe" if l.fringe else "long"]
	l.beat = float(sk.get_bone_name(bone).hash() % 628) * 0.01
	var long := 0.07
	while bone >= 0:
		var at := in_head * sk.get_bone_global_rest(bone)
		var next := sk.get_bone_children(bone)
		l.bones.append(bone)
		_rest.append(at.basis.get_rotation_quaternion())
		if next.is_empty():
			_end.append(at.origin + at.basis.y.normalized() * long)
			bone = -1
		else:
			bone = next[0]
			_end.append(in_head * sk.get_bone_global_rest(bone).origin)
			long = at.origin.distance_to(_end[-1])
	var pace := 1.0 + 0.12 * sin(l.beat * 7.0)
	for j in l.bones.size():
		var t := float(j) / (l.bones.size() - 1) if l.bones.size() > 1 else 0.7
		var swing := TAU * lerpf(l.kind.speed[0], l.kind.speed[1], t) * pace
		_stiff.append(swing * swing)
		_damp.append(2.0 * swing * l.kind.settle)
		_bend.append(deg_to_rad(lerpf(l.kind.bend[0], l.kind.bend[1], t)))
		_hang.append(lerpf(l.kind.hang[0], l.kind.hang[1], t))
		_loose.append(lerpf(l.kind.loose[0], l.kind.loose[1], t))
	_locks.append(l)


func count() -> int:
	return _end.size()


func tick(sk: Skeleton3D, her: Springs, dt: float) -> void:
	var head := her.near * sk.get_bone_global_pose(sk.find_bone("Head"))
	_clock += dt
	_let_go(head, her, dt)
	var down := (head.basis * _below).normalized()
	_tilt = Quaternion(down, Vector3.DOWN) if down.y < 0.95 else Quaternion.IDENTITY
	for l in _locks:
		for n in range(l.first, l.first + l.bones.size()):
			_v[n] -= her.kick * lerpf(l.kind.inertia, 0.8, free * _loose[n])
	var steps := clampi(ceili(dt * 60.0 - 0.01), 1, 4)
	for i in steps:
		_keep_together(head.basis.get_scale().y)
		_step(head, her, dt / steps)
	_put(sk, head)


## Running, jumping, spinning or a jolt lets it go, at once; it takes its time to come back.
func _let_go(head: Transform3D, her: Springs, dt: float) -> void:
	var facing := head.basis.orthonormalized().get_rotation_quaternion()
	var spin := 0.0 if her.fresh else facing.angle_to(_facing) / dt
	_facing = facing
	var to := smoothstep(1.0, 3.5, Vector2(her.speed.x, her.speed.z).length() / her.size)
	to = maxf(to, smoothstep(1.0, 3.0, absf(her.speed.y)))
	to = maxf(to, smoothstep(3.0, 9.0, spin))
	if to >= free:
		free = lerpf(free, to, 1.0 - exp(-11.0 * dt))
		_held = 0.3
	else:
		_held -= dt
		if _held < 0.0:
			free = lerpf(free, to, 1.0 - exp(-2.2 * dt))


## Neighbours stay side by side: no gaps, no knots.
func _keep_together(size: float) -> void:
	var room := 0.3 + 0.35 * free
	for i in _pairs.size():
		var by := _p[_pairs[i].y] - _p[_pairs[i].x]
		var far := by.length()
		var gap := _gaps[i] * size
		var off := far - clampf(far, gap * (1.0 - room), gap * (1.0 + room))
		if off != 0.0 and far > 1e-5:
			by *= 0.25 * off / far
			_p[_pairs[i].x] += by
			_p[_pairs[i].y] -= by


func _step(head: Transform3D, her: Springs, dt: float) -> void:
	var size := head.basis.get_scale().y
	var ahead := (head.basis * _ahead).normalized()
	var skull := head * (-_below * her.skull.x)
	var skull_r := her.skull.y * size
	var fast := her.speed.length()
	var across := her.speed.cross(Vector3.UP).limit_length(1.0)
	for l in _locks:
		var start := head * l.root
		var styled := l.root
		var swing := Quaternion.IDENTITY
		for n in range(l.first, l.first + l.bones.size()):
			var let := free * _loose[n]
			var along := Quaternion.IDENTITY.slerp(_tilt, _hang[n]) * (swing * (head.basis * (_end[n] - styled)))
			var long := along.length()
			var aim := along / long
			var home := start + along
			if her.fresh:
				_p[n] = home
				_v[n] = Vector3.ZERO
				_from[n] = start
			var soft := pow(SOFT, let)
			var drag: float = l.kind.drag * (1.0 + AIR * fast * let)
			var beat := _clock * 10.0 - 15.0 * long * (n - l.first + 1) + l.beat
			var push := BREEZE * (0.6 + 0.4 * sin(_clock * 1.9 + l.beat * 0.4)) - her.speed * drag + Vector3.DOWN * 9.8 * let
			push += (across * sin(beat) + Vector3.UP * 0.7 * sin(beat * 1.3 + 1.7)) * fast * FLUTTER * let
			var was := _p[n] + (start - _from[n]) * CARRY
			var stiff := _stiff[n] * soft
			var v := (_v[n] + ((home - was) * stiff + push) * dt) / (1.0 + dt * (_damp[n] * sqrt(soft) + drag) + dt * dt * stiff)
			var way := (was + v * dt - start).normalized()
			var most := lerpf(_bend[n], maxf(FAR, _bend[n]), let)
			var off := aim.angle_to(way)
			if off > 0.001:
				way = aim.rotated(aim.cross(way).normalized(), most * tanh(off / most))
			var to := her.off_shoulders(start + way * long)
			var over := (to - head * _end[n]).dot(ahead) - 0.008 * size
			if over > 0.0:                  # never into her face
				to -= ahead * over
			var clear := (head * _end[n]).distance_to(skull) - 0.002 * size if l.fringe else minf(skull_r, home.distance_to(skull))
			if to.distance_to(skull) < clear:
				to = skull + (to - skull).normalized() * clear
			way = (to - start).normalized()
			to = start + way * long
			_v[n] = (to - was) / dt
			_p[n] = to
			_from[n] = start
			_way[n] = way
			if aim.dot(way) < 0.999999:
				swing = Quaternion(aim, way) * swing
			styled = _end[n]
			start = to


## The bones, each turned the shortest way from her haircut to where the lock is.
func _put(sk: Skeleton3D, head: Transform3D) -> void:
	var back := head.basis.orthonormalized().get_rotation_quaternion().inverse()
	for l in _locks:
		var above := Quaternion.IDENTITY
		var swing := Quaternion.IDENTITY
		var styled := l.root
		for j in l.bones.size():
			var n := l.first + j
			var was := swing * (_end[n] - styled).normalized()
			var way := (back * _way[n]).normalized()
			if was.dot(way) < 0.999999:
				swing = Quaternion(was, way) * swing
			var here := swing * _rest[n]
			sk.set_bone_pose_rotation(l.bones[j], (above.inverse() * here).normalized())
			above = here
			styled = _end[n]
