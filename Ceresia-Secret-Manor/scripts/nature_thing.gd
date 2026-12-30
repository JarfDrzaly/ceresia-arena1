extends Node2D
## What stands in the Nature Dungeon: Star Volcano, the two amulets and the crystal.

const Pictures = preload("res://scripts/pictures.gd")

var arena: Node2D
var kind := "volcano"
var room := ""
var clock := 0.0


func tick(dt: float) -> void:
	visible = arena.screen != null and arena.screen.id == room
	clock += dt
	if visible:
		queue_redraw()


func _draw() -> void:
	var l: Node2D = arena.level
	match kind:
		"volcano":
			if not l.colossus_beaten:
				return
			if not l.volcano_taken:
				draw_circle(Vector2(0, -26), 20.0 + sin(clock * 5.0) * 1.5, Color(1, 0.6, 0.25, 0.3))
			Pictures.draw(self, "star-volcano-stand", Vector2.ZERO, int(l.volcano_taken), Color.WHITE, 0.0, Vector2.ONE * 1.25)
		"heart", "magic":
			if not l.amulets_taken.has(room + kind):
				_shade(6.0)
				Pictures.draw(self, kind + "-amulet", Vector2(0, -16 + sin(clock * 3.0) * 2.0))
		"crystal":
			if l.nature_crystal_out and not l.nature_crystal_taken:
				_shade(13.0)
				for i in 3:
					draw_circle(Vector2(0, -30), 30.0 - i * 8.0 + sin(clock * 3.0) * 1.5, Color(0.25, 0.2, 0.42, 0.3))
				Pictures.draw(self, "nature-crystal", Vector2(0, -6 + sin(clock * 2.5) * 2.0), int(clock * 6.0) % 4, Color.WHITE, 0.0, Vector2.ONE * 2.0)


func _shade(size: float) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, size, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
