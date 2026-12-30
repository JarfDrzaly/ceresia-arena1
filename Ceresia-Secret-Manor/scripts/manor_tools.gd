extends "res://scripts/dark_tools.gd"
## In the secret manor they carry everything: Popstone Bombs, the Latchline, the Springheels
## and the Mothlight Lantern. LT / F turns through them.

const BOMBS := 0


func take_manor_tools(on: bool) -> void:
	if on:
		plus = [0, 0, 0, 0]
		hold_item(HEELS)
		bombs = capacity()
	else:
		take_latchline(false)


func radius() -> float:
	return F.n("lantern_reach") * arena.level.tile if arena.in_manor else super.radius()


func center() -> Vector2:
	return arena.lead().position if arena.in_manor else super.center()


func cycle() -> void:
	if not arena.in_manor:
		super.cycle()
		return
	if running() or hooking():
		return
	var order := [HEELS, LATCH, BOMBS, LANTERN]
	hold_item(order[(order.find(selected.x) + 1) % order.size()])
	report(NAMES[selected.x])
	arena.sfx.play("tick")
	if selected.x == LANTERN and not arena.lead().swimming:
		lantern = true


func activate() -> void:
	if not arena.in_manor:
		super.activate()
		return
	if selected.x == LATCH:
		super.activate()
		return
	if arena.lead().swimming:
		arena.sfx.play("deny")
		report("Tools don't work in the water.")
		return
	if cooldown > 0.0:
		return
	match selected.x:
		HEELS:
			if not running():
				cooldown = 0.22
				start_run(arena.lead(), arena.lead().facing.normalized())
		LANTERN:
			cooldown = 0.15
			lantern = not lantern
			arena.sfx.play("tick")
			report("The lantern is up." if lantern else "The lantern is down.")
		BOMBS:
			var before := bombs
			cooldown = 0.22
			use_bomb(arena.lead(), arena.lead().facing.normalized(), false)
			if bombs < before:
				bomb_left = F.n("bomb_fuse")
				arena.lead().plant_t = HeroSprites.PLANT_TIME
				arena.sfx.play("tick")


## As in the Light Dungeon, and on the Tide Painting's water a run can be steered.
func step_run(hero: Node2D, dt: float) -> bool:
	if arena.in_manor and running() and run_wind <= 0.0:
		run_far += run_speed * dt
		if ramming() and _ram(hero, dt):
			return true
		if arena.screen.id == arena.level.TIDE_P and Input.is_action_pressed("use_tool"):
			steer_run(dt)
	return super.step_run(hero, dt)



func draw_effects() -> void:
	if not arena.in_manor:
		super.draw_effects()
		return
	var on := lantern
	lantern = false
	super.draw_effects()
	lantern = on


func draw_slot(h: Control, at: Vector2) -> void:
	super.draw_slot(h, at)
	if not arena.in_manor:
		return
	if selected.x == LANTERN and lantern:
		h.draw_rect(Rect2(at - Vector2(12, 12), Vector2(24, 24)), Color(1, 0.85, 0.45, 0.9), false, 1.5)
	if arena.screen.id != arena.level.ROOF and selected.x != BOMBS:
		h._label(at + Vector2(16, 8), "LT / F", 7)


func status() -> String:
	if not arena.in_manor or notice_t > 0.0:
		return super.status()
	match selected.x:
		BOMBS: return "R / RT: Popstone Bombs  %d/%d" % [bombs, capacity()]
		LANTERN: return "R / RT: lower the lantern" if lantern else "R / RT: raise the lantern"
		HEELS: return "Hold R / RT to run. A / Space jumps. Run into cracked gold to break it."
	return "R / RT: Latchline, toward a pole with a ball"
