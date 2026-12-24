extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")
const Slab := preload("res://scripts/world/sky/assets/slab.gd")
const Underside := preload("res://scripts/world/sky/assets/underside.gd")
const NoiseRock := preload("res://scripts/world/sky/assets/noise_rock.gd")


static func build(spec: Dictionary) -> Node3D:
	var rng := Slab.rng_for(spec)
	var size: Vector2 = spec.get("size", Vector2(6, 6))
	var look: Dictionary = spec.get("look", {})
	var mean_r := (size.x + size.y) * 0.25
	var depth: float = spec.get("depth", mean_r * 1.1) * float(look.get("depth", 1.0))
	var acc := MeshAcc.new()
	var thick := clampf(mean_r * 0.16, 0.45, 1.2) * float(look.get("thick", 1.0))
	if look.has("rim"):
		NoiseRock.add(acc, rng, size, thick, depth, look)
		for lb: Array in look.get("lobes", []):
			var lsize := Vector2(float(lb[2]) * 2.0, float(lb[3]) * 2.0)
			var ldy: float = float(lb[5]) if lb.size() > 5 else 0.0
			var lxf := Transform3D(Basis(Vector3.UP, float(lb[4])), Vector3(float(lb[0]), ldy, float(lb[1])))
			var lmean := (lsize.x + lsize.y) * 0.25
			var llook := look.duplicate()
			llook["rim"] = lb[6] if lb.size() > 6 else {}
			llook["lean"] = float(look.get("lean", 12.0)) + 6.0
			llook["drips"] = 1
			llook["roots"] = float(look.get("roots", 1.0)) * 0.5
			NoiseRock.add(acc, rng, lsize, clampf(lmean * 0.16, 0.35, 1.0) * float(look.get("thick", 1.0)),
				maxf((depth - thick) * rng.randf_range(0.35, 0.65), 0.8) + ldy, llook, lxf)
		return Slab.place(acc.to_node("SlabIsland"), spec)
	var slab_opts := {}
	if look.has("sides"):
		slab_opts["sides"] = int(look["sides"])
	if look.has("lean"):
		slab_opts["lean_deg"] = float(look["lean"])
	if look.has("rough"):
		slab_opts["rough"] = float(look["rough"])
	var ring := Slab.add(acc, rng, size, thick, slab_opts)
	var strata: Array = look.get("strata", ["rock_slate", "rock_underside"])
	var tip: Array = look.get("tip", [0.0, 0.0])
	Underside.add(acc, rng, ring["ang"], ring["rad"], ring["y"], maxf(depth - thick, 1.0), {
		"roots": clampi(int(mean_r * 1.6 * float(look.get("roots", 1.0))), 2, 20),
		"drips": int(look.get("drips", clampi(int(mean_r * 0.7), 2, 6))),
		"taper": float(look.get("taper", 0.75)), "tip": Vector2(float(tip[0]), float(tip[1])),
		"hard": String(strata[0]), "soft": String(strata[1])})
	for lb: Array in look.get("lobes", []):
		var lsize := Vector2(float(lb[2]) * 2.0, float(lb[3]) * 2.0)
		var ldy: float = float(lb[5]) if lb.size() > 5 else 0.0
		var lxf := Transform3D(Basis(Vector3.UP, float(lb[4])), Vector3(float(lb[0]), ldy, float(lb[1])))
		var lmean := (lsize.x + lsize.y) * 0.25
		var lthick := clampf(lmean * 0.16, 0.35, 1.0) * float(look.get("thick", 1.0))
		var lring := Slab.add(acc, rng, lsize, lthick, {"xf": lxf, "lean_deg": float(look.get("lean", 12.0)) + 6.0,
			"rough": float(look.get("rough", 0.04))})
		Underside.add(acc, rng, lring["ang"], lring["rad"], lring["y"], maxf((depth - thick) * rng.randf_range(0.35, 0.65), 0.8), {
			"roots": clampi(int(lmean * 1.2 * float(look.get("roots", 1.0))), 1, 8), "drips": 1,
			"taper": float(look.get("taper", 0.75)), "xf": lxf,
			"hard": String(strata[0]), "soft": String(strata[1])})
	return Slab.place(acc.to_node("SlabIsland"), spec)
