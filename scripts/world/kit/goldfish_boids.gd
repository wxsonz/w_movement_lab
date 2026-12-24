class_name GoldfishSwarm
extends Node3D

const R_SEP := 0.90
const R_SEP_SQ := R_SEP * R_SEP
const R_ALIGN := 2.65
const R_ALIGN_SQ := R_ALIGN * R_ALIGN
const R_COH := 3.50
const R_COH_SQ := R_COH * R_COH
const R_PLAYER := 4.50
const R_PLAYER_SQ := R_PLAYER * R_PLAYER

const W_SEP := 2.45
const W_ALIGN := 1.15
const W_COH := 0.92
const W_ATTRACT := 1.75
const W_BOUNDS := 3.60
const W_OBSTACLE := 4.40
const W_PLAYER := 5.20

const MIN_SPEED := 1.85
const MAX_SPEED := 4.40
const BURST_SPEED := 6.60
const MAX_PITCH_SIN := 0.5736
const MAX_TURN_RATE := 3.80

const PAD_MIN_X := -175.0
const PAD_MAX_X := -65.0
const PAD_MIN_Z := 95.0
const PAD_MAX_Z := 145.0

var total_fish_count: int = 0
var school_count: int = 0

var _fish_mesh: ArrayMesh
var _fish_mat: ShaderMaterial
var _player: Node3D
var _has_prev_pl: bool = false
var _prev_pl_pos: Vector3 = Vector3.ZERO
var _schools: Array[SchoolData] = []
var _avoid_cyls: Array[Vector4] = []
var _frame_tick: int = 0


class SchoolData:
	var school_name: String = ""
	var count: int = 0
	var waypoints: PackedVector3Array = PackedVector3Array()
	var pos: PackedVector3Array = PackedVector3Array()
	var vel: PackedVector3Array = PackedVector3Array()
	var boid_acc: PackedVector3Array = PackedVector3Array()
	var phase: PackedFloat32Array = PackedFloat32Array()
	var speed_boost: PackedFloat32Array = PackedFloat32Array()
	var morph: PackedFloat32Array = PackedFloat32Array()
	var glow: PackedFloat32Array = PackedFloat32Array()
	var fish_scale: PackedFloat32Array = PackedFloat32Array()
	var bank: PackedFloat32Array = PackedFloat32Array()
	var buf: PackedFloat32Array = PackedFloat32Array()
	var sep_acc: PackedVector3Array = PackedVector3Array()
	var ali_acc: PackedVector3Array = PackedVector3Array()
	var coh_acc: PackedVector3Array = PackedVector3Array()
	var n_ali: PackedInt32Array = PackedInt32Array()
	var n_coh: PackedInt32Array = PackedInt32Array()
	var mmi: MultiMeshInstance3D
	var interest: Interest
	var leader_t: float = 0.0
	var orbit_rate: float = 0.075
	var min_y: float = 1.4
	var max_y: float = 14.0
	var centroid: Vector3 = Vector3.ZERO


func _init() -> void:
	_ensure_resources()


func _ready() -> void:
	_ensure_resources()
	set_process(true)


func bind_player(player_node: Node3D) -> void:
	_player = player_node
	_has_prev_pl = false


func add_avoid_cylinder(center_xz: Vector2, radius: float, max_y: float) -> void:
	if radius <= 0.0:
		return
	_avoid_cyls.append(Vector4(center_xz.x, center_xz.y, radius, max_y))


