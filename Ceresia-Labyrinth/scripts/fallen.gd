extends Node2D
## The last pictures of a beaten enemy. It lies there for a moment, then fades.

const STEP := 0.15
const LIES := 0.75
const FADES := 0.35

var look: Array = []             # see beaten_look in hide_foe.gd
var t := 0.0


func done() -> bool:
	return t > STEP * 2.0 + LIES + FADES


func tick(dt: float) -> void:
	t += dt
	queue_redraw()


func _draw() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var size: int = look[1]
	var i: int = look[3][mini(int(t / STEP), 2)]
	var clear := clampf((STEP * 2.0 + LIES + FADES - t) / FADES, 0.0, 1.0)
	draw_set_transform(Vector2(0, -look[6]), 0.0, Vector2(look[5], 1.0) * look[4])
	draw_texture_rect_region(look[0], Rect2(-look[2], Vector2(size, size)), Rect2(Vector2(i % 4, i / 4) * size, Vector2(size, size)), Color(1, 1, 1, clear))
	draw_set_transform(Vector2.ZERO)
