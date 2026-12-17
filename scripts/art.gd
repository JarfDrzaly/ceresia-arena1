extends RefCounted
## Placeholder art, drawn from simple blocks. Colors follow the glossary.

const DARK := Color("1d1a2b")
const SKIN := Color("f7cfae")
const BLONDE := Color("f6d860")
const BLONDE_D := Color("d9ab3c")
const ORANGE := Color("f08a2c")
const PLUM := Color("8e4585")
const NAVY := Color("25346e")
const PINK := Color("f49ac1")
const SILVER := Color("cfd6e4")
const JEWEL := Color("e0263c")
const DANI_EYE := Color("7a3fc0")
const RED := Color("c9302c")
const RED_D := Color("94201f")
const GOLD := Color("f3c64a")
const VIOLET := Color("a77be0")
const VIOLET_D := Color("7d52b8")
const ANGELA_EYE := Color("1f9a94")


## Draws a hero standing on (0, 0). Side views face right; the caller flips them.
static func hero(c: CanvasItem, who: String, facing: Vector2, walk: float, hurt: bool) -> void:
	var side := absf(facing.x) >= absf(facing.y) - 0.01 and absf(facing.x) > 0.1
	var back := not side and facing.y < 0.0
	var step := sin(walk * TAU * 1.6) * 2.0 if walk > 0.0 else 0.0
	var parts: Array = _dani(side, back, step, hurt) if who == "dani" else _angela(side, back, step, hurt)
	for p in parts:
		c.draw_rect(Rect2(p[0], p[1], p[2], p[3]).grow(1.0), DARK)
	for p in parts:
		c.draw_rect(Rect2(p[0], p[1], p[2], p[3]), p[4])


static func _eyes(side: bool, tint: Color, y: float, hurt: bool) -> Array:
	var h := 1.0 if hurt else 3.0
	if side:
		return [[2, y, 2, h, tint]]
	return [[-3, y, 2, h, tint], [2, y, 2, h, tint]]


static func _dani(side: bool, back: bool, step: float, hurt: bool) -> Array:
	var legs := [[-4, -6 + maxf(0, step), 3, 6 - maxf(0, step), PLUM], [1, -6 + maxf(0, -step), 3, 6 - maxf(0, -step), PLUM]]
	if back:
		return legs + [[-5, -15, 10, 9, ORANGE], [-7, -16, 14, 13, NAVY], [-8, -17, 4, 4, SILVER], [4, -17, 4, 4, SILVER],
			[-6, -27, 12, 12, BLONDE], [-5, -16, 10, 7, BLONDE], [-1, -24, 1, 14, BLONDE_D]]
	if side:
		return [[-8, -16, 6, 13, NAVY], [-3, -14, 2, 10, PINK]] + legs + [[-3, -15, 7, 9, ORANGE], [-3, -16, 5, 4, SILVER], [-1, -15, 2, 2, JEWEL],
			[-4, -25, 9, 10, SKIN], [-7, -27, 5, 17, BLONDE], [-5, -28, 10, 5, BLONDE], [3, -24, 2, 2, BLONDE]] + _eyes(true, DANI_EYE, -20, hurt)
	return [[-8, -16, 16, 13, NAVY], [-6, -14, 12, 10, PINK]] + legs + [[-4, -15, 8, 9, ORANGE], [-8, -17, 4, 4, SILVER], [4, -17, 4, 4, SILVER],
		[-7, -16, 2, 2, JEWEL], [5, -16, 2, 2, JEWEL], [-5, -25, 10, 10, SKIN], [-7, -27, 3, 15, BLONDE], [4, -27, 3, 15, BLONDE],
		[-6, -28, 12, 4, BLONDE], [-4, -24, 5, 2, BLONDE]] + _eyes(false, DANI_EYE, -20, hurt)


static func _angela(side: bool, back: bool, step: float, hurt: bool) -> Array:
	var legs := [[-4, -5 + maxf(0, step), 3, 5 - maxf(0, step), GOLD], [1, -5 + maxf(0, -step), 3, 5 - maxf(0, -step), GOLD]]
	var skirt := [[-6, -11, 12, 7, VIOLET], [-6, -5, 12, 1, VIOLET_D]]
	if back:
		return legs + skirt + [[-4, -18, 8, 8, VIOLET], [-7, -30, 14, 13, RED], [-8, -19, 5, 6, RED], [3, -19, 5, 6, RED], [-2, -18, 4, 7, RED_D]]
	if side:
		return legs + skirt + [[-3, -18, 7, 8, VIOLET], [0, -15, 3, 6, SKIN], [0, -11, 3, 1, ANGELA_EYE], [-4, -28, 9, 10, SKIN],
			[-8, -29, 5, 11, RED], [-9, -19, 5, 6, RED], [-8, -14, 3, 3, RED_D], [-5, -31, 10, 5, RED], [0, -27, 5, 1, GOLD], [4, -27, 1, 2, JEWEL]] + _eyes(true, ANGELA_EYE, -24, hurt)
	return legs + skirt + [[-4, -18, 8, 8, VIOLET], [-7, -17, 2, 7, SKIN], [5, -17, 2, 7, SKIN], [-7, -12, 2, 1, ANGELA_EYE], [5, -12, 2, 1, JEWEL],
		[-2, -18, 4, 1, GOLD], [-5, -28, 10, 10, SKIN], [-8, -29, 3, 10, RED], [5, -29, 3, 10, RED], [-9, -20, 4, 5, RED], [5, -20, 4, 5, RED],
		[-8, -16, 3, 3, RED_D], [5, -16, 3, 3, RED_D], [-6, -31, 12, 4, RED], [-4, -27, 8, 1, GOLD], [-1, -28, 2, 2, JEWEL]] + _eyes(false, ANGELA_EYE, -24, hurt)


