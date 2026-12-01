extends Control

signal closed

const DEFAULT_CONTACT := "ELLIOT"

const CONTACT_TITLES := {
	"ELLIOT": "ELLIOT(TWIN)"
}

const BG := Color("#171A1C")
const PANEL := Color("#292D2E")
const PANEL_DARK := Color("#202426")
const ACCENT := Color("#D5A653")
const TEXT := Color("#E2D9C7")
const MUTED := Color("#A8B4B8")
const MY_MESSAGE := Color("#34382F")

var contacts_page: VBoxContainer
var chat_page: VBoxContainer
var contacts_list: VBoxContainer
var clear_offline_button: Button

var cards: Dictionary = {}
var current_contact := ""

var chat_title: Label
var chat_status: Label
var scroll: ScrollContainer
var log_box: VBoxContainer
var choices_box: VBoxContainer

var order_panel: PanelContainer
var order_panel_header: HBoxContainer
var order_panel_title: Label
var order_close_button: Button

var host_select: OptionButton
var action_select: OptionButton
var order_info: Label
var order_progress: ProgressBar
var order_status: Label
var assign_button: Button
var ai_status: Label
var lay_low_button: Button
var pull_back_button: Button

var selected_host := ""
var selected_action := HostData.Action.CONNECT
var order_panel_collapsed := false

var _refreshing_order_ui := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_build_ui()

	_ensure_contact(DEFAULT_CONTACT)

	for contact in Messenger.history.keys():
		_ensure_contact(str(contact))

	for contact in cards.keys():
		_update_preview(contact)

	_refresh_unread()
	_refresh_all_contact_statuses()
	_show_contacts()

	_connect_signals()

	Messenger.start_tutorial()


func _exit_tree() -> void:
	_disconnect_signals()
	Messenger.open_contact = ""


func _connect_signals() -> void:
	if not Messenger.message_added.is_connected(_on_message):
		Messenger.message_added.connect(_on_message)

	if not Messenger.choices_changed.is_connected(_on_choices):
		Messenger.choices_changed.connect(_on_choices)

	if not Messenger.unread_changed.is_connected(_refresh_unread):
		Messenger.unread_changed.connect(_refresh_unread)

	if not Orders.order_started.is_connected(_on_order_changed):
		Orders.order_started.connect(_on_order_changed)

	if not Orders.order_finished.is_connected(_on_order_finished):
		Orders.order_finished.connect(_on_order_finished)

	if not Orders.order_cancelled.is_connected(_on_order_changed):
		Orders.order_cancelled.connect(_on_order_changed)

	if not HostNet.stage_changed.is_connected(_on_host_stage_changed):
		HostNet.stage_changed.connect(_on_host_stage_changed)

	if not GameState.recruit_added.is_connected(_on_team_changed):
		GameState.recruit_added.connect(_on_team_changed)

	if not GameState.recruit_removed.is_connected(_on_team_changed):
		GameState.recruit_removed.connect(_on_team_changed)


func _disconnect_signals() -> void:
	if Messenger.message_added.is_connected(_on_message):
		Messenger.message_added.disconnect(_on_message)

	if Messenger.choices_changed.is_connected(_on_choices):
		Messenger.choices_changed.disconnect(_on_choices)

	if Messenger.unread_changed.is_connected(_refresh_unread):
		Messenger.unread_changed.disconnect(_refresh_unread)

	if Orders.order_started.is_connected(_on_order_changed):
		Orders.order_started.disconnect(_on_order_changed)

	if Orders.order_finished.is_connected(_on_order_finished):
		Orders.order_finished.disconnect(_on_order_finished)

	if Orders.order_cancelled.is_connected(_on_order_changed):
		Orders.order_cancelled.disconnect(_on_order_changed)

	if HostNet.stage_changed.is_connected(_on_host_stage_changed):
		HostNet.stage_changed.disconnect(_on_host_stage_changed)

	if GameState.recruit_added.is_connected(_on_team_changed):
		GameState.recruit_added.disconnect(_on_team_changed)

	if GameState.recruit_removed.is_connected(_on_team_changed):
		GameState.recruit_removed.disconnect(_on_team_changed)


