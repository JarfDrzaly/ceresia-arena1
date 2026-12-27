extends "res://scripts/flower_tools.gd"
## The Popstone Bombs, once they are found. The other tools come from later dungeons.
## These are the bombs of the earlier builds before Tilly's upgrade: set down, not thrown.

func reset() -> void:
	super.reset()
	if arena.level.bombs_taken:
		take_bombs()


func take_bombs() -> void:
	plus = [0, 0, 0, 0]
	hold_item(0)
	bombs = capacity()
	refill = 0.0


func has_bombs() -> bool:
	return selected.x == 0


func activate() -> void:
	if not has_bombs() or cooldown > 0.0:
		return
	if arena.carried:
		arena.sfx.play("deny")
		report("Hands full. X puts it down.")
		return
	var before := bombs
	cooldown = 0.22
	use_bomb(arena.lead(), arena.lead().facing.normalized(), false)
	if bombs < before:
		bomb_left = F.n("bomb_fuse")
		arena.sfx.play("tick")


func use_bomb(hero: Node2D, dir: Vector2, plus_one: bool) -> void:
	if bomb_left <= 0.0 and bombs <= 0:
		arena.sfx.play("deny")
		report("No bombs left. One comes back in a moment.")
		return
	super.use_bomb(hero, dir, plus_one)


func step_bomb(dt: float, hero: Node2D) -> void:
	var lit := bomb_left > 0.0
	var ticks := int(bomb_left * 3.0)
	super.step_bomb(dt, hero)
	if not lit:
		return
	if bomb_left <= 0.0:
		arena.blast(bomb_pos)
	elif int(bomb_left * 3.0) != ticks:
		arena.sfx.play("tick")


func refill_time() -> float:
	return F.n("bomb_refill")


func blast_reach() -> float:
	return F.n("bomb_reach")


func blast_damage() -> int:
	return int(F.n("bomb_damage"))


func status() -> String:
	if notice_t > 0.0 or not has_bombs():
		return super.status()
	return "R / RT: Popstone Bombs  %d/%d" % [bombs, capacity()]
