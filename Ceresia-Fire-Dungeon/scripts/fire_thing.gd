extends Node2D
## The Popstone Bombs on their stand, the two amulets, the high brazier and the Fire crystal,
## all placeholder drawings. Flame Arrows fly at the brazier from anywhere in its room.

const Pickup = preload("res://scripts/pickup.gd")
const BOMB = preload("res://art/items/popstone-bomb.png")
const DARK := Color("1d1a2b")
const ARROW_SIGHT := 520.0

var arena: Node2D
var kind := "bombs"              # or magic, heart, brazier or crystal
var room := ""                   # for an amulet
var clock := 0.0


func tick(dt: float) -> void:
	clock += dt
	queue_redraw()


## Only Flame Arrows are sent here.
func take_hit(_damage: int, _push: Vector2, _freeze := 0.0) -> void:
	arena.light_high_brazier()


func _draw() -> void:
	var lift := Vector2(0, -16 + sin(clock * 3.0) * 2.0)
	if kind == "brazier":
		_draw_brazier()
		return
	if kind == "crystal":
		_draw_crystal()
		return
	if kind in ["magic", "heart"]:
		if not arena.level.amulets_taken.has(room):
			draw_circle(lift, 15.0 + sin(clock * 4.0), Color(1, 1, 0.8, 0.3))
			Pickup.draw_prize(self, kind, lift, clock)
		return
	draw_rect(Rect2(-13, -4, 26, 13), DARK)
	draw_rect(Rect2(-12, -3, 24, 11), Color("a4584a"))
	draw_rect(Rect2(-12, -3, 24, 3), Color("e6a06a"))
	if arena.level.bombs_taken:
		return
	draw_circle(lift, 17.0, Color(1, 0.75, 0.35, 0.22 + 0.08 * sin(clock * 5.0)))
	draw_texture_rect(BOMB, Rect2(lift - Vector2(14, 14), Vector2(28, 28)), false)


## On a tall stand, too high for Inferno.
func _draw_brazier() -> void:
	draw_set_transform(Vector2(0, 9), 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 11.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-5, -28, 10, 38), DARK)
	draw_rect(Rect2(-3.5, -28, 7, 36), Color("8c6a5c"))
	draw_colored_polygon(PackedVector2Array([Vector2(-13, -40), Vector2(13, -40), Vector2(7, -27), Vector2(-7, -27)]), DARK)
	draw_colored_polygon(PackedVector2Array([Vector2(-11, -39), Vector2(11, -39), Vector2(6, -28.5), Vector2(-6, -28.5)]), Color("b58a74"))
	if not arena.level.ice_melted:
		for x in [-5.0, 0.0, 5.0]:
			draw_circle(Vector2(x, -40), 2.5, Color("3a2622"))
		return
	for part in [[9.0, Color("ff5a2c")], [6.0, Color("ffa13c")], [3.0, Color("ffe27a")]]:
		var high: float = part[0] * 2.3 + sin(clock * 13.0 + part[0]) * 2.0
		draw_colored_polygon(PackedVector2Array([Vector2(-part[0], -40), Vector2(sin(clock * 9.0) * 2.0, -40 - high), Vector2(part[0], -40)]), part[1])


func _draw_crystal() -> void:
	if not arena.level.lizard_beaten or arena.level.fire_crystal_taken:
		return
	var y := -20.0 + sin(clock * 2.5) * 3.0
	draw_circle(Vector2(0, y), 24.0 + sin(clock * 4.0) * 2.0, Color(1, 0.55, 0.2, 0.28))
	for part in [[0.0, DARK], [2.0, Color("ff5a2c")]]:
		var g: float = part[0]
		draw_colored_polygon(PackedVector2Array([Vector2(0, y - 18 + g * 1.4), Vector2(11 - g, y - 6), Vector2(8 - g, y + 9 - g), Vector2(0, y + 17 - g * 1.4), Vector2(-8 + g, y + 9 - g), Vector2(-11 + g, y - 6)]), part[1])
	draw_colored_polygon(PackedVector2Array([Vector2(0, y - 14), Vector2(3, y - 4), Vector2(0, y + 12), Vector2(-7, y - 5)]), Color("ffe9b8"))
