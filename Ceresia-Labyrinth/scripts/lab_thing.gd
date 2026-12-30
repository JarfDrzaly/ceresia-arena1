extends "res://scripts/dark_thing.gd"
## What stands in the labyrinth: the two keys, the three braziers, the engine's switch, the gold
## and the two amulets.

const ARROW_SIGHT := 420.0


func tick(dt: float) -> void:
	visible = arena.screen != null and arena.screen.id == room
	clock += dt
	if visible:
		queue_redraw()


func lit() -> bool:
	return arena.level.lit_l.has(number)


## Only Flame Arrows are sent here.
func take_hit(_damage: int, _push: Vector2, _freeze := 0.0) -> void:
	arena.light_lab(number)


func _draw() -> void:
	var l: Node2D = arena.level
	match kind:
		"key":
			if not l.keys_got.has(room):
				_shade(7.0)
				var up := Vector2(0, -14 + sin(clock * 3.0) * 2.0)
				draw_circle(up, 13.0, Color(0.6, 0.75, 1, 0.22))
				Pictures.draw(self, "vault-key", up + Vector2(0, 10), 0, Color.WHITE, 0.0, Vector2.ONE * 1.2)
		"brazier":
			_shade(10.0)
			if lit():
				draw_circle(Vector2(0, -24), 30.0 + sin(clock * 7.0) * 2.0, Color(1, 0.6, 0.25, 0.18))
			Pictures.draw(self, "tall-brazier", Vector2(0, 11), 1 + int(clock * 9.0) % 4 if lit() else 0)
		"switch":
			_shade(9.0)
			if not l.engine_off:
				draw_arc(Vector2(0, 1), 12.0 + 3.0 * sin(clock * 4.0), 0, TAU, 28, Color(0.85, 0.5, 1, 0.6), 1.5)
			Pictures.draw(self, "hand-switch", Vector2(0, 6), int(l.engine_off))
		"gold":
			if not l.gold_got.has(number):
				_shade(9.0)
				for p in [Vector2(-5, -3), Vector2(5, -3), Vector2(0, -7), Vector2(0, -2)]:
					draw_circle(p, 5.0, DARK)
					draw_circle(p, 4.0, Color("f3c64a"))
					draw_circle(p + Vector2(-1, -1), 1.4, Color("fff1b0"))
		"heart", "magic":
			if not l.amulets_taken.has(room):
				_shade(6.0)
				Pictures.draw(self, kind + "-amulet", Vector2(0, -16 + sin(clock * 3.0) * 2.0))
