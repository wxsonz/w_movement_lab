extends RefCounted

const MeshAcc := preload("res://scripts/world/kit/mesh_acc.gd")
const Hull := preload("res://scripts/world/kit/hull.gd")
const Styles := preload("res://scripts/world/sky/assets/wall_styles.gd")

const LIP_H := 0.14
const FACE_KIND := {"bamboo": "bamboo", "shrine": "shrine_red", "train": "train_body", "glass": "glass",
	"aqueduct": "rock_slate"}


static func build(spec: Dictionary) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 1))
	var size: Vector3 = spec.get("size", Vector3(0.6, 5.0, 8.8))
	var style: String = spec.get("style", "bamboo")
	var acc := MeshAcc.new()
	var h := size * 0.5
	var face: String = FACE_KIND.get(style, "rock_slate")
	var planes: Array[Plane] = [Plane(Vector3.RIGHT, h.x), Plane(Vector3.LEFT, h.x), Plane(Vector3.UP, h.y),
		Plane(Vector3.DOWN, h.y), Plane(Vector3.BACK, h.z), Plane(Vector3.FORWARD, h.z)]
	Hull.solid(acc, planes, func(p: Plane) -> String: return "lip_cyan" if p.normal.y > 0.9 else face,
		Transform3D.IDENTITY, false)
	acc.add_box(size, Transform3D.IDENTITY)
	var run_side := signf(float(spec.get("run_side", 1.0)))
	if run_side == 0.0:
		run_side = 1.0
	var sides: Array = [run_side] if style == "train" else [-1.0, 1.0]
	for sx: float in sides:
		Styles.strip(acc, size, sx, h.y - LIP_H, h.y, -h.z, h.z, "lip_cyan", 0.006)
	Styles.dress(acc, rng, style, size, run_side)
	var node := acc.to_node("WallRun_" + style)
	node.position = spec.get("pos", Vector3.ZERO)
	node.rotation.y = float(spec.get("rot_y", 0.0))
	node.set_meta("spec", spec)
	return node
