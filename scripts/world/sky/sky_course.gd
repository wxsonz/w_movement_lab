extends Node3D

const Builder := preload("res://scripts/world/sky/course_builder.gd")
const FarMountain := preload("res://scripts/world/kit/far_mountain.gd")
const GOLDFISH_SCRIPT := preload("res://scripts/world/kit/goldfish_boids.gd")
const BUBBLES_SCRIPT := preload("res://scripts/world/kit/floating_bubbles.gd")

@export var seed_value := 25

var course: Builder = Builder.new()
var _player: CharacterBody3D
var _sun: DirectionalLight3D
var _decor: Array[Dictionary] = []
var _t := 0.0
var _was_floor := true
var _last_vy := 0.0
var water: WaterContact


func _ready() -> void:
	_player = get_node_or_null("Player") as CharacterBody3D
	_sun = get_node_or_null("Sun") as DirectionalLight3D
	var root := $Obstacles as Node3D
	var gmesh := get_node_or_null("Ground/Mesh") as MeshInstance3D
	if gmesh:
		gmesh.material_override = SkyMaterials.get_mat("ground_tideflat")
	if _sun:
		SkyMaterials.set_moon_dir(_sun.global_basis.z.normalized())

	if course.load_course():
		course.build(root, $Interests as Node3D)
	_build_decor(root)
	_build_horizon(root)
	_setup_life(root)
	if ClassDB.class_exists(&"SkyFlora") or ResourceLoader.exists("res://scripts/world/sky/flora/sky_flora.gd"):
		var flora: Script = load("res://scripts/world/sky/flora/sky_flora.gd")
		flora.call("dress", root, course.data)
	water = WaterContact.new(self, RunnerDoor.new(_player), TideflatWater.water_y, TideflatWater.water_depth)
	print("SkyCourse: %s" % str(course.stats))


func _process(delta: float) -> void:
	_t += delta
	if _player:
		var v := _player.velocity
		SkyMaterials.update_player(_player.global_position, Vector2(v.x, v.z).length(), delta)
		var on_floor := _player.is_on_floor()
		if on_floor and not _was_floor and _player.global_position.y < 0.3:
			SkyMaterials.ripple_at(_player.global_position, clampf(-_last_vy / 8.0, 0.3, 1.5))
		_was_floor = on_floor
		_last_vy = v.y
		water.tick(delta, SkyMaterials.clock())
		SkyMaterials.set_wade_rings(water.rings.all)
	for d in _decor:
		var n: Node3D = d["node"]
		n.position.y = d["base_y"] + sin(_t * 0.35 + d["phase"]) * 0.6


func _build_decor(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var c: Array = course.data.get("centre", [0.0, -135.0])
	var centre := Vector3(c[0], 0.0, c[1])
	for i in 14:
		var a := TAU * i / 14.0 + rng.randf_range(-0.15, 0.15)
		var r := rng.randf_range(150.0, 190.0)
		var s := rng.randf_range(10.0, 22.0)
		_decor_island(root, centre + Vector3(cos(a) * r, rng.randf_range(26.0, 48.0), sin(a) * r), s, rng)
	for i in 6:
		var a := TAU * i / 6.0 + 0.4
		var r := rng.randf_range(30.0, 70.0)
		_decor_island(root, centre + Vector3(cos(a) * r, rng.randf_range(40.0, 52.0), sin(a) * r),
				rng.randf_range(5.0, 9.0), rng)


func _decor_island(root: Node3D, top: Vector3, s: float, rng: RandomNumberGenerator) -> void:
	var n := SkyAssets.build("slab_island", {"top": Vector3.ZERO, "size": Vector2(s, s * rng.randf_range(0.7, 1.0)),
			"rot_y": rng.randf() * TAU, "seed": rng.randi(), "depth": s * 0.9})
	_strip_collision(n)
	var holder := Node3D.new()
	holder.name = "Decor"
	holder.position = top
	holder.add_child(n)
	root.add_child(holder)
	_decor.append({"node": holder, "base_y": top.y, "phase": rng.randf() * TAU})


func _strip_collision(n: Node) -> void:
	for ch in n.get_children():
		if ch is CollisionObject3D:
			for g in ch.get_children():
				if g is VisualInstance3D:
					var xf: Transform3D = (ch as Node3D).transform * (g as Node3D).transform
					ch.remove_child(g)
					n.add_child(g)
					(g as Node3D).transform = xf
			ch.queue_free()
		else:
			_strip_collision(ch)


func _build_horizon(root: Node3D) -> void:
	var far := FarMountain.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var c: Array = course.data.get("centre", [0.0, -135.0])
	for i in 9:
		var a := TAU * i / 9.0 + 0.2
		var pos := Vector3(c[0] + cos(a) * 330.0, -6.0, c[1] + sin(a) * 330.0)
		far.add(root, pos, rng.randf_range(38.0, 60.0), rng.randf_range(55.0, 95.0), rng)


func _setup_life(root: Node3D) -> void:
	var fish := GOLDFISH_SCRIPT.new()
	fish.name = "GoldfishSwarm"
	root.add_child(fish)
	if _player:
		fish.bind_player(_player)
	var guide := course.guide_waypoints()
	if guide.size() >= 3:
		fish.add_school("Guide", guide, 34, Interest.Level.MID, 18.0, seed_value + 1)
	var c: Array = course.data.get("centre", [0.0, -135.0])
	var ring: Array[Vector3] = []
	for i in 8:
		var a := TAU * i / 8.0
		ring.append(Vector3(c[0] + cos(a) * 18.0, 31.0 + sin(a * 2.0) * 2.0, c[1] + sin(a) * 18.0))
	fish.add_school("Crown", ring, 30, Interest.Level.MID, 20.0, seed_value + 2)

	var bubbles := BUBBLES_SCRIPT.new()
	bubbles.name = "FloatingBubbles"
	root.add_child(bubbles)
	var emitters: Array[Dictionary] = []
	for p in course.calm_points:
		emitters.append({"pos": p + Vector3(0, 0.15, 0), "radius": 6.0, "max_height": 9.0, "ambient": 16, "hero": 6})
	bubbles.setup(emitters, seed_value)
	if _player:
		bubbles.bind_player(_player)
