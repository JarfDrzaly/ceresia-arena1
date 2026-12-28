extends "res://scripts/stone.gd"
## The third bud of the Stones, in a clay pot. Lifted, set down and thrown like a stone.

const EarthThing = preload("res://scripts/earth_thing.gd")

var open := 0.0                  # 0 shut, 1 wide open
var open_for := 0.0


func tick(dt: float) -> void:
	super.tick(dt)
	open_for = maxf(0.0, open_for - dt)
	open = move_toward(open, 1.0 if arena.level.buds_done or open_for > 0.0 else 0.0, dt * 4.0)


func _draw() -> void:
	if state != "held":
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
		draw_circle(Vector2.ZERO, 8.0, Color(0, 0, 0, 0.3))
		draw_set_transform(Vector2.ZERO)
	var at := Vector2(0, -high)
	for part in [[1.5, DARK], [0.0, Color("b5623a")]]:
		var g: float = part[0]
		draw_colored_polygon(PackedVector2Array([at + Vector2(-5 - g, g), at + Vector2(-8 - g, -10), at + Vector2(8 + g, -10), at + Vector2(5 + g, g)]), part[1])
		draw_rect(Rect2(at + Vector2(-9 - g, -13 - g), Vector2(18 + g * 2.0, 4 + g * 2.0)), part[1])
	EarthThing.draw_bud(self, at + Vector2(0, -13), open, bob)
	if arena.lift_target == self:
		var up := Vector2(0, -42 + sin(bob * 5.0) * 1.5)
		var font := ThemeDB.fallback_font
		draw_circle(up, 7.5, DARK)
		draw_circle(up, 6.0, Color("4c81dc"))
		var w := font.get_string_size("X", HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		draw_string(font, up + Vector2(-w / 2.0, 3.5), "X", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)
