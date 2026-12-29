extends "res://scripts/pot.gd"
## A pile of hay. One strike scatters it, and something may be under it.

const SCATTER := 0.36

var t := -1.0


func _init() -> void:
	kind = "hay"


func smash() -> void:
	broken = true
	t = 0.0
	arena.sfx.play("splat")


func _process(dt: float) -> void:
	if t >= 0.0 and t < SCATTER:
		t += dt
		queue_redraw()


func _draw() -> void:
	if t < 0.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
		draw_circle(Vector2(0, 4), 11.0, Color(0, 0, 0, 0.3))
		draw_set_transform(Vector2.ZERO)
	if t < SCATTER:
		Pictures.draw(self, "hay-pile", Vector2(0, 7), 0 if t < 0.0 else 1 + mini(3, int(t / SCATTER * 4.0)))
