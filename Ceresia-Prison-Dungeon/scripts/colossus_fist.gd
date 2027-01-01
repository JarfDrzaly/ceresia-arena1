extends "res://scripts/nature_foe.gd"
## The Stone Colossus's fist while it is stuck in the floor. The glowing crack in it is the place
## to hit. The Colossus draws it, this only takes the blows. With `brow` set it is the star on its
## forehead instead, which only someone up on a raised stone reaches, and which takes double.

const LOOSE := 10.0              # a blow that lands close by counts too
const LEAN := 28.0               # how far it bends towards them

var boss: Node2D = null
var brow := false


func under() -> bool:
	return brow                  # arrows go for the crack


func tick(dt: float) -> void:
	flash_t = maxf(0.0, flash_t - dt)
	var hero: Node2D = arena.lead()
	if not brow:
		position = boss.knuckles().move_toward(hero.position, LOOSE)
		return
	position = boss.position
	if arena.high and boss.star_near(hero.position):
		position = boss.position.move_toward(hero.position, minf(LEAN, maxf(0.0, hero.position.distance_to(boss.position) - 12.0)))


func take_hit(amount: int, push: Vector2, _freeze := 0.0) -> void:
	if brow:
		if arena.high and arena.hit_by == "":
			boss.struck(amount * 2, push, boss.position + Vector2(0, -60))
		return
	if arena.high and arena.hit_by == "" and boss.star_near(arena.lead().position):
		return                   # the blow goes to the star
	flash_t = 0.12
	boss.struck(amount, push, position)


func _draw() -> void:
	pass
