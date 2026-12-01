extends HBoxContainer

signal first_shown   # панель впервые реально появилась (пригодится туториалу)

const SLOT_MAX_WIDTH := 136
const SLOT_HEIGHT := 136
const ACCENT := Color("#33ff66")

var slots: Array[PanelContainer] = []
var _slot_size := Vector2(SLOT_MAX_WIDTH, SLOT_HEIGHT)   # ширина считается по экрану
var popup: PanelContainer
var popup_label: Label
var popup_slot := -1
var _seen := false


func _ready() -> void:
	# Прижимаем к низу экрана на всю ширину
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	offset_top = -144      # высота слота 136 + отступ 8
	offset_bottom = -8
	offset_left = 0
	offset_right = 0

	mouse_filter = Control.MOUSE_FILTER_IGNORE   # сама панель клики не ловит
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 4)

	# Ширина слота по ширине экрана: пять слотов, зазоры по 4 и поля по 8 px.
	var free := get_viewport_rect().size.x - 16.0 - 4.0 * (GameState.MAX_TEAM - 1)
	_slot_size.x = clampf(floorf(free / GameState.MAX_TEAM), 60.0, SLOT_MAX_WIDTH)

	_build_popup()
	for i in GameState.MAX_TEAM:
		var slot := _make_slot(i)
		add_child(slot)
		slots.append(slot)
		_refresh(i)

	# Каждый сигнал подключаем ровно один раз
	GameState.recruit_added.connect(func(_r, i): _refresh(i))
	GameState.recruit_removed.connect(_on_removed)
	GameState.in_computer_changed.connect(func(_v): _update_visibility())
	GameState.team_bar_unlocked.connect(_update_visibility)
	visibility_changed.connect(func(): if not visible: _close_popup())
	_update_visibility()


# Видна, если Эллиот её открыл И мы не в компе
func _update_visibility() -> void:
	visible = GameState.team_bar_enabled and not GameState.in_computer
	if visible and not _seen:
		_seen = true
		first_shown.emit()


func _on_removed(_r: Recruit, i: int) -> void:
	if popup_slot == i:
		_close_popup()
	_refresh(i)


# ---------- слоты ----------

func _make_slot(i: int) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = _slot_size
	p.mouse_filter = Control.MOUSE_FILTER_STOP   # слот ловит наведение

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#10141f")
	sb.set_border_width_all(2)
	sb.border_color = Color("#2a3350")
	sb.set_content_margin_all(3)
	p.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.name = "Box"
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(vb)

	# Статы видны, пока курсор над слотом
	p.mouse_entered.connect(func(): _show_popup(i))
	p.mouse_exited.connect(_close_popup)
	return p


func _refresh(i: int) -> void:
	if i >= slots.size():
		return   # ячейки ещё не созданы
	var box: VBoxContainer = slots[i].get_node("Box")
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()

	var r: Recruit = GameState.team[i]
	if r == null:
		var empty := Label.new()
		empty.text = "--"
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty.modulate = Color(1, 1, 1, 0.3)
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(empty)
		return

	box.add_child(_make_portrait(r))

	var name_l := Label.new()
	name_l.text = r.display_name
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_l.add_theme_font_size_override("font_size", 12)
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(name_l)


# Портрет: нарисованный (r.icon), иначе персонаж из слоёв (лицо, тело, причёска),
# иначе цветной квадрат с буквой (если листов нет в проекте).
func _make_portrait(r: Recruit) -> Control:
	if r.icon != null:
		var t := TextureRect.new()
		t.texture = r.icon
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # чёткие пиксели
		t.custom_minimum_size = Vector2(0, 112)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return t

	# Персонаж из слоёв. Нет листов: сработает цветная заглушка ниже.
	if LookAtlas.available():
		return RecruitPortrait.new(r)

	var c := ColorRect.new()
	c.color = r.color
	c.custom_minimum_size = Vector2(0, 112)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = r.initial()
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", Color("#0b0e17"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(l)
	return c


# ---------- попап со статами ----------

func _build_popup() -> void:
	popup = PanelContainer.new()
	popup.top_level = true                       # контейнер его не раскладывает
	popup.visible = false
	popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#0b0e17")
	sb.set_border_width_all(2)
	sb.border_color = ACCENT
	sb.set_content_margin_all(8)
	popup.add_theme_stylebox_override("panel", sb)

	popup_label = Label.new()
	popup_label.add_theme_font_size_override("font_size", 12)
	popup_label.modulate = ACCENT
	popup.add_child(popup_label)
	add_child(popup)


func _show_popup(i: int) -> void:
	var r: Recruit = GameState.team[i]
	if r == null:
		_close_popup()   # у пустой ячейки статов нет
		return
	popup_slot = i
	popup_label.text = _popup_text(r)

	popup.visible = true
	popup.size = popup.get_combined_minimum_size()   # пересчёт под новый текст
	var slot := slots[i]
	var x := slot.global_position.x + slot.size.x / 2.0 - popup.size.x / 2.0
	x = clampf(x, 4.0, get_viewport_rect().size.x - popup.size.x - 4.0)   # не за экран
	popup.global_position = Vector2(x, slot.global_position.y - popup.size.y - 6.0)


func _close_popup() -> void:
	popup_slot = -1
	if popup:
		popup.visible = false


# Имя, числовые статы, черты.
func _popup_text(r: Recruit) -> String:
	var t := r.display_name.to_upper() + "\n\n"
	for key in Recruit.STAT_KEYS:
		t += "%-8s %d\n" % [Recruit.STAT_LABELS[key], r.get_stat(key)]
	if not r.traits.is_empty():
		t += "\n"
		for tr in r.traits:
			t += "* %s\n" % r.trait_name(tr)
	return t.strip_edges(false, true)
