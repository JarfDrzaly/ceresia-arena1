extends "res://scripts/fire_tools.gd"
## The Latchline in the Water Dungeon. It snaps around the ball of a pole that isn't under water, an
## eye of the Shard-Changed Fish, Kelsira from behind, and enemies, which it stuns. Nothing on the way
## stops it: water spouts and lightning neither knock the chain aside nor hurt.

const REACH := 204.0             # from the edge to a pole on the far side, and a step to spare
const STOP_SHORT := 10.0              # they stop this far before the pole
const ASIDE_HER := 27.0          # and Kelsira this far
const ASIDE := 14.0              # a ring this far beside the throw is still caught

var hook_i := 0                  # which eye


## Only in here. The other dungeons keep what they had.
func take_latchline(on: bool) -> void:
	if on:
		plus = [0, 0, 0, 0]
		hold_item(1)
	elif arena.level.bombs_taken:
		take_bombs()
	else:
		selected = Vector2i(-1, 0)


func activate() -> void:
	if not arena.has_line():
		super.activate()
		return
	if arena.lead().swimming:
		arena.sfx.play("deny")
		report("The Latchline doesn't work in the water.")
		return
	if cooldown > 0.0 or hooking():
		return
	cooldown = 0.22
	start_hook(arena.lead(), arena.lead().facing.normalized(), false)


func start_hook(hero: Node2D, dir: Vector2, plus_one: bool) -> void:
	if not arena.has_line():
		super.start_hook(hero, dir, plus_one)
		return
	if hooking() or hero.z > 0.0:
		return
	hook_hero = hero
	hero.vel = Vector2.ZERO
	hook_plus = false
	hook_start = hero.position
	hook_from = hook_start
	hook_tip = hook_start
	hook_kind = ""
	hook_enemy = null
	var reach := hook_clear(hook_start, dir, line_reach())
	hook_end = hook_start + dir * reach
	var list := []
	for at in arena.level.open_rings(arena.screen.id):
		if _over_a_gap(hook_start, at):   # never the pole they stand by
			list.append([at, "ring", null, line_aside()])
	if arena.kelsira and not arena.kelsira.away():
		list.append([arena.kelsira.position, "kelsira", null, maxf(ASIDE_HER, line_aside())])
	for s in arena.slimes:
		if not ("no_hook" in s and s.no_hook):
			list.append([s.position, "enemy", s, ASIDE])
	for i in 2 if arena.fish and arena.fish.eyes_open() else 0:
		list.append([arena.fish.eye_spot(i), "eye", i, ASIDE])
	var best := reach + 1.0
	for one in list:
		var to: Vector2 = one[0] - hook_start
		var along := to.dot(dir)
		if along <= (3.0 if one[1] == "kelsira" else 12.0) or along >= best or absf(to.cross(dir)) > one[3]:
			continue
		best = along
		hook_end = one[0]
		hook_kind = one[1]
		if one[1] == "enemy":
			hook_enemy = one[2]
		elif one[1] == "eye":
			hook_i = one[2]
	hook_phase = "fire"
	arena.sfx.play("swing")
	report("Latchline out…")
	if hook_kind == "" and arena.level.sunken_rings(arena.screen.id).any(func(at):
		var to: Vector2 = at - hook_start
		return to.dot(dir) > 12.0 and to.dot(dir) <= reach + 12.0 and absf(to.cross(dir)) <= ASIDE):
		report("That pole is under the water.")


## How far it goes, and how far beside the throw a pole is still caught.
func line_reach() -> float:
	return REACH


func line_aside() -> float:
	return ASIDE


