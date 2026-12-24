extends Node3D

const GoldfishScript := preload("res://scripts/world/kit/goldfish_boids.gd")
const BubblesScript := preload("res://scripts/world/kit/floating_bubbles.gd")
const SKY_SHADER := preload("res://shaders/world/night_sky.gdshader")

const COLS := 8
const CELL_X := 7.0
const CELL_Z := 11.0
const GROUP_GAP := 8.0

const ASSET_SPECS := {
	"slab_island": {"top": Vector3(0, 4.5, 0), "size": Vector2(6.0, 4.5), "depth": 3.0},
	"basalt_column": {"top": Vector3(0, 6.5, 0), "size": Vector2(2.0, 2.0), "depth": 6.0},
	"hoodoo": {"top": Vector3(0, 4.5, 0), "size": Vector2(2.4, 2.4), "depth": 4.0},
	"sea_stack": {"top": Vector3(0, 8.0, 0), "size": Vector2(3.5, 3.5), "depth": 8.0},
	"lantern_float": {"top": Vector3(0, 3.0, 0), "size": Vector2(1.6, 1.6), "depth": 1.0},
	"crown": {"top": Vector3(0, 7.0, 0), "size": Vector2(9.0, 9.0), "depth": 6.0},
	"wall_run": {"pos": Vector3(0, 2.5, 0), "size": Vector3(0.6, 5.0, 6.0), "style": "bamboo"},
}

var _cam: Camera3D
var rows := {}
var _cursor_z := 0.0


func _ready() -> void:
	_make_environment()
	_make_ground()
	_make_camera()
	_group("Platforms and walls", _asset_items())
	_group("Props", _port_items())
	_group("Fish and bubbles", _moving_items())
	frame_row("Platforms and walls row 0")


func frame_row(row_key: String) -> void:
	if not rows.has(row_key):
		push_warning("sky_gallery: no row '%s'" % row_key)
		return
	var r: Dictionary = rows[row_key]
	var c: Vector3 = r["center"]
	_cam.global_position = c + Vector3(0.0, 9.0, 40.0)
	_cam.look_at(c + Vector3(0.0, 1.2, 0.0), Vector3.UP)


func shot_list() -> Array:
	var out: Array = []
	var not_slug := RegEx.create_from_string("[^a-z0-9]+")
	for key: String in rows:
		out.append([not_slug.sub(key.to_lower(), "_", true).trim_prefix("_").trim_suffix("_"), key])
	return out


func _make_environment() -> void:
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = SKY_SHADER
	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color(0.16, 0.25, 0.46, 1)
	env.ambient_light_sky_contribution = 0.55
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.06
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 1.35
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_strength = 0.72
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.18
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.055, 0.108, 0.22, 1)
	env.fog_light_energy = 0.88
	env.fog_sun_scatter = 0.24
	env.fog_density = 0.22
	env.fog_sky_affect = 0.12
	env.fog_depth_begin = 34.0
	env.fog_depth_end = 215.0

	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.transform = Transform3D(Basis(Vector3(-0.9138, -0.1871, 0.3605), Vector3(0.0, 0.8876, 0.4606), Vector3(-0.4062, 0.4209, -0.8111)), Vector3(0.0, 20.0, 0.0))
	sun.light_color = Color(0.76, 0.85, 1.0, 1.0)
	sun.light_energy = 0.96
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.88
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_max_distance = 140.0
	add_child(sun)


func _make_ground() -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	var plane := PlaneMesh.new()
	plane.size = Vector2(420.0, 420.0)
	mi.mesh = plane
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.10, 0.17, 0.22)
	m.roughness = 0.9
	mi.material_override = m
	mi.position = Vector3(60.0, 0.0, 0.0)
	add_child(mi)


func _make_camera() -> void:
	var rig := Node3D.new()
	rig.name = "CameraRig"
	add_child(rig)
	_cam = Camera3D.new()
	_cam.name = "Camera3D"
	_cam.fov = 45.0
	_cam.far = 550.0
	rig.add_child(_cam)
	_cam.current = true


func _group(group_name: String, items: Array) -> void:
	var header_z := _cursor_z
	var head := _label(group_name, 72, 0.012)
	head.position = Vector3(-3.0, 0.5, header_z - 3.0)
	add_child(head)
	var n_rows := int(ceil(float(items.size()) / float(COLS)))
	for row in n_rows:
		var z := header_z + float(row) * CELL_Z + 4.0
		var key := "%s row %d" % [group_name, row]
		var in_row := mini(COLS, items.size() - row * COLS)
		rows[key] = {"center": Vector3((float(in_row - 1) * CELL_X) * 0.5, 0.0, z), "z": z}
	for i in items.size():
		var item: Dictionary = items[i]
		var row_i := i / COLS
		var col := i % COLS
		var z := header_z + float(row_i) * CELL_Z + 4.0
		var root := Node3D.new()
		root.name = String(item["name"]).replace(" ", "_")
		root.position = Vector3(float(col) * CELL_X, 0.0, z)
		add_child(root)
		var build: Callable = item["build"]
		build.call(root)
		var lb := _label(String(item["name"]), 40, 0.008)
		lb.position = Vector3(0.0, 0.4, 4.2)
		root.add_child(lb)
	_cursor_z = header_z + float(n_rows) * CELL_Z + GROUP_GAP


func _label(text: String, size: int, pixel: float) -> Label3D:
	var lb := Label3D.new()
	lb.text = text
	lb.font_size = size
	lb.pixel_size = pixel
	lb.outline_size = 8
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.no_depth_test = false
	return lb


func _asset_items() -> Array:
	var items: Array = []
	for kind in SkyAssets.kinds():
		var spec: Dictionary = ASSET_SPECS[kind]
		items.append({"name": kind, "build": func(p: Node3D) -> void: p.add_child(SkyAssets.build(kind, spec))})
	return items


func _port_items() -> Array:
	var items: Array = []
	for kind in SkyPorts.kinds():
		items.append({"name": kind.trim_prefix("p_"), "build": func(p: Node3D) -> void: p.add_child(SkyPorts.build(kind, SkyPorts.demo_spec(kind)))})
	return items


func _moving_items() -> Array:
	return [
		{"name": "GoldfishSwarm (school)", "build": func(p: Node3D) -> void:
			var fish: Node = GoldfishScript.new()
			p.add_child(fish)
			var wps: Array[Vector3] = [Vector3(-4.0, 3.0, -4.0), Vector3(4.0, 4.0, -4.0), Vector3(4.0, 3.0, 4.0), Vector3(-4.0, 4.0, 4.0)]
			fish.add_school("gallery", wps, 14, Interest.Level.LOW, 8.0, 5)},
		{"name": "FloatingBubbles", "build": func(p: Node3D) -> void:
			var bub: Node = BubblesScript.new()
			p.add_child(bub)
			var em: Array[Dictionary] = [{"pos": Vector3(0.0, 0.0, 0.0), "radius": 3.0, "max_height": 6.0, "ambient": 30, "hero": 4}]
			bub.setup(em, 5)},
	]
