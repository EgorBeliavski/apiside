extends Control

signal closed

const ACCENT := Color(0.2, 1.0, 0.3)
const CYAN := Color(0.0, 0.8, 1.0)
const YELLOW := Color(1.0, 0.82, 0.25)

const ICON_DIR := "res://art/"

const WALLPAPER_PATH := "res://art/wallpaper_desktop.png"

var mono: Font
var fs: VirtualFS

var apps := [
	{"id": "terminal", "name": "TERMINAL", "icon": ">_", "color": Color(0.2, 1.0, 0.3)},
	{"id": "files", "name": "FILES", "icon": "[ ]", "color": Color(0.0, 0.8, 1.0)},
	{"id": "messenger", "name": "MESSENGER", "icon": "@", "color": Color(1.0, 0.82, 0.25)},
	{"id": "map", "name": "MAP", "icon": "#", "color": Color(1.0, 0.55, 0.25)},
	{"id": "glossary", "name": "GLOSSARY", "icon": "?", "color": Color(0.7, 0.55, 1.0)}
]

var current_layer: CanvasLayer = null
var current_app: Control = null
var open_apps: Dictionary = {}
var messenger_badge: Label


func _ready() -> void:
	mono = UIFont.mono()

	_build_desktop()

	Messenger.unread_changed.connect(_update_messenger_badge)
	_update_messenger_badge()


func _build_desktop() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.05)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	if ResourceLoader.exists(WALLPAPER_PATH):
		var wallpaper := TextureRect.new()
		wallpaper.texture = load(WALLPAPER_PATH) as Texture2D
		wallpaper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		wallpaper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		wallpaper.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		wallpaper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		wallpaper.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(wallpaper)

	var title := Label.new()
	title.text = "DESKTOP v1.0"
	title.position = Vector2(20, 20)
	title.add_theme_font_override("font", mono)
	title.add_theme_font_size_override("font_size", UIFont.px(16))
	title.add_theme_color_override("font_color", ACCENT)
	add_child(title)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.position = Vector2(40, 80)
	grid.add_theme_constant_override("h_separation", 30)
	grid.add_theme_constant_override("v_separation", 30)

	for app in apps:
		var btn := _create_app_button(app)
		grid.add_child(btn)

	add_child(grid)

	var close_btn := Button.new()
	close_btn.text = "[×] Close"
	close_btn.position = Vector2(200, 20)
	close_btn.add_theme_font_override("font", mono)
	close_btn.add_theme_font_size_override("font_size", UIFont.px(14))
	close_btn.add_theme_color_override("font_color", Color(1, 0.3, 0.3))
	close_btn.pressed.connect(func(): closed.emit())
	add_child(close_btn)


func _create_app_button(app: Dictionary) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.custom_minimum_size = Vector2(120, 140)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(100, 100)
	btn.flat = true

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.7)
	style.border_color = app["color"]
	style.set_border_width_all(2)

	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)
	btn.add_theme_stylebox_override("pressed", style)

	var tex := _load_icon(app["id"])

	if tex != null:
		var rect := TextureRect.new()
		rect.texture = tex
		rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rect.offset_left = 4
		rect.offset_top = 4
		rect.offset_right = -4
		rect.offset_bottom = -4
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(rect)
	else:
		var icon_label := Label.new()
		icon_label.text = app["icon"]
		icon_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		icon_label.add_theme_font_override("font", mono)
		icon_label.add_theme_font_size_override("font_size", UIFont.px(32))
		icon_label.add_theme_color_override("font_color", app["color"])
		icon_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(icon_label)

	btn.pressed.connect(func(): _open_app(app["id"]))
	box.add_child(btn)

	if app["id"] == "messenger":
		messenger_badge = Label.new()
		messenger_badge.position = Vector2(75, 0)
		messenger_badge.add_theme_font_size_override("font_size", UIFont.px(18))
		messenger_badge.add_theme_color_override("font_color", Color.RED)
		messenger_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(messenger_badge)

	var name_label := Label.new()
	name_label.text = app["name"]
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_override("font", mono)
	name_label.add_theme_font_size_override("font_size", UIFont.px(14))
	name_label.add_theme_color_override("font_color", app["color"])
	box.add_child(name_label)

	return box


func _load_icon(app_id: String) -> Texture2D:
	for file_name in [
		"icon_%s.png" % app_id,
		"%s_icon.png" % app_id
	]:
		var path: String = ICON_DIR + file_name

		if ResourceLoader.exists(path):
			return load(path) as Texture2D

	return null


func _update_messenger_badge() -> void:
	if not is_instance_valid(messenger_badge):
		return

	var n: int = Messenger.total_unread()
	messenger_badge.text = str(n) if n > 0 else ""


func _open_app(app_id: String) -> void:
	if current_app != null:
		return

	if open_apps.has(app_id):
		current_app = open_apps[app_id]
		current_app.show()
		return

	var app: Control = null

	if app_id == "map":
		app = SectorMap.new()
	elif app_id == "glossary":
		app = GlossaryApp.new()
	else:
		var scene_path := ""

		match app_id:
			"terminal":
				scene_path = "res://computer.tscn"
			"files":
				scene_path = "res://filemanager.tscn"
			"messenger":
				scene_path = "res://messenger_ui.tscn"

		if scene_path.is_empty():
			return

		var packed: PackedScene = load(scene_path) as PackedScene
		if packed == null:
			push_error("Cannot load application: " + scene_path)
			return

		app = packed.instantiate()

	if current_layer == null:
		current_layer = CanvasLayer.new()
		current_layer.layer = 3
		add_child(current_layer)

	current_layer.add_child(app)
	app.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	if app.has_signal("closed"):
		app.closed.connect(_close_app)
	else:
		push_error("App has no 'closed' signal: " + app_id)

	open_apps[app_id] = app
	current_app = app


func _close_app() -> void:
	if current_app == null:
		return

	current_app.hide()
	current_app = null


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and current_app != null and is_visible_in_tree():
		_close_app()
		get_viewport().set_input_as_handled()
