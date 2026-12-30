extends Node2D
## The Popstone Bombs on their stand, the two amulets, the high brazier and the Fire crystal.
## Flame Arrows fly at the brazier from anywhere in its room.

const Pickup = preload("res://scripts/pickup.gd")
const Pictures = preload("res://scripts/pictures.gd")
const ARROW_SIGHT := 520.0

var arena: Node2D
var kind := "bombs"              # or magic, heart, brazier or crystal
var room := ""                   # for an amulet
var clock := 0.0


func tick(dt: float) -> void:
	clock += dt
	queue_redraw()


## Only Flame Arrows are sent here.
func take_hit(_damage: int, _push: Vector2, _freeze := 0.0) -> void:
	arena.light_high_brazier()


func _draw() -> void:
	var lift := Vector2(0, -16 + sin(clock * 3.0) * 2.0)
	if kind == "brazier":
		_draw_brazier()
		return
	if kind == "crystal":
		_draw_crystal()
		return
	if kind in ["magic", "heart"]:
		if not arena.level.amulets_taken.has(room):
			draw_circle(lift, 15.0 + sin(clock * 4.0), Color(1, 1, 0.8, 0.3))
			Pickup.draw_prize(self, kind, lift, clock)
		return
	if not arena.level.bombs_taken:
		draw_circle(Vector2(0, -12), 17.0, Color(1, 0.75, 0.35, 0.22 + 0.08 * sin(clock * 5.0)))
	Pictures.draw(self, "bomb-stand", Vector2(0, 12), 0 if arena.level.bombs_taken else 1)


## On a tall stand, too high for Inferno.
func _draw_brazier() -> void:
	draw_set_transform(Vector2(0, 9), 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 11.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	Pictures.draw(self, "tall-brazier", Vector2(0, 11), 1 + int(clock * 9.0) % 4 if arena.level.ice_melted else 0)


func _draw_crystal() -> void:
	if not arena.level.lizard_beaten or arena.level.fire_crystal_taken:
		return
	var y := -20.0 + sin(clock * 2.5) * 3.0
	draw_circle(Vector2(0, y), 18.0 + sin(clock * 4.0) * 1.5, Color(1, 0.55, 0.2, 0.28))
	Pictures.draw(self, "fire-crystal", Vector2(0, y + 11.0), int(clock * 6.0) % 4, Color.WHITE, 0.0, Vector2.ONE * 1.5)
