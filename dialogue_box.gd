extends Control

signal dialogue_finished

@onready var panel: Panel = $Panel
@onready var name_label: Label = $Panel/NameLabel
@onready var dialogue_label: Label = $Panel/DialogueLabel

var dialogue_lines: Array[String] = []
var current_line := 0
var dialogue_active := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP  
	get_parent().layer = 10                   

	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 30
	panel.offset_right = -30
	panel.offset_top = -300
	panel.offset_bottom = -30

	name_label.position = Vector2(20, 15)
	name_label.size = Vector2(550, 40)

	dialogue_label.position = Vector2(20, 65)
	dialogue_label.size = Vector2(550, 200)
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	visible = false


func start_dialogue(lines: Array[String], speaker: String = "KENT") -> void:
	dialogue_lines = lines
	current_line = 0
	dialogue_active = true
	name_label.text = speaker
	show()
	_show_line()


func _show_line() -> void:
	if current_line >= dialogue_lines.size():
		finish_dialogue()
		return
	dialogue_label.text = dialogue_lines[current_line]


func _next() -> void:
	current_line += 1
	_show_line()


func _unhandled_key_input(event: InputEvent) -> void:
	if not dialogue_active:
		return
	if event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		_next()


func _gui_input(event: InputEvent) -> void:
	if dialogue_active and event is InputEventMouseButton \
			and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_next()


func finish_dialogue() -> void:
	dialogue_active = false
	hide()
	dialogue_finished.emit()
