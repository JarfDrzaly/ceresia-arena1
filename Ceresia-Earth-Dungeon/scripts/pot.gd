extends Node2D
## A clay pot or a dry bush. One strike or a bomb breaks it, and something may be inside:
## a bomb, once the Popstone Bombs are found and the bag has room. See break_pot in fire.gd.

const DARK := Color("1d1a2b")
const RADIUS := 7.0

var arena: Node2D
var kind := "pot"                # or bush
var broken := false
var shake_t := 0.0


func smash() -> void:
	broken = true
	visible = false
	for i in 4:
		arena.add_fx("puff", position + Vector2.from_angle(i * TAU / 4.0 + 0.6) * 6.0 + Vector2(0, -7), {"tint": Color("d98a5a") if kind == "pot" else Color("b08a4a")})
	arena.sfx.play("crack" if kind == "pot" else "splat")


func mend() -> void:
	broken = false
	visible = true
	arena.add_fx("puff", position + Vector2(0, -6))


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 9.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	if kind == "bush":
		for part in [[DARK, 1.6], [Color("8a6a34"), 0.0]]:
			for c in [[-5.0, -5.0, 6.0], [5.0, -5.0, 6.0], [0.0, -10.0, 7.0]]:
				draw_circle(Vector2(c[0], c[1]), c[2] + part[1], part[0])
		for c in [Vector2(-6, -7), Vector2(3, -12), Vector2(6, -5), Vector2(-1, -5)]:
			draw_line(c, c + Vector2(3, -4), Color("d1a95c"), 1.5)
		return
	for part in [[DARK, 1.5], [Color("b5623a"), 0.0]]:
		var g: float = part[1]
		draw_colored_polygon(PackedVector2Array([Vector2(-5 - g, 1 + g), Vector2(-9 - g, -7), Vector2(-5 - g, -14), Vector2(5 + g, -14), Vector2(9 + g, -7), Vector2(5 + g, 1 + g)]), part[0])
		draw_rect(Rect2(-6 - g, -18 - g, 12 + g * 2.0, 4 + g * 2.0), part[0])
	draw_line(Vector2(-7, -8), Vector2(7, -8), Color("e6b06a"), 2.0)
	draw_line(Vector2(-4, -12), Vector2(-5, -4), Color("dc8c5e"), 1.5)