func add_school(
	school_name: String,
	waypoints: Array[Vector3],
	count: int = 28,
	interest_level: Interest.Level = Interest.Level.MID,
	reach: float = 20.0,
	seed_val: int = 7
) -> void:
	_ensure_resources()
	if count <= 0 or waypoints.is_empty():
		return

	var rng := RandomNumberGenerator.new()
	rng.seed = int(seed_val) * 2654435761 + school_name.hash()

	var s := SchoolData.new()
	s.school_name = school_name
	s.count = count
	s.waypoints.resize(waypoints.size())
	var wp_min := Vector3(1e9, 1e9, 1e9)
	var wp_max := Vector3(-1e9, -1e9, -1e9)
	var total_len := 0.0

	for i in range(waypoints.size()):
		var wp := waypoints[i]
		s.waypoints[i] = wp
		wp_min = wp_min.min(wp)
		wp_max = wp_max.max(wp)
		var nxt := waypoints[(i + 1) % waypoints.size()]
		total_len += wp.distance_to(nxt)

	s.min_y = maxf(1.25, wp_min.y - 2.0)
	s.max_y = maxf(s.min_y + 4.0, wp_max.y + 4.5)
	if total_len > 1.0:
		s.orbit_rate = clampf(2.6 / total_len, 0.025, 0.18)
	else:
		s.orbit_rate = 0.08
	s.leader_t = rng.randf()

	s.pos.resize(count)
	s.vel.resize(count)
	s.boid_acc.resize(count)
	s.phase.resize(count)
	s.speed_boost.resize(count)
	s.morph.resize(count)
	s.glow.resize(count)
	s.fish_scale.resize(count)
	s.bank.resize(count)
	s.buf.resize(count * 16)
	s.sep_acc.resize(count)
	s.ali_acc.resize(count)
	s.coh_acc.resize(count)
	s.n_ali.resize(count)
	s.n_coh.resize(count)

	var centroid_sum := Vector3.ZERO
	for i in range(count):
		var frac := float(i) / float(maxi(count, 1))
		var t_init := fposmod(s.leader_t - frac * 0.28, 1.0)
		var base_p := _sample_orbit(s.waypoints, t_init)
		var jitter := Vector3(rng.randf_range(-2.2, 2.2), rng.randf_range(-0.9, 0.9), rng.randf_range(-2.2, 2.2))
		var p := base_p + jitter
		p.y = clampf(p.y, s.min_y, s.max_y)
		s.pos[i] = p
		centroid_sum += p

		var ahead := _sample_orbit(s.waypoints, fposmod(t_init + 0.03, 1.0))
		var tangent := (ahead - base_p)
		if tangent.length_squared() < 1e-4:
			tangent = Vector3(cos(frac * TAU), 0.0, sin(frac * TAU))
		s.vel[i] = tangent.normalized() * rng.randf_range(2.2, 3.4)

		s.phase[i] = rng.randf()
		s.speed_boost[i] = 1.0
		var m_pick := rng.randf()
		if m_pick < 0.45:
			s.morph[i] = rng.randf_range(0.0, 0.20)
		elif m_pick < 0.78:
			s.morph[i] = rng.randf_range(0.38, 0.62)
		else:
			s.morph[i] = rng.randf_range(0.80, 1.0)
		s.glow[i] = rng.randf_range(0.95, 1.42)
		s.fish_scale[i] = rng.randf_range(0.72, 1.16)
		s.bank[i] = 0.0

	s.centroid = centroid_sum / float(count)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _fish_mesh
	mm.instance_count = count

	var mmi := MultiMeshInstance3D.new()
	mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mmi.name = "School_%s" % school_name
	mmi.multimesh = mm
	mmi.material_override = _fish_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var orbit_aabb := AABB(wp_min, (wp_max - wp_min).max(Vector3(4.0, 3.0, 4.0))).grow(8.5)
	mmi.custom_aabb = orbit_aabb
	add_child(mmi)
	s.mmi = mmi

	if _is_school_pad_safe(s.waypoints, reach):
		var it := Interest.new()
		var lvl_prefix := "High" if interest_level == Interest.Level.HIGH else ("Mid" if interest_level == Interest.Level.MID else "Low")
		it.name = "%s_Goldfish_%s" % [lvl_prefix, school_name]
		it.level = interest_level
		it.reach = reach
		add_child(it, true)
		if it.is_inside_tree():
			it.global_position = s.centroid
		else:
			it.position = s.centroid
		s.interest = it

	_pack_school_buffer(s)
	_schools.append(s)
	school_count = _schools.size()
	total_fish_count += count


