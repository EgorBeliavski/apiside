class_name LookAtlas
extends RefCounted


const BODY_PATHS := ["res://art/bodies.png", "res://art/Bodies.png"]
const FACE_PATHS := ["res://art/faces.png", "res://art/Faces.png"]
const HAIR_PATHS := ["res://art/haircuts.png", "res://art/Haircuts.png"]

const BODY_COLUMNS := 3
const BODY_COUNT := 6
const HAIR_COLUMNS := 3
const HAIR_COUNT := 6
const FACE_COLUMNS := 2
const FACE_COUNT := 4


const HAIR_FRONT_ROWS := 38.0
const HAIR_CELL_ROWS := 64.0

static var _cache: Dictionary = {}


static func available() -> bool:
	return _sheet(BODY_PATHS) != null and _sheet(FACE_PATHS) != null


static func body(index: int) -> AtlasTexture:
	return _cell(_sheet(BODY_PATHS), index, BODY_COLUMNS, BODY_COUNT, 1.0)


static func face(index: int) -> AtlasTexture:
	return _cell(_sheet(FACE_PATHS), index, FACE_COLUMNS, FACE_COUNT, 1.0)


static func hair(index: int) -> AtlasTexture:
	return _cell(_sheet(HAIR_PATHS), index, HAIR_COLUMNS, HAIR_COUNT, 1.0)


static func hair_front(index: int) -> AtlasTexture:
	return _cell(
		_sheet(HAIR_PATHS),
		index,
		HAIR_COLUMNS,
		HAIR_COUNT,
		HAIR_FRONT_ROWS / HAIR_CELL_ROWS
	)


static func _sheet(paths: Array) -> Texture2D:
	var key := str(paths[0])

	if _cache.has(key):
		return _cache[key]

	for path in paths:
		if ResourceLoader.exists(str(path)):
			var tex := load(str(path)) as Texture2D
			_cache[key] = tex
			return tex

	return null



static func _cell(
	sheet: Texture2D,
	index: int,
	columns: int,
	count: int,
	height_fraction: float
) -> AtlasTexture:
	if sheet == null:
		return null

	var rows := ceili(count / float(columns))
	var cell_w := sheet.get_width() / float(columns)
	var row_pitch := sheet.get_height() / float(rows)  
	var cell_h := minf(cell_w, row_pitch)  

	var i := clampi(index, 0, count - 1)
	var col := i % columns
	var row := i / columns

	var tex := AtlasTexture.new()
	tex.atlas = sheet
	tex.region = Rect2(
		floorf(col * cell_w),
		floorf(row * row_pitch),   
		cell_w,
		cell_h * height_fraction
	)
	return tex
