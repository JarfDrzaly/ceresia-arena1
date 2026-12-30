extends "res://scripts/light_tools.gd"
## In the Windom Dungeon they carry the Latchline and the Springheels. LT / F switches.
## The Latchline also pulls them to the Thunder Ram when it is worn out.


const FORGE_LINE := 304.0        # from the far edge of a 5x5 platform to the next pole


func _in_forge() -> bool:
	return arena.in_storm and arena.screen.id == arena.level.FORGE_W


func line_reach() -> float:
	return FORGE_LINE if _in_forge() else super.line_reach()


## From anywhere on a big platform a throw toward the next one lands.
func line_aside() -> float:
	return arena.level.HALF if _in_forge() else super.line_aside()


func take_windom_tools(on: bool) -> void:
	if on:
		plus = [0, 0, 0, 0]
		hold_item(LATCH)
	else:
		take_latchline(false)


func cycle() -> void:
	if not arena.in_storm:
		super.cycle()
		return
	if running() or hooking():
		return
	hold_item(LATCH if selected.x == HEELS else HEELS)
	report(NAMES[selected.x])
	arena.sfx.play("tick")


func activate() -> void:
	if not arena.in_storm:
		super.activate()
		return
	if arena.carried:
		arena.sfx.play("deny")
		report("Hands full. X puts it down.")
		return
	if selected.x != HEELS:
		super.activate()
		return
	if cooldown > 0.0 or running():
		return
	cooldown = 0.22
	start_run(arena.lead(), arena.lead().facing.normalized())


func start_hook(hero: Node2D, dir: Vector2, plus_one: bool) -> void:
	super.start_hook(hero, dir, plus_one)
	_her_first(dir)
	var it: Node2D = arena.ram
	if not it or hook_phase != "fire" or it.high > 0.0:
		return
	var to: Vector2 = it.position - hook_start
	if to.dot(dir) > 20.0 and to.dot(dir) <= hook_start.distance_to(hook_end) + arena.level.HALF and absf(to.cross(dir)) < arena.level.HALF + 4.0:
		hook_end = it.position
		hook_kind = "ram"


## Never the pole that Kelsira stands beside, that would drop them right into her. The chain goes for her.
func _her_first(dir: Vector2) -> void:
	var her: Node2D = arena.kelsira
	var l: Node2D = arena.level
	if not _in_forge() or not her or her.away() or hook_phase != "fire" or hook_kind != "ring":
		return
	if l.platform_by(her.position) == l.platform_by(hook_end) and l.platform_by(her.position) != l.platform_by(hook_start):
		hook_end = her.position
		hook_kind = "kelsira"


func step_hook(dt: float) -> void:
	if hook_kind != "ram" or hook_phase != "fire":
		super.step_hook(dt)
		return
	var it: Node2D = arena.ram
	if not it or it.high > 0.0 or it.position.distance_to(hook_end) > 60.0:
		_let_slip("The ram is gone from there.")
		return
	hook_end = it.position
	hook_tip = hook_tip.move_toward(hook_end, hook_speed(HOOK_CAST_SPEED, hook_tip) * dt)
	if hook_tip.distance_to(hook_end) > 14.0:
		return
	var way := hook_start.direction_to(hook_end)
	if not it.open():
		arena.sfx.play("deny")
		arena.add_fx("spark", hook_tip + Vector2(0, -16))
		_let_slip("Kelsira bats the chain away. Wait until the ram is worn out!")
		return
	# On its platform, right beside it.
	var mid: Vector2 = arena.level.platform_w(arena.level.platform_by(it.position))
	hook_end = (it.position - way * 27.0).clamp(mid - Vector2.ONE * (arena.level.HALF - 6.0), mid + Vector2.ONE * (arena.level.HALF - 6.0))
	it.caught()
	hook_phase = "reel"
	hook_from = hook_hero.position
	arena.sfx.play("knock")
	arena.add_fx("spark", hook_tip + Vector2(0, -20))
	report("Hooked a horn! Now hit it!")


func _let_slip(words: String) -> void:
	if arena.in_storm:
		words = {"Her shield turns the chain aside. Get behind her!": "Her shield turns the chain aside. Wait until she throws it!",
			"She is too fast! Wait until she looks around.": "Her shield turns the chain aside. Wait until she throws it!"}.get(words, words)
	super._let_slip(words)


func draw_slot(h: Control, at: Vector2) -> void:
	super.draw_slot(h, at)
	if arena.in_storm:
		h._label(at + Vector2(16, 8), "LT / F", 7)


func status() -> String:
	if not arena.in_storm or notice_t > 0.0:
		return super.status()
	return "Hold R / RT to run. A / Space jumps." if selected.x == HEELS else "R / RT: Latchline, toward a pole with a ball"
