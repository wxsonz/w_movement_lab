class_name DustFX
extends MultiMeshInstance3D

const MAX := 256
const SHADER := preload("res://shaders/dust_puff.gdshader")
const NOWHERE := Transform3D(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)

var damping := 4.5
var rise := 0.35
var life_range := Vector2(0.45, 0.80)
var spread := 1.0
var floor_y := -INF

var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
var _age := PackedFloat32Array()
var _life := PackedFloat32Array()
var _size := PackedFloat32Array()
var _seed := PackedFloat32Array()
var _next := 0
var _back := 0
var _alive := 0
var _rng := RandomNumberGenerator.new()
var num := DustFXNumbers.new()


func _init() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pos.resize(MAX)
	_vel.resize(MAX)
	_age.resize(MAX)
	_life.resize(MAX)
	_size.resize(MAX)
	_seed.resize(MAX)
	_age.fill(-1.0)
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = MAX
	mm.visible_instance_count = 0
	for i in MAX:
		mm.set_instance_transform(i, NOWHERE)
	multimesh = mm
	_rng.seed = 7


func _ready() -> void:
	global_transform = Transform3D.IDENTITY


func puff(at: Vector3, size := 1.0, push := Vector3.ZERO, count := 0) -> void:
	var n := count if count > 0 else clampi(int(round(num.puff_count_base + num.puff_count_per_size * size)), 3, 12)
	for k in n:
		var i := _next
		_next = (_next + 1) % MAX
		_back = mini(_back + 1, MAX)
		if _age[i] < 0.0:
			_alive += 1
		var a := _rng.randf() * TAU
		var out := Vector3(cos(a), 0.0, sin(a))
		_pos[i] = at + out * _rng.randf_range(num.puff_spawn_r_min_m, num.puff_spawn_r_max_m) * size
		_vel[i] = out * _rng.randf_range(num.puff_out_speed_min, num.puff_out_speed_max) * size * spread + Vector3.UP * _rng.randf_range(num.puff_up_speed_min, num.puff_up_speed_max) * size + push
		_age[i] = 0.0
		_life[i] = _rng.randf_range(life_range.x, life_range.y) * lerpf(1.0, num.puff_life_scale_big, clampf(size - 1.0, 0.0, 1.0))
		_size[i] = _rng.randf_range(num.puff_size_min_m, num.puff_size_max_m) * size
		_seed[i] = _rng.randf()


func alive() -> int:
	return _alive


func _process(delta: float) -> void:
	if _alive == 0:
		return
	var mm := multimesh
	var drag := exp(-damping * delta)
	var lift := Vector3.UP * rise * delta
	var swell_start := num.puff_swell_start
	var swell_gain := num.puff_swell_gain
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	_alive = 0
	var oldest := 0
	for back in range(_back, 0, -1):
		var i := posmod(_next - back, MAX)
		var age := _age[i]
		if age < 0.0:
			continue
		age += delta
		var life := _life[i]
		var v := _vel[i] * drag + lift
		var p := _pos[i] + v * delta
		if age >= life or p.y < floor_y:
			_age[i] = -1.0
			mm.set_instance_transform(i, NOWHERE)
			continue
		_age[i] = age
		_vel[i] = v
		_pos[i] = p
		oldest = maxi(oldest, back)
		var t := age / life
		var s := _size[i] * (swell_start + swell_gain * (1.0 - (1.0 - t) * (1.0 - t)))
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * s), p))
		mm.set_instance_custom_data(i, Color(t, _seed[i], 0.0, 0.0))
		lo = lo.min(p - Vector3.ONE * s)
		hi = hi.max(p + Vector3.ONE * s)
		_alive += 1
	_back = oldest
	mm.visible_instance_count = MAX if _alive > 0 else 0
	if _alive > 0:
		custom_aabb = AABB(lo, hi - lo)
