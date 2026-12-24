@tool
extends EditorScenePostImport
## Gives a character her cartoon look as she is imported, from look.json beside her model.

const TOON := preload("res://shaders/character/toon.gdshader")
const LINE := preload("res://shaders/character/line.gdshader")
const EYE := preload("res://shaders/character/eye.gdshader")
const FLAT_FACES := ["Head", "GEO-Head_Skull", "FaceKit", "Ears"]


func _post_import(scene: Node) -> Object:
	var home := get_source_file().get_base_dir()
	var look: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(home.path_join("look.json")))
	var made := {}
	var hidden := 0
	for z: float in look.hides:
		hidden |= 1 << int(z)
	for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var old := m.mesh.surface_get_material(i)
			if old == null or not look.materials.has(old.resource_name):
				continue
			var key := old.resource_name + ("*" if m.name in FLAT_FACES else "")
			if not made.has(key):
				made[key] = _make(look.materials[old.resource_name], home, m.name in FLAT_FACES)
			m.mesh.surface_set_material(i, made[key])
		if m.name == "Body":
			m.set_instance_shader_parameter(&"hidden_zones", hidden)
	return scene


func _make(d: Dictionary, home: String, face: bool) -> Material:
	var m := ShaderMaterial.new()
	match d.type:
		"toon":
			m.shader = TOON
			m.set_shader_parameter("lit", _colour(d.lit))
			m.set_shader_parameter("shade", _colour(d.shade).lerp(_colour(d.lit), d.get("shade_lift", 0.0)))
			m.set_shader_parameter("shadows", 0.0 if face or d.get("hair", false) else 0.7)
			m.set_shader_parameter("open", 0.4 if face else 0.0)
			if d.has("texture"):
				m.set_shader_parameter("paint", _picture(home.path_join(d.texture)))
		"outline":
			m.shader = LINE
			m.set_shader_parameter("color", _colour(d.color))
			for k: String in ["grow", "screen_px", "shell"]:
				if d.has(k):
					m.set_shader_parameter(k, d[k])
		"iris", "sclera":
			m.shader = EYE
			m.set_shader_parameter("iris", d.type == "iris")
			for k: String in d:
				if k.ends_with("_color"):
					m.set_shader_parameter(k, _colour(d[k]))
				elif k in ["ring_width", "lid_shadow"]:
					m.set_shader_parameter(k, d[k])
				elif k == "pupil_size":
					m.set_shader_parameter(k, Vector2(d[k][0], d[k][1]))
		_:
			return _plain(d, home)
	return m


func _plain(d: Dictionary, home: String) -> Material:
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.albedo_color = _colour(d.color)
	if d.has("texture"):
		s.albedo_texture = _picture(home.path_join(d.texture))
	if d.get("alpha") is float:
		s.albedo_color.a = d.alpha
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	elif d.get("alpha", "") == "blend":
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	elif d.get("alpha", "") == "scissor":
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	s.render_priority = int(d.get("render_priority", 0))
	s.texture_repeat = not d.get("clamp_uv", false)
	return s


static func _colour(a: Array) -> Color:
	return Color(a[0], a[1], a[2]).linear_to_srgb()


static func _picture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path)
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
