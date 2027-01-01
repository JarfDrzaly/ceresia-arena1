extends "res://scripts/windom_foe.gd"
## What the Dark Dungeon's enemies share: they know whether light is on them. ChatGPT's pictures
## of them are in art/enemies/dark, listed in pictures.gd.

const INK := Color("0d0e1e")


func _init() -> void:
	ground = "~w"


func in_light() -> bool:
	return arena.level.lit_at(position)


## Over hidden floor a blow doesn't push, so nobody is knocked off a narrow path.
func bite(hero: Node2D, at: Vector2, reach: float, damage: int, push: Vector2) -> bool:
	return strike(hero, at, reach, damage, Vector2.ZERO if arena.level.on_secret(hero.position) else push)


## The sheet for this direction, and which way it is turned: east (mirrored for west), south or north.
func view(what: String, dir: Vector2) -> Array:
	if absf(dir.y) > absf(dir.x) * 1.2:
		return [what + ("-s" if dir.y > 0.0 else "-n"), 1.0]
	return [what, -1.0 if dir.x < 0.0 else 1.0]


## Which of `count` pictures shows when this much of the time is over.
func part(k: float, count: int) -> int:
	return clampi(int(k * count), 0, count - 1)


func lit_tint(c: Color) -> Color:
	if flash_t > 0.0:
		return Color.WHITE
	return c.lerp(Color("c9f2ff"), 0.6) if frozen_t > 0.0 else c


func eye(at: Vector2, r: float, tint := Color("ffe08a")) -> void:
	draw_circle(at, r + 0.8, INK)
	draw_circle(at, r, tint)


func oval(at: Vector2, size: Vector2, tint: Color) -> void:
	draw_set_transform(at, 0.0, Vector2(1.0, size.y / size.x))
	draw_circle(Vector2.ZERO, size.x, tint)
	draw_set_transform(Vector2.ZERO)
