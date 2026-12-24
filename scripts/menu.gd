class_name Menu
extends CanvasLayer
## Tab: who she is, her mood, every number of her movement, the keys. The game goes on behind it, so a change shows at once.
## F3 her data, F4 her bones, 0 to 5 her mood.

const HINT := "Tab  menu      F3  live data      F4  bones"
const KEYS := [
	["W A S D", "run"], ["Mouse, wheel", "look, nearer and farther"], ["Shift", "sprint"], ["Caps Lock", "walk"],
	["Space", "jump, vault a bar, climb a ledge, off a wall"], ["C, held", "slide; the keys steer it"], ["E or Q", "dash"], ["F, or tap Shift", "roll, also just before she lands"], ["0 to 5", "mood"], ["F2", "change character"],
	["R", "start again"], ["Tab", "menu"], ["F3 / F4", "live data / bones"],
]
const WORLD := {
	&"jump_height": ["Jump height", "m", 0.5, 4.0],
	&"gravity": ["Gravity", "m/s²", 8.0, 40.0],
	&"quick": ["Answers the keys", "1/s", 5.0, 40.0],
	&"brake": ["Brakes", "m/s²", 3.0, 40.0],
	&"air_grip": ["Steering in the air", "m/s²", 0.0, 40.0],
}

@export var runner_path: NodePath
@export var camera_path: NodePath

var _her: Runner
var _cam: FollowCamera
var _panel: PanelContainer
var _side: PanelContainer
var _bones: BonesView
var _who: OptionButton
var _mood: OptionButton
var _rows: VBoxContainer
var _gait := 1
var _shown := -1
var _tuned := Tuned.new()
var _unsaved := false


func _ready() -> void:
	_her = get_node(runner_path)
	_cam = get_node(camera_path)
	for k: String in _tuned.world:
		if WORLD.has(StringName(k)):
			_her.set(k, clampf(_tuned.world[k], WORLD[StringName(k)][2], WORLD[StringName(k)][3]))
	var wait := Timer.new()
	wait.timeout.connect(_save)
	wait.autostart = true
	add_child(wait)
	tree_exiting.connect(_save)
	var hint := Label.new()
	hint.text = HINT
	hint.modulate.a = 0.6
	add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 14)
	_side = _box(Control.PRESET_TOP_RIGHT)
	var data := DataView.new()
	data.her = _her
	_side.add_child(data)
	_bones = BonesView.new()
	_bones.her = _her
	_bones.hide()
	add_child(_bones)
	_panel = _box(Control.PRESET_TOP_LEFT)
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(430, 0)
	tabs.tab_focus_mode = Control.FOCUS_NONE
	var room := StyleBoxEmpty.new()
	room.content_margin_top = 12
	tabs.add_theme_stylebox_override("panel", room)
	_panel.add_child(tabs)
	tabs.add_child(_play())
	tabs.add_child(_movement())
	tabs.add_child(_keys())


func _process(_dt: float) -> void:
	if _shown != _her.who:
		_shown = _her.who
		_who.selected = _her.who
		_her.gaits = _tuned.gaits_of(_hers())
		_fill()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"menu"):
		_panel.visible = not _panel.visible
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _panel.visible else Input.MOUSE_MODE_CAPTURED
	elif e.is_action_pressed(&"show_data"):
		_side.visible = not _side.visible
	elif e.is_action_pressed(&"show_bones"):
		_bones.visible = not _bones.visible
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode >= KEY_0 and e.physical_keycode <= KEY_5:
		_feel(e.physical_keycode - KEY_0)


## Once a second at most, and as the game closes.
func _save() -> void:
	if _unsaved:
		_unsaved = false
		_tuned.save()


func _hers() -> String:
	return People.ALL[_her.who].gaits


func _feel(i: int) -> void:
	_her.body.mood = Moods.ALL[i]
	_mood.selected = i


func _play() -> Control:
	var list := _page("Play")
	_who = OptionButton.new()
	for p: Dictionary in People.ALL:
		_who.add_item(p.name)
	_who.item_selected.connect(_her.be)
	_row(list, "Character", _who)
	_mood = OptionButton.new()
	for m: Dictionary in Moods.ALL:
		_mood.add_item(m.name)
	_mood.item_selected.connect(_feel)
	_row(list, "Mood", _mood)
	_slider(list, ["Camera distance", "m", 1.6, 9.0], _cam.away, func(v: float) -> void: _cam.away = v)
	for k: StringName in WORLD:
		_slider(list, WORLD[k], _her.get(k), func(v: float) -> void:
			_her.set(k, v)
			_tuned.world[k] = v
			_unsaved = true)
	_button(list, "Live data (F3)", func() -> void: _side.visible = not _side.visible)
	_button(list, "Bones (F4)", func() -> void: _bones.visible = not _bones.visible)
	_button(list, "Start again (R)", _her.back_to_start)
	return list


