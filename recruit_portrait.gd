class_name RecruitPortrait
extends Control

## Портрет рекрута из слоёв.

const DESIGN := 64
const HEADROOM := 14
const FACE_SIZE := 32
const PIXEL_SCALE := 2
const VIEW_ROWS := 56

# Размер причёски.
const HAIR_SIZE := 20   # размер причёски в клетках тела (было 24), меньше число = меньше причёска

const HAIR_HEAD_CENTER := Vector2(32, 34)
const BODY_HEAD_CENTER := Vector2(32, 12)
const HAIR_FRONT_ROWS := 38.0

# Общее смещение всех причёсок.
const HAIR_VERTICAL_OFFSET := -6.0
const HAIR_HORIZONTAL_OFFSET := -16.0   # минус = левее, плюс = правее (было -14)

# Индивидуальные поправки положения причёсок.
const HAIR_NUDGE := [
	Vector2(0, 0),
	Vector2(-5, 0),
	Vector2(0, 0),
	Vector2(0, 0),
	Vector2(0, 0),
	Vector2(0, 0),
]

const NECK_POLYGON := [
	Vector2(25, 18),
	Vector2(39, 18),
	Vector2(42, 36),
	Vector2(22, 36)
]

const NECK_SHADE := Color(0.84, 0.84, 0.87)

const HOOD_HAIR := [5]

const FACE_POS := Vector2(15, -5)

# Безликие портреты: голова и шея это тёмный силуэт без черт, а кофта (цвет
# рекрута) и причёска остаются цветными. false вернёт лица с цветом кожи.
# Если силуэт сливается с тёмным фоном слота, сделай FACELESS_SKIN светлее.
const FACELESS := true
const SHOW_HAIR := false 
const FACELESS_SKIN := Color("#06080c")

const FACE_NUDGE := [
	Vector2.ZERO,
	Vector2.ZERO,
	Vector2.ZERO,
	Vector2.ZERO
]

var _canvas: Control


func _init(recruit: Recruit = null) -> void:
	custom_minimum_size = Vector2(0, VIEW_ROWS * PIXEL_SCALE)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_canvas = Control.new()
	_canvas.size = Vector2(DESIGN, DESIGN + HEADROOM)
	_canvas.scale = Vector2(PIXEL_SCALE, PIXEL_SCALE)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)

	if recruit != null:
		_build(recruit)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _canvas != null:
		_canvas.position = Vector2(
			floorf((size.x - DESIGN * PIXEL_SCALE) / 2.0),
			0.0
		)


func _build(r: Recruit) -> void:
	var is_hood := r.hair in HOOD_HAIR
	var skin: Color = FACELESS_SKIN if FACELESS else r.skin_tint

	# Масштаб причёски относительно исходной клетки.
	var k := HAIR_SIZE / float(DESIGN)

	# Совмещаем центры головы причёски и тела.
	var hair_pos := Vector2(
		BODY_HEAD_CENTER.x - k * HAIR_HEAD_CENTER.x,
		BODY_HEAD_CENTER.y - k * HAIR_HEAD_CENTER.y + HEADROOM
	).round()

	# Общее смещение.
	hair_pos.x += HAIR_HORIZONTAL_OFFSET
	hair_pos.y += HAIR_VERTICAL_OFFSET

	# Индивидуальная коррекция.
	hair_pos += HAIR_NUDGE[
		clampi(r.hair, 0, HAIR_NUDGE.size() - 1)
	]

	# 1. Причёска целиком — позади персонажа.
	if SHOW_HAIR:
		_add_layer(
			LookAtlas.hair(r.hair),
			hair_pos,
			Vector2(HAIR_SIZE, HAIR_SIZE),
			r.hair_tint
		)

	# 2. Лицо.
	var nudge: Vector2 = FACE_NUDGE[
		clampi(r.face, 0, FACE_NUDGE.size() - 1)
	]

	_add_layer(
		LookAtlas.face(r.face),
		FACE_POS + nudge + Vector2(0, HEADROOM),
		Vector2(FACE_SIZE, FACE_SIZE),
		skin
	)

	# 2.5. Кожа шеи и груди.
	var neck := Polygon2D.new()
	neck.polygon = PackedVector2Array(NECK_POLYGON)
	neck.position = Vector2(0, HEADROOM)
	neck.color = skin * NECK_SHADE
	_canvas.add_child(neck)

	# 3. Тело.
	_add_layer(
		LookAtlas.body(r.body),
		Vector2(0, HEADROOM),
		Vector2(DESIGN, DESIGN),
		r.color
	)

	# 4. Верх причёски поверх лица.
	if SHOW_HAIR and not is_hood:
		_add_layer(
			LookAtlas.hair_front(r.hair),
			hair_pos,
			Vector2(
				HAIR_SIZE,
				HAIR_SIZE * HAIR_FRONT_ROWS / 64.0
			),
			r.hair_tint
		)


func _add_layer(
	tex: Texture2D,
	pos: Vector2,
	layer_size: Vector2,
	tint: Color
) -> void:
	if tex == null:
		return

	var layer := TextureRect.new()
	layer.texture = tex
	layer.position = pos
	layer.size = layer_size
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.stretch_mode = TextureRect.STRETCH_SCALE
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.modulate = tint

	_canvas.add_child(layer)
