extends RefCounted
## Pictures for the shop menu. Tilly, her workshop and the two doodles come from Jared's
## picture (December 21, 2026). backdrop.png has Tilly in it. The parts that its white
## boxes covered are only blurred filler, so the slots and the text box must stay over them.

const Art = preload("res://scripts/art.gd")
const BACKDROP := preload("res://art/tilly/backdrop.png")
const DOODLES := {"dani": preload("res://art/tilly/dani_doodle.png"), "angela": preload("res://art/tilly/angela_doodle.png")}

const DARK := Color("1a1226")
const GOLD := Color("c9923a")
const YELLOW := Color("f2c23e")
const HELD_ITEM := Vector2(166, 52)      # on the tip of her finger


# --- Shapes ---
static func shape(c: CanvasItem, pts: PackedVector2Array, fill: Color) -> void:
	c.draw_colored_polygon(pts, fill)
	var line := pts.duplicate()
	line.append(pts[0])
	c.draw_polyline(line, DARK, 1.5)


static func limb(c: CanvasItem, points: Array, width: float, fill: Color) -> void:
	for pass_i in 2:
		var w := width + 3.0 if pass_i == 0 else width
		var tint := DARK if pass_i == 0 else fill
		for i in points.size():
			c.draw_circle(points[i], w / 2.0, tint)
			if i > 0:
				c.draw_line(points[i - 1], points[i], tint, w)


# --- Panels and icons ---

static func frame(c: CanvasItem, r: Rect2, focused: bool, blank := false) -> void:
	if focused:
		c.draw_rect(r.grow(4.0), Color(1, 0.85, 0.35, 0.3))
	c.draw_rect(r.grow(2.0), DARK)
	c.draw_rect(r.grow(1.0), Color("ffdf6b") if focused else GOLD.darkened(0.45) if blank else GOLD)
	c.draw_rect(r.grow(-1.0), DARK)
	c.draw_rect(r.grow(-2.0), Color("1f1730") if blank else Color("472a63") if focused else Color("33204c"))
	if blank:
		return
	for corner in [r.position + Vector2(4, 4), Vector2(r.end.x - 4, r.position.y + 4), Vector2(r.position.x + 4, r.end.y - 4), r.end - Vector2(4, 4)]:
		c.draw_circle(corner, 1.3, GOLD)


static func amulet(c: CanvasItem, kind: String, at: Vector2, s: float) -> void:
	c.draw_arc(at + Vector2(0, -9) * s, 6.0 * s, PI * 0.9, PI * 2.1, 14, DARK, 3.0)
	c.draw_arc(at + Vector2(0, -9) * s, 6.0 * s, PI * 0.9, PI * 2.1, 14, YELLOW, 1.4)
	if kind == "heart":
		Art.heart(c, at + Vector2(0, 2) * s, 3.2 * s, DARK)
		Art.heart(c, at + Vector2(0, 2) * s, 2.7 * s, GOLD)
		Art.heart(c, at + Vector2(0, 2) * s, 2.1 * s, Color("ff4d6d"))
	else:
		Art.gem(c, at + Vector2(0, 2) * s, 3.3 * s, DARK)
		Art.gem(c, at + Vector2(0, 2) * s, 2.8 * s, GOLD)
		Art.gem(c, at + Vector2(0, 2) * s, 2.2 * s, Color("4d8dff"))


