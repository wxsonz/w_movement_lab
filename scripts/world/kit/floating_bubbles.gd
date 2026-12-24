class_name FloatingBubbles
extends Node3D

const SLIPSTREAM_MIN_R := 0.82
const SLIPSTREAM_MAX_R := 3.85
const POP_TOUCH_R := 0.80
const POP_DURATION := 0.16
const RESPAWN_DELAY := 0.65

var ambient_count: int = 0
var hero_count: int = 0

var _sphere_mesh: SphereMesh
var _ambient_mat: ShaderMaterial
var _hero_mat: ShaderMaterial
var _ambient_mmi: MultiMeshInstance3D
var _hero_mmi: MultiMeshInstance3D
var _player: Node3D
var _has_prev_pl: bool = false
var _prev_pl_pos: Vector3 = Vector3.ZERO
var _elapsed: float = 0.0

var _emit_pos: PackedVector3Array = PackedVector3Array()
var _emit_rad: PackedFloat32Array = PackedFloat32Array()
var _emit_max_h: PackedFloat32Array = PackedFloat32Array()

var _amb_emit: PackedInt32Array = PackedInt32Array()
var _amb_base_xz: PackedVector2Array = PackedVector2Array()
var _amb_y: PackedFloat32Array = PackedFloat32Array()
var _amb_speed: PackedFloat32Array = PackedFloat32Array()
var _amb_scale: PackedFloat32Array = PackedFloat32Array()
var _amb_phase: PackedFloat32Array = PackedFloat32Array()
var _amb_thick: PackedFloat32Array = PackedFloat32Array()
var _amb_sway_r: PackedFloat32Array = PackedFloat32Array()
var _amb_buf: PackedFloat32Array = PackedFloat32Array()

var _hero_emit: PackedInt32Array = PackedInt32Array()
var _hero_pos: PackedVector3Array = PackedVector3Array()
var _hero_vel: PackedVector3Array = PackedVector3Array()
var _hero_home_xz: PackedVector2Array = PackedVector2Array()
var _hero_rise: PackedFloat32Array = PackedFloat32Array()
var _hero_scale: PackedFloat32Array = PackedFloat32Array()
var _hero_phase: PackedFloat32Array = PackedFloat32Array()
var _hero_thick: PackedFloat32Array = PackedFloat32Array()
var _hero_pop: PackedFloat32Array = PackedFloat32Array()
var _hero_buf: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	_ensure_resources()


func _ready() -> void:
	_ensure_resources()
	set_process(true)


func bind_player(player_node: Node3D) -> void:
	_player = player_node
	_has_prev_pl = false


func setup(emitters: Array[Dictionary], seed_val: int = 7) -> void:
	var pf := BubbleFrame.new()
	pf.emitters = emitters
	pf.seed_val = seed_val
	_ensure_resources()
	_clear_pools()

	if pf.emitters.is_empty():
		return

	_pool_setup(pf)
	_spawn_ambient(pf)
	_spawn_hero(pf)


func _pool_setup(pf: BubbleFrame) -> void:
	pf.rng = RandomNumberGenerator.new()
	pf.rng.seed = int(pf.seed_val) * 1103515245 + 12345

	pf.n_emit = pf.emitters.size()
	_emit_pos.resize(pf.n_emit)
	_emit_rad.resize(pf.n_emit)
	_emit_max_h.resize(pf.n_emit)

	var total_amb := 0
	var total_hero := 0
	var aabb_min := Vector3(1e9, 1e9, 1e9)
	var aabb_max := Vector3(-1e9, -1e9, -1e9)

	for e_i in range(pf.n_emit):
		var ed := pf.emitters[e_i]
		var epos: Vector3 = ed.get("pos", Vector3.ZERO)
		var erad: float = maxf(float(ed.get("radius", 6.0)), 0.5)
		var emax: float = maxf(float(ed.get("max_height", 12.0)), 2.0)
		var eamb: int = maxi(int(ed.get("ambient", 0)), 0)
		var eher: int = maxi(int(ed.get("hero", 0)), 0)

		_emit_pos[e_i] = epos
		_emit_rad[e_i] = erad
		_emit_max_h[e_i] = emax
		total_amb += eamb
		total_hero += eher

		aabb_min = aabb_min.min(epos - Vector3(erad + 2.0, 1.0, erad + 2.0))
		aabb_max = aabb_max.max(epos + Vector3(erad + 2.0, emax + 3.0, erad + 2.0))

	ambient_count = total_amb
	hero_count = total_hero
	pf.pool_aabb = AABB(aabb_min, (aabb_max - aabb_min).max(Vector3(4.0, 4.0, 4.0))).grow(3.0)


