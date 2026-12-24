extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")
const Slab := preload("res://scripts/world/sky/assets/slab.gd")
const Column := preload("res://scripts/world/sky/assets/column.gd")


static func build(spec: Dictionary) -> Node3D:
	var acc := MeshAcc.new()
	_add(acc, spec, Transform3D.IDENTITY)
	return Slab.place(acc.to_node("BasaltColumn"), spec)


static func build_many(specs: Array) -> Node3D:
	var acc := MeshAcc.new()
	for spec: Dictionary in specs:
		_add(acc, spec, Transform3D(Basis(Vector3.UP, float(spec.get("rot_y", 0.0))), spec.get("top", Vector3.ZERO)))
	var node := acc.to_node("Colonnade")
	node.set_meta("spec", {"columns": specs.size()})
	return node


static func _add(acc: MeshAcc, spec: Dictionary, xf: Transform3D) -> void:
	var rng := Slab.rng_for(spec)
	var size: Vector2 = spec.get("size", Vector2(1.0, 1.0))
	var top: Vector3 = spec.get("top", Vector3.ZERO)
	var h: float = spec.get("depth", top.y - float(spec.get("ground", 0.0)))
	Slab.warn_dead_zone("basalt_column", h)
	var cap := minf(0.35, h * 0.5)
	var sides := [5, 6, 6, 6, 7][rng.randi_range(0, 4)] as int
	var ring := Slab.add(acc, rng, size, cap, {"sides": sides, "lean_deg": 2.0, "side_kind": "basalt", "xf": xf})
	if h - cap > 0.05:
		var bands := clampi(int((h - cap) / 1.1), 1, 9)
		Column.add(acc, rng, ring["ang"], ring["rad"], -cap, -h - 0.3, bands,
			func(t: float) -> float: return 1.0 + 0.04 * t, ["basalt", "basalt"], xf)
