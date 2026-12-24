extends RefCounted

const FloraPlace := preload("res://scripts/world/sky/flora/flora_place.gd")
const FloraMeshes := preload("res://scripts/world/sky/flora/flora_meshes.gd")
const FloraBatch := preload("res://scripts/world/kit/flora_batch.gd")

const SPACING := 0.62
const DEPTH := 2.6
const GAP := 0.35


static func grove(e: Dictionary, pieces: Dictionary, batch: FloraBatch, scale: float, stem_mat: Material,
		fan_mat: Material) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7000 + int(e.get("sector", 0)) * 97 + int(floor(float(e["pos"][0])))
	var pos := FloraPlace.v3(e["pos"])
	var size := FloraPlace.v3(e["size"])
	var basis := Basis(Vector3.UP, float(e["rot_y"]))
	var inv := basis.inverse()
	var run_sign := 1.0
	var link: Array = e.get("link", [])
	if link.size() == 2 and pieces.has(int(link[0])) and pieces.has(int(link[1])):
		var mid := (FloraPlace.v3(pieces[int(link[0])]["top"]) + FloraPlace.v3(pieces[int(link[1])]["top"])) * 0.5
		run_sign = signf((inv * (mid - pos)).x)
		if run_sign == 0.0:
			run_sign = 1.0
	var back := -run_sign
	var wall_top := pos.y + size.y * 0.5
	var culms := 0
	var nz := int(ceil((size.z + 1.0) / SPACING))
	var nx := int(ceil(DEPTH / SPACING))
	for iz in nz:
		for ix in nx:
			if rng.randf() > scale * 0.8:
				continue
			var lx := back * (size.x * 0.5 + GAP + (float(ix) + rng.randf()) * SPACING)
			var lz := -size.z * 0.5 - 0.5 + (float(iz) + rng.randf()) * SPACING
			var base := pos + basis * Vector3(lx, 0.0, lz)
			base.y = 0.0
			if _over_piece(base, pieces):
				continue
			var along := (lz + size.z * 0.5) / (size.z + 1.0)
			var clump := 0.5 + 0.5 * sin(lz * 0.9 + float(e["pos"][2]))
			var ends := sin(clampf(along, 0.0, 1.0) * PI)
			var h := wall_top + (0.8 + 4.5 * clump * (0.4 + 0.6 * ends)) * rng.randf_range(0.7, 1.15) - 0.6 * float(ix)
			var r := clampf(h * 0.0065, 0.05, 0.09)
			var tilt_axis := basis * Vector3(0, 0, 1)
			var tilt := back * rng.randf_range(0.0, 0.06) + rng.randf_range(-0.02, 0.02)
			var b := Basis(tilt_axis, -tilt) * Basis(Vector3.UP, rng.randf() * TAU)
			var xf := Transform3D(b.scaled(Vector3(r, h, r)), base)
			var phase := rng.randf()
			var tint := rng.randf()
			batch.add("culm", FloraMeshes.culm(), stem_mat, xf, Color(tint, phase, base.y, h), 260.0)
			culms += 1
			var y := h * rng.randf_range(0.45, 0.55)
			while y < h * 0.98:
				var at := base + b * Vector3(0, y, 0)
				var away := atan2((basis * Vector3(back, 0, 0)).x, (basis * Vector3(back, 0, 0)).z)
				var yaw := away + rng.randf_range(-1.5, 1.5)
				var fb := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * rng.randf_range(1.2, 1.8))
				batch.add("fan", FloraMeshes.leaf_fan(rng.randi_range(0, 3)), fan_mat, Transform3D(fb, at),
						Color(tint, phase, base.y, h), 200.0)
				y += rng.randf_range(0.45, 0.8)
	return culms


static func _over_piece(q: Vector3, pieces: Dictionary) -> bool:
	for p: Dictionary in pieces.values():
		var top := FloraPlace.v3(p["top"])
		if top.y <= 0.2:
			continue
		var local := Basis(Vector3.UP, -float(p["rot_y"])) * (q - top)
		var a := float(p["size"][0]) * 0.5 + 0.6
		var c := float(p["size"][1]) * 0.5 + 0.6
		if (local.x * local.x) / (a * a) + (local.z * local.z) / (c * c) < 1.0:
			return true
	return false