func _process(delta: float) -> void:
	if _schools.is_empty():
		return
	var dt := minf(delta, 0.05)
	if dt <= 1e-5:
		return

	var has_player := _player != null and is_instance_valid(_player)
	var pl_torso := Vector3.ZERO
	var pl_speed := 0.0
	if has_player:
		var pl_pos := _player.get_global_transform_interpolated().origin if _player.is_inside_tree() else _player.position
		pl_torso = pl_pos + Vector3(0.0, 1.10, 0.0)
		if _player is CharacterBody3D:
			pl_speed = (_player as CharacterBody3D).velocity.length()
		elif _has_prev_pl:
			pl_speed = (pl_pos - _prev_pl_pos).length() / dt
		_prev_pl_pos = pl_pos
		_has_prev_pl = true

	var cyl_n := _avoid_cyls.size()
	var smooth_k := 1.0 - exp(-dt * 3.5)
	_frame_tick += 1

	for s_idx in range(_schools.size()):
		_school_tick(s_idx, dt, has_player, pl_torso, pl_speed, cyl_n, smooth_k)


func _school_tick(s_idx: int, dt: float, has_player: bool, pl_torso: Vector3, pl_speed: float, cyl_n: int, smooth_k: float) -> void:
	var pf := SchoolFrame.new()
	pf.cyl_n = cyl_n
	pf.dt = dt
	pf.has_player = has_player
	pf.pl_speed = pl_speed
	pf.pl_torso = pl_torso
	pf.s_idx = s_idx
	pf.smooth_k = smooth_k
	pf.s = _schools[pf.s_idx]
	pf.s.leader_t = fposmod(pf.s.leader_t + pf.s.orbit_rate * pf.dt, 1.0)
	pf.n = pf.s.count
	pf.positions = pf.s.pos
	pf.velocities = pf.s.vel
	pf.boid_acc = pf.s.boid_acc
	pf.boosts = pf.s.speed_boost
	pf.banks = pf.s.bank
	pf.phases = pf.s.phase
	pf.morphs = pf.s.morph
	pf.glows = pf.s.glow
	pf.scales = pf.s.fish_scale
	pf.buf = pf.s.buf
	pf.wps = pf.s.waypoints
	pf.min_y = pf.s.min_y
	pf.max_y = pf.s.max_y

	_school_flock(pf)
	_school_fish(pf)
	_school_interest(pf)


func _school_flock(pf: SchoolFrame) -> void:
	if ((_frame_tick + pf.s_idx) & 1) == 0:
		var sep_a := pf.s.sep_acc
		var ali_a := pf.s.ali_acc
		var coh_a := pf.s.coh_acc
		var na := pf.s.n_ali
		var nc := pf.s.n_coh
		sep_a.fill(Vector3.ZERO)
		ali_a.fill(Vector3.ZERO)
		coh_a.fill(Vector3.ZERO)
		na.fill(0)
		nc.fill(0)

		for i in range(pf.n - 1):
			var pi := pf.positions[i]
			var vi := pf.velocities[i]
			var pix := pi.x
			var piy := pi.y
			var piz := pi.z
			for j in range(i + 1, pf.n):
				var pj := pf.positions[j]
				var dx := pix - pj.x
				if dx > R_COH or dx < -R_COH:
					continue
				var dz := piz - pj.z
				if dz > R_COH or dz < -R_COH:
					continue
				var dy := piy - pj.y
				var d2 := dx * dx + dy * dy + dz * dz
				if d2 < R_COH_SQ and d2 > 1e-6:
					coh_a[i] += pj
					coh_a[j] += pi
					nc[i] += 1
					nc[j] += 1
					if d2 < R_ALIGN_SQ:
						var vj := pf.velocities[j]
						ali_a[i] += vj
						ali_a[j] += vi
						na[i] += 1
						na[j] += 1
						if d2 < R_SEP_SQ:
							var d := sqrt(d2)
							var su := 1.0 - (d / R_SEP)
							var s_mag := (su * su * 2.5) / maxf(d, 0.05)
							var sv := Vector3(dx * s_mag, dy * s_mag, dz * s_mag)
							sep_a[i] += sv
							sep_a[j] -= sv

		for i in range(pf.n):
			var b_acc := sep_a[i] * W_SEP
			var cnt_a := na[i]
			if cnt_a > 0:
				var avg_v := ali_a[i] / float(cnt_a)
				if avg_v.length_squared() > 1e-4:
					b_acc += (avg_v.normalized() * MAX_SPEED - pf.velocities[i]) * (W_ALIGN * 0.45)
			var cnt_c := nc[i]
			if cnt_c > 0:
				b_acc += (coh_a[i] / float(cnt_c) - pf.positions[i]) * W_COH
			pf.boid_acc[i] = b_acc

	pf.centroid_acc = Vector3.ZERO
	pf.inv_n = 1.0 / float(pf.n)


