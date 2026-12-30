extends "res://scripts/stone.gd"
## The lightning rod of the Rod Walk: lifted, carried, set down and thrown like a stone.
## While it stands on the floor, it takes the lightning for everyone close to it.


func _draw() -> void:
	if state != "held":
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
		draw_circle(Vector2.ZERO, 9.0, Color(0, 0, 0, 0.3))
		draw_set_transform(Vector2.ZERO)
	var lit: bool = state == "rest" and arena.level.storm_now()[0] == "strike"
	Pictures.draw(self, "lightning-rod", Vector2(0, 2.0 - high), 1 + int(bob * 14.0) % 3 if lit else 0)
	if arena.lift_target == self:
		var up := Vector2(0, -62 + sin(bob * 5.0) * 1.5)
		var font := ThemeDB.fallback_font
		draw_circle(up, 7.5, DARK)
		draw_circle(up, 6.0, Color("4c81dc"))
		var w := font.get_string_size("X", HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		draw_string(font, up + Vector2(-w / 2.0, 3.5), "X", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)