static func weapon(c: CanvasItem, who: String, at: Vector2, s: float) -> void:
	var up := Vector2(0.7071, -0.7071)
	var side := Vector2(0.7071, 0.7071)
	var butt := at - up * 13.0 * s
	if who == "dani":
		var guard := at - up * 5.0 * s
		var tip := at + up * 15.0 * s
		c.draw_line(butt, guard, DARK, 5.5 * s)
		c.draw_line(butt, guard, Color("8a4bc0"), 3.0 * s)
		shape(c, PackedVector2Array([guard - side * 2.8 * s, guard + side * 2.8 * s, tip - up * 4.0 * s + side * 2.8 * s, tip, tip - up * 4.0 * s - side * 2.8 * s]), Color("dfe7f5"))
		c.draw_line(guard, tip - up * 4.0 * s, Color("93a3c4"), s)
		c.draw_line(guard - side * 6.5 * s, guard + side * 6.5 * s, DARK, 4.5 * s)
		c.draw_line(guard - side * 5.5 * s, guard + side * 5.5 * s, YELLOW, 2.5 * s)
	else:
		var head := at + up * 7.0 * s
		c.draw_line(butt, head, DARK, 5.5 * s)
		c.draw_line(butt, head, Color("8a5a33"), 3.0 * s)
		shape(c, PackedVector2Array([head - side * 9.0 * s - up * 5.0 * s, head + side * 9.0 * s - up * 5.0 * s, head + side * 9.0 * s + up * 5.0 * s, head - side * 9.0 * s + up * 5.0 * s]), Color("aab2c6"))
		c.draw_line(head - side * 7.5 * s + up * 3.0 * s, head + side * 7.5 * s + up * 3.0 * s, Color("dfe7f5"), 1.6 * s)
		c.draw_circle(head, 2.2 * s, YELLOW)


# --- Tilly at work ---

## Her room, with Tilly. It jumps a little when the hammer lands.
static func backdrop(c: CanvasItem, show_t: float, taps: Array) -> void:
	var jolt := 0.0
	for tap in taps:
		if show_t >= tap and show_t < tap + 0.1:
			jolt = 2.0
	c.draw_texture_rect(BACKDROP, Rect2(0, 0, 480, 270).grow(jolt) if jolt > 0.0 else Rect2(0, 0, 480, 270), false)


## A crayon doodle in a gold ring.
static func doodle(c: CanvasItem, who: String, at: Vector2, r: float) -> void:
	c.draw_circle(at, r + 1.5, DARK)
	c.draw_texture_rect(DOODLES[who], Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false)
	c.draw_arc(at, r, 0, TAU, 40, GOLD, 1.5)


## Two hammer taps from behind the text box, a puff of dust, then a glow for the finished item.
static func work(c: CanvasItem, t: float, show_t: float, taps: Array, hold_at: float) -> void:
	if show_t < 0.0:
		return
	if show_t < hold_at:
		var lift := 1.0
		for tap in taps:
			lift = minf(lift, absf(show_t - tap) / 0.16)
		c.draw_rect(Rect2(136, 170, 54, 30), DARK)
		c.draw_rect(Rect2(138, 172, 50, 26), Color("6d6f8f"))
		c.draw_rect(Rect2(138, 172, 50, 4), Color("a9acc8"))
		var hand := Vector2(98, 204)
		var way := Vector2.from_angle(lerpf(-0.58, -1.6, lift))
		limb(c, [hand, hand + way * 72.0], 6.0, Color("9a6236"))
		var top := hand + way * 74.0
		limb(c, [top - way.orthogonal() * 11.0, top + way.orthogonal() * 11.0], 16.0, Color("aab2c6"))
	else:
		var glow := 21.0 + sin(t * 6.0) * 2.0
		c.draw_circle(HELD_ITEM, glow + 5.0, Color(1, 0.9, 0.5, 0.3))
		c.draw_circle(HELD_ITEM, glow, Color(1, 0.95, 0.7, 0.55))
	var last: float = taps[-1]
	if show_t >= last and show_t < hold_at + 0.3:
		var p := (show_t - last) / (hold_at + 0.3 - last)
		for i in 9:
			var a := PI + i * PI / 8.0
			var at := Vector2(163, 172) + Vector2(cos(a) * 46.0, sin(a) * 34.0) * sqrt(p)
			c.draw_circle(at, 14.0 * (1.0 - p * 0.6), Color(0.93, 0.87, 0.75, 1.0 - p))
