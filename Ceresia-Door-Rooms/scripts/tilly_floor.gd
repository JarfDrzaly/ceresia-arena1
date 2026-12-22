extends Node2D
## The workshop room. Placeholder art, drawn once.

const SIZE := Vector2(560, 340)
const SIDE := 18.0
const DARK := Color("1d1a2b")


func _draw() -> void:
	# Floorboards
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("9a6a43"))
	for y in range(48, int(SIZE.y), 16):
		draw_rect(Rect2(0, y, SIZE.x, 1), Color("7d5334"))
		for x in range(int(y * 1.7) % 70, int(SIZE.x), 70):
			draw_rect(Rect2(x, y, 1, 16), Color("7d5334"))
	# A rug between the door and Tilly
	draw_rect(Rect2(222, 112, 116, 150), Color("3f2a63"))
	draw_rect(Rect2(226, 116, 108, 142), Color("e0b33f"), false, 2.0)
	draw_rect(Rect2(230, 120, 100, 134), Color("5b3a8c"))
	# Stone walls
	draw_rect(Rect2(0, 0, SIZE.x, 48), Color("4a4560"))
	for row in 3:
		for x in range(-(row % 2) * 14, int(SIZE.x), 28):
			draw_rect(Rect2(x + 1, row * 16 + 1, 26, 14), Color("5c5676"))
	for r in [Rect2(0, 0, SIDE, SIZE.y), Rect2(SIZE.x - SIDE, 0, SIDE, SIZE.y), Rect2(0, SIZE.y - SIDE, SIZE.x, SIDE)]:
		draw_rect(r, Color("35314a"))
		draw_rect(r.grow(-2), Color("4a4560"))
	# Workbench behind Tilly
	draw_rect(Rect2(200, 38, 160, 24), DARK)
	draw_rect(Rect2(201, 39, 158, 12), Color("b98350"))
	draw_rect(Rect2(201, 51, 158, 10), Color("7a4f2c"))
	for p in [[214, 33, 8, 8, Color("8edade")], [240, 35, 14, 5, Color("9aa0b8")], [318, 31, 7, 10, Color("e0b33f")], [334, 34, 12, 6, Color("c9302c")]]:
		draw_rect(Rect2(p[0], p[1], p[2], p[3]).grow(1), DARK)
		draw_rect(Rect2(p[0], p[1], p[2], p[3]), p[4])
	# Shelves and the forge
	for x in [60, 130]:
		draw_rect(Rect2(x, 22, 56, 5), Color("7a4f2c"))
		for i in 4:
			draw_rect(Rect2(x + 4 + i * 13, 12, 8, 10), [Color("b5703c"), Color("6f86b8"), Color("8a9a5b"), Color("b98350")][i])
	draw_rect(Rect2(372, 6, 58, 56), DARK)
	draw_rect(Rect2(374, 8, 54, 52), Color("6f6a80"))
	draw_rect(Rect2(382, 24, 38, 34), Color("5a1f16"))
	draw_circle(Vector2(401, 46), 11.0, Color("ff7a2c"))
	draw_circle(Vector2(401, 49), 6.5, Color("ffd95a"))
	draw_rect(Rect2(382, 56, 38, 4), DARK)
