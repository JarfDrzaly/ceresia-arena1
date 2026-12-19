extends Node2D
## The arena floor, walls and rocks. Drawn once.

const Arena = preload("res://scripts/arena.gd")


func _draw() -> void:
	var size: Vector2 = Arena.SIZE
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	draw_rect(Rect2(Vector2.ZERO, size), Color("86b765"))
	for x in range(0, int(size.x), 16):
		for y in range(0, int(size.y), 16):
			if (x / 16 + y / 16) % 2 == 0:
				draw_rect(Rect2(x, y, 16, 16), Color("80b160"))
	draw_set_transform(size / 2.0 + Vector2(0, 10), 0.0, Vector2(1, 0.6))
	draw_circle(Vector2.ZERO, 120.0, Color("c9b684"))
	draw_circle(Vector2.ZERO, 112.0, Color("d6c594"))
	draw_set_transform(Vector2.ZERO)
	for i in 90:
		var p := Vector2(rng.randf_range(24, size.x - 24), rng.randf_range(24, size.y - 24))
		if ((p - size / 2.0 - Vector2(0, 10)) * Vector2(1, 1.66)).length() < 130.0:
			continue
		if i % 6 == 0:
			draw_circle(p, 2.0, [Color("fff3a8"), Color("ffc6d9"), Color.WHITE][i % 3])
		else:
			for k in [-2, 0, 2]:
				draw_line(p + Vector2(k, 0), p + Vector2(k * 1.5, -4), Color("6a9b4e"), 1.0)

	var w: float = Arena.WALL
	for r in [Rect2(0, 0, size.x, w), Rect2(0, size.y - w, size.x, w), Rect2(0, 0, w, size.y), Rect2(size.x - w, 0, w, size.y)]:
		draw_rect(r, Color("6f7389"))
	for x in range(0, int(size.x), 20):
		for y in [0.0, size.y - w]:
			draw_rect(Rect2(x + 1, y + 1, 18, w - 5), Color("9aa0b8"))
	for y in range(int(w), int(size.y - w), 20):
		for x in [0.0, size.x - w]:
			draw_rect(Rect2(x + 1, y + 1, w - 2, 16), Color("9aa0b8"))

	for rock in Arena.ROCKS:
		var c := Vector2(rock.x, rock.y)
		draw_set_transform(c + Vector2(0, 5), 0.0, Vector2(1, 0.5))
		draw_circle(Vector2.ZERO, rock.z + 4.0, Color(0, 0, 0, 0.25))
		draw_set_transform(Vector2.ZERO)
		draw_circle(c + Vector2(0, -2), rock.z + 1.0, Color("3f4257"))
		draw_circle(c + Vector2(0, -2), rock.z, Color("8d92a8"))
		draw_circle(c + Vector2(-4, -6), rock.z * 0.5, Color("b4b9cc"))
