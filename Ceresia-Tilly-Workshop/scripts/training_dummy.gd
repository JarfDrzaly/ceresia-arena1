extends "res://scripts/slime.gd"
## A practice target that never moves, hurts or breaks. It shows the damage of each hit,
## so weapon upgrades can be compared.


func tick(dt: float) -> void:
	flash_t = maxf(0.0, flash_t - dt)
	life_t += dt
	knock = Vector2.ZERO
	frozen_t = 0.0
	position = arena.DUMMY_AT
	queue_redraw()


func take_hit(damage: int, push: Vector2, _freeze := 0.0) -> void:
	hp = 9999
	super.take_hit(damage, push)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 10.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2(0, 0), sin(flash_t * 60.0) * 0.12)
	var straw := Color.WHITE if flash_t > 0.06 else Color("d9b566")
	for p in [[-2, -10, 4, 10, Color("7a5230")], [-13, -20, 26, 4, Color("7a5230")], [-7, -24, 14, 17, straw], [-6, -34, 12, 11, straw]]:
		draw_rect(Rect2(p[0], p[1], p[2], p[3]).grow(1.0), Color("1d1a2b"))
	for p in [[-2, -10, 4, 10, Color("7a5230")], [-13, -20, 26, 4, Color("7a5230")], [-7, -24, 14, 17, straw], [-6, -34, 12, 11, straw]]:
		draw_rect(Rect2(p[0], p[1], p[2], p[3]), p[4])
	draw_arc(Vector2(0, -16), 4.0, 0, TAU, 14, Color("c9302c"), 1.5)
	draw_set_transform(Vector2.ZERO)
