class_name WaterContact
extends RefCounted

const FILM := 0.03
const OVER := 0.05
const WAKE_FROM := 0.5
const WAKE_EVERY := 0.12
const DROPLETS := 0.28
const LIT := Color(0.86, 0.94, 1.0)
const SHADE := Color(0.52, 0.68, 0.84)

var rings := WaterRings.new()
var splash := DustFX.new()
var _her: RunnerDoor
var _surface: Callable
var _depth: Callable
var _now := 0.0
var _wake := 0.0
var _at := Vector3.INF
var _deep := 0.0


func _init(map: Node3D, her: RunnerDoor, surface: Callable, depth: Callable) -> void:
	_her = her
	_surface = surface
	_depth = depth
	splash.name = "Splash"
	splash.damping = 0.9
	splash.rise = -9.0
	splash.spread = 5.0
	splash.life_range = Vector2(0.30, 0.55)
	var paint := (splash.multimesh.mesh as QuadMesh).material as ShaderMaterial
	paint.set_shader_parameter("dust_lit", LIT)
	paint.set_shader_parameter("dust_shade", SHADE)
	map.add_child(splash)
	_her.stepped.connect(_on_foot)


func tick(delta: float, now: float) -> void:
	_now = now
	var body := _her.body
	if body == null:
		return
	var p := body.global_position
	if p != _at:
		_at = p
		_deep = depth_at(p)
	var deep := _deep if body.is_on_floor() else 0.0
	_her.wade(deep)
	var pace := _pace()
	_wake -= delta
	if deep > FILM and pace > WAKE_FROM and _wake <= 0.0:
		_wake = WAKE_EVERY
		rings.emit(p.x, p.z, clampf(pace / 6.0, 0.15, 0.6), now)


func depth_at(feet: Vector3) -> float:
	var surface: float = _surface.call(feet.x, feet.z)
	return _depth.call(feet.x, feet.z) if feet.y < surface + OVER else 0.0


func strike(at: Vector3, throw: Vector3, strength: float) -> void:
	rings.emit(at.x, at.z, strength, _now)
	splash.floor_y = at.y
	splash.puff(at + Vector3.UP * 0.02, DROPLETS, throw * strength, roundi(5.0 + 7.0 * strength))


func _on_foot(ground: Vector3, _left: bool) -> void:
	if depth_at(ground) <= FILM:
		return
	var v := _her.body.velocity
	var pace := _pace()
	strike(Vector3(ground.x, _surface.call(ground.x, ground.z), ground.z), Vector3(v.x * 0.3, 1.0 + pace * 0.05, v.z * 0.3), clampf(0.4 + pace / 5.0, 0.4, 1.6))


func _pace() -> float:
	return Vector2(_her.body.velocity.x, _her.body.velocity.z).length()
