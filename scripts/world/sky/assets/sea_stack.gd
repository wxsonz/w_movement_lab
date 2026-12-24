extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")
const Slab := preload("res://scripts/world/sky/assets/slab.gd")
const Column := preload("res://scripts/world/sky/assets/column.gd")

const SHELF := Vector2(2.2, 1.5)


static func build(spec: Dictionary) -> Node3D:
	var rng := Slab.rng_for(spec)
	var size: Vector2 = spec.get("size", Vector2(4.0, 4.0))
	var top: Vector3 = spec.get("top", Vector3.ZERO)
	var h: float = top.y - float(spec.get("ground", 0.0))
	var acc := MeshAcc.new()
	var cap := 0.6
	var ring := Slab.add(acc, rng, size, cap, {"lean_deg": 4.0})
	var width := func(t: float) -> float: return lerpf(1.0, 1.3, t * t)
	Column.add(acc, rng, ring["ang"], ring["rad"], -cap, -h - 0.3, clampi(int(h / 1.3), 3, 12), width,
		["rock_slate", "rock_underside"])

	var rises := rises_for(h)
	if bool(spec.get("steps", true)) and rises.size() > 1:
		var turn := float(spec.get("turn", 1.0))
		var r_mean := (size.x + size.y) * 0.25
		var a := rng.randf() * TAU
		var y := -h
		for i in rises.size() - 1:
			y += rises[i]
			var t := clampf(-y / h, 0.0, 1.0)
			var r_wall: float = r_mean * float(width.call(t))
			a += turn * (SHELF.x * 0.95) / maxf(r_wall, 0.5)
			var out := Vector3(cos(a), 0.0, sin(a))
			var centre := out * (r_wall + SHELF.y * 0.5 - 0.35) + Vector3.UP * y
			var b := Basis(Vector3(-out.z, 0.0, out.x), Vector3.UP, out * -1.0).orthonormalized()
			Slab.add(acc, rng, Vector2(SHELF.x, SHELF.y + 0.7), 1.1,
				{"sides": 6, "lean_deg": 34.0, "xf": Transform3D(b, centre)})
	var node := Slab.place(acc.to_node("SeaStack"), spec)
	node.set_meta("rises", rises)
	return node


static func rises_for(h: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := maxi(1, int(ceil(h / 1.8)))
	var r := h / float(n)
	if r < 1.5:
		n = maxi(1, int(round(h / 0.9)))
		r = h / float(n)
	if (r > 1.0 and r < 1.4) or (r > 2.0 and r < 2.5) or r > 2.15:
		push_warning("sea_stack: %.2f m does not split into clean rises (got %d x %.2f m)" % [h, n, r])
	for i in n:
		out.append(r)
	return out
