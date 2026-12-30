extends "res://scripts/water_tools.gd"
## In the Light Dungeon they carry the Latchline, and the Springheels once those are found.
## LT / F switches between the two. A run with a few steps behind it is a ram: it breaks
## gates, rings the bell, knocks shields aside and goes on.

const FAST := 150.0
const LATCH := 1
const HEELS := 2

var run_far := 0.0               # how far this run has come
var rammed := []                 # what it hit already


func take_light_tools(on: bool) -> void:
	if on:
		plus = [0, 0, 0, 0]
		hold_item(HEELS if arena.level.heels_taken else LATCH)
	else:
		take_latchline(false)


func cycle() -> void:
	if not arena.in_sun:
		super.cycle()
		return
	if running() or hooking():
		return
	if not arena.level.heels_taken:
		return
	hold_item(LATCH if selected.x == HEELS else HEELS)
	report(NAMES[selected.x])
	arena.sfx.play("tick")


func activate() -> void:
	if not arena.in_sun or selected.x != HEELS:
		super.activate()
		return
	if arena.lead().swimming:
		arena.sfx.play("deny")
		return
	if cooldown > 0.0 or running():
		return
	cooldown = 0.22
	start_run(arena.lead(), arena.lead().facing.normalized())


func start_run(hero: Node2D, dir: Vector2) -> void:
	super.start_run(hero, dir)
	run_far = 0.0
	rammed.clear()


## Fast enough, and with enough steps behind it, to break something.
func ramming() -> bool:
	return running() and run_wind <= 0.0 and run_speed > FAST and run_far >= F.n("ram_run") * arena.level.tile


func step_run(hero: Node2D, dt: float) -> bool:
	if arena.in_sun and running() and run_wind <= 0.0:
		run_far += run_speed * dt
		if ramming() and _ram(hero, dt):
			return true
	return super.step_run(hero, dt)


## True if what they hit stopped the run.
func _ram(hero: Node2D, dt: float) -> bool:
	if hero.z < 14.0:
		for s in arena.slimes.duplicate():
			if rammed.has(s) or not s.has_method("rammed"):
				continue
			var to: Vector2 = s.position - hero.position
			if to.length() > s.ram_reach() + 9.0 or to.dot(run_dir) < -4.0:
				continue
			rammed.append(s)
			if s.rammed(run_dir):
				bounce(hero)
				return true
	if hero.z > 0.0:
		return false
	var cell: Vector2i = arena.level.ram_ahead(hero.position, run_dir, 9.0 + run_speed * dt)
	if cell.x < 0:
		return false
	if cell == arena.level.bell_cell:
		arena.ring_the_bell()
		bounce(hero)
		return true
	# Through it, in the middle.
	var mid: Vector2 = arena.level.middle(cell)
	var aside: Vector2 = (mid - hero.position) - run_dir * (mid - hero.position).dot(run_dir)
	if aside.length() > 3.0:
		hero.position += aside.normalized() * (aside.length() - 3.0)
	arena.gate_broken(cell)
	return false


func bounce(hero: Node2D) -> void:
	stop_run(hero)
	hero.vel = -run_dir * RUN_BONK
	hero.hurt_t = 0.2
	arena.shake = maxf(arena.shake, 3.0)
	arena.sfx.play("hit")


func draw_slot(h: Control, at: Vector2) -> void:
	super.draw_slot(h, at)
	if arena.in_sun and arena.level.heels_taken:
		h._label(at + Vector2(16, 8), "LT / F", 7)


func status() -> String:
	if not arena.in_sun or notice_t > 0.0:
		return super.status()
	if selected.x == HEELS:
		return "Hold R / RT to run. A / Space jumps. Run into cracked gold to break it."
	return "R / RT: Latchline"
