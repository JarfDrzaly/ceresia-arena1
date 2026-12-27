extends Node2D
## Braziers, the Flame Arrows on their stand, the amulets and the crystal, all placeholder
## drawings. Arrows fly at braziers as they do at enemies, from anywhere in the room.

const Pickup = preload("res://scripts/pickup.gd")
const DARK := Color("1d1a2b")
const ARROW_SIGHT := 520.0

var arena: Node2D
var kind := "brazier"        # brazier (room 4), fire (one of four), arrows, magic, heart or crystal
var number := -1             # which of the four
var clock := 0.0


func tick(dt: float) -> void:
	clock += dt
	queue_redraw()


## Only Flame Arrows are sent here.
func take_hit(_damage: int, _push: Vector2, _freeze := 0.0) -> void:
	if kind == "fire":
		arena.light_fire(number)
	else:
		arena.light_brazier()


func lit() -> bool:
	return arena.level.brazier_lit if kind == "brazier" else arena.level.is_burning(number)


func _draw() -> void:
	if kind == "crystal":
		_draw_crystal()
		return
	if kind in ["magic", "heart"]:
		_draw_amulet()
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2(0, 14), 10.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	if kind in ["brazier", "fire"]:
		draw_rect(Rect2(-4, -4, 8, 12), DARK)
		draw_rect(Rect2(-3, -4, 6, 11), Color("7a8699"))
		draw_colored_polygon(PackedVector2Array([Vector2(-12, -12), Vector2(12, -12), Vector2(7, -1), Vector2(-7, -1)]), DARK)
		draw_colored_polygon(PackedVector2Array([Vector2(-10, -11), Vector2(10, -11), Vector2(6, -2), Vector2(-6, -2)]), Color("a9b4c6"))
		if lit():
			draw_circle(Vector2(0, -16), 26.0 + sin(clock * 7.0) * 2.0, Color(1, 0.6, 0.2, 0.16))
			for part in [[9.0, Color("ff5a2c")], [6.0, Color("ffa13c")], [3.0, Color("ffe27a")]]:
				var high: float = part[0] * 2.3 + sin(clock * 13.0 + part[0]) * 2.0
				draw_colored_polygon(PackedVector2Array([Vector2(-part[0], -12), Vector2(sin(clock * 9.0) * 2.0, -12 - high), Vector2(part[0], -12)]), part[1])
		else:
			for x in [-5.0, 0.0, 5.0]:
				draw_circle(Vector2(x, -12), 2.5, Color("4a3426"))
		if kind == "fire":
			_draw_clock()
		return
	draw_rect(Rect2(-11, -2, 22, 11), DARK)
	draw_rect(Rect2(-10, -1, 20, 9), Color("8fa9bd"))
	draw_rect(Rect2(-10, -1, 20, 3), Color("e6f3fa"))
	if arena.level.arrows_taken:
		return
	var lift := -17.0 + sin(clock * 3.0) * 2.0
	draw_circle(Vector2(0, lift), 15.0, Color(1, 0.7, 0.3, 0.22 + 0.08 * sin(clock * 5.0)))
	for i in [-1, 0, 1]:
		var turn := Vector2(i * 5.0, lift)
		draw_line(turn + Vector2(-i * 2, 9), turn + Vector2(i * 2, -5), DARK, 4.0)
		draw_line(turn + Vector2(-i * 2, 8), turn + Vector2(i * 2, -5), Color("ff5a2c"), 2.0)
		draw_circle(turn + Vector2(i * 2, -7), 3.4, Color("ffa13c"))
		draw_circle(turn + Vector2(i * 2, -7), 1.8, Color("ffe27a"))


## Frost until the plates are down, then a bar with how long the fire will last.
func _draw_clock() -> void:
	if not arena.level.thawed():
		draw_rect(Rect2(-14, -22, 28, 31), Color(0.8, 0.97, 1, 0.55))
		draw_rect(Rect2(-14, -22, 28, 31), Color(1, 1, 1, 0.9), false, 1.5)
		draw_line(Vector2(-9, 3), Vector2(6, -17), Color(1, 1, 1, 0.8), 1.5)
	elif lit() and not arena.level.fires_done:
		var left: float = arena.level.burning[number] / arena.F.n("fire_time")
		draw_rect(Rect2(-13, 10, 26, 5), DARK)
		draw_rect(Rect2(-12, 11, 24.0 * left, 3), Color("ffa13c") if left > 0.3 else Color("ff5a5a"))


func _draw_amulet() -> void:
	if arena.level.amulets_taken.has("ICE5" if kind == "magic" else "ICE9"):
		return
	var lift := Vector2(0, -12 + sin(clock * 3.0) * 2.0)
	draw_circle(lift, 15.0 + sin(clock * 4.0), Color(1, 1, 0.8, 0.3))
	Pickup.draw_prize(self, kind, lift, clock)


func _draw_crystal() -> void:
	if not arena.level.boss_beaten or arena.level.crystal_taken:
		return
	var y := -20.0 + sin(clock * 2.5) * 3.0
	draw_circle(Vector2(0, y), 24.0 + sin(clock * 4.0) * 2.0, Color(0.17, 0.91, 0.96, 0.22))
	for part in [[0.0, DARK], [2.0, Color("2ce8f4")]]:
		var g: float = part[0]
		draw_colored_polygon(PackedVector2Array([Vector2(0, y - 18 + g * 1.4), Vector2(11 - g, y - 6), Vector2(8 - g, y + 9 - g), Vector2(0, y + 17 - g * 1.4), Vector2(-8 + g, y + 9 - g), Vector2(-11 + g, y - 6)]), part[1])
	draw_colored_polygon(PackedVector2Array([Vector2(0, y - 14), Vector2(3, y - 4), Vector2(0, y + 12), Vector2(-7, y - 5)]), Color("e9fdff"))