func _school_fish(pf: SchoolFrame) -> void:
	for i in range(pf.n):
		_fish_tick(i, pf)

	pf.s.mmi.multimesh.buffer = pf.buf
	pf.s.centroid = pf.centroid_acc * pf.inv_n


func _fish_tick(i: int, pf: SchoolFrame) -> void:
	var ff := FishFrame.new()
	ff.i = i
	ff.pf = pf
	ff.pi = ff.pf.positions[ff.i]
	ff.vi = ff.pf.velocities[ff.i]
	ff.acc = ff.pf.boid_acc[ff.i]

	var t_fish := fposmod(ff.pf.s.leader_t - float(ff.i) * ff.pf.inv_n * 0.16, 1.0)
	var target := _sample_orbit(ff.pf.wps, t_fish)
	var to_target := target - ff.pi
	var td := to_target.length()
	if td > 0.2:
		var pull := minf(td * 0.45, 3.2)
		ff.acc += (to_target / td) * (pull * W_ATTRACT)

	_fish_corridor(ff)
	_fish_pillars(ff)
	_fish_player(ff)
	_fish_integrate(ff)
	_fish_bank(ff)
	_fish_pack(ff)


func _fish_corridor(ff: FishFrame) -> void:
	var y_margin := 1.2
	if ff.pi.y < ff.pf.min_y + y_margin:
		var yu := clampf((ff.pf.min_y + y_margin - ff.pi.y) / y_margin, 0.0, 1.0)
		ff.acc.y += yu * yu * (W_BOUNDS * 1.8)
	elif ff.pi.y > ff.pf.max_y - y_margin:
		var yu := clampf((ff.pi.y - (ff.pf.max_y - y_margin)) / y_margin, 0.0, 1.0)
		ff.acc.y -= yu * yu * (W_BOUNDS * 1.8)


func _fish_pillars(ff: FishFrame) -> void:
	for c_i in range(ff.pf.cyl_n):
		var cyl := _avoid_cyls[c_i]
		var top_clear := cyl.w + 1.2
		if ff.pi.y > top_clear:
			continue
		var y_fade := clampf((top_clear - ff.pi.y) / 1.4, 0.0, 1.0)
		y_fade = y_fade * y_fade * (3.0 - 2.0 * y_fade)
		var dx := ff.pi.x - cyl.x
		var dz := ff.pi.z - cyl.y
		var safe_r := cyl.z + 1.85
		var cd2 := dx * dx + dz * dz
		if cd2 < safe_r * safe_r:
			var cd := sqrt(cd2)
			var nx := 1.0
			var nz := 0.0
			if cd > 1e-4:
				nx = dx / cd
				nz = dz / cd
			elif ff.vi.x * ff.vi.x + ff.vi.z * ff.vi.z > 1e-4:
				var hinv := 1.0 / sqrt(ff.vi.x * ff.vi.x + ff.vi.z * ff.vi.z)
				nx = -ff.vi.z * hinv
				nz = ff.vi.x * hinv
			var u := clampf(1.0 - cd / safe_r, 0.0, 1.0)
			var falloff := u * u * y_fade
			var tx := -nz
			var tz := nx
			if ff.vi.x * tx + ff.vi.z * tz < 0.0:
				tx = -tx
				tz = -tz
			var radial_w := falloff * (W_OBSTACLE * 2.4)
			var slide_w := falloff * (W_OBSTACLE * 2.0)
			ff.acc.x += nx * radial_w + tx * slide_w
			ff.acc.z += nz * radial_w + tz * slide_w
			if ff.pi.y > cyl.w - 1.5:
				ff.acc.y += falloff * 1.6


