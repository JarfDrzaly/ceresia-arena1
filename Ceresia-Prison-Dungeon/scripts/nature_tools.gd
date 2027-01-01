extends "res://scripts/windom_tools.gd"
## In the Nature Dungeon they carry the Latchline and the Springheels too. LT / F switches.


func take_nature_tools(on: bool) -> void:
	if on:
		plus = [0, 0, 0, 0]
		hold_item(HEELS)
	else:
		take_latchline(false)


func cycle() -> void:
	if not arena.in_stone:
		super.cycle()
		return
	if running() or hooking():
		return
	hold_item(LATCH if selected.x == HEELS else HEELS)
	report(NAMES[selected.x])
	arena.sfx.play("tick")


func activate() -> void:
	if not arena.in_stone or selected.x != HEELS:
		super.activate()
		return
	if cooldown > 0.0 or running():
		return
	cooldown = 0.22
	start_run(arena.lead(), arena.lead().facing.normalized())


func draw_slot(h: Control, at: Vector2) -> void:
	super.draw_slot(h, at)
	if arena.in_stone:
		h._label(at + Vector2(16, 8), "LT / F", 7)


func status() -> String:
	if not arena.in_stone or notice_t > 0.0:
		return super.status()
	return "Hold R / RT to run. A / Space jumps." if selected.x == HEELS else "R / RT: Latchline"
