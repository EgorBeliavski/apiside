class_name SectorMap
extends Control

## Карта района для игрока. Создаётся из desktop.gd через SectorMap.new(),
## сцена не нужна. Данные берёт из HostNet, поэтому подходит любому району.
##
## Туман войны: виден взломанный, уничтоженный, подключённый и доступный хост
## (рядом есть взломанный сосед). Остальное скрыто.
##
## Цвета:
##   зелёный фон   = staff.txt найден и там остался человек
##   красный       = опасный хост (виден при Recon в команде 3+)
##   жёлтая рамка  = подключён, зелёная = взломан, оранжевая = опечатан ИИ
##   крест         = уничтожен

signal closed

const BG := Color("#171A1C")
const PANEL := Color("#292D2E")
const ACCENT := Color("#D5A653")
const TEXT := Color("#E2D9C7")
const MUTED := Color("#A8B4B8")
const GREEN := Color(0.2, 1.0, 0.3)
const YELLOW := Color(1.0, 0.82, 0.25)
const RED := Color(0.9, 0.25, 0.25)
const ORANGE := Color(1.0, 0.55, 0.2)

const NODE_H := 46.0
const NODE_W_MAX := 124.0
const DANGER_RECON := 3

# Порядок совпадает с HostData.Stage.
const STATE_NAMES := ["LOCKED", "CONNECTED", "COMPROMISED", "DESTROYED"]

var _font: Font
var _graph: Control
var _header: Label
var _control_bar: ProgressBar
var _detail: Label

var _selected := ""
var _rects: Dictionary = {}   # host -> Rect2, пересчитывается при каждой отрисовке


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_font = UIFont.mono()

	_build_ui()


func _process(_delta: float) -> void:
	# Окно прячется через hide(), поэтому рисуем только когда оно видно.
	if not is_visible_in_tree():
		return

	_graph.queue_redraw()
	_update_header()
	_update_detail()


# ==================================================
# UI
# ==================================================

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

	# Шапка: название и закрытие.
	var top := HBoxContainer.new()
	box.add_child(top)

	var title := Label.new()
	title.text = "NETWORK MAP"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", _font)
	title.add_theme_font_size_override("font_size", UIFont.px(26))
	title.add_theme_color_override("font_color", ACCENT)
	top.add_child(title)

	var close_button := Button.new()
	close_button.text = "X"
	close_button.pressed.connect(func(): closed.emit())
	top.add_child(close_button)

	# Статус района.
	_header = Label.new()
	_header.add_theme_font_override("font", _font)
	_header.add_theme_font_size_override("font_size", UIFont.px(15))
	_header.add_theme_color_override("font_color", TEXT)
	box.add_child(_header)

	_control_bar = ProgressBar.new()
	_control_bar.min_value = 0.0
	_control_bar.max_value = float(GameState.AI_CONTROL_MAX)
	_control_bar.show_percentage = false
	_control_bar.custom_minimum_size = Vector2(0, 14)
	box.add_child(_control_bar)

	# Сам граф рисуется в сигнале draw этого Control.
	_graph = Control.new()
	_graph.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_graph.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_graph.custom_minimum_size = Vector2(0, 560)
	_graph.clip_contents = true
	_graph.mouse_filter = Control.MOUSE_FILTER_STOP
	_graph.draw.connect(_draw_graph)
	_graph.gui_input.connect(_on_graph_input)
	box.add_child(_graph)

	# Легенда.
	var legend := Label.new()
	legend.text = "green: staff found   red: danger (Recon 3+)\nyellow: connected   orange: sealed   X: destroyed"
	legend.add_theme_font_override("font", _font)
	legend.add_theme_font_size_override("font_size", UIFont.px(12))
	legend.add_theme_color_override("font_color", MUTED)
	box.add_child(legend)

	# Детали выбранного хоста.
	_detail = Label.new()
	_detail.custom_minimum_size = Vector2(0, 120)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_theme_font_override("font", _font)
	_detail.add_theme_font_size_override("font_size", UIFont.px(14))
	_detail.add_theme_color_override("font_color", TEXT)
	box.add_child(_detail)


func _update_header() -> void:
	_header.text = "%s    AI CONTROL %d%%    TRACE %d%%" % [
		HostNet.district_name,
		GameState.ai_control,
		AITrace.get_value()
	]

	_control_bar.value = float(GameState.ai_control)


func _update_detail() -> void:
	if _selected.is_empty() or not HostNet.exists(_selected):
		_detail.text = "Tap a host."
		return

	var host := _selected
	var stage := HostNet.get_stage(host)
	var lines := PackedStringArray()

	lines.append("HOST: " + HostNet.get_host_name(host))
	lines.append("ADDRESS: " + HostNet.get_address(host))
	lines.append("PROTECTION: %d" % HostNet.get_protection(host))
	lines.append("STATE: " + STATE_NAMES[stage])

	if stage == HostData.Stage.CRACKED:
		lines.append("FILES FOUND: %d" % HostNet.get_known_files(host).size())

		if HostNet.staff_known(host):
			lines.append("STAFF DATA: found")

		var damage := HostNet.get_ai_damage(host)

		if damage > 0:
			lines.append("AI DAMAGE IF DESTROYED: %d" % damage)

		if HostNet.is_core(host) and GameState.ai_control > HostNet.control_floor:
			lines.append("SHIELDED UNTIL AI CONTROL <= %d%%" % HostNet.control_floor)

	if AIFocus.best_recon() >= DANGER_RECON and HostNet.is_danger(host):
		lines.append("HIGH RISK HOST")

	if AIFocus.is_sealed(host):
		lines.append("SEALED BY AI: %ds" % ceili(AIFocus.seal_time_left(host)))

	_detail.text = "\n".join(lines)


