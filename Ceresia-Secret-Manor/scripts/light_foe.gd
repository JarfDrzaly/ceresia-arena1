extends "res://scripts/water_foe.gd"
## What the Light Dungeon's enemies share: a Springheels run hits them.
## All of them are placeholder drawings.

const RAM := 2                   # what a run into one of them costs it


func _init() -> void:
	ground = ""


func ram_reach() -> float:
	return 12.0


## Someone runs into it at full speed. True if that stops the run.
func rammed(way: Vector2) -> bool:
	take_hit(RAM, way * 200.0)
	return false


## Where it can be reached by strikes, some float too high.
func out_of_reach() -> bool:
	return false


func lane(from: Vector2, to: Vector2, wide: float, k: float) -> void:
	draw_set_transform(from, from.angle_to_point(to))
	draw_rect(Rect2(0, -wide, from.distance_to(to), wide * 2.0), Color(1, 0.35, 0.25, 0.12 + 0.25 * k))
	draw_rect(Rect2(0, -wide, from.distance_to(to), wide * 2.0), Color(1, 0.4, 0.3, 0.85), false, 1.5)
	draw_set_transform(Vector2.ZERO)


## Dark around the edge, then the color.
func shape(points: PackedVector2Array, tint: Color, rim := 1.6) -> void:
	var mid := Vector2.ZERO
	for p in points:
		mid += p / points.size()
	var outer := PackedVector2Array()
	for p in points:
		outer.append(p + (p - mid).normalized() * rim)
	draw_colored_polygon(outer, DARK)
	draw_colored_polygon(points, paint(tint))
