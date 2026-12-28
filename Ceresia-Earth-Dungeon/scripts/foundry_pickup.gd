extends "res://scripts/pickup.gd"
## The two things to find in the Trial Foundry: the Mothlight upgrade ("mothlight")
## and the Heart Amulet chest at the end ("chest"). Each can be taken once per try.

var taken := false


func restart() -> void:
	super.restart()
	taken = false


func tick(dt: float) -> void:
	bob += dt
	queue_redraw()
	var h: Node2D = arena.lead()
	if taken or h.z > 0.0 or h.down_t > 0.0 or h.position.distance_to(position) >= 18.0:
		return
	if kind == "mothlight":
		taken = true
		arena.find_mothlight()
	elif arena.take_upgrade("heart"):
		taken = true
		arena.finished = true


func _draw() -> void:
	if kind == "mothlight":
		draw_rect(Rect2(-10, -5, 20, 10), Color("3c3f55"))
		draw_rect(Rect2(-9, -4, 18, 5), Color("b9bfd1"))
		draw_rect(Rect2(-9, 1, 18, 3), Color("7f86a0"))
		if not taken:
			var at := Vector2(0, -15 + sin(bob * 3.0) * 2.0)
			draw_circle(at, 11.0 + sin(bob * 4.0), Color(1, 1, 0.8, 0.22))
			draw_prize(self, kind, at, bob)
		return
	var dark := Color("1d1a2b")
	draw_rect(Rect2(-12, -13, 24, 18), dark)
	draw_rect(Rect2(-11, -4, 22, 8), Color("a5622f"))
	if taken:
		draw_rect(Rect2(-11, -12, 22, 7), Color("3a2430"))
		draw_rect(Rect2(-12, -18, 24, 6), dark)
		draw_rect(Rect2(-11, -17, 22, 4), Color("c47a3c"))
	else:
		draw_rect(Rect2(-11, -12, 22, 7), Color("c47a3c"))
		draw_circle(Vector2(0, -20 + sin(bob * 3.0) * 1.5), 9.0, Color(1, 0.8, 0.85, 0.25))
		Art.heart(self, Vector2(0, -20 + sin(bob * 3.0) * 1.5), 1.3, Color("ff4d6d"))
	draw_rect(Rect2(-11, -5, 22, 2), Color("f3c64a"))
	draw_rect(Rect2(-2, -6, 4, 5), Color("f3c64a"))