func _fish_player(ff: FishFrame) -> void:
	ff.boost = ff.pf.boosts[ff.i]
	if ff.pf.has_player:
		var to_fish := ff.pi - ff.pf.pl_torso
		var pd2 := to_fish.length_squared()
		if pd2 < R_PLAYER_SQ:
			var pd := sqrt(maxf(pd2, 1e-4))
			var falloff := 1.0 - (pd / R_PLAYER)
			var falloff_sq := falloff * falloff
			var radial := to_fish / pd
			var swirl := Vector3(-to_fish.z, 0.14 * pd, to_fish.x)
			if swirl.length_squared() > 1e-4:
				swirl = swirl.normalized()
			var swirl_strength := 0.55 + clampf(ff.pf.pl_speed * 0.18, 0.0, 1.4)
			ff.acc += (radial * 1.15 + swirl * swirl_strength) * (falloff_sq * W_PLAYER * 2.4)
			var target_boost := 1.0 + 1.15 * falloff_sq
			if target_boost > ff.boost:
				ff.boost = lerpf(ff.boost, target_boost, minf(ff.pf.dt * 8.0, 1.0))

	ff.boost = maxf(1.0, ff.boost - ff.pf.dt * 1.05)
	ff.pf.boosts[ff.i] = ff.boost


func _fish_integrate(ff: FishFrame) -> void:
	var old_sp := ff.vi.length()
	ff.old_dir = ff.vi / old_sp if old_sp > 1e-4 else Vector3.FORWARD
	var raw_v := ff.vi + ff.acc * ff.pf.dt
	var raw_sp := raw_v.length()
	var max_sp := lerpf(MAX_SPEED, BURST_SPEED, clampf(ff.boost - 1.0, 0.0, 1.0))
	var target_dir := ff.old_dir
	var target_sp := MIN_SPEED
	if raw_sp > 1e-4:
		var clamped_y := clampf(raw_v.y, -raw_sp * MAX_PITCH_SIN, raw_sp * MAX_PITCH_SIN)
		if absf(clamped_y - raw_v.y) > 1e-4:
			raw_v.y = clamped_y
			raw_sp = maxf(raw_v.length(), 1e-4)
		target_dir = raw_v / raw_sp
		target_sp = clampf(raw_sp, MIN_SPEED, max_sp)

	if ff.pi.y < 1.45 and target_dir.y < 0.0:
		var floor_t := clampf((1.45 - ff.pi.y) / 0.55, 0.0, 1.0)
		target_dir.y = lerpf(target_dir.y, 0.05, floor_t)
		target_dir = target_dir.normalized()

	var dir_dot := clampf(ff.old_dir.dot(target_dir), -1.0, 1.0)
	var angle := acos(dir_dot)
	var max_ang := MAX_TURN_RATE * ff.pf.dt
	ff.fwd = target_dir
	if angle > max_ang and angle > 1e-4:
		ff.fwd = ff.old_dir.slerp(target_dir, max_ang / angle).normalized()
	var sp := lerpf(old_sp, target_sp, minf(ff.pf.dt * 8.0, 1.0)) if old_sp > 1e-4 else target_sp
	ff.new_v = ff.fwd * sp

	ff.new_p = ff.pi + ff.new_v * ff.pf.dt
	if ff.new_p.y < 0.85:
		ff.new_p.y = 0.85
		if ff.new_v.y < 0.0:
			ff.new_v.y = 0.0
			if ff.new_v.length_squared() > 1e-4:
				ff.fwd = ff.new_v.normalized()
				ff.new_v = ff.fwd * sp


func _fish_bank(ff: FishFrame) -> void:
	ff.bz = -ff.fwd
	ff.bx = Vector3.UP.cross(ff.bz)
	if ff.bx.length_squared() < 1e-5:
		ff.bx = Vector3.RIGHT
	else:
		ff.bx = ff.bx.normalized()
	var lat_turn := ((ff.fwd - ff.old_dir) / ff.pf.dt).dot(-ff.bx)
	ff.bk = lerpf(ff.pf.banks[ff.i], clampf(-lat_turn * 0.24, -0.55, 0.55), minf(ff.pf.dt * 6.0, 1.0))
	ff.pf.banks[ff.i] = ff.bk
	ff.pf.positions[ff.i] = ff.new_p
	ff.pf.velocities[ff.i] = ff.new_v
	ff.pf.centroid_acc += ff.new_p


