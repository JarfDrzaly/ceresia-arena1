extends "res://scripts/windom_foe.gd"
## What the Nature Dungeon's enemies share. Their pictures are
## ChatGPT's. A raised stone is a wall for them, and a step up for whoever rides one.

const INK := Color("2a1a14")

var high := false                # stands one step up
var stays_up := false            # lives on a ledge and never steps down
var width := T.SLIME_RADIUS      # how much room it takes


func tick(dt: float) -> void:
	high = arena.level.tall(position)
	ground = "~." + arena.level.RAISED if stays_up and high else "~" if high else "~" + arena.level.TALL
	super.tick(dt)


func _go(step: Vector2) -> void:
	position = arena.keep_big(position + step, ground, width)


## Nobody on the floor reaches someone on a raised stone, and the other way round.
func strike(hero: Node2D, at: Vector2, reach: float, damage: int, push: Vector2) -> bool:
	return hero == arena.lead() and arena.high == high and super.strike(hero, at, reach, damage, push)


func sees_lead(tiles: float) -> bool:
	var hero: Node2D = arena.lead()
	return able(hero) and position.distance_to(hero.position) < tiles * arena.level.tile and clear_line(hero.position)


## What hit it: "hammer", "slam", "sword" or the name of a spell.
func blow() -> String:
	if arena.hit_by != "":
		return arena.hit_by
	var hero: Node2D = arena.lead()
	return "sword" if hero.who == "dani" else "slam" if hero.action == "heavy" else "hammer"


func turn_away(push: Vector2) -> void:
	flash_t = 0.05
	arena.sfx.play("deny")
	arena.add_fx("spark", position - push.normalized() * width + Vector2(0, -18))
	if arena.show_damage:
		arena.add_fx("popup", position + Vector2(0, -width * 2.0 - 22.0), {"text": "0"})


# --- Pictures ---

func tone() -> Color:
	return Color(3, 3, 3) if flash_t > 0.0 else Color(0.62, 0.9, 1.35) if frozen_t > 0.0 else Color.WHITE


## Which of the three pictures looks this way, and whether it is turned around: ["s", 1.0]
static func facing_of(dir: Vector2) -> Array:
	if absf(dir.x) > absf(dir.y):
		return ["e", signf(dir.x)]
	return ["s" if dir.y >= 0.0 else "n", 1.0]


func sprite(what: String, at: Vector2, frame: int, side := 1.0, tint := Color.WHITE) -> void:
	Pictures.draw(self, what, at, frame, tone() * tint, 0.0, Vector2(side, 1))
