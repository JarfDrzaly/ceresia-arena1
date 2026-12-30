extends "res://scripts/ice_foe.gd"
## What the hideout's five enemies share: they take turns attacking, leave a picture of
## themselves behind when they are beaten, and only hurt someone with their attack.

const CLOSE := 5.0               # turning around takes at least this much distance

var side := 1.0                  # 1 looks right, -1 looks left
var home := Vector2.ZERO


## Attacking, or about to. Only one of them does at a time.
func busy() -> bool:
	return false


func turn_to(hero: Node2D) -> Vector2:
	var to: Vector2 = hero.position - position
	if absf(to.x) > CLOSE:
		side = signf(to.x)
	return to


## Hurts the hero if they are this close to that spot and not in the air.
func strike(hero: Node2D, at: Vector2, reach: float, damage: int, push: Vector2) -> bool:
	if hero.z >= T.DODGE_HEIGHT or hero.fall_t > 0.0 or hero.down_t > 0.0 or hero.safe_t > 0.0 or hero.position.distance_to(at) > reach:
		return false
	hero.hurt(damage, push)
	return true


## [sheet, cell size, pivot, frames, size, side, height] for the picture of its defeat.
func beaten_look() -> Array:
	return []


## Takes a step toward this spot, around walls in the way.
func walk_to(goal: Vector2, speed: float, dt: float) -> void:
	var to := goal - position
	if to.length() < 1.0:
		return
	var step := to.normalized() * minf(speed * dt, to.length())
	if _slide(step):
		return
	var along := Vector2(0, signf(to.y + 0.01)) if absf(to.x) > absf(to.y) else Vector2(signf(to.x + 0.01), 0)
	if not _slide(along * speed * dt):
		_slide(-along * speed * dt)


## Two of them never stand in the same spot.
func make_room(dt: float) -> void:
	for s in arena.slimes:
		var away: Vector2 = position - s.position
		if s != self and away.length() < 24.0:
			_go((away.normalized() if away.length() > 0.01 else Vector2.UP) * 40.0 * dt)


func clear_line(to: Vector2) -> bool:
	var steps := int(position.distance_to(to) / 6.0)
	for i in range(1, steps):
		if arena.level.solid(position.lerp(to, i / float(steps))):
			return false
	return true


## A frame of a sheet with four in a row, or as many as given.
func show_cell(sheet: Texture2D, size: int, index: int, pivot: Vector2, scale_by: float, flip := 1.0, lift := 0.0, tint := Color.WHITE) -> void:
	_picture(sheet, Vector2i(size, size), Vector2i(index % 4, index / 4), pivot, scale_by, flip, lift, tint)


func tinted(on: bool) -> Color:
	return _warned() if on and frozen_t <= 0.0 else Color.WHITE
