class_name TideflatWater
extends RefCounted

const WATER_LEVEL := 0.62
const BAR_SCALE := 0.022
const SPAWN_DRY := Vector3(0.0, 0.0, 5.5)
const WADE_DEPTH := 0.30


static func depth01(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var depth_n := _fbm(p * BAR_SCALE, 4)
	var sp_warp := (_noise(p * 0.35) - 0.5) * 3.0
	var dry_spawn := 1.0 - _smoothstep(SPAWN_DRY.z, SPAWN_DRY.z + 3.0, (p - Vector2(SPAWN_DRY.x, SPAWN_DRY.y)).length() + sp_warp)
	var bar := maxf(depth_n, dry_spawn * 0.9)
	if bar >= WATER_LEVEL:
		return 0.0
	return clampf((WATER_LEVEL - bar) / 0.25, 0.0, 1.0)


static func water_depth(x: float, z: float) -> float:
	return depth01(x, z) * WADE_DEPTH


static func water_y(_x: float, _z: float) -> float:
	return 0.0


static func _fract(v: float) -> float:
	return v - floorf(v)


static func _hash2(p: Vector2) -> float:
	var p3 := Vector3(_fract(p.x * 0.1031), _fract(p.y * 0.1031), _fract(p.x * 0.1031))
	p3 += Vector3.ONE * p3.dot(Vector3(p3.y, p3.z, p3.x) + Vector3.ONE * 33.33)
	return _fract((p3.x + p3.y) * p3.z)


static func _noise(p: Vector2) -> float:
	var i := Vector2(floorf(p.x), floorf(p.y))
	var f := p - i
	var u := f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	var a := _hash2(i)
	var b := _hash2(i + Vector2(1.0, 0.0))
	var c := _hash2(i + Vector2(0.0, 1.0))
	var d := _hash2(i + Vector2(1.0, 1.0))
	return lerpf(lerpf(a, b, u.x), lerpf(c, d, u.x), u.y)


static func _fbm(p: Vector2, octaves: int) -> float:
	var v := 0.0
	var amp := 0.5
	var norm := 0.0
	var q := p
	for i in octaves:
		v += amp * _noise(q)
		norm += amp
		q = q * 2.07 + Vector2(17.2, 9.4)
		amp *= 0.5
	return v / maxf(norm, 1e-4)


static func _smoothstep(e0: float, e1: float, x: float) -> float:
	var t := clampf((x - e0) / (e1 - e0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)