func _spawn_ambient(pf: BubbleFrame) -> void:
	if ambient_count > 0:
		_amb_emit.resize(ambient_count)
		_amb_base_xz.resize(ambient_count)
		_amb_y.resize(ambient_count)
		_amb_speed.resize(ambient_count)
		_amb_scale.resize(ambient_count)
		_amb_phase.resize(ambient_count)
		_amb_thick.resize(ambient_count)
		_amb_sway_r.resize(ambient_count)
		_amb_buf.resize(ambient_count * 16)

		var idx := 0
		for e_i in range(pf.n_emit):
			var eamb: int = maxi(int(pf.emitters[e_i].get("ambient", 0)), 0)
			var epos := _emit_pos[e_i]
			var erad := _emit_rad[e_i]
			var emax := _emit_max_h[e_i]
			for _k in range(eamb):
				var ang := pf.rng.randf() * TAU
				var rr := sqrt(pf.rng.randf()) * erad
				_amb_emit[idx] = e_i
				_amb_base_xz[idx] = Vector2(epos.x + cos(ang) * rr, epos.z + sin(ang) * rr)
				_amb_y[idx] = epos.y + pf.rng.randf() * emax
				_amb_speed[idx] = pf.rng.randf_range(0.24, 0.52)
				_amb_scale[idx] = pf.rng.randf_range(0.14, 0.34)
				_amb_phase[idx] = pf.rng.randf()
				_amb_thick[idx] = pf.rng.randf()
				_amb_sway_r[idx] = pf.rng.randf_range(0.25, 0.85)
				idx += 1

		var mm_a := MultiMesh.new()
		mm_a.transform_format = MultiMesh.TRANSFORM_3D
		mm_a.use_custom_data = true
		mm_a.mesh = _sphere_mesh
		mm_a.instance_count = ambient_count

		_ambient_mmi = MultiMeshInstance3D.new()
		_ambient_mmi.name = "AmbientBubbles"
		_ambient_mmi.multimesh = mm_a
		_ambient_mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_ambient_mmi.material_override = _ambient_mat
		_ambient_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ambient_mmi.custom_aabb = pf.pool_aabb
		add_child(_ambient_mmi)


func _spawn_hero(pf: BubbleFrame) -> void:
	if hero_count > 0:
		_hero_emit.resize(hero_count)
		_hero_pos.resize(hero_count)
		_hero_vel.resize(hero_count)
		_hero_home_xz.resize(hero_count)
		_hero_rise.resize(hero_count)
		_hero_scale.resize(hero_count)
		_hero_phase.resize(hero_count)
		_hero_thick.resize(hero_count)
		_hero_pop.resize(hero_count)
		_hero_buf.resize(hero_count * 16)

		var idx := 0
		for e_i in range(pf.n_emit):
			var eher: int = maxi(int(pf.emitters[e_i].get("hero", 0)), 0)
			var epos := _emit_pos[e_i]
			var erad := _emit_rad[e_i]
			var emax := minf(_emit_max_h[e_i], 5.5)
			for _k in range(eher):
				var ang := pf.rng.randf() * TAU
				var rr := sqrt(pf.rng.randf()) * erad
				var hx := epos.x + cos(ang) * rr
				var hz := epos.z + sin(ang) * rr
				var hy := epos.y + pf.rng.randf_range(0.35, maxf(emax, 1.2))
				_hero_emit[idx] = e_i
				_hero_home_xz[idx] = Vector2(hx, hz)
				_hero_pos[idx] = Vector3(hx, hy, hz)
				_hero_vel[idx] = Vector3.ZERO
				_hero_rise[idx] = pf.rng.randf_range(0.16, 0.34)
				_hero_scale[idx] = pf.rng.randf_range(0.26, 0.54)
				_hero_phase[idx] = pf.rng.randf()
				_hero_thick[idx] = pf.rng.randf()
				_hero_pop[idx] = -1.0
				idx += 1

		var mm_h := MultiMesh.new()
		mm_h.transform_format = MultiMesh.TRANSFORM_3D
		mm_h.use_custom_data = true
		mm_h.mesh = _sphere_mesh
		mm_h.instance_count = hero_count

		_hero_mmi = MultiMeshInstance3D.new()
		_hero_mmi.name = "HeroBubbles"
		_hero_mmi.multimesh = mm_h
		_hero_mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_hero_mmi.material_override = _hero_mat
		_hero_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hero_mmi.custom_aabb = pf.pool_aabb
		add_child(_hero_mmi)

	_step_ambient(0.0)
	_step_hero(0.0, false, Vector3.ZERO, Vector3.ZERO)


