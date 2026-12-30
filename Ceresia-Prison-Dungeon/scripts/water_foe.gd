extends "res://scripts/hide_foe.gd"
## What the Water Dungeon's enemies share: each keeps to its own kind of ground, and they
## take turns attacking. ChatGPT's pictures of them are in art/enemies/water, listed in pictures.gd.

var ground := "._/~"             # what counts as a wall besides walls. This is for swimmers.
var no_hook := false             # the Latchline passes it by
var red := false
var full := 1


func tick(dt: float) -> void:
	flash_t = maxf(0.0, flash_t - dt)
	life_t += dt
	queue_redraw()
	if knock != Vector2.ZERO:
		position = arena.keep_foe(position + knock * dt, ground)
		knock = knock.move_toward(Vector2.ZERO, 620.0 * dt)
	if frozen_t > 0.0:
		frozen_t -= dt
		return
	if ai_off:
		return
	state_t -= dt
	_act(arena.lead(), dt)


func _go(step: Vector2) -> void:
	position = arena.keep_foe(position + step, ground)


## Not to be seen, so nothing aims at it.
func under() -> bool:
	return false


func able(hero: Node2D) -> bool:
	return hero.down_t <= 0.0 and hero.fall_t <= 0.0 and arena.defeat_t <= 0.0


func paint(tint: Color) -> Color:
	return Color.WHITE if flash_t > 0.0 else tint.lerp(Color("c9f2ff"), 0.7) if frozen_t > 0.0 else tint


## One of its pictures, white when it is hit and pale when it is frozen.
func show_art(what: String, frame: int, at := Vector2.ZERO, way := 1.0, tint := Color.WHITE, turn := 0.0, size := Vector2.ONE) -> void:
	if flash_t > 0.0:
		tint = Color(5, 5, 5, tint.a)
	elif frozen_t > 0.0:
		tint = Color(0.65, 1.1, 1.5, tint.a)
	Pictures.draw(self, what, at, frame, tint, turn, Vector2(way * size.x, size.y))


## For the picture of its defeat: [name, its frames, side, where, turn].
func fallen_look() -> Array:
	return []
