extends "res://scripts/dark_tools.gd"
## In the labyrinth they carry everything: Latchline, Springheels, Mothlight Lantern and bombs.
## LT / F turns through them. The lantern goes away while another tool is out.

const BOMBS := 0
const ORDER := [LATCH, HEELS, LANTERN, BOMBS]


func take_lab_tools(on: bool) -> void:
	if on:
		plus = [0, 0, 0, 0]
		bombs = maxi(bombs, 0)
		hold_item(LATCH)
	else:
		take_latchline(false)


func radius() -> float:
	return F.n("lantern_reach") * arena.level.tile if arena.in_lab else super.radius()


func center() -> Vector2:
	return arena.lead().position if arena.in_lab else super.center()


func cycle() -> void:
	if not arena.in_lab:
		super.cycle()
		return
	if running() or hooking():
		return
	hold_item(ORDER[(ORDER.find(selected.x) + 1) % ORDER.size()])
	report(NAMES[selected.x])
	arena.sfx.play("tick")
	if selected.x == LANTERN and not arena.lead().swimming:
		lantern = true


func activate() -> void:
	if not arena.in_lab:
		super.activate()
		return
	var hero: Node2D = arena.lead()
	if hero.swimming:
		arena.sfx.play("deny")
		report("Not while swimming.")
		return
	if selected.x == LATCH:
		super.activate()
		return
	if cooldown > 0.0 or running():
		return
	match selected.x:
		LANTERN:
			cooldown = 0.15
			lantern = not lantern
			arena.sfx.play("tick")
			report("The lantern is up." if lantern else "The lantern is down.")
		HEELS:
			cooldown = 0.22
			start_run(hero, hero.facing.normalized())
		BOMBS:
			var before := bombs
			cooldown = 0.22
			use_bomb(hero, hero.facing.normalized(), false)
			if bombs < before:
				bomb_left = F.n("bomb_fuse")
				hero.plant_t = HeroSprites.PLANT_TIME
				arena.sfx.play("tick")


func step_run(hero: Node2D, dt: float) -> bool:
	if arena.in_lab and running() and run_wind <= 0.0:
		run_far += run_speed * dt
		if ramming() and _ram(hero, dt):
			return true
	return super.step_run(hero, dt)


func draw_effects() -> void:
	if not arena.in_lab:
		super.draw_effects()
		return
	var on := lantern
	lantern = false
	super.draw_effects()
	lantern = on


func draw_slot(h: Control, at: Vector2) -> void:
	super.draw_slot(h, at)
	if not arena.in_lab:
		return
	if selected.x == LANTERN and lantern:
		h.draw_rect(Rect2(at - Vector2(12, 12), Vector2(24, 24)), Color(1, 0.85, 0.45, 0.9), false, 1.5)
	h._label(at + Vector2(16, 8), "LT / F", 7)


func status() -> String:
	if not arena.in_lab or notice_t > 0.0:
		return super.status()
	match selected.x:
		LANTERN: return "R / RT: lower the lantern" if lantern else "R / RT: raise the lantern"
		HEELS: return "Hold R / RT to run. A / Space jumps."
		BOMBS: return "R / RT: Popstone Bombs  %d/%d" % [bombs, capacity()]
	return "R / RT: Latchline"
