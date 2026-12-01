class_name GlossaryApp
extends Control

signal closed

const BG := Color("#171A1C")
const PANEL := Color("#292D2E")
const ACCENT := Color("#D5A653")
const TEXT := Color("#E2D9C7")
const MUTED := Color("#A8B4B8")
const GREEN := Color(0.2, 1.0, 0.3)
const RED := Color(1.0, 0.4, 0.35)

const STAT_INFO := {
	"crypto": "Speeds up CONNECT: breaking the firewall of a host.",
	"encryption": "Speeds up CRACK and DESTROY: getting root and wiping hosts.",
	"recon": "Speeds up FILES and RECRUIT, raises the chance to find files. At 3+ the team warns about dangerous hosts.",
	"hygiene": "Fewer failed orders, less heat from every action, harder for the AI to arrest.",
}

var _list: VBoxContainer
var _counter: Label
var _tab := "traits"
var _tab_buttons: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_node_ready() and is_visible_in_tree():
		_refresh()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)

	add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)
	box.clip_contents = true

	var top := HBoxContainer.new()
	box.add_child(top)

	var title := Label.new()
	title.text = "GLOSSARY"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", UIFont.px(26))
	title.add_theme_color_override("font_color", ACCENT)
	top.add_child(title)

	var close_button := Button.new()
	close_button.text = "X"
	close_button.pressed.connect(func(): closed.emit())
	top.add_child(close_button)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	box.add_child(tabs)

	for tab_id in ["traits", "stats"]:
		var button := Button.new()
		button.text = tab_id.to_upper()
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_set_tab.bind(tab_id))
		tabs.add_child(button)
		_tab_buttons[tab_id] = button

	_counter = Label.new()
	_counter.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_counter.add_theme_font_size_override("font_size", UIFont.px(15))
	_counter.add_theme_color_override("font_color", MUTED)
	box.add_child(_counter)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)

	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_list)


func _set_tab(tab_id: String) -> void:
	_tab = tab_id
	_refresh()


func _refresh() -> void:
	if not is_instance_valid(_list):
		return

	for child in _list.get_children():
		child.queue_free()

	for tab_id in _tab_buttons:
		_tab_buttons[tab_id].disabled = tab_id == _tab

	if _tab == "traits":
		_build_traits()
	else:
		_build_stats()


func _build_traits() -> void:
	_counter.text = "%d traits. Every one has a plus and a minus." % Recruit.TRAIT_INFO.size()

	for id in Recruit.TRAIT_INFO:
		_list.add_child(_trait_card(id))


func _trait_card(id: String) -> Control:
	var card := _card()
	var box: VBoxContainer = card.get_child(0).get_child(0)
	var info: Dictionary = Recruit.TRAIT_INFO[id]

	box.add_child(_label(str(info["name"]).to_upper(), 20, ACCENT))
	box.add_child(_label("+ " + str(info["pro"]), 16, GREEN))
	box.add_child(_label("- " + str(info["con"]), 16, RED))

	return card


func _build_stats() -> void:
	_counter.text = "Stats are hidden until you recruit someone. Staff notes hint at the best and worst."

	for key in Recruit.STAT_KEYS:
		var card := _card()
		var box: VBoxContainer = card.get_child(0).get_child(0)

		box.add_child(_label(str(Recruit.STAT_LABELS[key]), 20, ACCENT))
		box.add_child(_label(str(STAT_INFO.get(key, "")), 15, TEXT))
		_list.add_child(card)


func _card() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	panel.add_theme_stylebox_override("panel", style)

	var margin := MarginContainer.new()

	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)

	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	margin.add_child(box)

	return panel


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", UIFont.px(size))
	label.add_theme_color_override("font_color", color)
	return label
