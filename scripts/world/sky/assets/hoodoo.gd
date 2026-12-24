extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")
const Slab := preload("res://scripts/world/sky/assets/slab.gd")
const Column := preload("res://scripts/world/sky/assets/column.gd")


static func build(spec: Dictionary) -> Node3D:
	var rng := Slab.rng_for(spec)
	var size: Vector2 = spec.get("size", Vector2(3.0, 3.0))
	var top: Vector3 = spec.get("top", Vector3.ZERO)
	var h: float = spec.get("depth", top.y - float(spec.get("ground", 0.0)))
	Slab.warn_dead_zone("hoodoo", h)
	var acc := MeshAcc.new()
	var cap := clampf((size.x + size.y) * 0.1, 0.5, 0.8)
	var ring := Slab.add(acc, rng, size, cap, {"lean_deg": 28.0, "side_kind": "rock_slate", "bottom": true})
	var neck := rng.randf_range(0.4, 0.55)
	var waist := rng.randf_range(0.75, 0.9)
	var width := func(t: float) -> float:
		var base := lerpf(neck, neck * 1.7, t * t)
		return base * lerpf(1.0, waist, sin(t * PI))
	Column.add(acc, rng, ring["ang"], ring["rad"], -cap, -h - 0.3, clampi(int(h / 0.9), 3, 9), width,
		["rock_tuff", "rock_underside"])
	return Slab.place(acc.to_node("Hoodoo"), spec)
