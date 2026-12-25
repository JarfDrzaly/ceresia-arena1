extends RefCounted
## Placeholder blocks, drawn in code. Each shape also has its own color,
## so a block can be told apart by either one.

const DARK := Color("1d1a2b")
const NAMES := ["star", "drop", "clover", "gem", "volcano", "bomb", "junk"]
const TILE := [Color("e0a020"), Color("2f74d8"), Color("2f9e4f"), Color("8a4fd0"), Color("d8452f"), Color("3a3d52"), Color("767b8c")]
const MARK := [Color("fff3b0"), Color("c8ecff"), Color("c9f7b8"), Color("ecd4ff"), Color("ffd9b8"), Color("14121f"), Color("565b6c")]


## `r` is the block's square. glow 0..1 turns it white, for a block about to clear.
static func block(ci: CanvasItem, r: Rect2, kind: int, glow := 0.0, time := 0.0) -> void:
	var tile: Color = TILE[kind]
	var u := r.size.x / 20.0
	ci.draw_rect(r, DARK)
	var face := r.grow(-u)
	ci.draw_rect(face, tile.darkened(0.3))
	ci.draw_rect(Rect2(face.position, face.size - Vector2(0, 2.0 * u)), tile)
	ci.draw_rect(Rect2(face.position, Vector2(face.size.x, 1.5 * u)), tile.lightened(0.4))
	mark(ci, r.get_center() + Vector2(0, -0.3 * u), kind, u, time)
	if glow > 0.0:
		ci.draw_rect(face, Color(1, 1, 1, glow))


## The picture alone. u = 1 suits a 20 pixel block.
static func mark(ci: CanvasItem, c: Vector2, kind: int, u: float, time := 0.0) -> void:
	var ink: Color = MARK[kind]
	match kind:
		0:
			var pts := PackedVector2Array()
			for i in 10:
				pts.append(c + Vector2.from_angle(-PI / 2 + i * PI / 5) * (7.0 if i % 2 == 0 else 3.2) * u)
			ci.draw_colored_polygon(pts, ink)
		1:
			var pts := PackedVector2Array([c + Vector2(0, -7.5) * u])
			for i in 13:
				pts.append(c + Vector2(0, 2) * u + Vector2.from_angle(-0.45 + i * (PI + 0.9) / 12.0) * 4.8 * u)
			ci.draw_colored_polygon(pts, ink)
		2:
			for a in [-PI / 2, PI / 6, PI * 5 / 6]:
				ci.draw_circle(c + Vector2(0, -0.8) * u + Vector2.from_angle(a) * 3.5 * u, 3.1 * u, ink)
			ci.draw_rect(Rect2(c + Vector2(-0.9, 0) * u, Vector2(1.8, 7) * u), ink)
		3:
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7) * u, c + Vector2(5.5, 0) * u, c + Vector2(0, 7) * u, c + Vector2(-5.5, 0) * u]), ink)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7) * u, c + Vector2(5.5, 0) * u, c]), TILE[3].lightened(0.35))
		4:
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-7, 6) * u, c + Vector2(-2.6, -4) * u, c + Vector2(2.6, -4) * u, c + Vector2(7, 6) * u]), ink)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-2.6, -4) * u, c + Vector2(2.6, -4) * u, c + Vector2(1.2, 1) * u, c + Vector2(0, -1) * u, c + Vector2(-1.2, 2.5) * u]), Color("ff7a1a"))
			ci.draw_circle(c + Vector2(0, -6.2) * u, 1.3 * u, Color("ffc233"))
		5:
			ci.draw_circle(c + Vector2(-0.5, 1.5) * u, 5.9 * u, Color("9aa0ba"))
			ci.draw_circle(c + Vector2(-0.5, 1.5) * u, 5.0 * u, ink)
			ci.draw_circle(c + Vector2(-2.4, -0.4) * u, 1.3 * u, Color.WHITE)
			ci.draw_line(c + Vector2(2.6, -2.4) * u, c + Vector2(5, -5.2) * u, Color("d8c08a"), 1.6 * u)
			ci.draw_circle(c + Vector2(5.4, -5.8) * u, (1.8 + 0.7 * sin(time * 14.0)) * u, Color("ffb02e"))
			ci.draw_circle(c + Vector2(5.4, -5.8) * u, 0.9 * u, Color("fff3b0"))
		6:
			ci.draw_polyline(PackedVector2Array([c + Vector2(-6, -4) * u, c + Vector2(-1, -1) * u, c + Vector2(-3, 3) * u, c + Vector2(1, 6) * u]), ink, 1.4 * u)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-1, -1) * u, c + Vector2(3, -3) * u, c + Vector2(6, 1) * u]), ink, 1.4 * u)


static func flame(ci: CanvasItem, c: Vector2, u: float, time: float) -> void:
	for layer in [[1.0, Color("e8361f")], [0.7, Color("ff8a1f")], [0.4, Color("ffe27a")]]:
		var k: float = layer[0] * u
		var sway := sin(time * 7.0 + k) * 1.5 * u
		ci.draw_colored_polygon(PackedVector2Array([
			c + Vector2(sway, -16.0 * k), c + Vector2(5.0 * k, -6.0 * k), c + Vector2(9.0 * k, -8.0 * k), c + Vector2(9.0 * k, 3.0 * k),
			c + Vector2(4.0 * k, 9.0 * k), c + Vector2(-4.0 * k, 9.0 * k), c + Vector2(-9.0 * k, 3.0 * k), c + Vector2(-8.0 * k, -7.0 * k), c + Vector2(-4.0 * k, -5.0 * k)]), layer[1])


static func crown_piece(ci: CanvasItem, c: Vector2, u: float) -> void:
	var pts := PackedVector2Array([c + Vector2(-9, 7) * u, c + Vector2(-9, -6) * u, c + Vector2(-3, 0) * u, c + Vector2(2, -10) * u, c + Vector2(5, -1) * u, c + Vector2(3, 2) * u, c + Vector2(6, 7) * u])
	ci.draw_colored_polygon(pts, Color("f3c64a"))
	pts.append(pts[0])
	ci.draw_polyline(pts, DARK, 1.2 * u)
	ci.draw_circle(c + Vector2(-2, 3.5) * u, 2.0 * u, Color("d8452f"))
