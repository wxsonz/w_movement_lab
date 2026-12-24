extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")
const Slab := preload("res://scripts/world/sky/assets/slab.gd")
const Underside := preload("res://scripts/world/sky/assets/underside.gd")
const Crystal := preload("res://scripts/world/sky/assets/crystal.gd")


static func build(spec: Dictionary) -> Node3D:
	var rng := Slab.rng_for(spec)
	var size: Vector2 = spec.get("size", Vector2(18, 18))
	var mean_r := (size.x + size.y) * 0.25
	var depth: float = spec.get("depth", mean_r * 0.9)
	var acc := MeshAcc.new()
	var thick := 1.6
	var ring := Slab.add(acc, rng, size, thick, {"sides": 14, "lean_deg": 18.0})
	Underside.add(acc, rng, ring["ang"], ring["rad"], ring["y"], depth - thick,
		{"roots": 22, "drips": 8, "soft": "rock_underside"})

	var rad: PackedFloat32Array = ring["rad"]
	var ang: PackedFloat32Array = ring["ang"]
	var n := ang.size()
	for i in n * 2:
		var k := i / 2
		var a := ang[k] + (0.5 if i % 2 == 1 else 0.0) * TAU / float(n)
		var r := rad[k] * 0.8
		var long := i % 2 == 0
		var s := mean_r / 9.0 * (1.0 if long else 0.6)
		var at := Vector3(cos(a) * r, -thick + 0.1, sin(a) * r)
		var dir := (Vector3.DOWN + Vector3(cos(a), 0.0, sin(a)) * 0.22).normalized()
		Crystal.add(acc, rng, Transform3D(Crystal.basis_along(dir, rng.randf() * TAU), at),
			0.32 * s, (2.2 if long else 1.2) * s, 1.4 * s)
	var node := acc.to_node("Crown")
	if bool(spec.get("light", true)):
		var l := OmniLight3D.new()
		l.light_color = Color(0.48, 0.86, 1.0)
		l.light_energy = 3.0
		l.omni_range = mean_r * 2.2
		l.shadow_enabled = false
		l.position = Vector3(0.0, -thick - depth * 0.7, 0.0)
		node.add_child(l)
	return Slab.place(node, spec)
