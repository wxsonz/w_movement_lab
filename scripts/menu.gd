class_name Menu
extends CanvasLayer
## Tab: who she is, her mood, a few numbers to play with. 0 to 5 change her mood in play too.

const HELP := "WASD move   Mouse look   Shift sprint   Space jump   C slide   E dash   0-5 mood   F2 change character   R start again   Tab menu"

@export var runner_path: NodePath
@export var camera_path: NodePath

var _her: Runner
var _cam: FollowCamera
var _panel: PanelContainer
var _list: VBoxContainer
var _mood: OptionButton


func _ready() -> void:
	_her = get_node(runner_path)
	_cam = get_node(camera_path)
	var help := Label.new()
	help.text = HELP
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 14)
	help.modulate.a = 0.75
	add_child(help)
	get_tree().create_timer(12.0).timeout.connect(help.hide)
	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 20)
	_panel.custom_minimum_size.x = 380
	_panel.hide()
	add_child(_panel)
	_list = VBoxContainer.new()
	_panel.add_child(_list)
	var who := OptionButton.new()
	for p: Dictionary in People.ALL:
		who.add_item(p.name)
	who.selected = _her.who
	who.item_selected.connect(_her.be)
	_row("Character", who)
	_mood = OptionButton.new()
	for m: Dictionary in Moods.ALL:
		_mood.add_item(m.name)
	_mood.item_selected.connect(_feel)
	_row("Mood", _mood)
	_slide("Run speed", _her, &"run_speed", 1.0, 9.0)
	_slide("Sprint speed", _her, &"sprint_speed", 3.0, 14.0)
	_slide("Jump height", _her, &"jump_height", 0.5, 4.0)
	_slide("Gravity", _her, &"gravity", 8.0, 40.0)
	_slide("Arm swing", _her.body, &"swing_size", 0.0, 2.0)
	_slide("Bounce", _her.body, &"bounce_size", 0.0, 3.0)
	_slide("Camera distance", _cam, &"away", 1.6, 9.0)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"menu"):
		_panel.visible = not _panel.visible
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _panel.visible else Input.MOUSE_MODE_CAPTURED
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode >= KEY_0 and e.physical_keycode <= KEY_5:
		_feel(e.physical_keycode - KEY_0)


func _feel(i: int) -> void:
	_her.body.mood = Moods.ALL[i]
	_mood.selected = i


func _row(text: String, what: Control) -> void:
	var row := HBoxContainer.new()
	var name_of := Label.new()
	name_of.text = text
	name_of.custom_minimum_size.x = 150
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	what.focus_mode = Control.FOCUS_NONE
	row.add_child(name_of)
	row.add_child(what)
	_list.add_child(row)


func _slide(text: String, on: Object, prop: StringName, low: float, top: float) -> void:
	var s := HSlider.new()
	s.min_value = low
	s.max_value = top
	s.step = 0.05
	s.value = on.get(prop)
	s.custom_minimum_size.y = 26
	s.value_changed.connect(func(v: float) -> void: on.set(prop, v))
	_row(text, s)
