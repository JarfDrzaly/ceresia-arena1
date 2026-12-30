extends RefCounted
## Placeholder art, drawn from simple blocks. Colors follow the glossary.

const DARK := Color("1d1a2b")


static func heart(c: CanvasItem, at: Vector2, s: float, tint: Color) -> void:
	for p in [[-3, -2, 2, 1], [1, -2, 2, 1], [-4, -1, 8, 2], [-3, 1, 6, 1], [-2, 2, 4, 1], [-1, 3, 2, 1]]:
		c.draw_rect(Rect2(at + Vector2(p[0], p[1]) * s, Vector2(p[2], p[3]) * s), tint)


static func gem(c: CanvasItem, at: Vector2, s: float, tint: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -4) * s, at + Vector2(3, 0) * s, at + Vector2(0, 4) * s, at + Vector2(-3, 0) * s]), tint)
	c.draw_line(at + Vector2(-1, -1) * s, at + Vector2(0, -2.5) * s, Color(1, 1, 1, tint.a * 0.8), s * 0.8)


## A gold coin. `turn` from -1 to 1 spins it by squeezing its width.
static func coin(c: CanvasItem, at: Vector2, s: float, turn := 1.0) -> void:
	var w := maxf(absf(turn), 0.25)
	for ring in [[5.5, DARK], [4.5, Color("d9932c")], [3.6, Color("ffd95a")]]:
		var pts := PackedVector2Array()
		for i in 16:
			var a := i * TAU / 16.0
			pts.append(at + Vector2(cos(a) * w, sin(a)) * ring[0] * s)
		c.draw_colored_polygon(pts, ring[1])
	c.draw_rect(Rect2(at + Vector2(-0.7 * w, -2) * s, Vector2(1.4 * w, 4) * s), Color("b8741f"))


## A slanted bar with one segment for each slot, drawn in one-pixel rows.
## Colors run from `top` to `bottom`. Empty slots stay visible but dark.
static func slant_bar(c: CanvasItem, at: Vector2, slots: int, filled: int, seg: Vector2, top: Color, bottom: Color) -> void:
	var rows := int(seg.y)
	for pass_i in 2:
		for i in slots:
			for row in rows:
				var lean := floorf((rows - 1 - row) * 0.75)
				var r := Rect2(at + Vector2(i * seg.x + lean, row), Vector2(seg.x - 2.0, 1))
				if pass_i == 0:
					c.draw_rect(r.grow(1.0), DARK)
				elif i < filled:
					c.draw_rect(r, top.lerp(bottom, row / maxf(rows - 1, 1)))
				else:
					c.draw_rect(r, Color("46415c"))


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