func _process(_delta: float) -> void:
	if chat_page.visible and not current_contact.is_empty():
		_update_order_display()

	_refresh_all_contact_statuses()


func _on_team_changed(_recruit: Recruit, _slot: int) -> void:
	_refresh_all_contact_statuses()
	_refresh_order_panel()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)

	var main_box := VBoxContainer.new()
	main_box.add_theme_constant_override("separation", 14)
	margin.add_child(main_box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	main_box.add_child(header)

	var title := _make_label("MESSENGER", ACCENT, 27)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	header.add_child(_make_label("LOCAL NETWORK", MUTED, 12))

	var close_button := Button.new()
	close_button.text = "X"
	_style_button(close_button)
	close_button.pressed.connect(func(): closed.emit())
	header.add_child(close_button)

	main_box.add_child(_make_separator())

	contacts_page = VBoxContainer.new()
	contacts_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_box.add_child(contacts_page)

	chat_page = VBoxContainer.new()
	chat_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat_page.visible = false
	chat_page.add_theme_constant_override("separation", 10)
	main_box.add_child(chat_page)

	_build_contacts()
	_build_chat()


func _make_separator() -> HSeparator:
	var separator := HSeparator.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#69777A")
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	separator.add_theme_stylebox_override("separator", style)
	return separator


func _make_label(value: String, color: Color, size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", UIFont.px(size))
	return label


func _make_panel(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_border_width_all(0)
	style.set_corner_radius_all(5)
	style.set_content_margin_all(12)
	return style


func _style_button(button: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = PANEL
	normal.set_border_width_all(0)
	normal.set_corner_radius_all(4)
	normal.set_content_margin_all(9)

	var hover := normal.duplicate()
	hover.bg_color = Color("#3A3E3E")

	var pressed := normal.duplicate()
	pressed.bg_color = Color("#414039")

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", ACCENT)
	button.add_theme_font_size_override("font_size", UIFont.px(16))


func _title_of(contact: String) -> String:
	return str(CONTACT_TITLES.get(
		contact,
		Messenger.contact_names.get(contact, contact)
	))


func _is_contact_online(contact: String) -> bool:
	if contact == DEFAULT_CONTACT:
		return not Messenger.tutorial_complete

	return GameState.has_recruit(contact.to_lower())


func _status_text(contact: String) -> String:
	return "ONLINE" if _is_contact_online(contact) else "OFFLINE"


func _status_color(contact: String) -> Color:
	return ACCENT if _is_contact_online(contact) else MUTED


func _update_contact_status(contact: String) -> void:
	if not cards.has(contact):
		return

	var status: Label = cards[contact].get("status")

	if is_instance_valid(status):
		status.text = _status_text(contact)
		status.add_theme_color_override("font_color", _status_color(contact))

	if current_contact == contact and is_instance_valid(chat_status):
		chat_status.text = _status_text(contact)
		chat_status.add_theme_color_override("font_color", _status_color(contact))


func _refresh_all_contact_statuses() -> void:
	var has_offline := false

	for contact in cards.keys():
		_update_contact_status(str(contact))

		if not _is_contact_online(str(contact)):
			has_offline = true

	if is_instance_valid(clear_offline_button):
		clear_offline_button.visible = has_offline

	if not current_contact.is_empty() and is_instance_valid(chat_status):
		chat_status.text = _status_text(current_contact)
		chat_status.add_theme_color_override(
			"font_color",
			_status_color(current_contact)
		)


func _build_contacts() -> void:
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	contacts_page.add_child(title_row)

	var chats_label := _make_label("CHATS", ACCENT, 22)
	chats_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(chats_label)

	clear_offline_button = Button.new()
	clear_offline_button.text = "CLEAR OFFLINE"
	_style_button(clear_offline_button)
	clear_offline_button.visible = false
	clear_offline_button.pressed.connect(_clear_offline_chats)
	title_row.add_child(clear_offline_button)

	contacts_page.add_child(_make_separator())

	var contacts_scroll := ScrollContainer.new()
	contacts_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contacts_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	contacts_page.add_child(contacts_scroll)

	contacts_list = VBoxContainer.new()
	contacts_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contacts_list.add_theme_constant_override("separation", 10)
	contacts_scroll.add_child(contacts_list)


func _clear_offline_chats() -> void:
	for contact in cards.keys():
		var id := str(contact)

		if _is_contact_online(id):
			continue

		Messenger.delete_chat(id)

		var button = cards[id].get("button")

		if is_instance_valid(button):
			button.queue_free()

		cards.erase(id)

	_refresh_unread()


func _ensure_contact(contact: String) -> void:
	if cards.has(contact):
		return

	var button := Button.new()
	button.text = ""
	button.custom_minimum_size = Vector2(0, 100)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(button)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(box)

	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 12
	box.offset_top = 10
	box.offset_right = -12
	box.offset_bottom = -10

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(header)

	var name_label := _make_label(_title_of(contact), TEXT, 21)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(name_label)

	var badge := _make_label("", ACCENT, 15)
	header.add_child(badge)

	var status := _make_label(_status_text(contact), _status_color(contact), 12)
	header.add_child(status)

	var preview := _make_label("No messages", MUTED, 15)
	preview.clip_text = true
	preview.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(preview)

	button.pressed.connect(func(): _open_chat(contact))
	contacts_list.add_child(button)

	cards[contact] = {
		"name": name_label,
		"preview": preview,
		"badge": badge,
		"status": status,
		"button": button
	}


func _update_preview(contact: String) -> void:
	if not cards.has(contact):
		return

	var preview: Label = cards[contact]["preview"]
	var name_label: Label = cards[contact]["name"]

	if not is_instance_valid(preview):
		return

	name_label.text = _title_of(contact)

	var history: Array = Messenger.history.get(contact, [])

	if history.is_empty():
		preview.text = "No messages"
	else:
		var last := str(history.back().get("text", "")).strip_edges()
		preview.text = last.replace("\n", " ")

	_update_contact_status(contact)


func _refresh_unread() -> void:
	for contact in cards.keys():
		var badge: Label = cards[contact]["badge"]

		if not is_instance_valid(badge):
			continue

		var count := int(Messenger.unread.get(contact, 0))
		badge.text = "[%d]" % count if count > 0 else ""


func _show_contacts() -> void:
	current_contact = ""
	contacts_page.visible = true
	chat_page.visible = false
	Messenger.open_contact = ""


func _build_chat() -> void:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	chat_page.add_child(header)

	var back_button := Button.new()
	back_button.text = "< BACK"
	_style_button(back_button)
	back_button.pressed.connect(_show_contacts)
	header.add_child(back_button)

	var contact_info := VBoxContainer.new()
	contact_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(contact_info)

	chat_title = _make_label("", TEXT, 20)
	contact_info.add_child(chat_title)

	chat_status = _make_label("", MUTED, 12)
	contact_info.add_child(chat_status)

	chat_page.add_child(_make_separator())

	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	chat_page.add_child(scroll)

	log_box = VBoxContainer.new()
	log_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_box.add_theme_constant_override("separation", 18)
	scroll.add_child(log_box)

	chat_page.add_child(_make_separator())

	_build_order_panel()

	chat_page.add_child(_make_separator())

	choices_box = VBoxContainer.new()
	choices_box.add_theme_constant_override("separation", 8)
	chat_page.add_child(choices_box)


func _open_chat(contact: String) -> void:
	current_contact = contact

	_set_order_panel_collapsed(false)

	contacts_page.visible = false
	chat_page.visible = true

	chat_title.text = _title_of(contact)
	_update_contact_status(contact)

	Messenger.open_contact = contact
	Messenger.mark_read(contact)

	for child in log_box.get_children():
		child.queue_free()

	for msg in Messenger.history.get(contact, []):
		_add_bubble(msg)

	_refresh_choices()
	_refresh_order_panel()


func _on_message(contact: String, msg: Dictionary) -> void:
	_ensure_contact(contact)
	_update_preview(contact)
	_refresh_unread()

	if chat_page.visible and current_contact == contact:
		_add_bubble(msg)
		Messenger.mark_read(contact)


func _add_bubble(msg: Dictionary) -> void:
	var mine: bool = msg.get("from", "") == "YOU"

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = (
		BoxContainer.ALIGNMENT_END
		if mine
		else BoxContainer.ALIGNMENT_BEGIN
	)

	var bubble := PanelContainer.new()
	var bubble_color := MY_MESSAGE if mine else PANEL_DARK
	bubble.add_theme_stylebox_override("panel", _make_panel(bubble_color))

	var label := Label.new()
	label.text = str(msg.get("text", ""))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 250
	label.add_theme_color_override("font_color", TEXT)
	label.add_theme_font_size_override("font_size", UIFont.px(18))

	bubble.add_child(label)
	row.add_child(bubble)
	log_box.add_child(row)

	var font := label.get_theme_font("font")
	var font_size := label.get_theme_font_size("font_size")
	var text_size := font.get_multiline_string_size(
		label.text,
		HORIZONTAL_ALIGNMENT_LEFT,
		label.custom_minimum_size.x,
		font_size
	)
	label.custom_minimum_size.y = ceilf(text_size.y)

	await get_tree().process_frame

	if is_instance_valid(scroll):
		scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)


func _build_order_panel() -> void:
	order_panel = PanelContainer.new()
	order_panel.add_theme_stylebox_override("panel", _make_panel(PANEL))
	chat_page.add_child(order_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	order_panel.add_child(box)

	order_panel_header = HBoxContainer.new()
	order_panel_header.add_theme_constant_override("separation", 8)
	box.add_child(order_panel_header)

	order_panel_title = _make_label("RECRUIT ORDERS", ACCENT, 17)
	order_panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	order_panel_header.add_child(order_panel_title)

	order_close_button = Button.new()
	order_close_button.text = "X"
	_style_button(order_close_button)
	order_close_button.pressed.connect(_toggle_order_panel)
	order_panel_header.add_child(order_close_button)

	ai_status = _make_label("", MUTED, 13)
	ai_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(ai_status)

	host_select = OptionButton.new()
	host_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_option_button(host_select)
	host_select.item_selected.connect(_on_host_selected)
	box.add_child(host_select)

	action_select = OptionButton.new()
	action_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_option_button(action_select)
	action_select.item_selected.connect(_on_action_selected)
	box.add_child(action_select)

	order_info = _make_label("Select a host and operation.", MUTED, 14)
	order_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(order_info)

	order_progress = ProgressBar.new()
	order_progress.min_value = 0.0
	order_progress.max_value = 100.0
	order_progress.value = 0.0
	order_progress.show_percentage = true
	box.add_child(order_progress)

	order_status = _make_label("", MUTED, 13)
	box.add_child(order_status)

	assign_button = Button.new()
	assign_button.text = "ASSIGN ORDER"
	assign_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(assign_button)
	assign_button.pressed.connect(_on_assign_pressed)
	box.add_child(assign_button)

	var response_row := HBoxContainer.new()
	response_row.add_theme_constant_override("separation", 8)
	box.add_child(response_row)

	lay_low_button = Button.new()
	lay_low_button.text = "LAY LOW"
	lay_low_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(lay_low_button)
	lay_low_button.pressed.connect(_on_lay_low_pressed)
	response_row.add_child(lay_low_button)

	pull_back_button = Button.new()
	pull_back_button.text = "PULL BACK"
	pull_back_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(pull_back_button)
	pull_back_button.pressed.connect(_on_pull_back_pressed)
	response_row.add_child(pull_back_button)

	_set_order_panel_collapsed(false)


func _toggle_order_panel() -> void:
	_set_order_panel_collapsed(not order_panel_collapsed)


func _set_order_panel_collapsed(collapsed: bool) -> void:
	order_panel_collapsed = collapsed

	if not is_instance_valid(order_panel):
		return

	var box := order_panel.get_child(0) as VBoxContainer

	for child in box.get_children():
		if child != order_panel_header:
			child.visible = not collapsed

	order_close_button.text = "+" if collapsed else "X"

	order_panel_title.text = (
		"RECRUIT ORDERS [+]"
		if collapsed
		else "RECRUIT ORDERS"
	)


func _style_option_button(option: OptionButton) -> void:
	option.add_theme_color_override("font_color", TEXT)
	option.add_theme_color_override("font_hover_color", ACCENT)
	option.add_theme_font_size_override("font_size", UIFont.px(15))

	var normal := StyleBoxFlat.new()
	normal.bg_color = PANEL_DARK
	normal.set_corner_radius_all(4)
	normal.set_content_margin_all(8)

	option.add_theme_stylebox_override("normal", normal)
	option.add_theme_stylebox_override("hover", normal)
	option.add_theme_stylebox_override("pressed", normal)


func _get_current_recruit() -> Recruit:
	if current_contact.is_empty():
		return null

	return Messenger.get_recruit(current_contact)


func _refresh_order_panel() -> void:
	if not is_instance_valid(order_panel):
		return

	var recruit := _get_current_recruit()
	var has_recruit := recruit != null

	order_panel.visible = has_recruit

	if not has_recruit:
		return

	_refresh_host_options()
	_refresh_action_options()
	_update_order_display()


func _refresh_host_options() -> void:
	_refreshing_order_ui = true
	host_select.clear()

	var hosts: Array = HostNet.get_hosts()
	hosts.sort()

	for host in hosts:
		if HostNet.get_stage(host) == HostData.Stage.DESTROYED:
			continue

		host_select.add_item(str(host))
		host_select.set_item_metadata(
			host_select.item_count - 1,
			str(host)
		)

	var selected_index := 0

	for i in range(host_select.item_count):
		if str(host_select.get_item_metadata(i)) == selected_host:
			selected_index = i
			break

	if host_select.item_count > 0:
		host_select.select(selected_index)
		selected_host = str(host_select.get_item_metadata(selected_index))

	_refreshing_order_ui = false


func _refresh_action_options() -> void:
	_refreshing_order_ui = true
	action_select.clear()

	var actions := [
		HostData.Action.CONNECT,
		HostData.Action.CRACK,
		HostData.Action.FILES,
		HostData.Action.DESTROY,
		HostData.Action.RECRUIT
	]

	for action in actions:
		var action_name: String = HostData.ACTION_NAME[action].to_upper()
		action_select.add_item(action_name)
		action_select.set_item_metadata(
			action_select.item_count - 1,
			action
		)

	var selected_index := 0

	for i in range(action_select.item_count):
		if int(action_select.get_item_metadata(i)) == selected_action:
			selected_index = i
			break

	action_select.select(selected_index)
	selected_action = int(action_select.get_item_metadata(selected_index))

	_refreshing_order_ui = false


func _on_host_selected(index: int) -> void:
	if _refreshing_order_ui:
		return

	selected_host = str(host_select.get_item_metadata(index))
	_update_order_display()


func _on_action_selected(index: int) -> void:
	if _refreshing_order_ui:
		return

	selected_action = int(action_select.get_item_metadata(index))
	_update_order_display()


func _update_order_display() -> void:
	var recruit := _get_current_recruit()

	if recruit == null:
		return

	_update_ai_display(recruit)

	var active_order = Orders.get_order_for(recruit)

	if active_order != null:
		order_progress.value = active_order.progress() * 100.0
		order_status.text = "IN PROGRESS: %s / %s" % [
			active_order.host,
			HostData.ACTION_NAME[active_order.action].to_upper()
		]

		order_info.text = "TIME LEFT: %s" % _format_time(active_order.time_left())
		assign_button.text = "ORDER IN PROGRESS"
		assign_button.disabled = true
		host_select.disabled = true
		action_select.disabled = true
		return

	host_select.disabled = false
	action_select.disabled = false
	order_progress.value = 0.0

	var error := HostNet.check(selected_host, selected_action)

	if error != "":
		order_info.text = "UNAVAILABLE: " + error.to_upper()
		order_status.text = "Choose another operation or host."
		assign_button.disabled = true
		assign_button.text = "UNAVAILABLE"
		return

	var stat_key: String = HostData.ACTION_STAT[selected_action]
	var stat_value := recruit.get_stat(stat_key)

	var duration := Orders.preview_duration(
		recruit,
		selected_host,
		selected_action
	)

	var risk := Orders.preview_fail_chance(recruit, selected_host) * 100.0

	order_info.text = (
		"STAT: %s  Lv.%d\nTIME: %s\nFAIL RISK: %.0f%%"
		% [
			Recruit.STAT_LABELS[stat_key],
			stat_value,
			_format_time(duration),
			risk
		]
	)

	if selected_action == HostData.Action.DESTROY:
		order_info.text += "\nAI DAMAGE: %d\nWARNING: team exposure rises" % (
			HostNet.get_ai_damage(selected_host)
		)

	order_status.text = "READY TO ASSIGN"
	assign_button.disabled = Orders.is_busy(recruit)
	assign_button.text = "ASSIGN ORDER"


func _update_ai_display(recruit: Recruit) -> void:
	var lines := PackedStringArray()
	var warning := AIFocus.warning_text()

	if warning != "":
		lines.append(warning)

	lines.append("EXPOSURE: " + AIFocus.exposure_label(recruit))

	if AIFocus.is_hidden(recruit):
		lines.append("HIDING: %ds" % ceili(AIFocus.hide_time_left(recruit)))

	lines.append("AI CONTROL: %d%%" % GameState.ai_control)

	ai_status.text = "\n".join(lines)
	ai_status.add_theme_color_override(
		"font_color",
		ACCENT if warning != "" else MUTED
	)

	var busy := Orders.is_busy(recruit)

	lay_low_button.disabled = AIFocus.is_hidden(recruit) or busy
	pull_back_button.disabled = not busy


func _on_lay_low_pressed() -> void:
	var error := AIFocus.lay_low(current_contact)

	if error != "":
		order_status.text = "ERROR: " + error.to_upper()


func _on_pull_back_pressed() -> void:
	var error := AIFocus.pull_back(current_contact)

	if error != "":
		order_status.text = "ERROR: " + error.to_upper()


func _format_time(seconds: float) -> String:
	var total := int(ceil(seconds))
	var minutes := total / 60
	var remaining_seconds := total % 60

	if minutes > 0:
		return "%d:%02d" % [minutes, remaining_seconds]

	return "%ds" % remaining_seconds


func _on_assign_pressed() -> void:
	var recruit := _get_current_recruit()

	if recruit == null:
		return

	var error: String = Messenger.issue_recruit_order(
		current_contact,
		selected_host,
		selected_action
	)

	if error != "":
		order_status.text = "ERROR: " + error.to_upper()
	else:
		order_status.text = "ORDER SENT"

	_update_order_display()


func _on_order_changed(_order) -> void:
	_refresh_order_panel()


func _on_order_finished(_order, _success: bool) -> void:
	_refresh_order_panel()


func _on_host_stage_changed(_host: String, _stage: int) -> void:
	_refresh_order_panel()


func _on_choices(contact: String) -> void:
	if contact != current_contact:
		return

	_refresh_choices()


func _refresh_choices() -> void:
	for child in choices_box.get_children():
		child.queue_free()

	if current_contact.is_empty():
		return

	var contact := current_contact

	for choice in Messenger.pending_choices.get(contact, []):
		var choice_text := str(choice)

		var button := Button.new()
		button.text = choice_text
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_button(button)

		button.pressed.connect(
			func():
				Messenger.pick(contact, choice_text)
		)

		choices_box.add_child(button)
