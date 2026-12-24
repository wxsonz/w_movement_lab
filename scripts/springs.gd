class_name Springs
extends RefCounted
## Hair and skirt: every bone's end trails behind and is pulled back to where it belongs.

const PULL := {"hair_": 90.0, "skirt_": 150.0}      ## 1/s²
const DRAG := {"hair_": 7.0, "skirt_": 11.0}        ## 1/s
const FAR := {"hair_": 0.28, "skirt_": 0.4}          ## rad from where it belongs
const WIND := {"hair_": 0.35, "skirt_": 0.12}       ## how much of her own speed they feel as wind
const GAP := 0.16                                   ## how far the skirt keeps off the thigh, sine of the angle
const FALL := 5.0                                   ## m/s²

var _sk: Skeleton3D
var _links: Array[Dictionary] = []


func take(sk: Skeleton3D) -> void:
	_sk = sk
	_links.clear()
	var place := {}
	for b in sk.get_bone_count():
		for kind: String in PULL:
			var bone := sk.get_bone_name(b)
			if not bone.begins_with(kind):
				continue
			var next := sk.get_bone_children(b)
			var end := sk.get_bone_rest(next[0]).origin if not next.is_empty() else Vector3(0.0, 0.07, 0.0)
			var up := sk.get_bone_parent(b)
			var flat := sk.get_bone_global_rest(b).origin
			place[b] = _links.size()
			_links.append({"bone": b, "kind": kind, "up": up, "link": place.get(up, -1), "end": end, "at": Vector3.INF, "v": Vector3.ZERO, "root": Vector3.ZERO,
				"out": Vector3(flat.x, 0.0, flat.z).normalized(), "pose": Transform3D.IDENTITY})


func count() -> int:
	return _links.size()


func tick(dt: float, thighs: Array[Vector3]) -> void:
	dt = minf(dt, 0.033)
	var world := _sk.get_global_transform_interpolated()
	var size := world.basis.get_scale().x
	for l in _links:
		var kind: String = l.kind
		var parent: Transform3D = _links[l.link].pose if l.link >= 0 else _sk.get_bone_global_pose(l.up)
		var rest := parent * _sk.get_bone_rest(l.bone)
		var home := (rest.basis * (l.end as Vector3)).normalized()
		if kind == "skirt_":
			home = _over(home, l.out, thighs)
		var long := (l.end as Vector3).length() * size
		var root := world * rest.origin
		var wish := root + (world.basis * home).normalized() * long
		if l.at == Vector3.INF or (l.at as Vector3).distance_to(wish) > 1.5:
			l.at = wish
			l.v = Vector3.ZERO
			l.root = root
		var along: Vector3 = (root - l.root) / dt * (1.0 - (WIND[kind] as float))
		l.root = root
		var v: Vector3 = l.v
		v += ((wish - l.at) * PULL[kind] + Vector3.DOWN * FALL * 0.2) * dt
		v = along + (v - along) * exp(-DRAG[kind] * dt)
		var to: Vector3 = l.at + v * dt - root
		var way := (world.basis.inverse() * to).normalized()
		var away := home.angle_to(way)
		if away > FAR[kind]:
			way = home.slerp(way, FAR[kind] / away)
		if kind == "skirt_":
			way = _over(way, l.out, thighs)
		var now := root + (world.basis * way).normalized() * long
		l.v = (now - l.at) / dt
		l.at = now
		var from := (rest.basis * (l.end as Vector3)).normalized()
		rest.basis = Basis(Quaternion(from, way)) * rest.basis
		l.pose = rest
		_sk.set_bone_pose_rotation(l.bone, (parent.basis.inverse() * rest.basis).get_rotation_quaternion())


## The skirt lies outside the legs: never nearer than the thigh under it.
func _over(way: Vector3, out: Vector3, thighs: Array[Vector3]) -> Vector3:
	var need := 0.0
	var high := -1.0
	for t in thighs:
		if t.dot(out) > need:
			need = t.dot(out)
			high = t.y
	if need > 0.6:                          # she sits: it lies on the thigh
		way = way.slerp((out * need + Vector3.UP * (high + 0.3)).normalized(), smoothstep(0.6, 0.85, need))
	need = minf(need + GAP, 0.92)
	var has := way.dot(out)
	if has >= need:
		return way
	var rest := (way - out * has).normalized()
	return (rest * sqrt(1.0 - need * need) + out * need).normalized()
