extends "res://scripts/ice_checks.gd"
## Plays the Fire Dungeon through the real input actions and checks the results.
## Run with:  godot --headless --fixed-fps 60 --path . -- --fire-selftest
## Add --part=slag to run one part. With --fire-shots instead (and without --headless), it
## saves pictures to user://shots. The other two keep their own: --ice-selftest, --roads-selftest.

func _ready() -> void:
	await frames(5)
	if shots:
		await _take_shots()
		get_tree().quit()
		return
	var parts := {"map": _fire_map, "starts": _fire_starts, "flame": _flame, "lava": _lava, "vents": _fire_vents, "walk": _vent_walk, "far": _too_far,
		"slag": _slag, "throws": _slag_throws, "again": _slag_again, "bombs": _find, "blast": _blasts, "twin": _twin, "cells": _cells, "newt": _newt, "red": _red_newt, "icewall": _ice_wall,
		"kiln": _kiln, "kilnback": _kilnback, "fuses": _fuses, "wrong": _fuses_wrong, "arrow": _arrow_door, "ash": _ash, "skip9": _ash_skips,
		"lizard": _lizard, "attacks": _lizard_attacks, "flip": _flip, "lose": _lose, "win": _win_bombs, "sword": _win_sword}
	var wanted := parts.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			wanted = Array(a.trim_prefix("--part=").split(","))
	for key in wanted:
		await parts[key].call()
		let_go()
	print("Fire Dungeon checks: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


func bombs_ready() -> void:
	arena.level.bombs_taken = true
	arena.tool_display.take_bombs()


## Sets a bomb down here and steps back to there. True when it has gone off.
func bomb(x: float, y: float, face: Vector2, back: Vector2) -> void:
	await until(func(): return arena.tool_display.bombs > 0 and arena.tool_display.bomb_left <= 0.0, 12.0)
	await walk(here(x, y))
	hero().facing = face
	await tap("use_tool")
	await walk(here(back.x, back.y))
	await until(func(): return arena.tool_display.bomb_left <= 0.0, 4.0)
	await frames(3)


func open_walls() -> int:
	return arena.level.cracks.filter(func(c): return c.open).size()


# --- The rooms ---

func _fire_map() -> void:
	F.reset_all()
	arena.reset()
	var l: Node2D = arena.level
	check("The rooms load with no problems", l.problems.is_empty(), l.problems)
	check("Walls, vents, Newts and stones", [l.cracks.size(), l.jets.size(), l.newts.size(), l.stone_homes.size()] == [9, 3, 6, 2], [l.cracks.size(), l.jets.size(), l.newts.size(), l.stone_homes.size()])
	check("Two walls are hidden", l.cracks.filter(func(c): return c.hidden).size() == 2)
	check("Two fuses, a short and a long one", l.fuses.map(func(f): return int(f.length())) == [10, 40], l.fuses.map(func(f): return f.length()))
	l.fuses_done = true
	l.ice_melted = true
	l.kiln_done = true
	l._lay_fire_floor()
	for way in ["8", "①", "②", "③", "④", "⑤", "⑥", "⑦", "⑧", "⑨"]:
		check("Door %s leads somewhere" % way, l.links.has(way))
		for side in l.links.get(way, []):
			for c in l.cracks:
				l.break_wall(c)
			var spot: Array = l.arrival(way, side)
			check("  and arrives on solid floor", l.is_safe(spot[0]) and l.screen_at(spot[0]) != l.screen_at(side), l.at(spot[0]))


func _fire_starts() -> void:
	for want in [[15, "C4"], [16, "FIRE"], [17, "FIRE2"], [18, "FIRE3"], [19, "FIRE4"], [20, "FIRE5"], [21, "FIRE6"], [22, "FIRE7"], [23, "FIRE7"], [24, "FIRE9"], [5, "C2"], [12, "ICE7"]]:
		F.reset_all()
		F.put("start_at", want[0])
		arena.reset()
		await frames(3)
		check("Start over at %d is %s" % want, arena.screen.id == want[1] and arena.level.is_safe(hero().position), arena.screen.id)
		check("  with bombs only from room 5", arena.tool_display.has_bombs() == (want[0] >= 20))
		check("  and the boss door open only for the boss", l_open(want[0]))
	for page in [11, 12]:
		arena.panel.page = page
		check("Tuning page %d fits" % page, arena.panel.rows().size() <= 12, arena.panel.rows().size())


func l_open(from: int) -> bool:
	return arena.level.fuses_done == (from == 23)


func _flame() -> void:
	F.reset_all()
	arena.reset()
	await frames(3)
	check("It starts at the wall of flame, with Angela in front", arena.screen.id == "C4" and hero().who == "angela")
	await tap("spell")
	await frames(60)
	check("Shatter Shot breaks the flame", not arena.level.solid(here(29.5, 3.5)))
	await walk(here(29.5, 2.5))
	await until(func(): return arena.screen.id == "FIRE", 3.0)
	await frames(40)
	check("It leads to Ember Gate, with its own song", arena.screen.id == "FIRE" and arena.song == 7)
	await walk(here(18.3, 5.5))
	await walk(here(19.4, 5.5))
	await until(func(): return arena.screen.id == "FIRE2", 3.0)
	await frames(40)
	check("East is the Vent Walk", arena.screen.id == "FIRE2")
	await on("FIRE", 10.5, 6.2)
	await walk(here(10.5, 7.5))
	await until(func(): return arena.screen.id == "C4", 3.0)
	await frames(40)
	check("Outside, the road's song goes on", arena.screen.id == "C4" and arena.song == 0)


func _lava() -> void:
	var h := await on("FIRE", 5.5, 4.5)
	var hp: int = h.hp
	await walk(here(2.5, 4.5))
	await until(func(): return h.fall_t <= 0.0, 3.0)
	await frames(3)
	check("Lava costs one slot and puts them back", h.hp == hp - 1 and arena.level.is_safe(h.position), h.hp)


func _fire_vents() -> void:
	var l: Node2D = arena.level
	for side in [15.1, 15.9]:
		var h := await on("FIRE2", side, 11.5)
		calm_crows()
		var hp: int = h.hp
		await until(func(): return l.jets[1].state() == "blow", 6.0)
		await frames(40)
		check("Flames cost one slot", h.hp == hp - 1, h.hp)
		check("  and never push anyone into the lava", h.fall_t <= 0.0 and l.is_safe(h.position), h.position / 24.0)
	for y in [6.05, 6.95]:
		var h := await on("FIRE2", 30.5, y)
		calm_crows()
		await until(func(): return l.jets[0].state() == "blow", 6.0)
		await frames(40)
		check("  nor on the ledge to the north", h.fall_t <= 0.0 and l.is_safe(h.position) and h.hp < h.max_hp, h.position / 24.0)
	var h := await on("FIRE2", 14.2, 11.5)
	calm_crows()
	await until(func(): return l.jets[1].state() == "blow", 6.0)
	Input.action_press("move_right")
	await tap("jump")
	await frames(30)
	let_go()
	check("They catch a jump too", h.hp < h.max_hp and h.position.x < here(15.5, 0).x)


## Runs at the edge and jumps this many pixels before it, steering for the goal.
func run_jump(goal: Vector2, early := 6.0) -> bool:
	var h := hero()
	var dir := h.position.direction_to(goal)
	for i in 120:
		if arena.level.is_pit(h.position + dir * early):
			break
		steer_to(goal, 3.0)
		await frames(1)
	return await leap(func(): return goal) and h.position.distance_to(goal) < 40.0


## Each jump with this reaction time, waiting for the vents.
func vent_route(react: float, early := 6.0) -> String:
	var l: Node2D = arena.level
	for step in [["walk", 3.0, 11.5], ["run_jump", 7.8, 11.5], ["run_jump", 12.8, 11.5], ["calm", 1, 0], ["walk", 16.3, 11.5], ["run_jump", 20.4, 11.5], ["run_jump", 27.6, 11.5],
			["walk", 30.5, 11.5], ["run_jump", 30.5, 7.5], ["calm", 0, 0], ["walk", 30.5, 5.9], ["run_jump", 30.5, 2.4], ["walk", 29.5, 1.5]]:
		if step[0] == "calm":
			await until(func(): return l.jets[step[1]].state() != "calm", 6.0)
			await until(func(): return l.jets[step[1]].state() == "calm", 6.0)
			await frames(int(react * 60.0))
		elif step[0] == "run_jump":
			await frames(int(react * 60.0))
			if not await run_jump(here(step[1], step[2]), early):
				return "%s at %s" % [step, hero().position / 24.0 - Vector2(arena.screen.cells.position)]
		elif not await do_step(step, react):
			return "%s at %s" % [step, hero().position / 24.0 - Vector2(arena.screen.cells.position)]
	return "" if hero().hp == hero().max_hp else "hurt"


func _vent_walk() -> void:
	for react in [0.0, 0.1, 0.25]:
		await on("FIRE2", 2, 11.5)
		calm_crows()
		var wrong := await vent_route(react)
		check("The Vent Walk can be crossed, reacting in %.2f s" % react, wrong == "", wrong)
	for early in [1.0, 10.0]:
		await on("FIRE2", 2, 11.5)
		calm_crows()
		var wrong := await vent_route(0.0, early)
		check("  and jumping %d pixels before each edge" % early, wrong == "", wrong)
	await walk(here(29.5, 0.4))
	await until(func(): return arena.screen.id == "FIRE3", 3.0)
	check("  and leads to the Slag Works", arena.screen.id == "FIRE3")
	var done := 0
	for i in 4:
		seed(i)
		await on("FIRE2", 2, 11.5)
		done += int(await vent_route(0.1) in ["", "hurt"])
	check("It can be crossed with the Newt awake", done >= 2, "%d of 4" % done)


## The longest jumps there are must not skip anything.
func _too_far() -> void:
	for s in [["FIRE2", 9.8, 10.2, 13.2, 8.0, 30], ["FIRE2", 23.8, 10.2, 29.3, 7.6, 29], ["FIRE2", 21.2, 10.2, 22.5, 2.8, 22], ["FIRE2", 17.8, 11.5, 27.2, 11.5, 27],
			["FIRE3", 12.2, 4.5, 6.6, 4.5, -7], ["FIRE3", 12.2, 1.5, 6.6, 1.5, -7], ["FIRE3", 6.8, 7.5, 12.4, 7.5, 12]]:
		var made := 0
		for late in range(0, 16):
			var h := await on(s[0], s[1], s[2])
			calm_crows()
			var hp: int = h.hp
			var to := here(s[3], s[4])
			h.run_t = 2.0
			steer_to(to, 2.0)
			for i in 70:
				if i == late:
					Input.action_press("jump")
				if i > late + 4 and h.z <= 0.0 or h.fall_t > 0.0:
					break
				await frames(1)
				steer_to(to, 2.0)
			let_go()
			await frames(8)
			made += int(h.fall_t <= 0.0 and h.hp == hp and h.position.distance_to(to) < 30.0)
		check("No jump in %s from %s to %s" % [s[0], Vector2(s[1], s[2]), Vector2(s[3], s[4])], made == 0, made)


# --- Slag Works ---

func stone_states() -> Array:
	return arena.stones.map(func(s): return s.state)


func _slag() -> void:
	F.reset_all()
	var h := await on("FIRE3", 15.5, 7.5, Vector2.UP)
	var l: Node2D = arena.level
	check("Two stones, and the west door is shut", arena.stones.size() == 2 and l.solid(here(0.5, 4.5)))
	await walk(here(14.4, 6.5))
	await walk(here(14.4, 3.4))
	await walk(here(15.5, 3.62))
	h.facing = Vector2.DOWN
	await press_x()
	await frames(30)
	check("X lifts a stone", arena.carried != null and stone_states().has("held"), [h.position / 24.0 - Vector2(arena.screen.cells.position), stone_states(), h.facing, h.who])
	h.facing = Vector2.LEFT
	await walk(here(12.4, 3.6))
	await walk(here(12.35, 4.5))
	h.facing = Vector2.LEFT
	await press_x()
	await frames(50)
	check("Set down at the edge, it hardens into a slab", l.slabs.size() == 4 and stone_states().has("gone"), l.slabs.keys())
	await walk(here(14.4, 4.5))
	await walk(here(14.4, 5.5))
	await walk(here(14.75, 5.5))
	h.facing = Vector2.RIGHT
	await press_x()
	await frames(30)
	check("The second one is up", arena.carried != null, [h.position / 24.0 - Vector2(arena.screen.cells.position), stone_states(), arena.stones.map(func(s): return s.position / 24.0), h.facing])
	await walk(here(13.5, 6.4))
	await walk(here(11.0, 4.6))
	check("The slab holds them", h.fall_t <= 0.0 and h.position.x < here(12, 0).x and l.is_safe(h.position), h.position / 24.0)
	check("They jump on with the stone", await run_jump(here(5.8, 4.5)) and arena.carried != null, h.position / 24.0)
	await walk(here(4.9, 4.5))
	h.facing = Vector2.LEFT
	await press_x()
	await frames(50)
	check("On the plate it opens the door", l.weight_done and not l.solid(here(0.5, 4.5)))
	await walk(here(4.5, 3.2))
	await walk(here(1.5, 4.5))
	await walk(here(0.4, 4.5))
	await until(func(): return arena.screen.id == "FIRE4", 3.0)
	await frames(40)
	check("West is the Popstone Shrine", arena.screen.id == "FIRE4")
	await walk(here(19.4, 4.5))
	await until(func(): return arena.screen.id == "FIRE3", 3.0)
	await frames(40)
	check("Coming back, the slab and the stone are still there", l.slabs.size() == 4 and l.weight_done and arena.stones[0].position.distance_to(l.weight) < 1.0)


func _slag_throws() -> void:
	var l: Node2D = arena.level
	var wide := 0
	for x in [12.35, 12.8, 13.4, 14.0, 14.8, 15.6]:
		var h := await on("FIRE3", x, 2.5)
		var s: Node2D = arena.stones[0]
		s.position = h.position + Vector2(0, 16)
		h.facing = Vector2.DOWN
		await press_x()
		await frames(25)
		Input.action_press("move_left")
		await frames(2)
		await press_x()
		let_go()
		await frames(50)
		if s.state != "gone":
			continue
		var cols: Array = l.slabs.keys().map(func(c): return c.x - arena.screen.cells.position.x)
		var gap := maxi(cols.min() - 7, 11 - cols.max())
		wide = maxi(wide, gap)
		check("Thrown from %.1f, the slab leaves gaps to jump" % x, gap <= 3 and l.slabs.size() == 4, cols)
	check("Some throws were tried", wide > 0)
	for from in [[11.0, 15.0, 5.8], [8.0, 4.0, 13.2]]:
		for early in [1.0, 6.0, 12.0]:
			await on("FIRE3", 15.5, 7.5)
			l.harden(here(from[0], 4.0))
			hero().position = here(from[1], 4.0)
			arena._rejoin()
			check("A slab at the edge, %.0f, can be run and jumped from %d pixels early" % [from[0], early], await run_jump(here(from[2], 4.0), early), hero().position / 24.0)


func _slag_again() -> void:
	var l: Node2D = arena.level
	var h := await on("FIRE3", 13, 2.5)
	for s in arena.stones:
		s.position = here(9.5, 2.5 + 4.0 * arena.stones.find(s))
		s._land()
	await frames(20)
	check("Both can go into the slag", stone_states() == ["gone", "gone"] and l.slabs.size() == 8, l.slabs.size())
	await frames(60)
	check("  then they come back, and the slabs stay", stone_states() == ["rest", "rest"] and l.slabs.size() == 8)
	await on("FIRE3", 15.5, 7.4)
	arena.stones[0].position = here(9.5, 2.5)
	arena.stones[0]._land()
	await walk(here(15.5, 8.6))
	await until(func(): return arena.screen.id == "FIRE2", 3.0)
	await frames(40)
	check("Leaving without solving it puts the slag back", l.slabs.is_empty())
	h = await on("FIRE3", 4.5, 5.6)
	await walk(here(4.5, 4.5))
	check("A hero is too light for the plate", say().begins_with("The plate sinks") and not l.weight_done, say())
	h = await on("FIRE3", 13, 3.5, Vector2.RIGHT)
	arena.stones[0].position = here(13.7, 3.5)
	await press_x()
	await frames(25)
	check("Lifted", arena.carried != null)
	h.position = here(9.5, 3.5)
	await frames(90)
	check("Falling with a stone sends it home", arena.carried == null and arena.stones[0].state == "rest" and l.slabs.is_empty(), stone_states())


# --- The bombs ---

func _find() -> void:
	F.reset_all()
	var h := await on("FIRE4", 14, 4.5)
	await tap("use_tool")
	check("RT does nothing before they are found", arena.tool_display.bomb_left <= 0.0)
	Input.action_press("move_left")
	await until(func(): return arena.dialogue.active, 6.0)
	let_go()
	check("Finding them shows their picture and words", arena.challenges.picture.visible and arena.jingle_t > 0.0)
	await read_on()
	await until(func(): return not arena.challenges.holds(), 4.0)
	check("Three bombs", arena.level.bombs_taken and arena.tool_display.bombs == 3 and arena.tool_display.selected == Vector2i(0, 0), arena.tool_display.bombs)
	await walk(here(4.4, 4.5))
	hero().facing = Vector2.LEFT
	await tap("attack")
	await frames(15)
	check("A strike on the wall sounds hollow", say() == "It sounds hollow.", say())
	await frames(30)
	await bomb(4.4, 4.5, Vector2.LEFT, Vector2(7, 4.5))
	check("The first wall breaks", open_walls() == 1)
	await walk(here(1.5, 4.5))
	await walk(here(0.4, 4.5))
	await until(func(): return arena.screen.id == "FIRE5", 3.0)
	await frames(40)
	check("  and leads to the Cracked Walls", arena.screen.id == "FIRE5")
	h = await on("FIRE4", 16.6, 6.8)
	h.hp = 1
	await walk(here(17.5, 6.4))
	check("The fountain fills their health", h.hp == h.max_hp, h.hp)


func _blasts() -> void:
	var h := await on("FIRE4", 8, 2.5)
	bombs_ready()
	await tap("use_tool")
	check("One used", arena.tool_display.bombs == 2 and arena.tool_display.bomb_left > 2.0)
	await frames(20)
	await tap("use_tool")
	check("Only one burns at a time", arena.tool_display.bombs == 2)
	await frames(150)
	check("It goes off by itself, and doesn't hurt them", arena.tool_display.bomb_left <= 0.0 and h.hp == h.max_hp)
	check("In the open it breaks nothing", open_walls() == 0)
	await frames(190)
	check("A used one comes back", arena.tool_display.bombs == 3)
	h = await on("FIRE", 4.4, 4.5, Vector2.LEFT)
	bombs_ready()
	h.position = here(4.1, 4.5)
	await tap("use_tool")
	await frames(5)
	check("In lava it is lost", arena.tool_display.bomb_left <= 0.0 or not arena.level.is_pit(arena.tool_display.bomb_pos))


func _twin() -> void:
	var l: Node2D = arena.level
	await on("FIRE", 10.5, 4.4, Vector2.UP)
	bombs_ready()
	await bomb(10.5, 3.5, Vector2.UP, Vector2(10.5, 5.6))
	check("From below, the shortcut opens", open_walls() == 1 and not l.solid(here(10.5, 1.5)))
	await walk(here(10.5, 1.5))
	await walk(here(10.5, 0.4))
	await until(func(): return arena.screen.id == "FIRE4", 3.0)
	await frames(40)
	check("  all the way to the shrine", arena.screen.id == "FIRE4" and l.is_safe(hero().position))
	await on("FIRE4", 10.5, 6.5, Vector2.DOWN)
	bombs_ready()
	await bomb(10.5, 7.5, Vector2.DOWN, Vector2(10.5, 5.5))
	await walk(here(10.5, 8.5))
	await walk(here(10.5, 9.5))
	await until(func(): return arena.screen.id == "FIRE", 3.0)
	await frames(40)
	check("From above, it leads back to Ember Gate", arena.screen.id == "FIRE" and l.is_safe(hero().position))


func _cells() -> void:
	F.reset_all()
	var l: Node2D = arena.level
	await on("FIRE5", 17, 8.5)
	bombs_ready()
	calm_crows()
	await bomb(13.5, 8.5, Vector2.LEFT, Vector2(16.5, 8.5))
	check("Wall 1", open_walls() == 1)
	for s in arena.slimes.duplicate():
		s.take_hit(99, Vector2.ZERO)
	await walk(here(4.5, 8.5))
	await walk(here(4.5, 7.4))
	await bomb(3.5, 6.5, Vector2.UP, Vector2(4.6, 7.6))
	check("Wall 2", open_walls() == 2)
	await walk(here(3.5, 6.5))
	await walk(here(3.5, 4.4))
	await bomb(5.4, 3.5, Vector2.RIGHT, Vector2(2.5, 3.5))
	check("Wall 3", open_walls() == 3)
	check("The hidden wall and the amulet are still shut off", l.solid(here(12.5, 2.5)) and not l.amulets_taken.has("FIRE5"))
	await walk(here(8.5, 3.5))
	await walk(here(11.4, 2.5))
	hero().facing = Vector2.RIGHT
	await tap("attack")
	await frames(20)
	check("The hidden wall sounds hollow", say() == "It sounds hollow.", say())
	await frames(20)
	await bomb(11.4, 2.5, Vector2.RIGHT, Vector2(8.5, 2.5))
	check("Wall 4, the hidden one", open_walls() == 4)
	var magic: int = arena.heroes[1].max_mp
	await walk(here(14.8, 2.5))
	await until(func(): return arena.gift != "", 1.0)
	await frames(30)
	await tap("spell")
	await frames(30)
	check("Angela takes the Magic Amulet", arena.heroes[1].max_mp == magic + 1 and l.amulets_taken.has("FIRE5"))
	await until(func(): return hero().found_t <= 0.0, 4.0)
	await walk(here(10.5, 2.5))
	await walk(here(10.5, 0.5))
	await until(func(): return arena.screen.id == "FIRE6", 3.0)
	check("The way on leads to the Kiln Pit", arena.screen.id == "FIRE6")


# --- Cinder Newts ---

func _newt() -> void:
	seed(3)
	var h := await on("FIRE5", 8, 6.6)
	var f: Node2D = arena.slimes.filter(func(s): return not s.red)[0]
	check("A Cinder Newt has 8 health", f.hp == 8)
	var states := {}
	var most := 0
	var hp: int = h.hp
	for i in 900:
		states[f.state] = true
		most = maxi(most, arena.embers.size())
		await frames(1)
		if h.hp < hp:
			break
	check("It scuttles, puffs up, spits and rests", states.has_all(["rest", "lunge", "tell", "spit"]) or h.hp < hp, states)
	check("An ember costs two slots", h.hp == hp - 2, h.hp)
	var bad := 0
	for i in 1500:
		h.safe_t = 1.0
		await frames(1)
		bad += int(arena.level.is_pit(f.position) or arena.level.solid(f.position))
	check("It stays out of the lava and the walls", bad == 0, bad)
	h.position = here(16, 8.5)
	arena.embers.clear()
	await frames(200)
	var quiet := true
	for i in 300:
		await frames(1)
		quiet = quiet and f.state in ["rest", "lunge"]
	check("It doesn't see through walls", quiet)
	h.position = here(4.5, 6.5)
	f.ai_off = true
	f.position = here(8, 7)
	h.position = here(7.3, 7)
	h.facing = Vector2.RIGHT
	bombs_ready()
	var before: int = f.hp
	await tap("use_tool")
	await frames(160)
	check("A bomb hurts it", f.hp == before - 2, f.hp)


func _red_newt() -> void:
	var h := await on("FIRE5", 4.4, 1.6)
	var f: Node2D = arena.slimes.filter(func(s): return s.red)[0]
	check("The red one has 10 health", f.hp == 10)
	var hp: int = h.hp
	await until(func(): return h.hp < hp, 20.0)
	check("  and costs three slots", h.hp == hp - 3, h.hp)


func _ice_wall() -> void:
	F.reset_all()
	await on("ICE4", 10.5, 3.4, Vector2.UP)
	bombs_ready()
	await bomb(10.5, 2.5, Vector2.UP, Vector2(10.5, 5.8))
	check("The bombs also open the Ice Dungeon's wall", arena.level.crack_open and not arena.level.solid(arena.level.crack))
	await walk(here(10.5, 1.5))
	await walk(here(10.5, 0.4))
	await until(func(): return arena.screen.id == "ICE9", 3.0)
	check("  which leads to the Icicle Cache", arena.screen.id == "ICE9")


# --- Kiln Pit ---

func beat_all() -> void:
	for f in arena.slimes.duplicate():
		arena.slime_beaten(f)


func _kiln() -> void:
	F.reset_all()
	await on("FIRE6", 10.5, 7.0)
	var l: Node2D = arena.level
	check("Two Newts first, one of them red", arena.slimes.map(func(f): return f.hp) == [8, 10], arena.slimes.map(func(f): return f.hp))
	check("The east door is shut", l.solid(here(19.5, 4.5)))
	beat_all()
	await frames(20)
	check("  and stays shut for now", not l.kiln_done)
	await until(func(): return not arena.slimes.is_empty(), 3.0)
	check("Then a Kilnback alone", arena.slimes.size() == 1 and arena.slimes[0].hp == 12)
	beat_all()
	await until(func(): return l.kiln_done, 3.0)
	check("The east door opens", l.kiln_done and not l.solid(here(19.5, 4.5)))
	await walk(here(18.5, 7.3))
	await walk(here(18.5, 4.5))
	await walk(here(19.4, 4.5))
	await until(func(): return arena.screen.id == "FIRE7", 3.0)
	await frames(40)
	check("It leads to the Fuse Room", arena.screen.id == "FIRE7")
	await walk(here(0.4, 5.5))
	await until(func(): return arena.screen.id == "FIRE6", 3.0)
	await frames(40)
	check("Coming back, the pit is quiet", arena.screen.id == "FIRE6" and arena.slimes.is_empty())


func kilnback(x: float, y: float) -> Node2D:
	await on("FIRE6", x, y)
	beat_all()
	await until(func(): return not arena.slimes.is_empty(), 3.0)
	return arena.slimes[0]


func _kilnback() -> void:
	var k := await kilnback(10.5, 7.3)
	var h := hero()
	var hp: int = h.hp
	await until(func(): return k.state == "windup", 12.0)
	check("It comes close and heaves itself up", k.state == "windup")
	var from: Vector2 = h.position
	await until(func(): return k.state == "rest", 3.0)
	await frames(3)
	check("The slam costs four slots", h.hp == hp - 4, h.hp)
	check("  and doesn't throw anyone into the lava", h.fall_t <= 0.0)
	# Jumping, or stepping back, is enough.
	for how in ["jump", "step"]:
		k = await kilnback(10.5, 7.3)
		h = hero()
		await until(func(): return k.state == "windup", 12.0)
		if how == "jump":
			await until(func(): return k.state_t < 0.18, 3.0)
			await tap("jump")
		else:
			await frames(20)
			var out: Vector2 = h.position + Vector2(-70 if h.position.x < k.position.x else 70, 0)
			await walk(out)
		await until(func(): return k.state == "rest", 3.0)
		await frames(3)
		check("To %s is enough" % how, h.hp == h.max_hp, h.hp)
	# A bomb while it is up stuns it.
	k = await kilnback(10.5, 7.3)
	bombs_ready()
	await until(func(): return k.position.distance_to(hero().position) < 70.0, 12.0)
	await until(func(): return k.state == "windup", 12.0)
	hero().safe_t = 9.0
	arena.blast(k.position + Vector2(20, 0))
	check("A blast stuns it", k.state == "stunned")
	await frames(170)
	check("  for three seconds", k.state == "stunned")
	await frames(20)
	check("  and no longer", k.state != "stunned")
	# It finds its way around the pools.
	var worst := 0
	for start in [Vector2(4.5, 4.5), Vector2(1.6, 1.6), Vector2(18.4, 7.4), Vector2(15.5, 4.5), Vector2(4.5, 7.4)]:
		k = await kilnback(start.x, start.y)
		hero().safe_t = 99.0
		var time := 0
		while k.state != "windup" and time < 60 * 40:
			time += 1
			hero().safe_t = 9.0
			await frames(1)
		worst = maxi(worst, time)
	check("It reaches the hero anywhere in the room", worst < 60 * 25, "%d seconds" % [worst / 60])


# --- Fuse Room ---

func fuse_bomb(which: int) -> void:
	# The long one lies at the bottom right, the short one at the top left.
	if which == 1:
		await bomb_from(18.4, 8.6)
	else:
		await bomb_from(1.6, 2.6)


## Walks there and sets one down, without waiting for the blast.
func bomb_from(x: float, y: float) -> void:
	await walk(here(x, y))
	await tap("use_tool")


func _fuses() -> void:
	# As in the plan: the long one first, then the short one about five seconds after the blast.
	for wait in [4.4, 5.1, 5.8]:
		F.reset_all()
		await on("FIRE7", 16.5, 8.5)
		bombs_ready()
		var l: Node2D = arena.level
		check("The boss door is shut", l.solid(here(10.5, 0.5)))
		await fuse_bomb(1)
		await until(func(): return l.fuses[1].gone >= 0.0, 4.0)
		var since := Engine.get_physics_frames()
		await walk(here(16.5, 8.4))
		await walk(here(1.6, 2.6))
		var took := (Engine.get_physics_frames() - since) / 60.0
		check("The walk leaves time to spare", took < 4.4, took)
		while (Engine.get_physics_frames() - since) / 60.0 < wait:
			await frames(1)
		await tap("use_tool")
		await until(func(): return l.fuses_done or l.fuses.all(func(f): return f.resting()), 12.0)
		check("Set %.1f s after the first blast, both sparks meet" % wait, l.fuses_done and not l.solid(here(10.5, 0.5)))
	await walk(here(10.5, 1.5))
	await walk(here(10.5, 0.4))
	await until(func(): return arena.screen.id == "FIRE8", 3.0)
	await frames(40)
	check("The door leads to the Crown", arena.screen.id == "FIRE8" and arena.lizard != null)


func _fuses_wrong() -> void:
	F.reset_all()
	var l: Node2D = arena.level
	await on("FIRE7", 3, 2.5)
	bombs_ready()
	hero().position = here(12, 5.5)
	arena._rejoin()
	await bomb(14.4, 5.5, Vector2.RIGHT, Vector2(11.5, 5.5))
	check("Bombing the cord only says why not", l.fuses.all(func(f): return f.resting()) and say().begins_with("The cord is only singed"), say())
	await fuse_bomb(0)
	await until(func(): return l.fuses[0].gone >= 0.0, 4.0)
	await until(func(): return l.fuses[0].resting(), 8.0)
	check("One spark alone goes out", not l.fuses_done and say().begins_with("That spark went out alone"), say())
	# Short first, then the long one at once.
	await on("FIRE7", 3, 2.5)
	bombs_ready()
	await fuse_bomb(0)
	await until(func(): return l.fuses[0].gone >= 0.0, 4.0)
	await fuse_bomb(1)
	await until(func(): return l.fuses[1].gone >= 0.0, 14.0)
	await until(func(): return l.fuses.all(func(f): return f.resting()), 14.0)
	check("Two bombs in the wrong order don't open it", not l.fuses_done)
	# Long first, then straight to the short one: too early.
	await on("FIRE7", 16.5, 8.5)
	bombs_ready()
	await fuse_bomb(1)
	await until(func(): return l.fuses[1].gone >= 0.0, 4.0)
	await fuse_bomb(0)
	await until(func(): return l.fuses[1].resting() and l.fuses[0].resting(), 16.0)
	check("Hurrying straight over is too early", not l.fuses_done)
	await fuse_bomb(1)
	await until(func(): return l.fuses[1].gone >= 0.0, 14.0)
	check("They can be lit again", l.fuses[1].gone >= 0.0)
	await on("FIRE7", 10, 6)
	var close := 0
	for x in 18:
		for y in 9:
			var p := here(x + 1.5, y + 1.5)
			var both := 0
			for f in l.fuses:
				both += int(minf(p.distance_to(f.path[0]), p.distance_to(f.path[1])) <= arena.POWDER_REACH)
			close += int(both > 1)
	check("No single bomb lights both", close == 0, close)


func _arrow_door() -> void:
	F.reset_all()
	var l: Node2D = arena.level
	var h := await on("FIRE7", 16.6, 5.5, Vector2.RIGHT)
	check("Ice blocks the way to the Ash Cache", l.solid(here(18.5, 5.5)))
	await walk(here(17.6, 5.5))
	await frames(5)
	check("  and the words hint at the brazier", say().begins_with("Thick ice"), say())
	arena.challenges.learned = {"pyra": true, "rime": true}
	arena.lead_with("dani")
	h = hero()
	h.facing = Vector2.RIGHT
	h.spell_i = 1
	await tap("spell")
	await frames(40)
	check("Inferno melts nothing here", not l.ice_melted and say().begins_with("Inferno can't"), say())
	l.arrows_taken = true
	h.mp = 6.0
	h.spell_i = 0
	await walk(here(4.5, 5.5))
	h.facing = Vector2.RIGHT
	await tap("spell")
	await until(func(): return l.ice_melted, 5.0)
	check("A Flame Arrow lights the brazier and the ice melts", l.ice_melted and not l.solid(here(18.5, 5.5)))
	await walk(here(18.4, 5.5))
	await walk(here(19.4, 5.5))
	await until(func(): return arena.screen.id == "FIRE9", 3.0)
	await frames(40)
	check("It leads to the Ash Cache", arena.screen.id == "FIRE9" and l.is_safe(hero().position))


# --- Ash Cache ---

func ash_route(early: float) -> String:
	var l: Node2D = arena.level
	var jet: RefCounted = l.jets.filter(func(j): return l.screen_at(j.box.get_center()) == arena.screen)[0]
	var raft: RefCounted = l.movers.filter(func(m): return l.screen_at(m.home) == arena.screen)[0]
	await walk(here(1.5, 2.5))
	for x in [9.0, 15.8]:
		if not await run_jump(here(x, 2.5), early):
			return "jump to %.1f" % x
	await until(func(): return jet.state() != "calm", 6.0)
	await until(func(): return jet.state() == "calm", 6.0)
	await walk(here(19.4, 2.5))
	await until(func(): return raft.gone == 0.0 and raft.wait > 0.2, 30.0)
	if not await leap(func(): return raft.at):
		return "raft"
	await until(func(): return raft.gone >= raft.length() - 1.0 or hero().fall_t > 0.0, 20.0)
	if not await run_jump(here(30.5, 2.5), 2.0):
		return "off the raft"
	return "" if hero().hp == hero().max_hp else "hurt"


func _ash() -> void:
	var l: Node2D = arena.level
	for early in [1.0, 8.0]:
		F.reset_all()
		await on("FIRE9", 2, 2.5)
		bombs_ready()
		var wrong := await ash_route(early)
		check("The lava lane can be crossed, jumping %d pixels early" % early, wrong == "", [wrong, hero().position / 24.0 - Vector2(arena.screen.cells.position)])
	await walk(here(31.4, 2.5))
	check("It ends at a wall", l.solid(here(32.5, 2.5)))
	hero().facing = Vector2.RIGHT
	await tap("attack")
	await frames(20)
	check("  that sounds hollow", say() == "It sounds hollow.", say())
	await frames(20)
	await bomb(31.3, 2.5, Vector2.RIGHT, Vector2(29.6, 2.5))
	check("A bomb opens it", not l.solid(here(32.5, 2.5)))
	var most: int = arena.heroes[0].max_hp
	await walk(here(34.0, 2.5))
	await until(func(): return arena.gift != "", 1.0)
	await frames(30)
	await tap("jump")
	await frames(30)
	check("Dani takes the Heart Amulet", arena.heroes[0].max_hp == most + 1 and l.amulets_taken.has("FIRE9"), arena.heroes[0].max_hp)
	await until(func(): return hero().found_t <= 0.0, 4.0)
	await until(func(): return l.jets[2].state() == "blow", 6.0)
	await walk(here(1.5, 2.5))
	check("The lava has cooled, so they can walk back", hero().position.distance_to(here(1.5, 2.5)) < 8.0 and hero().hp >= most, [hero().position / 24.0 - Vector2(arena.screen.cells.position), hero().hp])


func _ash_skips() -> void:
	for s in [[3.8, 13.2, 1.2], [10.8, 20.0, 2.0], [18.8, 30.0, 2.5]]:
		var made := 0
		for late in range(0, 16):
			var h := await on("FIRE9", s[0], 2.5)
			arena.level.movers.map(func(m): m.wait = 99.0)
			for m in arena.level.movers:
				m.gone = m.length()
				m.place()
				m.last_at = m.at
			if s[0] > 18.0:
				for m in arena.level.movers:
					m.gone = 0.0
					m.at = Vector2(-500, -500)
			var to := here(s[1], 2.5)
			h.run_t = 2.0
			h.vel = Vector2(138, 0)
			h.safe_t = 9.0
			for i in 80:
				if i == late:
					Input.action_press("jump")
				if i > late + 4 and h.z <= 0.0 or h.fall_t > 0.0:
					break
				steer_to(to, 2.0)
				await frames(1)
			let_go()
			await frames(8)
			made += int(h.fall_t <= 0.0 and h.position.x > to.x - 30.0)
		check("No jump in the Ash Cache from %.1f to %.1f" % [s[0], s[1]], made == 0, made)


# --- The Fire Lizard ---

func crown() -> Node2D:
	F.reset_all()
	var h := await on("FIRE8", 13.5, 10.5, Vector2.UP)
	bombs_ready()
	return h


func _lizard() -> void:
	var h := await crown()
	var z: Node2D = arena.lizard
	var l: Node2D = arena.level
	check("The Fire Lizard has 50 health", z.hp == 50 and arena.slimes == [z])
	check("The way out is shut", l.solid(here(13.5, 14.5)))
	await until(func(): return z.state == "circle", 3.0)
	var off := 0
	var blown := 0
	while z.state == "circle":
		off += int(l.look_at_cell(l.cell_of(z.position)) != "ξ" and not z._is_floor(z.position))
		blown = maxi(blown, arena.embers.size())
		h.safe_t = 5.0
		await frames(1)
	check("It stays on the ledge", off == 0, off)
	check("It spits three globs at a time", blown >= 3 and blown <= 6, blown)
	check("Then it aims", z.state == "aim")
	await until(func(): return z.state == "charge", 3.0)
	h.safe_t = 5.0
	var way: Vector2 = z.dir
	await until(func(): return z.state == "breath", 4.0)
	check("It charges in a line and stops on the floor", z._is_floor(z.position) and z.dir == way, z.position / 24.0)
	await until(func(): return z.state == "circle", 5.0)
	check("  then climbs back up", l.look_at_cell(l.cell_of(z.position)) == "ξ")
	# A rock stops a glob.
	z.ai_off = true
	arena.embers.map(func(e): e.dead = true)
	await frames(3)
	h.position = here(9.6, 6.0)
	h.safe_t = 0.0
	arena.spit_glob(here(1.5, 6.0), h.position, 0.2)
	await frames(60)
	check("A rock stops a glob", h.hp == h.max_hp, h.hp)
	arena.spit_glob(here(9.6, 1.5), h.position, 0.2)
	await frames(60)
	check("Without one it costs two slots", h.hp == h.max_hp - 2, h.hp)


func _lizard_attacks() -> void:
	var h := await crown()
	var z: Node2D = arena.lizard
	h.max_hp = 12
	z.hp = 25
	var seen := {}
	var out := 0
	var worst := 0
	var patches := 0
	var chain := 0
	var row := 0
	var last := ""
	for i in 60 * 45:
		h.hp = 12
		h.safe_t = minf(h.safe_t, 0.3)
		await frames(1)
		worst = maxi(worst, 12 - h.hp)
		seen[z.state] = true
		if z.state != last:
			if z.state == "charge":
				row += 1
				chain = maxi(chain, row)
			elif z.state == "climb":
				row = 0
			last = z.state
		patches = maxi(patches, arena.embers.filter(func(e): return e.kind == "patch").size())
		out += int(arena.level.look_at_cell(arena.level.cell_of(z.position)) == "#" or arena.level.screen_at(z.position) != arena.screen)
	check("It circles, aims, charges, rests and climbs", seen.has_all(["circle", "aim", "charge", "breath", "climb"]), seen)
	check("From half health it charges twice in a row", chain == 2, chain)
	check("  and leaves fire behind", patches > 3 and patches < 60, patches)
	check("Three slots at the most", worst == 3, worst)
	check("It never runs into a rock or out of the room", out == 0, out)


## Sets a bomb where they stand while it aims, then steps off the line.
func bait(early: float) -> bool:
	var h := hero()
	var z: Node2D = arena.lizard
	await until(func(): return z.state == "aim", 9.0)
	await frames(int(early * 60.0))
	await tap("use_tool")
	await until(func(): return z.state_t <= z.LOCK, 3.0)
	var side: Vector2 = z.dir.orthogonal()
	if not arena.level.is_safe(h.position + side * 50.0):
		side = -side
	await walk(h.position + side * 46.0)
	await until(func(): return z.state in ["flipped", "breath"], 4.0)
	return z.state == "flipped"


func _flip() -> void:
	for early in [0.1, 0.5, 0.9]:
		var h := await crown()
		var z: Node2D = arena.lizard
		z.state_t = 0.1
		await until(func(): return z.state == "circle", 1.0)
		z.state_t = 0.1
		z.spit_t = 9.0
		var ok := await bait(early)
		check("A bomb set %.1f s into the warning flips it" % early, ok and h.hp == h.max_hp, [z.state, h.hp])
		if ok:
			check("  for about four seconds", z.state_t > 3.5, z.state_t)
			var hp: int = z.hp
			z.take_hit(4, Vector2.ZERO)
			check("  and hits don't end it", z.state == "flipped" and z.hp == hp - 4)
	var h := await crown()
	var z: Node2D = arena.lizard
	await until(func(): return z.state == "circle", 3.0)
	arena.blast(z.position)
	check("A blast does nothing while it circles", z.state == "circle")


func _lose() -> void:
	F.reset_all()
	F.put("start_at", 23)
	arena.reset()
	await frames(3)
	check("The boss start is by the open door", arena.screen.id == "FIRE7" and not arena.level.solid(here(10.5, 0.5)))
	await walk(here(10.5, 0.4))
	await until(func(): return arena.screen.id == "FIRE8", 3.0)
	await frames(40)
	arena.lizard.hp = 12
	for i in 2:
		await until(func(): return hero().down_t <= 0.0 and arena.defeat_t <= 0.0, 2.0)
		hero().safe_t = 0.0
		hero().hp = 1
		hero().hurt(2, Vector2.ZERO)
		await frames(30)
		if arena.defeat_t > 0.0 or arena.screen.id != "FIRE8":
			break
	await until(func(): return arena.screen.id == "FIRE7", 6.0)
	await frames(10)
	check("Losing goes back outside the great door", arena.screen.id == "FIRE7" and arena.level.is_safe(hero().position) and hero().hp == hero().max_hp and arena.lizard == null and arena.slimes.is_empty(), [arena.screen.id, hero().hp])
	check("  with the door still open", not arena.level.solid(here(10.5, 0.5)))
	await walk(here(10.5, 0.4))
	await until(func(): return arena.screen.id == "FIRE8", 3.0)
	check("  and the lizard at full health again", arena.lizard != null and arena.lizard.hp == 50)


## Plays the fight. With bombs it baits each charge, without them it hits during the breath.
func fight(with_bombs: bool) -> Array:
	seed(5)
	var h := await crown()
	var z: Node2D = arena.lizard
	var time := 0
	var refills := 0
	var flips := 0
	var set_one := false
	var before := ""
	for i in 60 * 300:
		if arena.level.lizard_beaten:
			break
		h = hero()
		time += 1
		for x in arena.heroes:
			if x.hp <= 3:
				x.hp = x.max_hp
				refills += 1
		if z.state != before:
			flips += int(z.state == "flipped")
			set_one = false
			before = z.state
		if z.state in ["flipped", "breath"]:
			steer_to(z.position + Vector2(0, 8), 10.0)
			if h.position.distance_to(z.position) < 28.0:
				stop()
				h.facing = h.position.direction_to(z.position)
				if i % 14 == 0:
					Input.action_press("attack")
				elif i % 14 == 2:
					Input.action_release("attack")
		elif z.state == "aim" and z.state_t > z.LOCK:
			stop()
			if with_bombs and not set_one and h.position.distance_to(z.position) > 90.0:
				set_one = true
				Input.action_press("use_tool")
			else:
				Input.action_release("use_tool")
		elif z.state in ["aim", "charge"]:
			Input.action_release("use_tool")
			var side: Vector2 = z.dir.orthogonal() * (1.0 if z.dir.orthogonal().dot(h.position - z.position) >= 0.0 else -1.0)
			steer_to(h.position + side * 40.0 if arena.level.is_safe(h.position + side * 24.0) else h.position - side * 40.0, 4.0)
		else:
			# Away from glowing spots, staying near the middle.
			var to := here(13.5, 8.5) - h.position
			for e in arena.embers:
				if e.kind == "glob" and h.position.distance_to(e.to) < 34.0:
					to = (h.position - e.to + Vector2(0.1, 0)).normalized() * 40.0
			steer_to(h.position + to, 8.0)
		await frames(1)
	let_go()
	Input.action_release("use_tool")
	return [time / 60, refills, flips]


func _win_bombs() -> void:
	var how := await fight(true)
	check("Bombs and the sword win", arena.level.lizard_beaten and arena.lizard == null, how)
	check("  with the lizard flipped over", how[2] >= 2, how)
	check("The way out opens", not arena.level.solid(here(13.5, 14.5)))
	await until(func(): return arena.dialogue.active, 2.0)
	check("It coughs something up", arena.dialogue.full_text().contains("cough"))
	await read_on()
	await frames(5)
	if not arena.level.fire_crystal_taken:
		hero().position = arena.level.crown + Vector2(0, 60)
		await walk(arena.level.crown)
	await until(func(): return arena.dialogue.active, 2.0)
	check("The Fire crystal is theirs", arena.level.fire_crystal_taken and arena.dialogue.full_text().contains("Fire crystal"))
	await read_on()
	await frames(5)
	check("The test ends there", arena.end_words[0] == "You got the Fire crystal!" and arena.end_t > 0.0)


func _win_sword() -> void:
	var how := await fight(false)
	check("The sword alone can win, but takes longer", arena.level.lizard_beaten and how[2] == 0, [how, arena.lizard.hp if arena.lizard else 0])


# --- Pictures ---

func _take_shots() -> void:
	DirAccess.make_dir_recursive_absolute("user://shots")
	RenderingServer.render_loop_enabled = false
	if OS.get_cmdline_user_args().has("--late"):
		await _late_shots()
		return
	F.reset_all()
	arena.reset()
	await frames(40)
	await snap("100_flame")
	await on("FIRE", 10.5, 5.5, Vector2.UP)
	arena.end_t = 0.0
	await frames(70)
	await snap("101_ember_gate")
	var l: Node2D = arena.level
	await on("FIRE2", 13.6, 11.5, Vector2.RIGHT)
	await until(func(): return l.jets[1].state() == "blow", 6.0)
	await frames(12)
	await snap("102_vent")
	var h := await on("FIRE2", 30.5, 7.6, Vector2.UP)
	h.safe_t = 0.0
	await until(func(): return arena.embers.size() == 2, 9.0)
	await snap("103_newt")
	h = await on("FIRE3", 13.5, 3.6, Vector2.DOWN)
	arena.stones[0].position = here(13.5, 4.4)
	await press_x()
	await frames(30)
	h.facing = Vector2.LEFT
	l.harden(here(10, 4.5))
	await frames(50)
	await snap("104_slag")
	await on("FIRE4", 13, 6, Vector2.LEFT)
	await frames(60)
	await snap("105_shrine")
	Input.action_press("move_up")
	await frames(20)
	Input.action_release("move_up")
	Input.action_press("move_left")
	await until(func(): return arena.dialogue.active, 6.0)
	let_go()
	await frames(150)
	await snap("106_picture")
	await on("FIRE4", 4.4, 4.5, Vector2.LEFT)
	bombs_ready()
	await tap("use_tool")
	await walk(here(7, 4.5))
	await frames(40)
	await snap("107_bomb")
	await until(func(): return arena.tool_display.bomb_left <= 0.0, 4.0)
	await frames(4)
	await snap("108_blast")
	h = await on("FIRE5", 10, 2.5, Vector2.RIGHT)
	bombs_ready()
	h.safe_t = 60.0
	for i in 200:
		await frames(1)
		if fposmod(l.age, 3.0) > 0.25 and fposmod(l.age, 3.0) < 0.4:
			break
	await snap("109_cells")
	arena.panel.page = 11
	arena.panel.open()
	await snap("110_tuning")


func _late_shots() -> void:
	var l: Node2D = arena.level
	F.reset_all()
	var h := await on("FIRE6", 10.5, 7.2, Vector2.UP)
	await frames(60)
	await snap("120_kiln_pit")
	var k := await kilnback(10.5, 7.3)
	await until(func(): return k.state == "windup", 12.0)
	await frames(45)
	await snap("121_kilnback")
	h = await on("FIRE7", 6.5, 6.2, Vector2.UP)
	bombs_ready()
	l.crack_of(l.cell_of(l.fuses[1].path[1])).open = true
	l._lay_fire_floor()
	l.fuses[1].gone = 26.0
	await frames(30)
	await snap("122_fuses")
	await on("FIRE7", 14, 5.4, Vector2.RIGHT)
	arena.light_high_brazier()
	l.fuses_done = true
	l._lay_fire_floor()
	await frames(20)
	await snap("123_ice_door_open")
	h = await on("FIRE9", 9.5, 2.5, Vector2.RIGHT)
	await frames(120)
	await snap("124_ash_cache")
	h = await on("FIRE9", 30, 2.5, Vector2.RIGHT)
	await frames(60)
	await snap("125_ash_end")
	arena.gift = "heart"
	arena.give_amulet("dani")
	await frames(60)
	await snap("126_cooled")
	h = await crown()
	var z: Node2D = arena.lizard
	h.safe_t = 90.0
	await until(func(): return z.state == "circle", 3.0)
	h.safe_t = 0.0
	await until(func(): return arena.embers.size() >= 3, 3.0)
	await frames(30)
	await snap("127_circle")
	await until(func(): return z.state == "aim", 9.0)
	await tap("use_tool")
	await frames(50)
	h.hp = h.max_hp
	await snap("128_aim")
	z._stop(true)
	await frames(40)
	await snap("129_flipped")
	z.hp = 20
	z.position = here(5, 7.5)
	z.dir = Vector2.RIGHT
	z.charges = 0
	h.position = here(13.5, 11)
	arena._rejoin()
	z._enter("charge", 2.0)
	z.on_floor = true
	z.trail_at = z.position
	await frames(40)
	await snap("130_trail")
	arena.slime_beaten(z)
	await read_on()
	h.position = here(13.5, 8.5)
	arena._rejoin()
	await frames(40)
	await snap("131_crystal")
	arena.panel.page = 12
	arena.panel.open()
	await snap("132_tuning")
