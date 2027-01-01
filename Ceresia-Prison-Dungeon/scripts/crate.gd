extends "res://scripts/stone.gd"
## A wooden crate. It is lifted, carried, set down and thrown like the stones.

const WIDE := 10.0


func _init() -> void:
	RADIUS = WIDE


func _draw() -> void:
	if state != "held":
		draw_set_transform(Vector2(0, 5), 0.0, Vector2(1, 0.45))
		draw_circle(Vector2.ZERO, 13.0, Color(0, 0, 0, 0.3))
		draw_set_transform(Vector2.ZERO)
	Pictures.draw(self, "wooden-crate", Vector2(0, 9.0 * (0.0 if state == "held" else 1.0) - high))
	if arena.lift_target == self:
		var up := Vector2(0, -28 + sin(bob * 5.0) * 1.5)
		var font := ThemeDB.fallback_font
		draw_circle(up, 7.5, DARK)
		draw_circle(up, 6.0, Color("4c81dc"))
		var w := font.get_string_size("X", HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		draw_string(font, up + Vector2(-w / 2.0, 3.5), "X", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)