func _fish_pack(ff: FishFrame) -> void:
	var by := ff.bz.cross(ff.bx).normalized()
	if absf(ff.bk) > 0.002:
		var cb := cos(ff.bk)
		var sb := sin(ff.bk)
		var rbx := ff.bx * cb + by * sb
		by = -ff.bx * sb + by * cb
		ff.bx = rbx

	var sc := ff.pf.scales[ff.i]
	var o := ff.i * 16
	ff.pf.buf[o] = ff.bx.x * sc
	ff.pf.buf[o + 1] = by.x * sc
	ff.pf.buf[o + 2] = ff.bz.x * sc
	ff.pf.buf[o + 3] = ff.new_p.x
	ff.pf.buf[o + 4] = ff.bx.y * sc
	ff.pf.buf[o + 5] = by.y * sc
	ff.pf.buf[o + 6] = ff.bz.y * sc
	ff.pf.buf[o + 7] = ff.new_p.y
	ff.pf.buf[o + 8] = ff.bx.z * sc
	ff.pf.buf[o + 9] = by.z * sc
	ff.pf.buf[o + 10] = ff.bz.z * sc
	ff.pf.buf[o + 11] = ff.new_p.z
	ff.pf.buf[o + 12] = ff.pf.phases[ff.i]
	ff.pf.buf[o + 13] = ff.boost
	ff.pf.buf[o + 14] = ff.pf.morphs[ff.i]
	ff.pf.buf[o + 15] = ff.pf.glows[ff.i]


func _school_interest(pf: SchoolFrame) -> void:
	if pf.s.interest != null and is_instance_valid(pf.s.interest):
		if pf.s.interest.is_inside_tree():
			pf.s.interest.global_position = pf.s.interest.global_position.lerp(pf.s.centroid, pf.smooth_k)
		else:
			pf.s.interest.position = pf.s.interest.position.lerp(pf.s.centroid, pf.smooth_k)


func _pack_school_buffer(s: SchoolData) -> void:
	var n := s.count
	var buf := s.buf
	var positions := s.pos
	var velocities := s.vel
	var phases := s.phase
	var boosts := s.speed_boost
	var morphs := s.morph
	var glows := s.glow
	var scales := s.fish_scale
	var banks := s.bank

	for i in range(n):
		var p := positions[i]
		var v := velocities[i]
		var sc := scales[i]

		var fwd := v.normalized() if v.length_squared() > 1e-6 else Vector3.FORWARD
		var bz := -fwd
		var bx := Vector3.UP.cross(bz)
		if bx.length_squared() < 1e-5:
			bx = Vector3.RIGHT
		else:
			bx = bx.normalized()
		var by := bz.cross(bx).normalized()

		var bk := banks[i]
		if absf(bk) > 0.002:
			var cb := cos(bk)
			var sb := sin(bk)
			var rbx := bx * cb + by * sb
			var rby := -bx * sb + by * cb
			bx = rbx
			by = rby

		bx *= sc
		by *= sc
		bz *= sc

		var o := i * 16
		buf[o] = bx.x
		buf[o + 1] = by.x
		buf[o + 2] = bz.x
		buf[o + 3] = p.x
		buf[o + 4] = bx.y
		buf[o + 5] = by.y
		buf[o + 6] = bz.y
		buf[o + 7] = p.y
		buf[o + 8] = bx.z
		buf[o + 9] = by.z
		buf[o + 10] = bz.z
		buf[o + 11] = p.z
		buf[o + 12] = phases[i]
		buf[o + 13] = boosts[i]
		buf[o + 14] = morphs[i]
		buf[o + 15] = glows[i]

	s.mmi.multimesh.buffer = buf


func _sample_orbit(wps: PackedVector3Array, t_norm: float) -> Vector3:
	var n := wps.size()
	if n == 1:
		var ang := t_norm * TAU
		return wps[0] + Vector3(cos(ang) * 4.5, sin(ang * 2.0) * 0.8, sin(ang) * 4.5)
	if n == 2:
		var ang := t_norm * TAU
		var mid := (wps[0] + wps[1]) * 0.5
		var half := (wps[1] - wps[0]) * 0.5
		var side := Vector3(-half.z, 0.0, half.x).normalized() * maxf(half.length() * 0.45, 2.5)
		return mid + half * cos(ang) + side * sin(ang)

	var u := fposmod(t_norm, 1.0) * float(n)
	var i1 := int(floorf(u)) % n
	var f: float = u - floorf(u)
	var i0 := (i1 - 1 + n) % n
	var i2 := (i1 + 1) % n
	var i3 := (i1 + 2) % n

	var p0 := wps[i0]
	var p1 := wps[i1]
	var p2 := wps[i2]
	var p3 := wps[i3]

	var f2 := f * f
	var f3 := f2 * f
	return 0.5 * (
		(2.0 * p1)
		+ (-p0 + p2) * f
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * f2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * f3
	)


