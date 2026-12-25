extends RefCounted
## Placeholder blocks for the ride, in the same style as the Arena heroes in art.gd.
## Everyone rides toward the right. (0, 0) is the ground under them.

const DARK := Color("1d1a2b")
const WOOD := Color("9a5f38")
const WOOD_D := Color("6f4128")
const GOLD := Color("f3c64a")
const GLASS := Color("9fd8ee")


static func blocks(c: CanvasItem, parts: Array, tint := Color.WHITE, mix := 0.0) -> void:
	for p in parts:
		c.draw_rect(Rect2(p[0], p[1], p[2], p[3]).grow(1.0), DARK)
	for p in parts:
		c.draw_rect(Rect2(p[0], p[1], p[2], p[3]), p[4].lerp(tint, mix))


static func shadow(c: CanvasItem, at: Vector2, wide: float) -> void:
	c.draw_rect(Rect2(at.x - wide, at.y - 2, wide * 2.0, 5), Color(0, 0, 0, 0.25))


static func horse(gait: float, coat: Color, at := Vector2.ZERO) -> Array:
	var a := sin(gait) * 4.0
	var b := cos(gait) * 4.0
	var dark := coat.darkened(0.3)
	var up := absf(sin(gait)) * -1.5
	var out := []
	for p in [[-12 + a, -8, 4, 8, dark], [-6 - a, -8, 4, 8, coat], [5 + b, -8, 4, 8, dark], [10 - b, -8, 4, 8, coat],
			[-18, -17 + up, 5, 10, dark], [-14, -18 + up, 28, 10, coat], [9, -26 + up, 7, 11, coat], [7, -28 + up, 4, 11, dark],
			[11, -28 + up, 12, 7, coat], [13, -31 + up, 3, 3, coat], [18, -26 + up, 2, 2, DARK]]:
		out.append([p[0] + at.x, p[1] + at.y, p[2], p[3], p[4]])
	return out


static func raider(swing: float, at := Vector2.ZERO) -> Array:
	return _move([[-4, -20, 5, 8, Color("4b4f63")], [-5, -29, 9, 10, Color("5f7a4a")], [-5, -21, 9, 2, Color("3b2a20")],
		[3 + swing * 3.0, -27 - swing * 6.0, 5, 3, Color("e2b38c")], [6 + swing * 5.0, -36 - swing * 4.0, 3, 11, Color("b98a55")],
		[-4, -37, 9, 9, Color("e2b38c")], [-5, -33, 10, 4, Color("c9302c")], [-6, -40, 12, 4, Color("3b3350")], [2, -35, 2, 2, DARK]], at)


static func brute(swing: float, at := Vector2.ZERO) -> Array:
	return _move([[-5, -20, 7, 8, Color("3b3350")], [-8, -33, 15, 14, Color("8a4a3a")], [-8, -23, 15, 3, GOLD],
		[6 + swing * 3.0, -31 - swing * 6.0, 6, 5, Color("d09a74")], [9 + swing * 5.0, -44 - swing * 4.0, 6, 14, Color("7d8296")],
		[-5, -43, 11, 10, Color("d09a74")], [-5, -37, 11, 4, Color("2d2a3d")], [-7, -46, 4, 6, Color("efe6cf")], [4, -46, 4, 6, Color("efe6cf")],
		[-5, -46, 11, 4, Color("7d8296")], [2, -40, 2, 2, DARK]], at)


static func _move(parts: Array, at: Vector2) -> Array:
	for p in parts:
		p[0] += at.x
		p[1] += at.y
	return parts


static func wheel(c: CanvasItem, at: Vector2, r: float, turn: float) -> void:
	c.draw_circle(at, r + 1.0, DARK)
	c.draw_circle(at, r, WOOD_D)
	c.draw_circle(at, r - 3.0, Color("3b2a28"))
	for i in 4:
		var d := Vector2.from_angle(turn + i * PI / 4.0) * (r - 1.0)
		c.draw_line(at - d, at + d, GOLD.darkened(0.15), 1.5)
	c.draw_circle(at, 2.5, GOLD)


## The carriage body. `worn` goes from 0 (new) to 1 (about to break).
static func carriage(c: CanvasItem, worn: float, flash: float) -> void:
	blocks(c, [[-36, -42, 64, 30, WOOD], [-36, -20, 64, 8, WOOD_D], [-39, -46, 70, 5, Color("b0413e")], [-39, -42, 70, 2, GOLD],
		[-30, -37, 14, 12, GLASS], [8, -37, 14, 12, GLASS], [-11, -38, 14, 25, Color("b57546")], [-8, -35, 8, 9, GLASS], [0, -24, 2, 3, GOLD],
		[28, -24, 18, 5, WOOD_D], [42, -20, 4, 8, WOOD_D]], Color("ff6b5e"), flash)
	c.draw_rect(Rect2(-29, -36, 4, 3), Color(1, 1, 1, 0.7))
	c.draw_rect(Rect2(9, -36, 4, 3), Color(1, 1, 1, 0.7))
	# Holes in the boards show how much more it can take.
	var holes := [[-35, -34, 4, 7], [23, -40, 4, 6], [-28, -24, 9, 5], [11, -24, 8, 5], [-15, -40, 3, 7], [-24, -46, 9, 5]]
	for i in holes.size():
		if worn > (i + 1) / 7.0:
			c.draw_rect(Rect2(holes[i][0], holes[i][1], holes[i][2], holes[i][3]), DARK)


static func label(c: CanvasItem, at: Vector2, text: String, size: int, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, tint := Color.WHITE) -> void:
	var font := ThemeDB.fallback_font
	c.draw_string_outline(font, at, text, align, width, size, 4, DARK)
	c.draw_string(font, at, text, align, width, size, tint)


static func panel(c: CanvasItem, r: Rect2, edge: Color) -> void:
	c.draw_rect(r.grow(1.5), DARK)
	c.draw_rect(r, edge)
	c.draw_rect(r.grow(-1.5), Color("2d3050"))


## One gold piece of a broken crown, the same shape as in the Shatter Shot build.
static func crown_piece(c: CanvasItem, at: Vector2, s: float) -> void:
	var pts := PackedVector2Array()
	for p in [[-13, 10], [-13, -6], [-6, 1], [0, -13], [5, 0], [9, -4], [6, 3], [10, 10]]:
		pts.append(at + Vector2(p[0], p[1]) * s)
	c.draw_colored_polygon(pts, GOLD)
	pts.append(pts[0])
	c.draw_polyline(pts, DARK, maxf(1.0, 2.0 * s))
