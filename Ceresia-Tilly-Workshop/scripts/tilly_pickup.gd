extends "res://scripts/pickup.gd"
## A tool to find ("tool0" to "tool3"), or the test crate ("supplies").


func _draw() -> void:
	if kind != "supplies":
		if not arena.upgrade_maxed(kind):
			super._draw()
		return
	var full := wait_t <= 0.0
	draw_rect(Rect2(-13, -17, 26, 20), Color("1d1a2b"))
	draw_rect(Rect2(-12, -16, 24, 18), Color("a8703c") if full else Color("6e5238"))
	for y in [-11, -5]:
		draw_rect(Rect2(-12, y, 24, 1), Color("6b4423"))
	if full:
		Art.coin(self, Vector2(0, -19 + sin(bob * 3.0)), 0.9)
	var font := ThemeDB.fallback_font
	draw_string_outline(font, Vector2(-40, 14), "Test supplies", HORIZONTAL_ALIGNMENT_CENTER, 80, 8, 3, Color("1d1a2b"))
	draw_string(font, Vector2(-40, 14), "Test supplies", HORIZONTAL_ALIGNMENT_CENTER, 80, 8, Color.WHITE)
