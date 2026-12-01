class_name HairAtlas
extends RefCounted



const SHEET_PATH := "res://art/haircuts.png"
const CELL := 64        
const COLUMNS := 3
const COUNT := 6

static var _sheet: Texture2D = null


static func get_hair(index: int) -> AtlasTexture:
	if _sheet == null:
		if not ResourceLoader.exists(SHEET_PATH):
			return null

		_sheet = load(SHEET_PATH) as Texture2D

	var i := clampi(index, 0, COUNT - 1)
	var tex := AtlasTexture.new()
	tex.atlas = _sheet
	tex.region = Rect2(
		(i % COLUMNS) * CELL,
		floori(i / float(COLUMNS)) * CELL,
		CELL,
		CELL
	)
	return tex



static func make_layer(recruit: Recruit) -> TextureRect:
	if recruit == null:
		return null

	var tex := get_hair(recruit.hair)

	if tex == null:
		return null

	var layer := TextureRect.new()
	layer.texture = tex
	layer.modulate = recruit.hair_tint        
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return layer
