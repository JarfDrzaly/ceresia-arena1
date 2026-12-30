extends "res://scripts/nunes.gd"
## What Nunes left in the Shadow Hall: four figures, and only one of them has a shadow.
## Three hits on that one clear the room. Hitting another only makes it vanish. It teaches
## the trick of the real fight. They circle and throw icicles, and never dash.

const HITS := 3
const SPOTS: Array[Vector2] = [Vector2(7, 5), Vector2(17, 5), Vector2(7, 8), Vector2(17, 8)]


func _ready() -> void:
	if real:
		return
	full = HITS
	hp = HITS
	middle = position
	_enter("appear", 1.0)


func copy_count() -> int:
	return 3


func homes() -> Array[Vector2]:
	return SPOTS


## Always five places in the ring for the four of them, so it has a gap.
func half_gone() -> bool:
	return true


func _pause() -> float:
	return F.n("shade_wait")


func _begin_attack(_hero: Node2D) -> void:
	arena.sfx.play("knock")
	_enter("tell_throw", F.n("nunes_warn"))


func take_hit(_damage: int, _push: Vector2, _freeze := 0.0) -> void:
	if real:
		real._burst(self)
		return
	if state in ["appear", "flee", "split"] or hp <= 0:
		return
	hp -= 1
	flash_t = 0.12
	drop_copies()
	arena.hitstop = 0.05
	arena.shake = maxf(arena.shake, 2.0)
	arena.sfx.play("crack")
	arena.add_fx("spark", position + Vector2(0, -14))
	if hp <= 0:
		arena.slime_beaten(self)
		return
	arena.tool_display.report("That was the one! %d more." % hp if hp > 1 else "That was the one! Once more.")
	going = _far_home(arena.lead())
	_enter("flee", FLEE)
