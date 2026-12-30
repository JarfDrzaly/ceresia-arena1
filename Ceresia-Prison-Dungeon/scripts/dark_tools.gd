extends "res://scripts/nature_tools.gd"
## In the Dark Dungeon they carry the Latchline and the Springheels, and the Mothlight Lantern
## once it is found. LT / F turns through them. Taking out another tool puts the lantern away.

const LANTERN := 3


func take_dark_tools(on: bool) -> void:
	if on:
		plus = [0, 0, 0, 0]
		hold_item(LANTERN if arena.level.lantern_taken else LATCH)
	else:
		take_latchline(false)


## The light is around whoever leads, on the ground.
func radius() -> float:
	return F.n("lantern_reach") * arena.level.tile if arena.in_dark else super.radius()


func center() -> Vector2:
	return arena.lead().position if arena.in_dark else super.center()


## Where the lantern shines from, or INF while it is down.
func light_from() -> Vector2:
	var h: Node2D = arena.lead()
	return h.position if lantern and selected.x == LANTERN and h.down_t <= 0.0 and h.fall_t <= 0.0 else Vector2.INF


func cycle() -> void:
	if not arena.in_dark:
		super.cycle()
		return
	if running() or hooking():
		return
	var order := [LANTERN, LATCH, HEELS] if arena.level.lantern_taken else [LATCH, HEELS]
	hold_item(order[(order.find(selected.x) + 1) % order.size()])
	report(NAMES[selected.x])
	arena.sfx.play("tick")
	if selected.x == LANTERN and not arena.lead().swimming:
		lantern = true   # it is taken out to shine


func activate() -> void:
	if not arena.in_dark:
		super.activate()
		return
	if selected.x == LANTERN:
		if arena.lead().swimming:
			arena.sfx.play("deny")
			report("The water puts the lantern out.")
			return
		if cooldown > 0.0:
			return
		cooldown = 0.15
		lantern = not lantern
		arena.sfx.play("tick")
		report("The lantern is up." if lantern else "The lantern is down.")
		return
	if selected.x != HEELS:
		super.activate()
		return
	if arena.lead().swimming:
		arena.sfx.play("deny")
		return
	if cooldown > 0.0 or running():
		return
	cooldown = 0.22
	start_run(arena.lead(), arena.lead().facing.normalized())


func step_hook(dt: float) -> void:
	super.step_hook(dt)
	if arena.in_dark and hook_phase == "return" and notice in ["Nothing to latch onto there.", "No latch. Face a stone ring or enemy."]:
		for r in arena.level.rings_here.get(arena.screen.id, []):
			var to: Vector2 = r[1] - hook_start
			if not arena.level.lamp_light(r[1]) and to.dot(hook_start.direction_to(hook_tip)) > 12.0 and absf(to.cross(hook_start.direction_to(hook_tip))) < 20.0 and to.length() < REACH + 12.0:
				report("That pole is dark. It only catches in a mothlamp's light.")


## Its light is drawn by the level, under everyone's feet.
func draw_effects() -> void:
	if not arena.in_dark:
		super.draw_effects()
		return
	var on := lantern
	lantern = false
	super.draw_effects()
	lantern = on


func draw_slot(h: Control, at: Vector2) -> void:
	super.draw_slot(h, at)
	if not arena.in_dark:
		return
	if selected.x == LANTERN and lantern:
		h.draw_rect(Rect2(at - Vector2(12, 12), Vector2(24, 24)), Color(1, 0.85, 0.45, 0.9), false, 1.5)
	if not arena.screen.id == arena.level.NAVE:
		h._label(at + Vector2(16, 8), "LT / F", 7)


func status() -> String:
	if not arena.in_dark or notice_t > 0.0:
		return super.status()
	match selected.x:
		LANTERN: return "R / RT: lower the lantern" if lantern else "R / RT: raise the lantern"
		HEELS: return "Hold R / RT to run. A / Space jumps."
	return "R / RT: Latchline, toward a pole that a mothlamp lights"
