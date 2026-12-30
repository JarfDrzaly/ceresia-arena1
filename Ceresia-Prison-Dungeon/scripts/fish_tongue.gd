extends "res://scripts/water_foe.gd"
## The Shard-Changed Fish's tongue, lying on a platform. The only part of it that can be hurt.

var fish: Node2D
var out := 0.0                   # 0 to 1


func _init() -> void:
	no_hook = true


func tick(dt: float) -> void:
	flash_t = maxf(0.0, flash_t - dt)
	life_t += dt
	out = minf(1.0, out + dt * 6.0)
	queue_redraw()


func take_hit(amount: int, _push: Vector2, _freeze := 0.0) -> void:
	if fish.hp <= 0:
		return
	flash_t = 0.12
	fish.struck(amount)
	arena.damage_log.append(amount)
	arena.hitstop = 0.05 if amount < 4 else 0.1
	arena.shake = maxf(arena.shake, 1.0 + amount * 0.6)
	arena.sfx.play("hit")
	arena.add_fx("spark", position + Vector2(0, -6))
	if arena.show_damage:
		arena.add_fx("popup", position + Vector2(0, -18), {"text": str(amount)})


const MOUTH := Vector2(24, 2)     # where it starts, from the middle of the fish
const LONG := 65.0               # how long it is drawn


func _draw() -> void:
	var way: float = fish.side
	var root: Vector2 = fish.position - position + Vector2(MOUTH.x * way, MOUTH.y)
	var i := mini(int(out * 3.0), 2) if out < 1.0 else 3 + int(life_t * 4.0) % 2
	show_art("fish-tongue", 6 if flash_t > 0.0 else i, root, way, Color.WHITE, 0.0, Vector2((11.0 - root.x * way) / LONG, 1.1))