# ==================================================
# LAYOUT
# ==================================================

# Хост виден, если он взломан, подключён, уничтожен или доступен (рядом взломанный).
func _is_shown(host: String) -> bool:
	var stage := HostNet.get_stage(host)

	if stage != HostData.Stage.UNKNOWN:
		return true

	return HostNet.is_reachable(host)


# Слои = расстояние от стартового хоста. Раскладка считается по ВСЕМУ графу,
# чтобы хосты не прыгали, когда открывается туман войны.
func _compute_layout() -> Dictionary:
	var order: Array[String] = HostNet.get_hosts()
	var depth := {}
	var queue: Array[String] = [HostNet.start_host]
	depth[HostNet.start_host] = 0

	while not queue.is_empty():
		var current: String = queue.pop_front()

		for n in HostNet.neighbors(current):
			if not depth.has(n):
				depth[n] = int(depth[current]) + 1
				queue.append(n)

	var max_depth := 0

	for h in depth:
		max_depth = maxi(max_depth, int(depth[h]))

	# Хосты, не связанные со стартом, кладём в последний слой.
	for h in order:
		if not depth.has(h):
			depth[h] = max_depth + 1

	max_depth = 0

	for h in depth:
		max_depth = maxi(max_depth, int(depth[h]))

	var layers: Array = []

	for i in max_depth + 1:
		layers.append([])

	for h in order:
		layers[int(depth[h])].append(h)

	var width := _graph.size.x
	var height := _graph.size.y

	var widest := 1

	for layer in layers:
		widest = maxi(widest, layer.size())

	var node_w := clampf(width / widest - 8.0, 70.0, NODE_W_MAX)
	var top := NODE_H * 0.5 + 6.0
	var bottom := height - NODE_H * 0.5 - 6.0

	var rects := {}

	for i in layers.size():
		var y := top

		if layers.size() > 1:
			y = lerpf(top, bottom, float(i) / float(layers.size() - 1))

		var row: Array = layers[i]

		for j in row.size():
			var x := width / row.size() * (j + 0.5)
			rects[row[j]] = Rect2(x - node_w * 0.5, y - NODE_H * 0.5, node_w, NODE_H)

	return rects


# ==================================================
# DRAWING (вызывается сигналом draw у _graph)
# ==================================================

func _draw_graph() -> void:
	_rects = _compute_layout()

	# Связи рисуем первыми, чтобы узлы лежали сверху.
	for host in _rects:
		var h := str(host)

		if not _is_shown(h):
			continue

		for n in HostNet.neighbors(h):
			if h >= n or not _rects.has(n) or not _is_shown(n):
				continue

			var a: Rect2 = _rects[h]
			var b: Rect2 = _rects[n]

			var both_cracked := (
				HostNet.get_stage(h) == HostData.Stage.CRACKED
				and HostNet.get_stage(n) == HostData.Stage.CRACKED
			)

			var color := Color(0.2, 1.0, 0.3, 0.55) if both_cracked else Color(0.55, 0.6, 0.62, 0.45)
			_graph.draw_line(a.get_center(), b.get_center(), color, 2.0)

	var recon := AIFocus.best_recon()

	for host in _rects:
		var h := str(host)

		if _is_shown(h):
			_draw_node(h, _rects[h], recon)


func _draw_node(host: String, r: Rect2, recon: int) -> void:
	var stage := HostNet.get_stage(host)
	var destroyed := stage == HostData.Stage.DESTROYED

	var fill := Color("#2b2f31")
	var border := Color("#5a6568")
	var width := 2.0

	match stage:
		HostData.Stage.CRACKED:
			border = GREEN
		HostData.Stage.CONNECTED:
			border = YELLOW

	# Staff найден и человек остался: зелёная заливка.
	if HostNet.staff_known(host) and HostNet.recruit_available(host):
		fill = Color("#0d4a3b")

	# Опасность видит только команда с хорошим Recon.
	if not destroyed and recon >= DANGER_RECON and HostNet.is_danger(host):
		fill = Color("#5a1d1d")
		border = RED

	if AIFocus.is_sealed(host):
		border = ORANGE

	if destroyed:
		fill = Color("#101112")
		border = Color("#3a3e3e")

	if host == _selected:
		border = Color.WHITE
		width = 3.0

	_graph.draw_rect(r, fill, true)
	_graph.draw_rect(r, border, false, width)

	var name_color := Color("#5a6568") if destroyed else TEXT

	_graph.draw_string(
		_font,
		Vector2(r.position.x, r.position.y + 20.0),
		host,
		HORIZONTAL_ALIGNMENT_CENTER,
		r.size.x,
		UIFont.px(13),
		name_color
	)

	var sub := "prot %d" % HostNet.get_protection(host)

	if destroyed:
		sub = "destroyed"
	elif AIFocus.is_sealed(host):
		sub = "SEALED"

	_graph.draw_string(
		_font,
		Vector2(r.position.x, r.position.y + 37.0),
		sub,
		HORIZONTAL_ALIGNMENT_CENTER,
		r.size.x,
		UIFont.px(11),
		MUTED
	)

	# Крест на уничтоженном хосте.
	if destroyed:
		var cross := Color(RED, 0.6)
		_graph.draw_line(r.position, r.end, cross, 2.0)
		_graph.draw_line(
			Vector2(r.position.x, r.end.y),
			Vector2(r.end.x, r.position.y),
			cross,
			2.0
		)


# ==================================================
# INPUT
# ==================================================

func _on_graph_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return

	if not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return

	for host in _rects:
		var h := str(host)
		var rect: Rect2 = _rects[h]

		if _is_shown(h) and rect.has_point(event.position):
			_selected = h
			return

	_selected = ""