func _is_school_pad_safe(wps: PackedVector3Array, reach: float) -> bool:
	var min_clear := maxf(50.0, reach)
	for wp in wps:
		var dx := maxf(0.0, maxf(PAD_MIN_X - wp.x, wp.x - PAD_MAX_X))
		var dz := maxf(0.0, maxf(PAD_MIN_Z - wp.z, wp.z - PAD_MAX_Z))
		if sqrt(dx * dx + dz * dz) < min_clear:
			return false
	return true


func _ensure_resources() -> void:
	if _fish_mesh == null:
		_fish_mesh = _build_ryukin_mesh()
	if _fish_mat == null:
		_fish_mat = ShaderMaterial.new()
		_fish_mat.shader = load("res://shaders/world/goldfish_boids.gdshader")


func _build_ryukin_mesh() -> ArrayMesh:
	var pf := FishMeshFrame.new()
	pf.st = SurfaceTool.new()
	pf.st.begin(Mesh.PRIMITIVE_TRIANGLES)

	_body_loft(pf)
	_fins_dorsal_pectoral(pf)
	_tail_veil(pf)
	return pf.st.commit()


func _body_loft(pf: FishMeshFrame) -> void:
	var profile: Array[Vector4] = [
		Vector4(-0.35, 0.008, 0.008, -0.015),
		Vector4(-0.29, 0.058, 0.056, -0.008),
		Vector4(-0.21, 0.098, 0.098,  0.004),
		Vector4(-0.11, 0.130, 0.140,  0.016),
		Vector4( 0.00, 0.126, 0.146,  0.014),
		Vector4( 0.09, 0.092, 0.110,  0.006),
		Vector4( 0.16, 0.044, 0.056,  0.000),
		Vector4( 0.21, 0.018, 0.028,  0.000),
	]
	var rad_seg := 10
	var ring_verts: Array = []

	for r_i in range(profile.size()):
		var pr := profile[r_i]
		var z := pr.x
		var rx := pr.y
		var ry := pr.z
		var yc := pr.w
		var z_norm := clampf((z + 0.35) / 1.07, 0.0, 1.0)
		var ring: Array = []
		for s_i in range(rad_seg):
			var ang := (float(s_i) / float(rad_seg)) * TAU
			var ca := cos(ang)
			var sa := sin(ang)
			var y_mod := ry * (1.06 if sa < 0.0 else 0.96)
			var vx := ca * rx
			var vy := yc + sa * y_mod
			var pos := Vector3(vx, vy, z)
			var nrm := Vector3(ca / maxf(rx, 0.02), sa / maxf(y_mod, 0.02), -0.18 if r_i < 2 else (0.15 if r_i > 5 else 0.0)).normalized()
			var uv := Vector2(z_norm, clampf(0.5 + sa * 0.5, 0.0, 1.0))
			var spine_flex := pow(z_norm, 1.45)
			var is_eye := 0.0
			if r_i == 2 and absf(ca) > 0.72 and sa > -0.15 and sa < 0.55:
				is_eye = 1.0
			var col := Color(spine_flex, 0.0, 0.0, is_eye)
			ring.append([pos, nrm, uv, col])
		ring_verts.append(ring)

	for r_i in range(profile.size() - 1):
		var r0: Array = ring_verts[r_i]
		var r1: Array = ring_verts[r_i + 1]
		for s_i in range(rad_seg):
			var s_nxt := (s_i + 1) % rad_seg
			_emit_tri(pf.st, r0[s_i], r1[s_i], r1[s_nxt])
			_emit_tri(pf.st, r0[s_i], r1[s_nxt], r0[s_nxt])


