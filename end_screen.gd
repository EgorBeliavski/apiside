class_name EndScreen
extends CanvasLayer



const GREEN := Color(0.2, 1.0, 0.3)
const RED := Color(1.0, 0.3, 0.3)
const TEXT := Color("#E2D9C7")
const MUTED := Color("#A8B4B8")

const BANNER_WIN := "res://art/end_win.png"
const BANNER_LOSE := "res://art/end_lose.png"
const BANNER_SIZE := Vector2(400, 200) 

var _win := true
var _reason := ""


func _init(win: bool = true, reason: String = "") -> void:
	_win = win
	_reason = reason
	layer = 10   


func _ready() -> void:
	var font := UIFont.mono()

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.88)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP  
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(BANNER_SIZE.x, 0)
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)

	var color := GREEN if _win else RED

	var banner := _make_banner()

	if banner != null:
		box.add_child(banner)

	box.add_child(_label(_title(), color, 34, font))
	box.add_child(_label(_subtitle(), TEXT, 18, font))

	box.add_child(_label(
		"TEAM: %d/%d\nHOSTS DESTROYED: %d\nTRACE: %d%%" % [
			GameState.team_count(),
			GameState.MAX_TEAM,
			HostNet.destroyed_count(),
			AITrace.get_value()
		],
		MUTED,
		16,
		font
	))

	var button := Button.new()
	button.text = "NEXT SECTOR" if _reason == "sector" else ("CONTINUE" if _win else "TRY AGAIN")
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", UIFont.px(20))
	button.pressed.connect(_on_continue)
	box.add_child(button)


func _make_banner() -> TextureRect:
	if _reason == "sector":
		return null

	var path := BANNER_WIN if _win else BANNER_LOSE

	if not ResourceLoader.exists(path):
		return null

	var rect := TextureRect.new()
	rect.texture = load(path) as Texture2D
	rect.custom_minimum_size = BANNER_SIZE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return rect


func _on_continue() -> void:
	if _reason == "sector":
		GameState.start_next_sector()
	elif not _win:
		GameState.restart_sector()

	queue_free()


func _title() -> String:
	if _reason == "sector":
		return "SECTOR FREE"

	if _win:
		return "AI CONTROL BROKEN"

	return "TRACE COMPLETE" if _reason == "trace" else "TEAM LOST"


func _subtitle() -> String:
	if _reason == "sector":
		return "%s is free. The AI pulled back to the next sector." % HostNet.district_name

	if _win:
		return "%s is free." % HostNet.district_name

	if _reason == "trace":
		return "The AI found you."

	return "Everyone was arrested."


func _label(text: String, color: Color, size: int, font: Font) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", UIFont.px(size))
	label.add_theme_color_override("font_color", color)
	return label
