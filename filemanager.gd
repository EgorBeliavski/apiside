extends Panel

signal closed
var fs: VirtualFS
var current_path := "/home/user"
var mono: Font
var file_list: VBoxContainer

func _ready() -> void:
	fs = VFS

	mono = UIFont.mono()

	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh()

func _build_ui() -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.02, 0.02, 0.05, 0.98)
	add_theme_stylebox_override("panel", bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	add_child(margin)

	var vbox := VBoxContainer.new()
	margin.add_child(vbox)

	
	var title := Label.new()
	title.text = "FILE MANAGER"
	title.add_theme_font_override("font", mono)
	title.add_theme_font_size_override("font_size", UIFont.px(20))
	title.add_theme_color_override("font_color", CYAN)
	vbox.add_child(title)

	var path_bar := LineEdit.new()
	path_bar.text = current_path
	path_bar.add_theme_font_override("font", mono)
	path_bar.add_theme_font_size_override("font_size", UIFont.px(14))
	path_bar.add_theme_color_override("font_color", CYAN)
	path_bar.text_submitted.connect(func(p: String):
		current_path = p
		_refresh()
	)
	vbox.add_child(path_bar)

	file_list = VBoxContainer.new()
	file_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(file_list)

	var close_btn := Button.new()
	close_btn.text = "[×] Close"
	close_btn.pressed.connect(func(): closed.emit())
	vbox.add_child(close_btn)

const CYAN := Color(0.0, 0.8, 1.0)

func _refresh() -> void:
	for child in file_list.get_children():
		child.queue_free()

	var node := fs.get_fs_node(current_path)
	if node == null:
		return

	for c in node.children:
		var btn := Button.new()
		var icon := "[DIR]" if not c.is_file else "[FILE]"
		btn.text = "%s %s" % [icon, c.name]
		btn.flat = true
		btn.add_theme_font_override("font", mono)
		btn.add_theme_font_size_override("font_size", UIFont.px(14))
		btn.add_theme_color_override("font_color", 
			CYAN if c.is_file else Color(0.2, 1.0, 0.3))
		btn.pressed.connect(func():
			if c.is_file:
				_show_file(c)
			else:
				current_path = current_path.trim_suffix("/") + "/" + c.name
				_refresh()
		)
		file_list.add_child(btn)

func _show_file(file_node) -> void:
	for child in file_list.get_children():
		child.queue_free()

	var back_btn := Button.new()
	back_btn.text = "< Back"
	back_btn.flat = true
	back_btn.add_theme_font_override("font", mono)
	back_btn.add_theme_font_size_override("font_size", UIFont.px(14))
	back_btn.add_theme_color_override("font_color", CYAN)
	back_btn.pressed.connect(_refresh)
	file_list.add_child(back_btn)

	var content := RichTextLabel.new()
	content.bbcode_enabled = true
	content.text = "[color=cyan]%s[/color]\n\n[color=white]%s[/color]" % [
		file_node.name, file_node.content
	]
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_font_override("normal_font", mono)
	content.add_theme_font_size_override("normal_font_size", UIFont.px(14))
	file_list.add_child(content)
