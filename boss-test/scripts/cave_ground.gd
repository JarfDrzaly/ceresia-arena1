extends Node2D
## Placeholder cave floor, walls, rocks and doorways for whichever room is loaded.

var arena: Node2D


func _draw() -> void:
	var size: Vector2 = arena.area
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(arena.room)
	draw_rect(Rect2(Vector2.ZERO, size), Color("24557c"))
	# Light pools in the middle of the room, darker toward the walls.
	draw_set_transform(size / 2.0, 0.0, Vector2(1, size.y / size.x))
	for i in 5:
		draw_circle(Vector2.ZERO, size.x * (0.52 - i * 0.07), Color(0.28, 0.66, 0.86, 0.13))
	draw_set_transform(Vector2.ZERO)
	for i in int(size.x * size.y / 1500.0):
		var p := Vector2(rng.randf_range(24, size.x - 24), rng.randf_range(24, size.y - 24))
		var w := rng.randf_range(5, 13)
		draw_line(p, p + Vector2(w, rng.randf_range(-2, 2)), Color(0.07, 0.2, 0.34, 0.45), 1.0)
		if i % 4 == 0:
			draw_line(p + Vector2(0, 1), p + Vector2(w * 0.6, 1), Color(0.6, 0.9, 1, 0.22), 1.0)

	var wall: float = arena.WALL
	for r in [Rect2(0, 0, size.x, wall), Rect2(0, size.y - wall, size.x, wall), Rect2(0, 0, wall, size.y), Rect2(size.x - wall, 0, wall, size.y)]:
		draw_rect(r, Color("0d1830"))
	for x in range(0, int(size.x), 18):
		for y in [0.0, size.y - wall]:
			_stone(Vector2(x + 9, y + wall / 2.0), rng)
	for y in range(18, int(size.y) - 18, 18):
		for x in [0.0, size.x - wall]:
			_stone(Vector2(x + wall / 2.0, y + 9), rng)

	for rock in arena.rocks:
		var c := Vector2(rock.x, rock.y)
		draw_set_transform(c + Vector2(0, 5), 0.0, Vector2(1, 0.5))
		draw_circle(Vector2.ZERO, rock.z + 4.0, Color(0, 0, 0, 0.35))
		draw_set_transform(Vector2.ZERO)
		draw_circle(c + Vector2(0, -2), rock.z + 1.0, Color("0d1830"))
		draw_circle(c + Vector2(0, -2), rock.z, Color("3f6288"))
		draw_circle(c + Vector2(-4, -6), rock.z * 0.5, Color("6f9cc4"))

	for d in arena.ROOMS[arena.room]["doors"]:
		_door(d, wall)


func _stone(c: Vector2, rng: RandomNumberGenerator) -> void:
	var s := Vector2(rng.randf_range(13, 17), rng.randf_range(12, 16))
	draw_rect(Rect2(c - s / 2.0, s), Color("22406a").lerp(Color("315a8a"), rng.randf()))
	draw_rect(Rect2(c - s / 2.0, Vector2(s.x, 2)), Color("4f80b0"))


func _door(d: Dictionary, wall: float) -> void:
	var side: Vector2 = d["side"]
	var along := Vector2(absf(side.y), absf(side.x))
	var mid: Vector2 = d["at"] - side * wall / 2.0
	var half: Vector2 = along * arena.DOOR_HALF + side.abs() * wall / 2.0
	var r := Rect2(mid - half, half * 2.0)
	draw_rect(r.grow_individual(along.x * 3, along.y * 3, along.x * 3, along.y * 3), Color("8fb7d8"))
	draw_rect(r, Color("040812"))
	if arena.locked(d):
		for i in 5:
			var p := mid + along * (i - 2) * 8.0
			draw_line(p - side * wall / 2.0, p + side * wall / 2.0, Color("c7a14a"), 3.0)
	else:
		# A glow spilling into the room shows the way is open.
		for i in 3:
			draw_circle(d["at"] - side * (wall + 4.0), 8.0 + i * 5.0, Color(0.75, 0.95, 1, 0.12))
