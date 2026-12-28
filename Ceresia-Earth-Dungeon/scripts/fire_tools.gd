extends "res://scripts/flower_tools.gd"
## The Popstone Bombs, once they are found. The other tools come from later dungeons.
## These are the bombs of the earlier builds before Tilly's upgrade: set down, not thrown.

const Pictures = preload("res://scripts/pictures.gd")


func reset() -> void:
	super.reset()
	if arena.level.bombs_taken:
		take_bombs()


func take_bombs() -> void:
	plus = [0, 0, 0, 0]
	hold_item(0)
	bombs = capacity()


## Its fuse gets shorter as it burns.
func draw_bomb(at: Vector2) -> void:
	var left := bomb_left / F.n("bomb_fuse")
	Pictures.draw(self, "placed-bomb", at + Vector2(0, 7), clampi(int((1.0 - left) * 3.0), 0, 2), Color(2.0, 1.1, 0.9) if bomb_left < 0.6 and int(age * 14) % 2 == 0 else Color.WHITE)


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
		report("No bombs left. Break a pot or a bush to find one.")
		return
	var had := bombs
	super.use_bomb(hero, dir, plus_one)
	if bombs < had and _over_a_drop(bomb_pos):
		# Set down at an edge, it stays on the ground.
		var spot: Vector2 = arena.foothold(hero.position)
		bomb_pos = spot if _over_a_drop(hero.position) and spot != Vector2.INF else hero.position


func _over_a_drop(p: Vector2) -> bool:
	return arena.level.is_pit(p) and arena.level.deck_at(p) == null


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


## They never come back by themselves. Pots and bushes hold them.
func refill_time() -> float:
	return INF


func blast_reach() -> float:
	return F.n("bomb_reach")


func blast_damage() -> int:
	return int(F.n("bomb_damage"))


func status() -> String:
	if notice_t > 0.0 or not has_bombs():
		return super.status()
	return "R / RT: Popstone Bombs  %d/%d" % [bombs, capacity()]
