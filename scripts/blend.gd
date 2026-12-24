class_name Blend
extends RefCounted
## From one move into the next: what is left of the old pose fades out of the new one, over her whole body.

const FADE := 16.0            ## 1/s

var _bones: PackedInt32Array = []
var _hips := -1
var _last: Array[Quaternion] = []      # her pose as it was last seen
var _left: Array[Quaternion] = []      # what is left of the old one
var _last_at := Vector3.ZERO
var _left_at := Vector3.ZERO


func take(sk: Skeleton3D) -> void:
	_bones.clear()
	_last.clear()
	_left.clear()
	_left_at = Vector3.ZERO
	_hips = sk.find_bone("Hips")
	for b in sk.get_bone_count():
		var bone := sk.get_bone_name(b)
		if not bone.begins_with("hair_") and not bone.begins_with("skirt_"):
			_bones.append(b)


func tick(sk: Skeleton3D, starts: bool, dt: float) -> void:
	var first := _last.is_empty()
	if first:
		_last.resize(_bones.size())
		_left.resize(_bones.size())
		_left.fill(Quaternion.IDENTITY)
	var fade := 1.0 - exp(-FADE * dt)
	for i in _bones.size():
		var pose := sk.get_bone_pose_rotation(_bones[i])
		if starts and not first:
			_left[i] = (pose.inverse() * _last[i]).normalized()
		_left[i] = _left[i].slerp(Quaternion.IDENTITY, fade).normalized()
		_last[i] = (pose * _left[i]).normalized()
		sk.set_bone_pose_rotation(_bones[i], _last[i])
	var at := sk.get_bone_pose_position(_hips)
	if starts and not first:
		_left_at = _last_at - at
	_left_at *= 1.0 - fade
	_last_at = at + _left_at
	sk.set_bone_pose_position(_hips, _last_at)
