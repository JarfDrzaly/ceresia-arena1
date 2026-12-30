extends "res://scripts/water_foe.gd"
## What the Windom Dungeon's enemies share. ChatGPT's pictures of them are in
## art/enemies/windom, listed in pictures.gd.


func _init() -> void:
	ground = "~z"


func set_up(on: bool) -> void:
	red = on


## A shock coil went off right beside it.
func shocked() -> void:
	pass


## Where an attack goes, filling up until it comes.
func lane(from: Vector2, to: Vector2, wide: float, k: float) -> void:
	draw_set_transform(from, from.angle_to_point(to))
	var long := from.distance_to(to)
	draw_rect(Rect2(0, -wide, long, wide * 2.0), Color(1, 0.3, 0.25, 0.12 + 0.28 * k))
	draw_rect(Rect2(0, -wide, long, wide * 2.0), Color(1, 0.4, 0.35, 0.9), false, 2.0)
	draw_set_transform(Vector2.ZERO)


## The same for a round one.
func ring(at: Vector2, reach: float, k: float, tint := Color(1, 0.35, 0.3)) -> void:
	draw_circle(at, reach, Color(tint, 0.1 + 0.2 * k))
	draw_circle(at, reach * k, Color(tint, 0.15))
	draw_arc(at, reach, 0, TAU, 40, Color(tint, 0.9), 2.0)