func _fins_dorsal_pectoral(pf: FishMeshFrame) -> void:
	var d_base: Array[Vector3] = [
		Vector3(0.0, 0.125, -0.09),
		Vector3(0.0, 0.145, -0.01),
		Vector3(0.0, 0.125,  0.07),
		Vector3(0.0, 0.078,  0.14),
		Vector3(0.0, 0.042,  0.19),
	]
	var d_top: Array[Vector3] = [
		Vector3(0.0, 0.215, -0.04),
		Vector3(0.0, 0.275,  0.05),
		Vector3(0.0, 0.260,  0.15),
		Vector3(0.0, 0.210,  0.24),
		Vector3(0.0, 0.140,  0.30),
	]
	for i in range(d_base.size() - 1):
		var a := _fin_v(d_base[i], Vector3.RIGHT, 0.35, 0.65, 0.35)
		var b := _fin_v(d_base[i + 1], Vector3.RIGHT, 0.35, 0.65, 0.35)
		var c := _fin_v(d_top[i + 1], Vector3.RIGHT, 1.0, 1.0, 1.0)
		var d := _fin_v(d_top[i], Vector3.RIGHT, 1.0, 1.0, 1.0)
		_emit_tri(pf.st, a, b, c)
		_emit_tri(pf.st, a, c, d)

	for side: float in [-1.0, 1.0]:
		var p_n := Vector3(0.0, 0.85, 0.25).normalized()
		var p0 := _fin_v(Vector3(side * 0.095, -0.055, -0.15), p_n, 0.30, 0.25, 0.4)
		var p1 := _fin_v(Vector3(side * 0.092, -0.070, -0.04), p_n, 0.45, 0.25, 0.5)
		var p2 := _fin_v(Vector3(side * 0.265, -0.125,  0.07), p_n, 1.00, 0.15, 0.8)
		var p3 := _fin_v(Vector3(side * 0.235, -0.100, -0.07), p_n, 0.92, 0.20, 0.6)
		_emit_tri(pf.st, p0, p1, p2)
		_emit_tri(pf.st, p0, p2, p3)

		var v0 := _fin_v(Vector3(side * 0.035, -0.118,  0.01), p_n, 0.35, 0.10, 0.6)
		var v1 := _fin_v(Vector3(side * 0.025, -0.092,  0.11), p_n, 0.50, 0.10, 0.7)
		var v2 := _fin_v(Vector3(side * 0.095, -0.215,  0.22), p_n, 1.00, 0.05, 0.9)
		_emit_tri(pf.st, v0, v1, v2)


func _tail_veil(pf: FishMeshFrame) -> void:
	var tail_steps := 5
	for side: float in [-1.0, 1.0]:
		var t_n := Vector3(side * 0.85, 0.25, 0.15).normalized()
		for lobe: float in [-1.0, 1.0]:
			var prev_inner: Array = []
			var prev_outer: Array = []
			for k in range(tail_steps + 1):
				var fk := float(k) / float(tail_steps)
				var z := lerpf(0.17, 0.72, fk)
				var splay_x := side * (0.014 + pow(fk, 1.15) * 0.175)
				var y_in := lobe * (0.008 + pow(fk, 1.35) * 0.095)
				var y_out := lobe * (0.032 + sin(fk * PI * 0.72) * 0.235 + fk * 0.055)
				var fm := clampf(0.35 + fk * 0.65, 0.0, 1.0)
				var vb := clampf(0.45 + fk * 0.55, 0.0, 1.0)
				var v_in := _fin_v(Vector3(splay_x * 0.68, y_in, z), t_n, fm, 0.5 + lobe * 0.2, vb)
				var v_out := _fin_v(Vector3(splay_x, y_out, z + fk * 0.03), t_n, 1.0, 0.5 + lobe * 0.45, vb)
				if k > 0:
					_emit_tri(pf.st, prev_inner, v_in, v_out)
					_emit_tri(pf.st, prev_inner, v_out, prev_outer)
				prev_inner = v_in
				prev_outer = v_out


func _fin_v(pos: Vector3, nrm: Vector3, fin_mask: float, uv_y: float, vert_billow: float) -> Array:
	var z_norm := clampf((pos.z + 0.35) / 1.07, 0.0, 1.0)
	var spine_flex := pow(z_norm, 1.45)
	return [pos, nrm.normalized(), Vector2(z_norm, uv_y), Color(spine_flex, fin_mask, vert_billow, 0.0)]


func _emit_tri(st: SurfaceTool, a: Array, b: Array, c: Array) -> void:
	for v in [a, b, c]:
		st.set_normal(v[1])
		st.set_uv(v[2])
		st.set_color(v[3])
		st.add_vertex(v[0])