func _process(delta: float) -> void:
	if ambient_count == 0 and hero_count == 0:
		return
	var dt := minf(delta, 0.05)
	_elapsed += dt

	var has_player := _player != null and is_instance_valid(_player)
	var pl_pos := Vector3.ZERO
	var pl_vel := Vector3.ZERO
	if has_player:
		pl_pos = _player.get_global_transform_interpolated().origin if _player.is_inside_tree() else _player.position
		if _player is CharacterBody3D:
			pl_vel = (_player as CharacterBody3D).velocity
		elif _has_prev_pl and dt > 1e-5:
			pl_vel = (pl_pos - _prev_pl_pos) / dt
		_prev_pl_pos = pl_pos
		_has_prev_pl = true

	if ambient_count > 0 and _ambient_mmi != null:
		_step_ambient(dt)
	if hero_count > 0 and _hero_mmi != null:
		_step_hero(dt, has_player, pl_pos, pl_vel)


func _step_ambient(dt: float) -> void:
	var t := _elapsed
	var buf := _amb_buf
	for i in range(ambient_count):
		var e_i := _amb_emit[i]
		var base_y := _emit_pos[e_i].y
		var max_h := _emit_max_h[e_i]
		var y := _amb_y[i] + _amb_speed[i] * dt
		if y > base_y + max_h:
			y = base_y + fmod(y - base_y, max_h)
		_amb_y[i] = y

		var h_frac := clampf((y - base_y) / max_h, 0.0, 1.0)
		var alpha_env := smoothstep(0.0, 0.12, h_frac) * (1.0 - smoothstep(0.80, 1.0, h_frac))

		var ph := _amb_phase[i]
		var sway_r := _amb_sway_r[i]
		var bxz := _amb_base_xz[i]
		var px := bxz.x + sin(t * 0.72 + ph * TAU) * sway_r
		var pz := bxz.y + cos(t * 0.61 + ph * TAU * 1.3) * sway_r
		var sc := _amb_scale[i]

		var o := i * 16
		buf[o] = sc
		buf[o + 1] = 0.0
		buf[o + 2] = 0.0
		buf[o + 3] = px
		buf[o + 4] = 0.0
		buf[o + 5] = sc
		buf[o + 6] = 0.0
		buf[o + 7] = y
		buf[o + 8] = 0.0
		buf[o + 9] = 0.0
		buf[o + 10] = sc
		buf[o + 11] = pz
		buf[o + 12] = ph
		buf[o + 13] = _amb_thick[i]
		buf[o + 14] = alpha_env
		buf[o + 15] = 0.0

	_ambient_mmi.multimesh.buffer = buf