func _movement() -> Control:
	var list := _page("Movement")
	var pick := HBoxContainer.new()
	var one := ButtonGroup.new()
	for i in 3:
		var b := Button.new()
		b.text = Gaits.NAMES[i]
		b.toggle_mode = true
		b.button_group = one
		b.button_pressed = i == _gait
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			_gait = i
			_fill())
		pick.add_child(b)
	list.add_child(pick)
	_rows = VBoxContainer.new()
	list.add_child(_rows)
	var below := HBoxContainer.new()
	list.add_child(below)
	_button(below, "Back to hers", func() -> void:
		_tuned.forget(_hers())
		_her.gaits = Gaits.of(_hers())
		_fill())
	_button(below, "Copy all numbers", func() -> void: DisplayServer.clipboard_set(_all_numbers()))
	return list


## Everything she moves with now, changed or not.
func _all_numbers() -> String:
	var world := {}
	for k: StringName in WORLD:
		world[k] = _her.get(k)
	return JSON.stringify({"character": _hers(), "world": world, "gaits": _her.gaits}, "\t")


## The sliders of the gait that is picked.
func _fill() -> void:
	for c in _rows.get_children():
		c.queue_free()
	var gait := _gait
	var row: Dictionary = _her.gaits[gait]
	for k: String in Gaits.KNOBS:
		_slider(_rows, Gaits.KNOBS[k], row[k], func(v: float) -> void:
			row[k] = v
			_tuned.set_gait(_hers(), gait, k, v)
			_unsaved = true)


func _keys() -> Control:
	var list := _page("Keys")
	for k: Array in KEYS:
		var what := Label.new()
		what.text = k[1]
		_row(list, k[0], what)
	return list


func _box(where: Control.LayoutPreset) -> PanelContainer:
	var p := PanelContainer.new()
	var look := StyleBoxFlat.new()
	look.bg_color = Color(0.03, 0.06, 0.13, 0.86)
	look.set_corner_radius_all(10)
	look.set_content_margin_all(16)
	p.add_theme_stylebox_override("panel", look)
	add_child(p)
	p.set_anchors_and_offsets_preset(where, Control.PRESET_MODE_MINSIZE, 20)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN if where == Control.PRESET_TOP_RIGHT else Control.GROW_DIRECTION_END
	p.hide()
	return p


func _page(title: String) -> VBoxContainer:
	var list := VBoxContainer.new()
	list.name = title
	return list


func _row(list: Container, text: String, what: Control) -> void:
	var row := HBoxContainer.new()
	var name_of := Label.new()
	name_of.text = text
	name_of.custom_minimum_size.x = 150
	name_of.modulate = DataView.DIM.lightened(0.3)
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	what.focus_mode = Control.FOCUS_NONE
	row.add_child(name_of)
	row.add_child(what)
	list.add_child(row)


func _slider(list: Container, knob: Array, is_now: float, change: Callable) -> void:
	var both := HBoxContainer.new()
	var s := HSlider.new()
	s.min_value = knob[2]
	s.max_value = knob[3]
	s.step = 0.01 if knob[3] - knob[2] < 15.0 else 0.5
	s.value = is_now
	s.focus_mode = Control.FOCUS_NONE
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var says := Label.new()
	says.custom_minimum_size.x = 110
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	says.text = _say(is_now, knob)
	s.value_changed.connect(func(v: float) -> void:
		says.text = _say(v, knob)
		change.call(v))
	both.add_child(s)
	both.add_child(says)
	_row(list, knob[0], both)


static func _say(v: float, knob: Array) -> String:
	if knob[1] in ["of a stride", "of the step"]:
		return "%.0f %%" % (v * 100.0)
	var unit: String = knob[1] if knob[1] in ["", "°"] else " " + knob[1]
	return ("%.2f" if knob[3] - knob[2] < 15.0 else "%.0f") % v + unit


func _button(list: Container, text: String, does: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(does)
	list.add_child(b)
