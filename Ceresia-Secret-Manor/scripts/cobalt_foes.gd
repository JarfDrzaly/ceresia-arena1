extends RefCounted
## The manor's enemies are those of the earlier dungeons in cobalt: 12 health, 4 damage, and
## each with one trick more. Barkback Beetle, Coil Knight, Stone Golem and Shade have a cobalt
## kind already. These are the other four.

const FROST = preload("res://art/enemies/secret-manor/cobalt/frost-shell-cobalt.png")
const KILN = preload("res://art/enemies/secret-manor/cobalt/kilnback-cobalt.png")
const COBALT := Color(0.62, 0.78, 1.55)


## Slides a second time before it opens.
class Frost extends "res://scripts/frost_shell.gd":
	var again := true
	var home := Vector2.ZERO

	func _init() -> void:
		super()
		hp = 12

	func _picture(_sheet: Texture2D, cell: Vector2i, frame: Vector2i, pivot: Vector2, size: float, side := 1.0, lift := 0.0, tint := Color.WHITE, turn := 0.0) -> void:
		super._picture(FROST, cell, frame, pivot, size, side, lift, tint, turn)

	func busy() -> bool:
		return state in ["tell", "slide"]

	func touch(hero: Node2D, _damage: int) -> void:
		super.touch(hero, 4)

	func _act(hero: Node2D, dt: float) -> void:
		var was := state
		super._act(hero, dt)
		if was == "slide" and state == "rest":
			if again:
				again = false
				_enter("tell", 0.6)
			else:
				again = true


## Slams twice.
class Kiln extends "res://scripts/kilnback.gd":
	var again := true
	var home := Vector2.ZERO

	func _picture(_sheet: Texture2D, cell: Vector2i, frame: Vector2i, pivot: Vector2, size: float, side := 1.0, lift := 0.0, tint := Color.WHITE, turn := 0.0) -> void:
		super._picture(KILN, cell, frame, pivot, size, side, lift, tint, turn)

	func busy() -> bool:
		return state == "windup"

	func touch(hero: Node2D, _damage: int) -> void:
		super.touch(hero, 2)

	func _act(hero: Node2D, dt: float) -> void:
		var was := state
		super._act(hero, dt)
		if was == "windup" and state == "rest":
			if again:
				again = false
				_enter("windup", 0.6)
			else:
				again = true

	func _slam(hero: Node2D) -> void:
		arena.sfx.play("slam")
		arena.shake = maxf(arena.shake, 5.0)
		arena.add_fx("slam", position, {"size": RING})
		if hero.z < T.DODGE_HEIGHT and hero.fall_t <= 0.0 and position.distance_to(hero.position) < RING:
			hero.hurt(4, position.direction_to(hero.position) * 90.0)


## Lunges twice before it opens.
class Shell extends "res://scripts/sentinel.gd":
	var again := true

	func show_art(_what: String, frame: int, at := Vector2.ZERO, way := 1.0, tint := Color.WHITE, turn := 0.0, size := Vector2.ONE) -> void:
		super.show_art("cobalt-shell-sentinel", frame, at, way, tint, turn, size)

	func fallen_look() -> Array:
		var look := super.fallen_look()
		look[0] = "cobalt-shell-sentinel"
		return look

	func strike(hero: Node2D, at: Vector2, reach: float, _damage: int, push: Vector2) -> bool:
		return super.strike(hero, at, reach, 4, push)

	func _act(hero: Node2D, dt: float) -> void:
		var was := state
		super._act(hero, dt)
		if was == "lunge" and state == "open":
			if again:
				again = false
				_enter("draw", 0.5)
			else:
				again = true


## Its shield comes up again after each hit.
class Choir extends "res://scripts/choir_sentry.gd":
	func _init() -> void:
		super()
		set_up(false)
		hp = 12
		full = 12

	func _ready() -> void:
		modulate = COBALT

	func damage() -> int:
		return 4

	func take_hit(amount: int, push: Vector2, freeze := 0.0) -> void:
		var before := hp
		super.take_hit(amount, push, freeze)
		if hp < before and hp > 0 and state in ["open", "rest"]:
			_enter("guard", 0.5)
			dir = position.direction_to(arena.lead().position)