## Draws a hero's face for the health display, centered on `at`.
static func face(c: CanvasItem, who: String, at: Vector2, scale: float, hurt: bool) -> void:
	var dani := who == "dani"
	var hair := BLONDE if dani else RED
	var eye := DANI_EYE if dani else ANGELA_EYE
	var parts := [[-9, -9, 18, 18, hair], [-6, -6, 12, 13, SKIN], [-8, -10, 16, 5, hair]]
	if dani:
		parts += [[-6, -5, 7, 3, hair], [1, -5, 3, 1, hair]]
	else:
		parts += [[-10, 1, 4, 5, RED_D], [6, 1, 4, 5, RED_D], [-6, -5, 12, 1, GOLD], [-1, -6, 2, 3, JEWEL]]
	if hurt:
		parts += [[-4, 0, 3, 1, eye], [2, 0, 3, 1, eye], [-1, 4, 3, 2, DARK]]
	else:
		parts += [[-4, -1, 2, 4, eye], [3, -1, 2, 4, eye], [-1, 5, 3, 1, Color("b5524a")]]
	for p in parts:
		c.draw_rect(Rect2(at + Vector2(p[0], p[1]) * scale, Vector2(p[2], p[3]) * scale), p[4])


static func heart(c: CanvasItem, at: Vector2, s: float, tint: Color) -> void:
	for p in [[-3, -2, 2, 1], [1, -2, 2, 1], [-4, -1, 8, 2], [-3, 1, 6, 1], [-2, 2, 4, 1], [-1, 3, 2, 1]]:
		c.draw_rect(Rect2(at + Vector2(p[0], p[1]) * s, Vector2(p[2], p[3]) * s), tint)


static func gem(c: CanvasItem, at: Vector2, s: float, tint: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -4) * s, at + Vector2(3, 0) * s, at + Vector2(0, 4) * s, at + Vector2(-3, 0) * s]), tint)
	c.draw_line(at + Vector2(-1, -1) * s, at + Vector2(0, -2.5) * s, Color(1, 1, 1, tint.a * 0.8), s * 0.8)


static func star(c: CanvasItem, at: Vector2, r: float, spin: float, tint: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(at + Vector2.from_angle(spin + i * TAU / 10.0) * (r if i % 2 == 0 else r * 0.45))
	c.draw_colored_polygon(pts, tint)


static func spell_icon(c: CanvasItem, id: String, at: Vector2) -> void:
	match id:
		"arrow":
			c.draw_line(at + Vector2(-5, 5), at + Vector2(4, -4), Color("ffb347"), 2.0)
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(6, -6), at + Vector2(0, -5), at + Vector2(5, 0)]), Color("ff5a2c"))
		"inferno":
			c.draw_circle(at + Vector2(0, 2), 5.0, Color("ff5a2c"))
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(-4, 0), at + Vector2(1, -8), at + Vector2(5, 1)]), Color("ff5a2c"))
			c.draw_circle(at + Vector2(0, 3), 2.5, Color("ffe27a"))
		"volcano":
			star(c, at, 7.0, -PI / 2.0, Color("ffd23e"))
		"thorn":
			for i in 5:
				var a := -PI / 2.0 + i * TAU / 5.0
				c.draw_line(at, at + Vector2.from_angle(a) * 7.0, Color("59a84b"), 2.0)
			c.draw_circle(at, 3.0, Color("e0406a"))
		"shatter":
			c.draw_line(at + Vector2(-7, 0), at + Vector2(7, 0), Color("8fe3ff"), 4.0)
			c.draw_line(at + Vector2(-7, 0), at + Vector2(7, 0), Color.WHITE, 1.5)
		"prowler":
			panther(c, at + Vector2(0, 4), 0.42, 1.0, 0.0)


## The ice panther, standing on `at` and facing `flip` (1 right, -1 left).
static func panther(c: CanvasItem, at: Vector2, s: float, flip: float, run: float) -> void:
	var body := Color("9fe8ff")
	var light := Color("e6fbff")
	var leg := sin(run * 24.0) * 4.0
	for p in [[-14, -14, 26, 8, body], [-12 - leg, -7, 4, 7, body], [-6 + leg, -7, 4, 7, body], [4 - leg, -7, 4, 7, body], [9 + leg, -7, 4, 7, body],
			[9, -20, 10, 9, body], [10, -23, 3, 4, body], [15, -23, 3, 4, body], [-20, -18, 7, 3, body], [-22, -23, 3, 6, body],
			[-12, -14, 22, 2, light], [16, -17, 2, 2, Color("2b5fc7")]]:
		var x: float = p[0] if flip > 0.0 else -p[0] - p[2]
		c.draw_rect(Rect2(at + Vector2(x, p[1]) * s, Vector2(p[2], p[3]) * s), p[4])