func _step_hero(dt: float, has_player: bool, pl_pos: Vector3, pl_vel: Vector3) -> void:
	var t := _elapsed
	var buf := _hero_buf
	var pl_torso := pl_pos + Vector3(0.0, 0.95, 0.0)
	var pl_feet := pl_pos + Vector3(0.0, 0.35, 0.0)
	var pl_speed := Vector2(pl_vel.x, pl_vel.z).length()
	var pl_dir := Vector3(pl_vel.x, 0.0, pl_vel.z).normalized() if pl_speed > 0.25 else Vector3.ZERO
	var wake_target := pl_torso - pl_dir * 1.15

	for i in range(hero_count):
		var e_i := _hero_emit[i]
		var epos := _emit_pos[e_i]
		var max_h := minf(_emit_max_h[e_i], 5.5)
		var pop := _hero_pop[i]
		var ph := _hero_phase[i]
		var sc := _hero_scale[i]
		var pos := _hero_pos[i]
		var vel := _hero_vel[i]
		var alpha_env := 1.0
		var pop_shader := 0.0

		if pop >= 0.0:
			pop += dt / POP_DURATION if pop < 1.0 else dt
			if pop < 1.0:
				pop_shader = pop
				pos += vel * dt * 0.4
			elif pop >= 1.0 + RESPAWN_DELAY:
				var home := _hero_home_xz[i]
				pos = Vector3(home.x, epos.y + 0.25, home.y)
				vel = Vector3.ZERO
				pop = -1.0
				pop_shader = 0.0
				alpha_env = 0.0
			else:
				pop_shader = 1.0
				alpha_env = 0.0
			_hero_pop[i] = pop
		else:
			var home := _hero_home_xz[i]
			var breeze := Vector3(
				sin(t * 0.85 + ph * TAU) * 0.35,
				_hero_rise[i],
				cos(t * 0.70 + ph * TAU * 1.2) * 0.35
			)
			var tether := Vector3(home.x - pos.x, 0.0, home.y - pos.z) * 0.28
			vel = vel.lerp(breeze + tether, minf(dt * 2.4, 1.0))

			if has_player:
				var d_torso := pos.distance_to(pl_torso)
				var d_feet := pos.distance_to(pl_feet)
				var d_near := minf(d_torso, d_feet)
				if d_near < POP_TOUCH_R + sc * 0.35:
					_hero_pop[i] = 0.001
					pop_shader = 0.001
				elif d_torso < SLIPSTREAM_MAX_R and d_torso > SLIPSTREAM_MIN_R and pl_speed > 0.6:
					var falloff := 1.0 - (d_torso - SLIPSTREAM_MIN_R) / (SLIPSTREAM_MAX_R - SLIPSTREAM_MIN_R)
					var to_wake := (wake_target - pos)
					if to_wake.length_squared() > 1e-4:
						to_wake = to_wake.normalized()
					var swirl := Vector3(-(pos.z - pl_torso.z), 0.22, pos.x - pl_torso.x)
					if swirl.length_squared() > 1e-4:
						swirl = swirl.normalized()
					var draft_force := clampf(pl_speed * 0.55, 0.4, 4.2) * falloff
					vel += (to_wake * 0.72 + swirl * 0.52 + pl_dir * 0.45) * draft_force * dt * 5.0

			pos += vel * dt
			if pos.y > epos.y + max_h:
				pos = Vector3(home.x, epos.y + 0.22, home.y)
				vel = Vector3.ZERO
			elif pos.y < epos.y + 0.18:
				pos.y = epos.y + 0.18
				vel.y = absf(vel.y) * 0.5

			var h_frac := clampf((pos.y - epos.y) / maxf(max_h, 1.0), 0.0, 1.0)
			alpha_env = smoothstep(0.0, 0.14, h_frac) * (1.0 - smoothstep(0.84, 1.0, h_frac))

		_hero_pos[i] = pos
		_hero_vel[i] = vel

		var o := i * 16
		buf[o] = sc
		buf[o + 1] = 0.0
		buf[o + 2] = 0.0
		buf[o + 3] = pos.x
		buf[o + 4] = 0.0
		buf[o + 5] = sc
		buf[o + 6] = 0.0
		buf[o + 7] = pos.y
		buf[o + 8] = 0.0
		buf[o + 9] = 0.0
		buf[o + 10] = sc
		buf[o + 11] = pos.z
		buf[o + 12] = ph
		buf[o + 13] = _hero_thick[i]
		buf[o + 14] = alpha_env
		buf[o + 15] = pop_shader

	_hero_mmi.multimesh.buffer = buf


func _clear_pools() -> void:
	ambient_count = 0
	hero_count = 0
	if _ambient_mmi != null:
		remove_child(_ambient_mmi)
		_ambient_mmi.queue_free()
		_ambient_mmi = null
	if _hero_mmi != null:
		remove_child(_hero_mmi)
		_hero_mmi.queue_free()
		_hero_mmi = null


func _ensure_resources() -> void:
	if _sphere_mesh == null:
		_sphere_mesh = SphereMesh.new()
		_sphere_mesh.radius = 0.5
		_sphere_mesh.height = 1.0
		_sphere_mesh.radial_segments = 16
		_sphere_mesh.rings = 10

	if _ambient_mat == null:
		var sh: Shader = load("res://shaders/world/iridescent_bubble.gdshader")
		_ambient_mat = ShaderMaterial.new()
		_ambient_mat.shader = sh
		_ambient_mat.set_shader_parameter(&"brightness", 0.88)

		_hero_mat = ShaderMaterial.new()
		_hero_mat.shader = sh
		_hero_mat.set_shader_parameter(&"brightness", 1.15)
