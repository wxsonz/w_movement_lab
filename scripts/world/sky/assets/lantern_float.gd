extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")
const Slab := preload("res://scripts/world/sky/assets/slab.gd")
const Underside := preload("res://scripts/world/sky/assets/underside.gd")
const Hull := preload("res://scripts/world/kit/hull.gd")

const WARM := Color(1.0, 0.62, 0.30)


static func build(spec: Dictionary) -> Node3D:
	var rng := Slab.rng_for(spec)
	var size: Vector2 = spec.get("size", Vector2(1.8, 1.8))
	var acc := MeshAcc.new()
	var thick := 0.32
	var ring := Slab.add(acc, rng, size, thick, {"sides": 7, "lean_deg": 25.0})
	Underside.add(acc, rng, ring["ang"], ring["rad"], ring["y"], float(spec.get("depth", 1.2)) - thick,
		{"roots": 3, "drips": 1})

	var r := minf(size.x, size.y) * 0.5
	var arm_end := Vector3(0.0, -0.22, -(r + 0.32))
	var arm: Array[Plane] = []
	arm.assign(Hull.band(PackedFloat32Array([0.0, PI * 0.5, PI, PI * 1.5]),
		PackedFloat32Array([0.045, 0.045, 0.045, 0.045]), PackedFloat32Array([0.045, 0.045, 0.045, 0.045]), 0.0, -0.6))
	Hull.solid(acc, arm, func(_p: Plane) -> String: return "metal_dark",
		Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, -0.22, -(r - 0.25))))
	var hang := arm_end + Vector3.DOWN * 0.3
	var lantern := Hull.band(PackedFloat32Array([PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]),
		PackedFloat32Array([0.11, 0.11, 0.11, 0.11]), PackedFloat32Array([0.085, 0.085, 0.085, 0.085]), 0.0, -0.28)
	Hull.solid(acc, lantern, func(p: Plane) -> String: return "metal_dark" if absf(p.normal.y) > 0.9 else "lantern_glow",
		Transform3D(Basis.IDENTITY, hang))
	var node := acc.to_node("LanternFloat")
	if bool(spec.get("light", true)):
		var l := OmniLight3D.new()
		l.light_color = WARM
		l.light_energy = 1.4
		l.omni_range = 6.0
		l.shadow_enabled = false
		l.position = hang + Vector3.DOWN * 0.2
		node.add_child(l)
	return Slab.place(node, spec)
