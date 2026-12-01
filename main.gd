extends Control

const DesktopScene: PackedScene = preload("res://desktop.tscn")

@onready var computer_button: TextureButton = $Computer

var current_layer: CanvasLayer = null
var current_desktop: Control = null
var fs: VirtualFS


func _ready() -> void:
	fs = VirtualFS.new()

	if computer_button:
		computer_button.pressed.connect(_open_desktop)

	GameState.ai_defeated.connect(func(): _show_end(true, ""))
	GameState.sector_cleared.connect(func(_title: String): _show_end(true, "sector"))
	GameState.game_lost.connect(func(reason: String): _show_end(false, reason))

	
	Messenger.start_tutorial()


func _show_end(win: bool, reason: String) -> void:
	add_child(EndScreen.new(win, reason))


func _open_desktop() -> void:
	GameState.in_computer = true
	if current_desktop != null:
		current_desktop.show()
		return

	current_layer = CanvasLayer.new()
	add_child(current_layer)

	current_desktop = DesktopScene.instantiate()
	current_desktop.fs = fs
	current_layer.add_child(current_desktop)
	current_desktop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	current_desktop.closed.connect(_close_desktop)


func _close_desktop() -> void:
	if current_desktop != null:
		current_desktop.hide()
	GameState.in_computer = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if current_desktop != null and current_desktop.visible:
			_close_desktop()
