class_name UIFont
extends RefCounted

const FONT_PATH := "res://fonts/vt323.ttf"
# VT323 мельче Consolas при том же size, поэтому умножаем размеры
const SCALE := 1.33

static var _font: Font = null

# Один общий шрифт, грузится один раз
static func mono() -> Font:
	if _font == null:
		_font = load(FONT_PATH) as Font
	return _font

# UIFont.px(18) вместо 18
static func px(size: int) -> int:
	return roundi(size * SCALE)
