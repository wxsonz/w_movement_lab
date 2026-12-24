class_name Skirt
extends RefCounted
## A ring of cloth round her hips. It hangs, swings, lies on her thighs when they lift, and the cloth between two bones
## keeps off her legs too.

const AROUND := ["F", "FL", "L", "BL", "B", "BR", "R", "FR"]
const STIFF := 300.0          ## 1/s²
const SETTLE := 22.0          ## 1/s
const AIR := 0.9              ## 1/s, how much the wind of her own speed lifts it
const WEIGHT := 7.0           ## m/s²
const FOLLOW := 0.5           ## how much it goes along with her hips' swinging
const INERTIA := 0.25
const HANG := 0.55            ## how much it falls straight down when she leans
const LAP := 0.2              ## how much it goes along with both thighs when she tucks or sits
const MOST := [28.0, 50.0]    ## ° the upper and the lower half swing out by themselves; her legs may lift them farther
const ROUNDS := 2

var _hips := -1
var _around := 0              # bones in the ring
var _bones: PackedInt32Array = []        # all of the upper half, then the lower one
var _rests: Array[Transform3D] = []
var _ends: PackedVector3Array = []
var _outward: PackedVector3Array = []    # the side of her each hangs on, standing and now
var _out: PackedVector3Array = []
var _start: PackedVector3Array = []      # where each piece hangs from, how it would hang, where it is
var _along: PackedVector3Array = []
var _p: PackedVector3Array = []
var _v: PackedVector3Array = []
var _was: PackedVector3Array = []
var _hung: PackedVector3Array = []
var _least: PackedFloat32Array = []
var _far: PackedFloat32Array = []


func take(sk: Skeleton3D) -> void:
	for list: Variant in [_bones, _rests, _ends, _outward]:
		list.clear()
	_hips = sk.find_bone("Hips")
	for names: String in ["skirt_%s_1", "skirt_%s_2", "skirt_%s"]:
		for tag: String in AROUND:
			var b := sk.find_bone(names % tag)
			if b >= 0:
				_bones.append(b)
	_around = 0
	for b in _bones:
		_around += int(sk.get_bone_parent(b) == _hips)
	for b in _bones:
		var next := sk.get_bone_children(b)
		var above := _bones.find(sk.get_bone_parent(b))
		var from_hips := sk.get_bone_global_rest(b).origin - sk.get_bone_global_rest(_hips).origin
		_outward.append(Vector3(from_hips.x, 0.0, from_hips.z).normalized())
		_rests.append(sk.get_bone_rest(b))
		_ends.append(sk.get_bone_rest(next[0]).origin if not next.is_empty() else Vector3.UP * (_ends[above].length() if above >= 0 else 0.1))
	for list: Variant in [_out, _start, _along, _p, _v, _was, _hung, _least, _far]:
		list.resize(_bones.size())


func count() -> int:
	return _bones.size()


func tick(sk: Skeleton3D, her: Springs, dt: float) -> void:
	if _bones.is_empty():
		return
	var hips := her.near * sk.get_bone_global_pose(_hips)
	var turned := hips.basis * sk.get_bone_global_rest(_hips).basis.inverse()
	var up := (turned * Vector3.UP).normalized()
	var fall := Quaternion.IDENTITY
	if up.y < 0.9999 and up.y > 0.0:        # on her head it stays where it is
		fall = Quaternion.IDENTITY.slerp(Quaternion(up, Vector3.UP), HANG * smoothstep(0.0, 0.5, up.y))
	var tucked := her.lap.get_angle() / PI
	fall = Quaternion.IDENTITY.slerp(her.lap, LAP) * Quaternion.IDENTITY.slerp(fall, 1.0 - minf(tucked * 2.0, 1.0))
	for n in _bones.size():
		var pose := hips * _rests[n] if n < _around else hips * _rests[n - _around] * _rests[n]
		_out[n] = (turned * _outward[n]).normalized()
		_start[n] = pose.origin
		_along[n] = fall * (pose.basis * _ends[n])
		if n >= _around:
			_start[n] = _start[n - _around] + _along[n - _around]
	for n in _bones.size():
		var next := _next(n)
		var gap := (_start[n] + _along[n]).distance_to(_start[next] + _along[next])
		_least[n] = gap * 0.5
		_far[n] = gap * 1.6
		if her.fresh:
			_p[n] = _start[n] + _along[n]
			_v[n] = Vector3.ZERO
			_hung[n] = _start[n]
		_v[n] -= her.kick * INERTIA
	var steps := clampi(ceili(dt * 120.0 - 0.01), 1, 8)
	for i in steps:
		_step(her, float(i + 1) / steps, dt / steps, dt)
	for n in _bones.size():
		_hung[n] = _start[n]
	_put(sk, her)


