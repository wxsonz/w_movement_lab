extends RefCounted

const FloraPlace := preload("res://scripts/world/sky/flora/flora_place.gd")
const FloraMeshes := preload("res://scripts/world/sky/flora/flora_meshes.gd")
const FloraBatch := preload("res://scripts/world/kit/flora_batch.gd")
const FloraTops := preload("res://scripts/world/sky/flora/flora_tops.gd")

const LANDMARK_X := 0.33
const LOW_FLOWER := 0.4
const BUSH_MARGIN := 0.7
const CLEAR := 0.6

const FOOTPRINTS := {
	"torii": [[0.0, 1.0, 2.6]],
	"vending_row": [[0.0, 1.6, 4.5]],
	"glass_dome": [[-3.2, 1.0, 1.0], [0.0, 1.0, 1.0], [3.2, 1.0, 1.0]],
	"moon_arch": [[-3.0, 1.4, 1.4], [3.0, 0.8, 0.8]],
	"vista": [[-3.0, 1.4, 1.4], [3.0, 0.8, 0.8]],
	"bonsai_garden": [[-4.5, 0.9, 0.9], [-1.5, 0.9, 0.9], [1.5, 0.9, 0.9], [4.5, 0.9, 0.9]],
}


static func dress(p: Dictionary, _dirs: Array, batch: FloraBatch, scale: float, bush_mat: Material,
		flower_mat: Material, blossoms: Array[ArrayMesh]) -> Vector2i:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4000 + int(p["id"])
	var sx := float(p["size"][0])
	var rx := sx * 0.5
	var rz := float(p["size"][1]) * 0.5
	var marks: Array = FOOTPRINTS.get(p.get("landmark", ""), [])
	var area := PI * rx * rz
	var n_bush := int(area * 0.05 * scale)
	var n_flower := int(area * 0.07 * scale)
	var n_low := int(area * 0.03 * scale)
	var species := rng.randi_range(0, 2)
	var bushes := 0
	var flowers := 0
	var lows := 0
	for i in (n_bush + n_flower + n_low) * 8:
		if bushes >= n_bush and flowers >= n_flower and lows >= n_low:
			break
		var rho := lerpf(0.35, 0.92, sqrt(rng.randf()))
		var a := rng.randf() * TAU
		var local := Vector2(cos(a) * rx, sin(a) * rz) * rho
		var yaw := rng.randf() * TAU
		var at := FloraPlace.top_point(p, local)
		var custom := Color(rng.randf(), rng.randf(), 0, 0)
		if FloraTops.in_run_strip(p, local):
			if lows >= n_low or rho < 0.78 or local.x > -0.3 * sx:
				continue
			var s := rng.randf_range(0.8, 1.1)
			var b := Basis(Vector3.UP, yaw).scaled(Vector3(s, LOW_FLOWER * s / 1.1, s))
			batch.add("flower", blossoms[species + 3 * rng.randi_range(0, 1)], flower_mat,
					Transform3D(b, at), custom, 80.0)
			lows += 1
			continue
		if local.x < 0.15 * sx + BUSH_MARGIN and bushes < n_bush:
			continue
		if _in_marks(local - Vector2(LANDMARK_X * sx, 0.0), marks) or _near_ring(p, local):
			continue
		if bushes < n_bush:
			var s := rng.randf_range(0.8, 1.1)
			var b := Basis(Vector3.UP, yaw).scaled(Vector3(s * rng.randf_range(0.9, 1.3), s, s))
			batch.add("bush", FloraMeshes.bush(rng.randi_range(0, 4)), bush_mat, Transform3D(b, at), custom, 140.0)
			bushes += 1
		elif flowers < n_flower:
			var b := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * rng.randf_range(0.8, 1.2))
			batch.add("flower", blossoms[species + 3 * rng.randi_range(0, 1)], flower_mat,
					Transform3D(b, at), custom, 80.0)
			flowers += 1
	return Vector2i(bushes, flowers + lows)


static func _in_marks(q: Vector2, marks: Array) -> bool:
	for m: Array in marks:
		if absf(q.x) < float(m[1]) + CLEAR and absf(q.y - float(m[0])) < float(m[2]) + CLEAR:
			return true
	return false


static func _near_ring(p: Dictionary, local: Vector2) -> bool:
	if p.get("landmark", "") != "bell_tower":
		return false
	for i in 6:
		var a := TAU * i / 6.0
		var w := Basis(Vector3.UP, -float(p["rot_y"])) * Vector3(cos(a), 0, sin(a)) * 6.5
		if local.distance_to(Vector2(w.x, w.z)) < 1.4:
			return true
	return local.length() < 3.6
