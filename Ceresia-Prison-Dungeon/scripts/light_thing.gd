extends Node2D
## What stands in the Light Dungeon: the bell, the Springheels, the two amulets and the
## crystal. The bell is a placeholder drawing, the others are the real pictures.

const Pictures = preload("res://scripts/pictures.gd")
const HEELS := preload("res://art/items/springheels.png")
const DARK := Color("1d1a2b")
const GOLD := Color("e9b93c")

var arena: Node2D
var kind := "bell"               # bell, heels, heart, magic or crystal
var room := ""
var clock := 0.0


func tick(dt: float) -> void:
	if kind == "crystal":
		position = arena.level.crystal_at
	visible = arena.screen != null and arena.screen.id == room
	clock += dt
	if visible:
		queue_redraw()


func _draw() -> void:
	var l: Node2D = arena.level
	match kind:
		"bell":
			var swing: float = sin(clock * 13.0) * 0.32 * l.bell_t / 2.4
			draw_line(Vector2(-17, 10), Vector2(-17, -40), DARK, 6.0)
			draw_line(Vector2(17, 10), Vector2(17, -40), DARK, 6.0)
			draw_line(Vector2(-20, -40), Vector2(20, -40), DARK, 7.0)
			draw_line(Vector2(-17, 9), Vector2(-17, -39), Color("c0ac82"), 3.5)
			draw_line(Vector2(17, 9), Vector2(17, -39), Color("c0ac82"), 3.5)
			draw_line(Vector2(-19, -40), Vector2(19, -40), Color("c0ac82"), 4.0)
			draw_set_transform(Vector2(0, -38), swing)
			var shape := PackedVector2Array([Vector2(-5, 2), Vector2(5, 2), Vector2(9, 12), Vector2(10, 24), Vector2(14, 31), Vector2(-14, 31), Vector2(-10, 24), Vector2(-9, 12)])
			draw_circle(Vector2(0, 34), 4.5, DARK)
			draw_colored_polygon(shape, DARK)
			var inner := PackedVector2Array()
			for p in shape:
				inner.append(Vector2(0, 17) + (p - Vector2(0, 17)) * 0.86)
			draw_colored_polygon(inner, GOLD)
			draw_line(Vector2(-4, 9), Vector2(-5, 24), Color("fff3c0"), 2.0)
			draw_set_transform(Vector2.ZERO)
			if l.bell_t > 0.0:
				for i in 3:
					var wide := fposmod(clock * 60.0 + i * 22.0, 66.0)
					draw_arc(Vector2(0, -16), 14.0 + wide, 0, TAU, 32, Color(1, 0.93, 0.5, (0.9 - wide / 74.0) * l.bell_t / 2.4), 2.0)
		"heels":
			if not l.heels_taken:
				draw_circle(Vector2(0, -12), 17.0 + sin(clock * 4.0), Color(1, 0.95, 0.6, 0.35))
				_shade(7.0)
				var lift := -12.0 + sin(clock * 3.0) * 2.0
				texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				draw_texture_rect(HEELS, Rect2(-16, lift - 16.0, 32, 32), false)
		"heart", "magic":
			if not l.amulets_taken.has(room):
				_shade(6.0)
				Pictures.draw(self, kind + "-amulet", Vector2(0, -16 + sin(clock * 3.0) * 2.0))
		"crystal":
			if l.crystal_at != Vector2.ZERO and not l.light_crystal_taken:
				_shade(13.0)
				Pictures.draw(self, "light-crystal", Vector2(0, -6 + sin(clock * 2.5) * 2.0), int(clock * 6.0) % 4, Color.WHITE, 0.0, Vector2.ONE * 2.0)


func _shade(size: float) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, size, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