func _next(n: int) -> int:
	return n + 1 if (n + 1) % _around != 0 else n + 1 - _around


func _step(her: Springs, share: float, dt: float, whole: float) -> void:
	her.legs_at(share)
	for n in _bones.size():
		var half := n / _around
		var start := _hung[n].lerp(_start[n], share)
		var along := _along[n]
		var goes := (_start[n] - _hung[n]) / whole * FOLLOW
		if half > 0:
			var above := n - _around
			var hung := _hung[above].lerp(_start[above], share)
			start = _p[above]
			along = Quaternion(_along[above].normalized(), (start - hung).normalized()) * along
		_was[n] = _p[n]
		var home := start + along
		var v := _v[n] + ((home - _p[n]) * STIFF - (_v[n] - goes) * SETTLE - (_v[n] + her.speed) * AIR + Vector3.DOWN * WEIGHT) * dt
		var aim := along.normalized()
		var way := (_p[n] + v * dt - start).normalized()
		var most := deg_to_rad(MOST[mini(half, 1)])
		if aim.angle_to(way) > most:
			way = aim.rotated(aim.cross(way).normalized(), most)
		_p[n] = start + way * along.length()
	for half in _bones.size() / _around:
		_lie(her, half * _around, share)
	for n in _bones.size():
		_v[n] = (_p[n] - _was[n]) / dt


## One half of the skirt: off her legs, and neither torn apart nor bunched up.
func _lie(her: Springs, first: int, share: float) -> void:
	for i in ROUNDS:
		for n in range(first, first + _around):
			var start := _p[n - _around] if first > 0 else _hung[n].lerp(_start[n], share)
			var to := her.off_legs(_p[n], _out[n])
			to += her.off_legs((start + to) * 0.5, _out[n]) - (start + to) * 0.5
			_p[n] = to
		if _around > 2:
			for n in range(first, first + _around):
				var next := _next(n)
				var by := _p[next] - _p[n]
				var far := maxf(by.length(), 1e-5)
				by *= (far - clampf(far, _least[n], _far[n])) / far * 0.5
				var low := (_p[n] + _p[next]) * 0.5
				var push := her.off_legs(low, (_out[n] + _out[next]).normalized()) - low
				_p[n] += by + push
				_p[next] += push - by
		for n in range(first, first + _around):
			var start := _p[n - _around] if first > 0 else _hung[n].lerp(_start[n], share)
			_p[n] = start + (_p[n] - start).normalized() * _along[n].length()


func _put(sk: Skeleton3D, her: Springs) -> void:
	var back := her.near.affine_inverse()
	var poses: Array[Transform3D] = []
	for n in _bones.size():
		var pose := (sk.get_bone_global_pose(_hips) if n < _around else poses[n - _around]) * _rests[n]
		var was := (pose.basis * _ends[n]).normalized()
		var way := (back * _p[n] - pose.origin).normalized()
		if was.dot(way) < 0.999999:
			pose.basis = Basis(Quaternion(was, way)) * pose.basis
		poses.append(pose)
		sk.set_bone_global_pose(_bones[n], pose)
