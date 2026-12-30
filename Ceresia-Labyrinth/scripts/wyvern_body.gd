extends Node2D
## The wyvern's wings and chest behind the broken edge. Whatever is still below the edge doesn't show.

const BODY = preload("res://art/enemies/labyrinth/wyvern-body.png")
const NECK := Vector2(512, 282)  # in the picture

var boss: Node2D


func _size() -> float:
	return boss.SIZE_W


func _left() -> float:
	return boss.box().get_center().x - NECK.x * _size() + sin(boss.life_t * 0.7) * 5.0


func _down() -> float:
	return (1.0 - boss.rise) * BODY.get_height() + 5.0 + sin(boss.life_t * 1.6) * 4.0


func neck_base() -> Vector2:
	return Vector2(_left() + NECK.x * _size(), boss.edge() - (BODY.get_height() - NECK.y - _down()) * _size())


func _draw() -> void:
	var shows := BODY.get_height() - _down()
	if shows <= 1.0:
		return
	var tint := Color(0.86, 0.86, 0.95)
	draw_texture_rect_region(BODY, Rect2(_left(), boss.edge() - shows * _size(), BODY.get_width() * _size(), shows * _size()), Rect2(0, 0, BODY.get_width(), shows), tint)
