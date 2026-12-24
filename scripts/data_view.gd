class_name DataView
extends Control
## What her body does right now: numbers, a footstep chart and two graphs. F3.

const WIDE := 340.0
const PAST := 240                       ## frames the graphs look back
const INK := Color("dcebff")
const DIM := Color("7f97b8")
const LEFT := Color("6fe3ff")
const RIGHT := Color("ff9f8c")
const STATES := ["on the ground", "in the air", "on a wall", "climbing", "sliding", "dashing", "rolling", "turning round", "vaulting"]

var her: Runner
var _speeds := PackedFloat32Array()
var _hips := PackedFloat32Array()
var _feet: Array[Array] = []
var _y := 0.0
var _font: Font


func _ready() -> void:
	_font = get_theme_default_font()
	custom_minimum_size = Vector2(WIDE, 592)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_priority = 20


func _process(_dt: float) -> void:
	var now := her.body.now
	if now.is_empty():
		return
	_speeds.append(now.speed)
	_hips.append(now.hips)
	_feet.append(now.down)
	if _feet.size() > PAST:
		_speeds.remove_at(0)
		_hips.remove_at(0)
		_feet.pop_front()
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var now := her.body.now
	if now.is_empty():
		return
	_y = 0.0
	_head("Frame")
	_row("Frames a second", "%d" % Engine.get_frames_per_second())
	_row("Drawn", "%d calls, %.1f M triangles" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
	_row("Skeleton", "%d bones, %d on springs" % [her.body.sk.get_bone_count(), her.body.spring_count()])
	_head("Movement")
	_row("She is", STATES[her.state])
	_row("Speed", "%.2f m/s" % now.speed)
	_row("Up / down", "%.2f m/s" % her.velocity.y)
	_row("Lean, into the turn", "%.0f°, %.0f°" % [now.lean, now.turn_lean])
	_mix(now.mix)
	_graph("Speed, m/s", _speeds, 0.0, 10.0, LEFT)
	_graph("Hips over the ground, m", _hips, 0.0, 0.0, RIGHT)
	_head("Steps")
	_row("Steps a minute", "%.0f" % now.steps)
	_row("One stride", "%.2f m" % now.stride)
	_row("Each foot is down", "%.0f %% of a stride" % (now.ground * 100.0))
	_chart()
	_head("Joints")
	_y -= 25.0
	_text("left", 164.0, LEFT)
	_text("right", 239.0, RIGHT)
	_y += 25.0
	for j: Array in [["Thigh, ahead +", now.thigh], ["Knee bend", now.knee], ["Elbow bend", now.elbow]]:
		_text(j[0], 0.0, DIM)
		_text("%4.0f°" % j[1][0], 160.0, LEFT)
		_text("%4.0f°" % j[1][1], 235.0, RIGHT)
		_y += 19.0


func _head(text: String) -> void:
	_y += 10.0
	draw_string(_font, Vector2(0, _y + 14.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK)
	draw_line(Vector2(0, _y + 20.0), Vector2(WIDE, _y + 20.0), Color(DIM, 0.4))
	_y += 25.0


func _text(text: String, x: float, ink: Color) -> void:
	draw_string(_font, Vector2(x, _y + 13.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink)


func _row(what: String, is_now: String) -> void:
	_text(what, 0.0, DIM)
	_text(is_now, 160.0, INK)
	_y += 19.0


## How much walk, jog and sprint there is in her now.
func _mix(share: Vector3) -> void:
	_text("Walk, jog, sprint", 0.0, DIM)
	var x := 160.0
	for i in 3:
		var wide := (WIDE - 160.0) * share[i]
		draw_rect(Rect2(x, _y + 3.0, wide, 11.0), [DIM, LEFT, RIGHT][i])
		x += wide
	_y += 21.0


func _graph(what: String, past: PackedFloat32Array, low: float, top: float, ink: Color) -> void:
	_text(what, 0.0, DIM)
	_text("%.2f" % past[-1], WIDE - 34.0, INK)
	_y += 18.0
	var box := Rect2(0, _y, WIDE, 40.0)
	draw_rect(box, Color(0, 0, 0, 0.3))
	if top <= low:                          # as large as what there is to see, never less than 10 cm
		low = Array(past).min()
		top = maxf(Array(past).max(), low + 0.1)
	var line := PackedVector2Array()
	for i in past.size():
		line.append(Vector2(WIDE * i / PAST, box.end.y - 2.0 - 36.0 * clampf(inverse_lerp(low, top, past[i]), 0.0, 1.0)))
	if line.size() > 1:
		draw_polyline(line, ink, 1.5, true)
	_y += 46.0


## Each foot's row is filled while the foot is on the ground; gaps in both at once are flight.
func _chart() -> void:
	_text("Feet on the ground", 0.0, DIM)
	_text("left", 160.0, LEFT)
	_text("right", 200.0, RIGHT)
	_y += 18.0
	for foot in 2:
		draw_rect(Rect2(0, _y, WIDE, 11.0), Color(0, 0, 0, 0.3))
		for i in _feet.size():
			if _feet[i][foot]:
				draw_rect(Rect2(WIDE * i / PAST, _y, WIDE / PAST + 0.5, 11.0), [LEFT, RIGHT][foot])
		_y += 13.0
	_y += 4.0
