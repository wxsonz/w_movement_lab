extends RefCounted

const NoiseRock := preload("res://scripts/world/sky/assets/noise_rock.gd")
const FloraPlace := preload("res://scripts/world/sky/flora/flora_place.gd")
const FloraMeshes := preload("res://scripts/world/sky/flora/flora_meshes.gd")
const FloraBatch := preload("res://scripts/world/kit/flora_batch.gd")

const DENSITY := 4.0
const LANDING_CORE := 0.6
const LANDING_MAX_H := 0.22
const STRIP_MARGIN := 0.3
const FRINGE_STEP := 0.22
const LINK_ANGLE := 0.44


static func dress(p: Dictionary, dirs: Array, batch: FloraBatch, scale: float, mat: Material) -> int:
	var kind: String = p["kind"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 3000 + int(p["id"])
	var shrink := 0.85 if kind == "basalt_column" else 0.97
	var rx := float(p["size"][0]) * 0.5 * shrink
	var rz := float(p["size"][1]) * 0.5 * shrink
	var landing := false
	for e: Dictionary in dirs:
		landing = landing or e["incoming"]
	var calm := is_calm(p)
	var dens := DENSITY * (0.75 if kind == "calm_island" or kind == "crown" else 1.0)
	var n := int(PI * rx * rz * dens * scale)
	var basis := Basis(Vector3.UP, float(p["rot_y"]))
	var top := FloraPlace.v3(p["top"])
	var rim: Dictionary = (p.get("look", {}) as Dictionary).get("rim", {})
	var size2 := Vector2(float(p["size"][0]), float(p["size"][1]))
	var mesh := FloraMeshes.tuft(6)
	var placed := 0
	for i in n:
		var rho := sqrt(rng.randf())
		var a := rng.randf() * TAU
		var local := Vector2(cos(a), sin(a)) * (NoiseRock.rim_r(size2, rim, a) - 0.06) * shrink * rho
		if sin(local.x * 1.3 + float(p["id"])) * cos(local.y * 1.1) > 0.55:
			continue
		var h := rng.randf_range(0.22, 0.48)
		if (landing and rho < LANDING_CORE) or (calm and in_run_strip(p, local, STRIP_MARGIN)):
			h = rng.randf_range(0.08, LANDING_MAX_H)
		var at := top + basis * Vector3(local.x, 0.0, local.y)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(rng.randf_range(0.8, 1.3), h, rng.randf_range(0.8, 1.3)))
		batch.add("tuft", mesh, mat, Transform3D(b, at), Color(rng.randf(), rng.randf(), 0, 0), 75.0)
		placed += 1
	var lobes: Array = (p.get("look", {}) as Dictionary).get("lobes", [])
	for lb: Array in lobes:
		var lc := Vector2(float(lb[0]), float(lb[1]))
		var lr := Vector2(float(lb[2]), float(lb[3])) * shrink
		var lb_basis := Basis(Vector3.UP, float(lb[4]))
		var ldy: float = float(lb[5]) if lb.size() > 5 else 0.0
		var lift := Vector3.UP * ldy
		for i in int(PI * lr.x * lr.y * dens * scale):
			var rho := sqrt(rng.randf())
			var a := rng.randf() * TAU
			var l3 := lb_basis * Vector3(cos(a) * lr.x * rho, 0.0, sin(a) * lr.y * rho)
			var local := lc + Vector2(l3.x, l3.z)
			if ldy <= 0.0 and _in_ellipse(local, rx, rz):
				continue
			var h := rng.randf_range(0.22, 0.48)
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(rng.randf_range(0.8, 1.3), h, rng.randf_range(0.8, 1.3)))
			batch.add("tuft", mesh, mat, Transform3D(b, top + lift + basis * Vector3(local.x, 0.0, local.y)), Color(rng.randf(), rng.randf(), 0, 0), 75.0)
			placed += 1
		var lm := int(PI * (lr.x + lr.y) / FRINGE_STEP * scale)
		var lrim: Dictionary = lb[6] if lb.size() > 6 else {}
		for i in lm:
			var a := TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / float(maxi(lm, 1))
			var lrr := NoiseRock.rim_r(Vector2(float(lb[2]), float(lb[3])) * 2.0, lrim, a) - 0.06
			var l3 := lb_basis * Vector3(cos(a) * lrr, 0.0, sin(a) * lrr)
			var local := lc + Vector2(l3.x, l3.z)
			if ldy <= 0.0 and _in_ellipse(local, rx / shrink * 0.98, rz / shrink * 0.98):
				continue
			var out := basis * (lb_basis * Vector3(cos(a) / lr.x, 0.0, sin(a) / lr.y)).normalized()
			var tilt_axis := out.cross(Vector3.UP).normalized()
			var b := (Basis(tilt_axis, -rng.randf_range(0.6, 0.95)) * Basis(Vector3.UP, rng.randf() * TAU)).scaled(Vector3(1.0, rng.randf_range(0.24, 0.40), 1.0))
			batch.add("fringe", mesh, mat, Transform3D(b, top + lift + basis * Vector3(local.x, 0.0, local.y) - out * 0.03), Color(rng.randf(), rng.randf(), 0, 0), 120.0)
			placed += 1
	var perim := PI * (rx + rz)
	var m := int(perim / FRINGE_STEP * scale)
	for i in m:
		var a := TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / float(maxi(m, 1))
		var d := Vector2(cos(a), sin(a))
		var r := NoiseRock.rim_r(size2, rim, a) - 0.06
		var near := FloraPlace.near_link(dirs, d, LINK_ANGLE) or (calm and in_run_strip(p, d * r, STRIP_MARGIN))
		var h := rng.randf_range(0.10, 0.16) if near else rng.randf_range(0.24, 0.40)
		if _in_lobe(d * r / shrink * 0.99, lobes):
			continue
		var out := basis * Vector3(d.x, 0, d.y)
		var at := top + out * (r - 0.03)
		var tilt_axis := out.cross(Vector3.UP).normalized()
		var lean := rng.randf_range(0.6, 0.95) if not near else rng.randf_range(0.2, 0.4)
		var b := (Basis(tilt_axis, -lean) * Basis(Vector3.UP, rng.randf() * TAU)).scaled(Vector3(1.0, h, 1.0))
		batch.add("fringe", mesh, mat, Transform3D(b, at), Color(rng.randf(), rng.randf(), 0, 0), 120.0)
		placed += 1
	return placed


static func _in_ellipse(q: Vector2, rx: float, rz: float) -> bool:
	return (q.x * q.x) / maxf(rx * rx, 1e-4) + (q.y * q.y) / maxf(rz * rz, 1e-4) <= 1.0


static func _in_lobe(q: Vector2, lobes: Array) -> bool:
	for lb: Array in lobes:
		if lb.size() > 5 and float(lb[5]) < 0.0:
			continue
		var d := Basis(Vector3.UP, -float(lb[4])) * Vector3(q.x - float(lb[0]), 0.0, q.y - float(lb[1]))
		if _in_ellipse(Vector2(d.x, d.z), float(lb[2]), float(lb[3])):
			return true
	return false


static func is_calm(p: Dictionary) -> bool:
	return p.get("role", "") == "calm" or p.has("calm")


static func in_run_strip(p: Dictionary, local: Vector2, margin := 0.0) -> bool:
	var sx := float(p["size"][0])
	return local.x >= -0.5 * sx - margin and local.x <= 0.15 * sx + margin