func step_hook(dt: float) -> void:
	if not arena.has_line() or not hooking():
		super.step_hook(dt)
		return
	if hook_phase == "fire":
		if hook_kind == "eye":
			if not arena.fish or not arena.fish.eyes_open():
				_let_slip("Too late, it closed its eyes.")
				return
			hook_end = arena.fish.eye_spot(hook_i)
			hook_tip = hook_tip.move_toward(hook_end, hook_speed(HOOK_CAST_SPEED, hook_tip) * dt)
			if hook_tip.distance_to(hook_end) < 1.0:
				arena.fish.eye_caught()
				_let_slip("Right in the eye! Strike the tongue.")
			return
		if hook_kind == "kelsira":
			var her: Node2D = arena.kelsira
			if not her or her.away() or her.position.distance_to(hook_end) > 60.0:
				_let_slip("She is gone from there.")
				return
			hook_end = her.position
			hook_tip = hook_tip.move_toward(hook_end, hook_speed(HOOK_CAST_SPEED, hook_tip) * dt)
			if hook_tip.distance_to(hook_end) < 1.0:
				if her.caught(hook_start.direction_to(hook_end), hook_hero):
					_let_slip("Got her! Strike while she is dazed.")
				elif her.busy() and her.state != "shove":
					arena.sfx.play("deny")
					_let_slip("She is too fast! Wait until she looks around.")
				elif her.state in ["stun", "reeled"]:
					_let_slip("She is dazed already. Strike!")
				else:
					her.take_hit(0, hook_start.direction_to(hook_end) * 2.0)
					_let_slip("Her shield turns the chain aside. Get behind her!")
			return
		if hook_kind == "ring":
			hook_tip = hook_tip.move_toward(hook_end, hook_speed(HOOK_CAST_SPEED, hook_tip) * dt)
			if hook_tip.distance_to(hook_end) < 1.0:
				hook_phase = "reel"
				hook_end -= hook_start.direction_to(hook_end) * STOP_SHORT
				for n in arena.water_things:
					if n.kind == "pole" and n.pole[1].distance_to(hook_tip) < 1.0:
						n.snap_t = 0.6
						n.held = true
				arena.sfx.play("knock")
				arena.sfx.play("tick")
				arena.add_fx("spark", hook_tip + Vector2(0, -28))
				report("It snaps onto the pole!")
			return
		if hook_kind == "" and hook_tip.distance_to(hook_end) < 1.0:
			_let_slip(notice if notice.contains("under the water") else "Nothing to latch onto there.")
			return
	super.step_hook(dt)


## Toward the ball of the pole that it is going to catch.
func hook_lift() -> float:
	if hook_kind != "ring" or not arena.has_line():
		return 0.0
	return 21.0 if hook_phase == "reel" else 21.0 * clampf(1.0 - hook_tip.distance_to(hook_end) / 90.0, 0.0, 1.0)


## At a pole, the pole's own picture shows the clasp.
func hook_shows() -> bool:
	return not arena.has_line() or hook_kind != "ring" or hook_phase != "reel"


## Whether something other than the ground they stand on lies between here and there.
func _over_a_gap(from: Vector2, to: Vector2) -> bool:
	var ground: String = arena.level.at(from)
	for i in range(1, int(from.distance_to(to) / 6.0)):
		var c: String = arena.level.at(from.move_toward(to, i * 6.0))
		if c != ground and c != "/":
			return true
	return false


func _let_slip(words: String) -> void:
	hook_phase = "return"
	hook_from = hook_tip
	report(words)


## In the Deep Basin its name would cover a platform.
func draw_slot(h: Control, at: Vector2) -> void:
	if not arena.has_line() or not arena.screen.id in [arena.level.BASIN, "LIGHT8", "WINDOM8", "DARK8", "LAB9", "LAB10", "LAB12"]:
		super.draw_slot(h, at)
		return
	h._panel(Rect2(at - Vector2(12, 12), Vector2(24, 24)), COLORS[selected.x])
	h.draw_texture_rect(ICONS[selected.x], Rect2(at - Vector2(32, 32) / 3.0, Vector2(64, 64) / 3.0), false)
	if arena.lead().swimming:
		h.draw_rect(Rect2(at - Vector2(12, 12), Vector2(24, 24)), Color(0, 0, 0, 0.55))


func status() -> String:
	if not arena.has_line() or notice_t > 0.0:
		return super.status()
	if arena.lead().swimming:
		return "Hold a direction and tap A / Space to swim."
	return "R / RT: Latchline, toward a pole with a ball"
