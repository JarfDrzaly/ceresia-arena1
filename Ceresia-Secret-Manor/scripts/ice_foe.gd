extends "res://scripts/slime.gd"
## What the Ice Dungeon's two enemies share. They keep to their own room and stay out of
## pits, cold water and ice blocks.

const F = preload("res://scripts/foundry_tuning.gd")
const Pictures = preload("res://scripts/pictures.gd")
const DARK := Color("1d1a2b")
const SIGHT := 7.5               # tiles
const TOUCH := T.SLIME_RADIUS + 5.0


func tick(dt: float) -> void:
	flash_t = maxf(0.0, flash_t - dt)
	life_t += dt
	queue_redraw()
	position = arena.collide_enemy(position + knock * dt, T.SLIME_RADIUS)
	knock = knock.move_toward(Vector2.ZERO, 620.0 * dt)
	if frozen_t > 0.0:
		frozen_t -= dt
		return
	if ai_off:
		return
	state_t -= dt
	_act(arena.lead(), dt)


func _act(_hero: Node2D, _dt: float) -> void:
	pass


func sees(hero: Node2D) -> bool:
	return hero.down_t <= 0.0 and hero.fall_t <= 0.0 and hero.position.distance_to(position) < SIGHT * arena.level.tile


func touch(hero: Node2D, damage: int) -> void:
	if hero.z < T.DODGE_HEIGHT and hero.fall_t <= 0.0 and position.distance_to(hero.position) < TOUCH:
		hero.hurt(damage, (hero.position - position).normalized() * 170.0)


## Moves this far. False if something was in the way.
func _slide(step: Vector2) -> bool:
	var to := position + step
	_go(step)
	return position.distance_to(to) < step.length() * 0.5


## One cell of a sheet, with its pivot on this enemy, lifted off the ground. The drawings face right.
func _picture(sheet: Texture2D, cell: Vector2i, frame: Vector2i, pivot: Vector2, size: float, side := 1.0, lift := 0.0, tint := Color.WHITE, turn := 0.0) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if flash_t > 0.0:
		tint = Color(5, 5, 5)
	elif frozen_t > 0.0:
		tint = Color(0.65, 1.1, 1.5)
	draw_set_transform(Vector2(0, -lift), turn, Vector2(side * size, size))
	draw_texture_rect_region(sheet, Rect2(-pivot, cell), Rect2(frame * cell, cell), tint)
	draw_set_transform(Vector2.ZERO)


## Red and back again, for as long as a warning lasts.
func _warned() -> Color:
	return Color.WHITE.lerp(Color(1.9, 0.75, 0.7), 0.4 + 0.4 * sin(life_t * 26.0))


func _shadow(size: float) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, size, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)


func _frost() -> void:
	if frozen_t > 0.0:
		draw_rect(Rect2(-13, -22, 26, 25), Color(0.75, 0.95, 1, 0.35))
		draw_rect(Rect2(-13, -22, 26, 25), Color(1, 1, 1, 0.8), false, 1.0)
