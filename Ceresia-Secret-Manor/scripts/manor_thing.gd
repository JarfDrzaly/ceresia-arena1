extends Node2D
## What stands in the secret manor: keys, the brazier, the running spark, gold, the flattering
## portrait, the heroes in the tall mirror, and Lady Aurora once she is beaten. The key, the
## portrait and the lady are ChatGPT's pictures, the rest is drawn by script.

const Pictures = preload("res://scripts/pictures.gd")
const Sprites = preload("res://scripts/hero_sprites.gd")
const Aurora = preload("res://scripts/lady_aurora.gd")
const DARK := Color("1d1a2b")
## She sinks down, gets up again and bows.
const BOW := [27, 28, 28, 29, 30, 31, 32, 32, 32, 32, 32, 31, 30]

var arena: Node2D
var kind := "key"
var room := ""
var number := 0
var clock := 0.0
var since := 0.0                 # how long she has been bowing


func tick(dt: float) -> void:
	clock += dt
	visible = arena.screen != null and arena.screen.id == room
	if not visible:
		return
	if kind == "mirror":
		var h: Node2D = arena.heroes[number]
		position = arena.level.mirrored(h.position)
		scale = Vector2(1, -1)
		visible = h.modulate.a > 0.5 and h.fall_t <= 0.0
	elif kind == "spark":
		visible = arena.level.spark_t >= 0.0
		position = arena.level.spark_at()
	queue_redraw()


## She bows while the others wait, so this doesn't stop for scenes and talk.
func _process(dt: float) -> void:
	if kind == "bows":
		since = since + dt if arena.level.aurora_beaten else 0.0
		visible = since > 0.0 and arena.screen != null and arena.screen.id == room
		queue_redraw()


## Only the brazier is ever a target, for Flame Arrows.
func take_hit(_amount: int, _push: Vector2, _freeze := 0.0) -> void:
	if kind == "brazier":
		arena.light_manor_brazier()


static func key_shape(c: CanvasItem, at: Vector2, got: bool) -> void:
	Pictures.draw(c, "manor-silver-crystal-key", at, 0, Color.WHITE if got else Color(0.25, 0.25, 0.35, 0.7))


func _draw() -> void:
	var l: Node2D = arena.level
	match kind:
		"key":
			if arena.key_free(room):
				var up := Vector2(0, -12 + sin(clock * 3.0) * 2.5)
				_shade(7.0)
				draw_circle(up, 15.0 + sin(clock * 4.0) * 1.5, Color(l.TURQUOISE, 0.25))
				Pictures.draw(self, "manor-silver-crystal-key", up, 0, Color.WHITE, 0.0, Vector2.ONE * 1.5)
		"brazier":
			_shade(12.0)
			var lit: bool = l.melt_left > 0.0
			draw_rect(Rect2(-4, -18, 8, 18), DARK)
			draw_rect(Rect2(-3, -18, 6, 17), Color("6c5a86"))
			draw_colored_polygon(PackedVector2Array([Vector2(-13, -28), Vector2(13, -28), Vector2(8, -17), Vector2(-8, -17)]), DARK)
			draw_colored_polygon(PackedVector2Array([Vector2(-11, -27), Vector2(11, -27), Vector2(7, -18), Vector2(-7, -18)]), l.GILT)
			if lit:
				draw_circle(Vector2(0, -34), 18.0, Color(1, 0.7, 0.3, 0.25))
				for i in 4:
					var x := -6.0 + i * 4.0
					draw_circle(Vector2(x, -32 - absf(sin(clock * 9.0 + i * 1.7)) * 7.0), 5.0, Color(1, 0.45 + 0.12 * i, 0.15))
				draw_circle(Vector2(0, -31), 4.0, Color("fff0a8"))
			else:
				draw_rect(Rect2(-9, -31, 18, 5), Color("bfe9f7"))
		"spark":
			draw_circle(Vector2.ZERO, 9.0 + sin(clock * 30.0) * 2.0, Color(1, 0.6, 0.2, 0.4))
			draw_circle(Vector2.ZERO, 4.0, Color("fff2b0"))
			for i in 5:
				draw_line(Vector2.ZERO, Vector2.from_angle(clock * 17.0 + i * 1.26) * 11.0, Color(1, 0.8, 0.4, 0.8), 1.5)
		"gold":
			if not l.gold_m_taken.has(number):
				_shade(9.0)
				for p in [Vector2(-5, -3), Vector2(5, -3), Vector2(0, -7), Vector2(0, -2)]:
					draw_circle(p, 5.0, DARK)
					draw_circle(p, 4.0, Color("f3c64a"))
					draw_circle(p + Vector2(-1, -1), 1.4, Color("fff1b0"))
		"portrait":
			Pictures.draw(self, "manor-portrait-dani-angela", Vector2(0, 16))
		"mirror":
			var h: Node2D = arena.heroes[number]
			if h.down_t <= 0.0:
				Sprites.draw(self, h.who, Sprites.pose(h), Vector2(0, -h.z))
			draw_rect(Rect2(-14, -44, 28, 50), Color(0.11, 0.15, 0.31, 0.35))
		"bows":
			if l.aurora_beaten:
				_shade(12.0)
				Aurora.figure(self, ["south", 1.0], BOW[mini(BOW.size() - 1, int(since / 0.4))], Vector2.ZERO, Color.WHITE, Color(0, 0, 0, 0))


func _shade(size: float) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, size, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
