extends "res://scripts/foundry_checks.gd"
## Plays the roads around Fayrock through the real input actions and checks the results.
## Run with:  godot --headless --fixed-fps 60 --path . -- --roads-selftest
## With --roads-shots instead (and without --headless), it saves pictures to user://shots.
##
## The routes are lists of steps, with spots in tiles of their screen:
##   walk x y    jump x y    flower i (wait for it, then jump on)
##   board i     (wait for platform i, then get on)       ride i (stay on to its other end)
##   vent i      (wait for steam vent i to calm down, then jump on)
## A step with "safe" at the end stands on solid ground, where a fall would come back to.

const RoadsLevel = preload("res://scripts/roads_level.gd")

const ROAD_IN := [
	["walk", 39.5, 10.5, "safe"], ["jump", 35.5, 11], ["jump", 30.3, 11, "safe"], ["walk", 29, 12.4, "safe"],
	["board", 0], ["ride", 0], ["walk", 29, 18.8, "safe"], ["walk", 31, 19.5, "safe"], ["walk", 41, 19.5, "safe"],
	["walk", 42, 26.5, "safe"], ["walk", 29.5, 26.6, "safe"], ["jump", 25.5, 27], ["flower", 1], ["jump", 16.8, 27, "safe"],
	["walk", 8, 25.5, "safe"], ["board", 1], ["ride", 1], ["walk", 8, 16.5, "safe"], ["walk", 10.4, 15, "safe"],
	["jump", 14.5, 15], ["jump", 19.5, 15, "safe"], ["walk", 19.6, 14.4, "safe"], ["jump", 19.5, 11], ["jump", 19.5, 7.6, "safe"],
]
const CROSSING := [
	["walk", 29.4, 10, "safe"], ["flower", 0], ["jump", 23.4, 10, "safe"], ["walk", 22.4, 10, "safe"], ["flower", 1], ["flower", 2],
	["jump", 13.2, 10, "safe"], ["walk", 12.5, 10, "safe"], ["flower", 3], ["jump", 6.5, 10], ["jump", 3.2, 10, "safe"],
]
const TO_FORK := [
	["walk", 43, 20.5, "safe"], ["walk", 39.5, 25.4, "safe"], ["walk", 27, 25.4, "safe"], ["walk", 27, 24.4, "safe"], ["board", 0], ["ride", 0],
	["walk", 27, 18, "safe"], ["walk", 24.5, 18, "safe"], ["jump", 20.5, 18], ["jump", 16.4, 18, "safe"], ["walk", 13, 16.4, "safe"],
	["flower", 1], ["jump", 13, 10.4, "safe"],
]
const ICE_ROAD := [
	["walk", 14.4, 10.5, "safe"], ["flower", 2], ["flower", 3], ["jump", 23.5, 10.5], ["jump", 26.8, 10.5, "safe"],
	["walk", 29, 11.4, "safe"], ["board", 1], ["ride", 1], ["jump", 39.8, 14, "safe"], ["walk", 42, 12.6, "safe"],
	["flower", 5], ["jump", 42.5, 6.5], ["jump", 42.5, 3.4, "safe"], ["walk", 39.5, 4, "safe"], ["board", 2], ["ride", 2],
	["jump", 21.8, 4.2, "safe"], ["walk", 19.5, 4.5, "safe"], ["flower", 7], ["jump", 13.5, 4.5], ["jump", 10, 4.5, "safe"], ["walk", 0.7, 4.5],
]
## From the rest stop at the top right: two flowers that curl, a timed one, then two more that curl.
## There is nowhere to rest, so the start has to be timed for the one in the middle.
const TO_CROWN := [
	["walk", 14.4, 10.5, "safe"], ["flower", 2], ["flower", 3], ["jump", 23.5, 10.5], ["jump", 26.8, 10.5, "safe"],
	["walk", 29, 11.4, "safe"], ["board", 1], ["ride", 1], ["jump", 39.8, 14, "safe"], ["walk", 42, 12.6, "safe"],
	["flower", 5], ["jump", 42.5, 6.5], ["jump", 42.5, 3.4, "safe"],
]
const CROWN_ROAD := [
	["walk", 44.4, 4.4, "safe"], ["go", 13, 1.6], ["jump", 47.5, 5.5], ["jump", 48.5, 8.5], ["jump", 51.5, 10],
	["jump", 54.5, 10], ["jump", 57.5, 8.5], ["jump", 59, 5.2, "safe"], ["walk", 60.4, 4.6, "safe"],
]
const FIRE_ROAD := [
	["walk", 6, 10.8, "safe"], ["walk", 6, 12.5, "safe"], ["vent", 0], ["vent", 1], ["jump", 6, 21.5, "safe"], ["walk", 0.7, 21.5],
]


func _ready() -> void:
	F.other_defaults = {"start_at": 15.0}   # as before the Earth Dungeon was here
	await frames(5)
	if shots:
		await _take_shots()
		get_tree().quit()
		return
	var parts := {"map": _map, "platforms": _platforms, "flowers": _flowers, "vents": _vents, "crow": _crow, "links": _links,
		"talk": _talk, "bridges": _bridges, "spells": _spells, "music": _music, "over": _start_over,
		"in": _road_in, "cross": _crossing, "ice": _ice, "fire": _fire, "crown": _crown, "gate": _gate, "siblings": _siblings, "pyra": _beat_pyra_first, "rime": _beat_rime_first, "games": _games, "wager": _wager, "skips": _skips, "camera": _camera, "crows": _with_crows}
	var wanted := parts.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			wanted = Array(a.trim_prefix("--part=").split(","))
	for key in wanted:
		await parts[key].call()
		let_go()
	print("Fayrock roads checks: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


# --- Helpers ---

func let_go() -> void:
	super.let_go()
	Input.action_release("talk")


## Default numbers, but nothing learned and from the start of the roads.
func fresh() -> void:
	F.reset_all()
	F.put("start_at", 0)
	F.put("start_with", 0)


## A fresh start on this screen, at this spot in its own tiles.
func on(id: String, x: float, y: float, face := Vector2.LEFT) -> Node2D:
	let_go()
	fresh()
	arena.reset()
	var h := hero()
	for s in arena.level.screens:
		if s.id == id:
			h.position = (Vector2(s.cells.position) + Vector2(x, y)) * arena.level.tile
	h.facing = face
	arena._enter_screen()
	arena.met = {"C11": true, "C3": true}
	arena.title_t = 0.0
	arena.safe_spot = h.position
	arena._rejoin()
	arena.partner().modulate.a = 1.0
	await frames(2)
	return h


func calm_crows() -> void:
	for s in arena.slimes:
		s.ai_off = true


func here(x: float, y: float) -> Vector2:
	return (Vector2(arena.screen.cells.position) + Vector2(x, y)) * arena.level.tile


## What this screen has, west and north first in the file's order.
func mine(list: Array) -> Array:
	return list.filter(func(d): return arena.level.screen_at(d.home) == arena.screen)



func steer_to(p: Vector2, near: float) -> void:
	var to := p - hero().position
	for pair in [["move_left", to.x < -near], ["move_right", to.x > near], ["move_up", to.y < -near], ["move_down", to.y > near]]:
		if pair[1]:
			Input.action_press(pair[0])
		else:
			Input.action_release(pair[0])


func stop() -> void:
	for a in MOVES:
		Input.action_release(a)


func walk(p: Vector2) -> bool:
	var h := hero()
	for i in 700:
		if h.fall_t > 0.0 or arena.fade_t > 0.0:
			break
		if h.position.distance_to(p) < 5.0:
			stop()
			return true
		steer_to(p, 2.5)
		await frames(1)
	stop()
	return arena.fade_t > 0.0


## Steps toward the edge of what they stand on, then jumps and steers over the target.
func leap(target: Callable) -> bool:
	var h := hero()
	var under: RefCounted = arena.level.deck_at(h.position)
	if under:
		var room: float = 0.55 * (under.size() / 2.0 if under is RoadsLevel.Flower else 20.0 if under is RoadsLevel.Mover else 24.0)
		for i in 60:
			if (h.position - under.at).dot((target.call() - under.at).normalized()) >= room:
				break
			steer_to(target.call(), 3.0)
			await frames(1)
	steer_to(target.call(), 3.0)
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	for i in 60:
		if h.z <= 0.0:
			break
		steer_to(target.call(), 3.0)
		await frames(1)
	stop()
	await frames(8)
	return h.fall_t <= 0.0


## Flower numbers in the routes: the timed ones and the others, from the route's own order.
func route_flower(id: String, i: int) -> RefCounted:
	var spots: Dictionary = {
		"C10": {1: Vector2(21, 27)},
		"C8": {0: Vector2(26.5, 10), 1: Vector2(19.5, 10), 2: Vector2(16.5, 10), 3: Vector2(9.5, 10)},
		"C11": {1: Vector2(13, 13.5), 2: Vector2(17.5, 10.5), 3: Vector2(20.5, 10.5), 5: Vector2(42, 10.5), 7: Vector2(16.5, 4.5),
			11: Vector2(47.5, 5.5), 12: Vector2(48.5, 8.5), 13: Vector2(51.5, 10), 14: Vector2(54.5, 10), 15: Vector2(57.5, 8.5)},
	}
	var at := here(spots[id][i].x, spots[id][i].y)
	for f in arena.level.flowers:
		if f.home.distance_to(at) < 4.0:
			return f
	return null


func route_mover(id: String, i: int) -> RefCounted:
	var spots: Dictionary = {"C10": [Vector2(29, 13.5), Vector2(8, 23.5)], "C11": [Vector2(27, 22.5), Vector2(29, 12.5), Vector2(37, 4)], "ICE5": [Vector2(14, 2.5), Vector2(18, 11.5)]}
	var at := here(spots[id][i].x, spots[id][i].y)
	for m in arena.level.movers:
		if m.home.distance_to(at) < 4.0:
			return m
	return null


func do_step(step: Array, react: float) -> bool:
	var h := hero()
	var id: String = arena.screen.id
	match step[0]:
		"walk":
			return await walk(here(step[1], step[2]))
		"jump":
			await frames(int(react * 60.0))
			return await leap(func(): return here(step[1], step[2]))
		"flower":
			var f := route_flower(id, step[1])
			# Reacts to it opening, so it has nearly its whole time left.
			await until(func(): return not f.is_open() or h.fall_t > 0.0, 8.0)
			await until(func(): return f.is_open() or h.fall_t > 0.0, 8.0)
			await frames(int(react * 60.0))
			return h.fall_t <= 0.0 and await leap(func(): return f.at)
		"go":
			# Leaves this long before flower i opens, to be there when it does.
			var f := route_flower(id, step[1])
			await until(func(): return f.is_open(), 8.0)
			await until(func(): return not f.is_open() and f.opens_in() < step[2], 8.0)
			await frames(int(react * 60.0))
			return true
		"board":
			var m := route_mover(id, step[1])
			await until(func(): return m.gone == 0.0 and m.wait > 0.0, 40.0)
			await frames(int(react * 60.0))
			return await leap(func(): return m.at)
		"ride":
			var m := route_mover(id, step[1])
			return await until(func(): return m.gone >= m.length() or h.fall_t > 0.0, 20.0) and h.fall_t <= 0.0
		"vent":
			var v: RefCounted = arena.level.vents[step[1]]
			await until(func(): return v.state() != "calm" or h.fall_t > 0.0 or h.hurt_t > 0.0, 8.0)
			await until(func(): return v.state() == "calm" or h.fall_t > 0.0 or h.hurt_t > 0.0, 8.0)
			await frames(int(react * 60.0))
			return h.fall_t <= 0.0 and await leap(func(): return v.home)
	return false


## Plays a route. Returns "" or the step that went wrong.
func play(route: Array, react: float) -> String:
	for i in route.size():
		if not await do_step(route[i], react):
			return "step %d %s at %s" % [i, route[i], hero().position / arena.level.tile - Vector2(arena.screen.cells.position)]
	return ""


## Plays a route and tries again from the last solid ground after each fall.
func play_on(route: Array, react: float, tries: int) -> bool:
	var i := 0
	while i < route.size() and tries > 0:
		var ok := await do_step(route[i], react)
		if ok:
			i += 1
			continue
		tries -= 1
		stop()
		await until(func(): return hero().fall_t <= 0.0 and arena.defeat_t <= 0.0 and hero().hurt_t <= 0.0, 6.0)
		await frames(5)
		# Back to the last step that ended on the ground they came back to.
		while i > 0:
			i -= 1
			if route[i][-1] is String and route[i][0] in ["walk", "jump"] and here(route[i][1], route[i][2]).distance_to(hero().position) < arena.level.tile * 4.0:
				break
	return i >= route.size()


func press_x() -> void:
	Input.action_press("talk")
	await tap("attack")
	Input.action_release("talk")


func thing(kind: String, id: String) -> Node2D:
	for n in arena.npcs:
		if n.kind == kind and arena.level.screen_at(n.position).id == id:
			return n
	return null


func total_falls() -> int:
	return arena.falls.values().reduce(func(a, b): return a + b, 0)


# --- The pieces ---

func _map() -> void:
	var l: Node2D = arena.level
	check("Seven screens outside and all the rooms with no problems", l.screens.size() == 112 and l.problems.is_empty(), l.problems)
	check("Each way leads to one other screen", l.links.size() == 112 and l.ends.size() == 10, [l.links.keys(), l.ends])
	check("Sixteen moving platforms, two steam vents, three bridges, six crows", l.movers.size() == 16 and l.vents.size() == 2 and l.bridges.size() == 3 and l.perches.size() == 6)
	check("The inn, potions, the war hall and two tents", l.houses.size() == 5 and l.houses.filter(func(h): return h.door == "a").size() == 1)
	check("Two crown pieces to find", l.crowns.size() == 2 and l.crowns.map(func(c): return l.screen_at(c).id) == ["C11", "C4"])
	check("A wall of ice, and two of flame", l.barriers.filter(func(b): return not l.in_water(l.screen_at(l.middle(b.cells[0])))).map(func(b): return b.kind + l.screen_at(l.middle(b.cells[0])).id) == ["IC2", "ZC4", "ZLAB2", "ILAB3", "ILAB3", "ZC4"], l.barriers.filter(func(b): return not l.in_water(l.screen_at(l.middle(b.cells[0])))).map(func(b): return b.kind + l.screen_at(l.middle(b.cells[0])).id))
	check("Pyra and Rime are at the fork", arena._siblings().size() == 2 and l.screen_at(arena._middle()).id == "C11")
	for way in l.links:
		for side in l.links[way]:
			var spot: Array = l.arrival(way, side)
			var broken: bool = way in ["④", "㊴", "㊷", "㊸", "㊼", "㊾", "㋄", "㋅", "㋆", "㋇", "㋋", "㋐", "㋔", "㋘", "㋥", "㋤", "㋨", "㋳"]   # only reached once its cracked wall is, or the water
			check("Way %s arrives on solid ground" % way, l.is_safe(spot[0]) or broken, spot)
	var sizes := [0, 0, 0, 0]
	for f in l.flowers:
		sizes[f.width] += 1
	check("Small, medium and big flowers", sizes[1] > 5 and sizes[2] == 3 and sizes[3] == 5, sizes)
	check("Only small and medium flowers close", l.flowers.all(func(f): return (f.kind_of == "M") == (f.width == 3)))


func _platforms() -> void:
	var h := await on("C11", 37, 4)
	calm_crows()
	var m := route_mover("C11", 2)
	h.position = m.at + Vector2(8, 5)
	arena._rejoin()
	await until(func(): return m.gone >= m.length(), 12.0)
	check("A platform carries them all the way", h.position.distance_to(m.at + Vector2(8, 5)) < 2.0 and total_falls() == 0, h.position - m.at)
	check("  and the partner", arena.partner().position.distance_to(h.position) < 40.0)
	var turn := 0
	while m.gone >= m.length() and turn < 200:
		turn += 1
		await frames(1)
	check("It waits a second at the end", absi(turn - 60) <= 3, turn / 60.0)
	h = await on("C11", 27, 22.5)
	m = route_mover("C11", 0)
	h.position = m.at
	arena._rejoin()
	await until(func(): return m.gone > 20.0, 5.0)
	await tap("jump")
	await until(func(): return h.z <= 0.0, 2.0)
	check("Jumping in place lands back on it", h.position.distance_to(m.at) < 4.0, h.position - m.at)


func _flowers() -> void:
	var h := await on("C10", 14.5, 15)
	await frames(700)
	check("A big flower holds for as long as they like", h.fall_t <= 0.0 and total_falls() == 0)
	h = await on("C11", 16.5, 4.5)
	calm_crows()
	await until(func(): return h.fall_t > 0.0, 6.0)
	check("A small timed flower drops them when it curls", h.fall_t > 0.0)
	var f := route_flower("C11", 7)
	check("Small, medium and big are 42, 58 and 80 wide", f.size() == 42.0 and route_flower("C11", 1).size() == 58.0 and mine(arena.level.flowers).any(func(x): return x.size() == 80.0))


func _vents() -> void:
	var h := await on("C11", 5, 15.5)
	var v: RefCounted = arena.level.vents[0]
	var w: RefCounted = arena.level.vents[1]
	var both := 0
	for i in 420:
		both += int(v.state() == "blow" and w.state() == "blow")
		h.position = here(5, 11)
		await frames(1)
	check("The two vents never blow together", both == 0)
	h = await on("C11", 5, 15.5)
	var hp: int = h.hp
	await until(func(): return h.fall_t > 0.0, 5.0)
	check("Steam throws them off the stone", h.fall_t > 0.0)
	await until(func(): return h.fall_t <= 0.0, 2.0)
	await frames(3)
	check("  for one slot of health", h.hp == hp - 1, h.hp)


## Puts a crow in a call at someone standing on this kind of flower.
func _swoop_on(x: float, y: float) -> Node2D:
	var h := await on("C11", x, y)
	calm_crows()
	var c: Node2D = arena.slimes[0]
	c.home = h.position + Vector2(-90, 0)
	c.position = c.home
	c.state = "perch"
	c.state_t = 0.0
	c.ai_off = false
	# Straight to the call, from this side.
	F.put("crow_circle", 0.0)
	c.position = h.position + Vector2(-70, 0)
	for f in arena.level.flowers:
		f.clock = 0.0
	return c


func _crow() -> void:
	var c := await _swoop_on(20.5, 18)
	var h := hero()
	F.put("crow_circle", 2.0)
	c.position = c.home
	c.state = "perch"
	c.state_t = 0.0
	await until(func(): return c.state == "circle", 1.0)
	var low := 1000.0
	var turned := 0.0
	var last := (c.position - h.position).angle()
	var ticks := 0
	while c.state == "circle" and ticks < 400:
		ticks += 1
		await frames(1)
		var now := (c.position - h.position).angle()
		turned += absf(angle_difference(last, now))
		last = now
		low = minf(low, c.position.distance_to(h.position))
	check("It circles them once around before it calls", turned > TAU * 0.8 and low > 30.0 and c.state == "call", [turned / TAU, low])
	check("  and does nothing to them while it circles", h.hurt_t <= 0.0 and not c.bumped)
	c = await _swoop_on(20.5, 18)
	h = hero()
	c.state = "circle"
	c.state_t = 2.0
	h.position.y += 200.0
	h.fall_t = 0.0
	arena.start_fall(h)
	await frames(2)
	check("It waits above them when they fall", c.state == "circle" and c.state_t > 0.0, c.state)
	c = await _swoop_on(20.5, 18)
	h = hero()
	await frames(2)
	check("It calls and marks its line first", c.state == "call" and c.line_end.x > h.position.x)
	var t := 0
	while c.state == "call" and t < 200:
		t += 1
		await frames(1)
	check("The shadow shows for half a second", absi(t - 30) <= 3, t / 60.0)
	var from := h.position
	var hp: int = h.hp
	await until(func(): return c.bumped, 2.0)
	await frames(30)
	check("It bumps them about one tile, with no damage", absf(h.position.x - from.x - 24.0) < 5.0 and h.hp == hp, h.position.x - from.x)
	check("The middle of a big flower is safe from it", h.fall_t <= 0.0 and total_falls() == 0)
	check("It comes again by itself", await until(func(): return c.state == "call", 4.0))
	check("  and again", await until(func(): return c.state == "swoop", 4.0) and await until(func(): return c.state == "call", 4.0))
	c = await _swoop_on(20.5, 10.5)
	h = hero()
	await until(func(): return h.fall_t > 0.0, 3.0)
	check("On a small flower the bump knocks them off", h.fall_t > 0.0)
	c = await _swoop_on(20.5, 18)
	h = hero()
	await until(func(): return c.state == "swoop", 3.0)
	h.position.y += 30.0
	await until(func(): return c.state != "swoop", 3.0)
	check("Stepping out of its line works", not c.bumped)
	c = await _swoop_on(20.5, 18)
	h = hero()
	# The swoop is too quick to wait for, so this jumps as the call ends.
	await until(func(): return c.state == "call" and c.state_t < 0.1, 3.0)
	await tap("jump")
	await until(func(): return c.state == "swoop", 1.0)
	await until(func(): return c.state != "swoop", 3.0)
	check("Jumping over it works", not c.bumped and h.fall_t <= 0.0)
	c = await _swoop_on(20.5, 18)
	h = hero()
	await until(func(): return c.state == "swoop", 3.0)
	h.facing = Vector2.LEFT
	await until(func(): return c.position.distance_to(h.position) < 45.0, 2.0)
	await tap("attack")
	await frames(10)
	check("Hitting it breaks off the swoop", c.hp == 2 and not c.bumped, [c.hp, c.bumped])
	var before: int = arena.slimes.size()
	c.take_hit(1, Vector2.ZERO)
	c.take_hit(1, Vector2.ZERO)
	check("Three hits beat it", arena.slimes.size() == before - 1)
	h = await on("C11", 27, 10.5)
	var most := 0
	for i in 900:
		h.safe_t = 0.0
		most = maxi(most, arena.slimes.filter(func(s): return s.state in ["circle", "call", "swoop"]).size())
		await frames(1)
	check("Only one crow comes at a time", most == 1, most)


func _links() -> void:
	var h := await on("C10", 3, 8)
	Input.action_press("move_left")
	await until(func(): return arena.screen.id == "C8", 3.0)
	let_go()
	await frames(40)
	check("Petal Bridge leads into Fayrock", arena.screen.id == "C8" and h.position.x > here(40, 0).x and arena.level.is_safe(h.position))
	check("  with the partner, and the camera on the new screen", arena.partner().position.distance_to(h.position) < 40.0 and arena.cam.limit_right == int(arena.level.screen_box(arena.screen).end.x))
	Input.action_press("move_right")
	await until(func(): return arena.screen.id == "C10", 3.0)
	let_go()
	check("And back again", arena.screen.id == "C10")
	h = await on("C8", 2.5, 10)
	Input.action_press("move_left")
	await until(func(): return arena.screen.id == "C11", 3.0)
	let_go()
	await frames(40)
	check("The far side of Fayrock leads to Valley Fork", arena.screen.id == "C11" and arena.slimes.size() == 5, arena.slimes.size())
	h = await on("C11", 13, 11.5)
	await frames(60)
	check("Nothing at the fork shows either dungeon", arena.end_t <= 0.0 and arena.seen.is_empty())
	for way in [["C2", 43.0, 6.5, "7", "i", "ICE", 21.5, 4.5], ["C4", 12.0, 2.0, "8", "y", "FIRE", 29.5, 4.4]]:
		h = await on(way[0], way[1], way[2])
		await frames(30)
		var door: Vector2 = Vector2.INF
		for at in arena.level.links[way[3]]:
			if arena.level.screen_at(at) == arena.screen:
				door = at
		var view := Rect2(arena.cam.get_screen_center_position() - Vector2(240, 135), Vector2(480, 270))
		check("The dungeon in %s is out of sight at first" % way[0], not view.grow_side(SIDE_BOTTOM, 0).has_point(door) and not arena.seen.has(way[0]), [view, door])
		await walk(here(way[6], way[7]))
		check("  comes into view after a walk, blocked", arena.seen.has(way[0]) and arena.end_t > 0.0 and arena.end_words[1].begins_with("Only"), arena.end_words)
		Input.action_press("move_up")
		await frames(90)
		let_go()
		check("  and there is no way in without the ability", arena.screen.id == way[0] and not arena.reached.has(way[4]))
		var hero_of: String = "dani" if way[0] == "C2" else "angela"
		arena.challenges.learned["rime" if way[0] == "C2" else "pyra"] = true
		arena.lead_with("angela" if way[0] == "C2" else "dani")
		arena.learn(hero().who)
		h = hero()
		h.facing = Vector2.UP
		await tap("spell")
		await frames(60)
		check("  not even with the other one", arena.level.barriers.all(func(b): return not b.open))
		arena.challenges.learned["pyra" if way[0] == "C2" else "rime"] = true
		arena.lead_with(hero_of)
		arena.learn(hero_of)
		h = hero()
		await frames(5)
		await walk(here(way[6], way[7] + 0.6))
		h.facing = Vector2.UP
		await tap("spell")
		await frames(60)
		check("  The right one opens it", arena.level.barriers.filter(func(b): return b.open).size() == 1)
		Input.action_press("move_up")
		await until(func(): return arena.screen.id == way[5], 3.0)
		let_go()
		check("  and its door leads to its entrance", arena.screen.id == way[5] and arena.reached.has(way[4]))
		await frames(40)
		check("  on solid ground", arena.level.is_safe(h.position) and arena.end_t > 0.0)


func _talk() -> void:
	# Each fresh start makes the people again, so these are found by where they stand.
	for at in arena.npcs.filter(func(x): return not x.kind in ["post", "lever"]).map(func(x): return x.position):
		var id: String = arena.level.screen_at(at).id
		var h := await on(id, 10, 5 if id in ["ICE", "FIRE", "EARTH"] else 8)
		calm_crows()
		var n: Node2D = arena.npcs.filter(func(x): return x.position == at)[0]
		h.position = at + Vector2(0, 18)
		await frames(3)
		var task: bool = arena.has_task
		await press_x()
		check("The %s in %s talks" % [n.kind, id], arena.dialogue.active and arena.dialogue.full_text() != "", arena.dialogue.full_text().left(40))
		if n.kind == "mallow":
			check("  Mallow has his picture and gives the task", arena.dialogue.portrait_id() == "M" and arena.has_task and not task and ResourceLoader.exists("res://art/portraits/M.png"))
			arena.dialogue.close()
			await frames(3)
			await press_x()
			check("  and says something shorter after that", arena.dialogue.lines.size() == 1)
		arena.dialogue.close()
		arena.challenges.reset()
	for key in ["mallow_task", "mallow_again", "road_neighbor", "bridge_neighbor", "town_neighbor", "road_sign", "flower_sign", "valley_sign", "fork_sign", "frost_sign", "gate_sign", "camp_sign", "ember_sign", "ice_sign", "fire_sign"] + arena.dialogue.data["conversations"].keys().filter(func(k): return k.begins_with("pyra") or k.begins_with("rime") or k.ends_with("_scene")):
		for line in arena.dialogue.lines_for(key, "dani"):
			var room: float = 480.0 - 16.0 - (69.0 if line["portrait"] else 0.0) - 20.0
			var rows: int = arena.dialogue.wrap_text(line["text"], room, ThemeDB.fallback_font, 12).size()
			if rows > 3:
				check("Fits the box: " + line["text"], false, rows)
			if line["portrait"] and not ResourceLoader.exists("res://art/portraits/%s.png" % line["portrait"]):
				check("Has a picture: " + line["portrait"], false)


func _bridges() -> void:
	var h := await on("C10", 39.5, 7.5)
	Input.action_press("move_left")
	await until(func(): return h.fall_t > 0.0, 2.0)
	let_go()
	check("The bridge can't be used from the first side", h.fall_t > 0.0)
	h = await on("C10", 19.5, 7.6)
	await frames(75)
	check("It drops by itself on the Fayrock side", arena.level.bridges[0].down or arena.level.bridges[1].down)
	Input.action_press("move_right")
	check("  and is a straight walk back", await until(func(): return h.position.x > here(41, 0).x, 8.0) and total_falls() == 0)
	h = await on("C8", 3, 8)
	h.position = thing("post", "C8").position + Vector2(0, 18)
	await frames(3)
	await press_x()
	await frames(75)
	h.position = here(4.0, 7.5)
	arena._rejoin()
	Input.action_press("move_right")
	check("X at the post drops the one in Fayrock", await until(func(): return h.position.x > here(30, 0).x, 8.0) and total_falls() == 0)


func _spells() -> void:
	await on("C8", 45, 10)
	await tap("spell")
	await frames(30)
	check("Dani has no spell yet", hero().mp == hero().max_mp and not hero().spell_charging)
	arena.swap_hero()
	await tap("spell")
	await frames(5)
	check("Angela has Rose Thorn", hero().mp == hero().max_mp - 1)


func _music() -> void:
	for i in arena.SONGS.size():
		arena.play_song(i)
		check("%s loads and loops" % arena.SONGS[i][0], arena.player.playing and arena.player.stream.loop and arena.player.stream.get_length() > 45.0, "%.1f s" % arena.player.stream.get_length())
	arena.play_song(0)
	await on("C10", 3, 8)
	arena._go("1")
	await frames(60)
	check("It keeps playing between screens", arena.song == 0 and arena.player.playing and arena.screen.id == "C8")
	arena.paused = true
	await tap("spell_next")
	check("RB changes it on the pause screen", arena.song == 1)
	arena.paused = false
	arena.play_song(0)


func _start_over() -> void:
	for want in [[0, "C10"], [1, "C8"], [2, "C11"], [3, "C2"], [4, "C3"]]:
		fresh()
		F.put("start_at", want[0])
		arena.reset()
		await frames(3)
		check("Start over at %d is %s" % want, arena.screen.id == want[1] and arena.level.is_safe(hero().position))
	fresh()
	arena.panel.open()
	check("The tuning menu opens on the Labyrinth page and fits", F.PAGES[arena.panel.page] == "Labyrinth" and arena.panel.rows().size() <= 12)
	for ahead in [1, 2]:
		fresh()
		F.put("start_with", ahead)
		arena.reset()
		check("Starting with %s" % ["", "both abilities", "the rematches"][ahead], arena.spell_open("dani", 1) and arena.spell_open("angela", 1) and arena.level.siblings_at == ["", "C11", "C3"][ahead])
	fresh()
	arena.reset()
	check("  and starting over takes it all away", not arena.spell_open("dani", 1) and arena.level.siblings_at == "C11")
	arena.panel.close()


# --- The roads, without the crows ---

func _run(label: String, id: String, x: float, y: float, routes: Array) -> void:
	for react in [0.1, 0.3]:
		await on(id, x, y)
		calm_crows()
		watching = true
		partner_faults.clear()
		var wrong := ""
		for r in routes:
			if wrong == "":
				wrong = await play(r, react)
		watching = false
		check("%s, reacting in %.1f s" % [label, react], wrong == "" and total_falls() == 0, wrong)
		check("  the partner came along", partner_faults.is_empty(), partner_faults.slice(0, 3))


func _road_in() -> void:
	await _run("The road into Fayrock", "C10", 43.5, 8, [ROAD_IN])


func _crossing() -> void:
	await _run("The flower crossing", "C8", 40, 11, [CROSSING])


func _ice() -> void:
	await _run("The ice road", "C11", 45, 19, [TO_FORK, ICE_ROAD])
	await frames(40)
	check("  it leads to the snow", arena.screen.id == "C2")


func _fire() -> void:
	await _run("The fire road", "C11", 45, 19, [TO_FORK, FIRE_ROAD])
	await frames(40)
	check("  it leads to the camp", arena.screen.id == "C3")


func _crown() -> void:
	await _run("The way to the crown piece", "C11", 44, 4, [CROWN_ROAD])
	check("  and it is theirs", arena.level.crowns_taken.size() == 1 and arena.crowns == 1)
	check("The post is on that side", (await _use_post("C11")) and arena.level.bridges.any(func(b): return b.down))
	await frames(75)
	Input.action_press("move_up")
	await frames(20)
	let_go()
	await walk(here(58.5, 2.5))
	check("  and its bridge is a straight walk back", await walk(here(43, 2.5)) and total_falls() == 0, hero().position / 24.0 - Vector2(arena.screen.cells.position))


func _use_post(id: String) -> bool:
	var h := hero()
	h.position = thing("post", id).position + Vector2(0, 18)
	await frames(3)
	await press_x()
	return true


func _siblings() -> void:
	var h := await on("C11", 45, 19)
	arena.met = {}
	await frames(30)
	check("Nothing starts where they arrive", not arena.dialogue.active and arena.glide_t <= 0.0)
	await walk(here(43, 20.5))
	steer_to(here(36, 25.4), 2.0)
	await until(func(): return arena.glide_t > 0.0, 6.0)
	let_go()
	await until(func(): return arena.dialogue.active, 3.0)
	check("The argument starts by itself on the way past", arena.dialogue.active and arena.dialogue.speaker() == "Pyra")
	await frames(90)
	_everyone_shows()
	var count: int = arena.dialogue.lines.size()
	var pressed := await read_on()
	check("A goes through it", not arena.dialogue.active and pressed <= count * 2, pressed)
	await frames(90)
	check("The camera eases back", arena.cam.limit_bottom == int(arena.level.screen_box(arena.screen).end.y))
	check("Then they can walk past, and it doesn't start again", await walk(here(39.5, 25.4)) and await walk(here(27, 25.4)) and not arena.dialogue.active)
	h = await on("C3", 21, 9)
	arena.met = {}
	await frames(20)
	check("Nobody is home at the camp yet", not arena.dialogue.active and arena.glide_t <= 0.0 and await walk(here(21, 4)))
	var l: Node2D = arena.level
	for way in [["C2", "7", Vector2(45, 6)], ["C4", "8", Vector2(11, 2)]]:
		await on(way[0], way[2].x, way[2].y)
		var corner: Vector2i = arena.screen.cells.position
		var door := Vector2i(21, 3) if way[0] == "C2" else Vector2i(29, 4)
		check("%s starts as valley and ends in the dungeon's color" % way[0], l.dungeon_tint(corner + Vector2i(way[2])) < 0.1 and l.dungeon_tint(corner + door) > 0.95, [l.dungeon_tint(corner + Vector2i(way[2])), l.dungeon_tint(corner + door)])



func _everyone_shows() -> void:
	var view := Rect2(arena.cam.get_screen_center_position() - Vector2(240, 135), Vector2(480, 270 - 70))
	check("Everyone shows above the text box", (arena._siblings() + arena.heroes).all(func(n): return view.grow(-10).has_point(n.position)), view)


## Presses A until the talking stops. Returns how many times.
func read_on() -> int:
	var pressed := 0
	while arena.dialogue.active and pressed < 80:
		pressed += 1
		await tap("advance")
		await frames(2)
	return pressed


## Walks up to Pyra or Rime and presses X.
func talk_to(who: String) -> void:
	for n in arena._siblings():
		if n.sibling == who:
			hero().position = n.position + Vector2(0, 17)
	arena._rejoin()
	await frames(3)
	await press_x()


## Through the lines and the question into the game.
func accept() -> void:
	await read_on()
	await frames(20)
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	await until(func(): return arena.challenges.phase == "game", 2.0)
	await frames(30)


## Every orb in a hole.
func _fill(b: RefCounted) -> void:
	for i in b.holes.size():
		b.filled[i] = i
		b.home[i] = i


## Ends the game that is running, through its own ending.
func finish_game(won: bool) -> void:
	var g: Node2D = arena.challenges.game
	if g.has_method("_player_input"):
		await until(func(): return g.mode == "play", 4.0)
		if won:
			g.boards[0].score = g.goal
		elif g.go == 1:
			g.boards[1].score = g.goal
		else:
			g.boards[0].phase = "over"
	else:
		for round in 2:
			await until(func(): return g.mode == "play", 6.0)
			if g.kind == "clock" and not won:
				g.spent_before = 45.0
			else:
				for b in ([g.mine] if won else [g.theirs]):
					_fill(b)
			await until(func(): return g.mode != "play", 2.0)
			if g.kind == "clock" and not won:
				break
			await frames(5)
	await until(func(): return arena.challenges.phase in ["lines", "after", ""], 8.0)


func _challenge(who: String, second: bool) -> void:
	var c: Node = arena.challenges
	var hero_of := "dani" if who == "pyra" else "angela"
	var where := hero().position
	arena.lead_with("angela" if who == "pyra" else "dani")
	await talk_to(who)
	check("%s dares them" % who.capitalize(), arena.dialogue.active and c.phase == "lines" and arena.dialogue.speaker().to_lower() == who)
	await frames(5)
	_everyone_shows()
	await read_on()
	await frames(20)
	check("  and asks first", c.phase == "ask" and c.game == null)
	await tap("spell")
	await frames(3)
	check("  B says not now", c.phase == "" and hero().action == "")
	var before := hero().position
	Input.action_press("move_right")
	await frames(20)
	let_go()
	check("  and they can walk off", hero().position.x > before.x + 5.0)
	await talk_to(who)
	await accept()
	check("A starts the game with %s in front" % hero_of.capitalize(), c.game != null and hero().who == hero_of and arena.player.stream.get_length() < 25.0)
	check("  and the level holds still", c.holds())
	await until(func(): return c.game.mode == "play", 6.0)
	await tap("pause")
	await frames(3)
	check("  It can be paused", c.game.paused and not arena.paused)
	await tap("back" if who == "pyra" else "spell")
	await until(func(): return c.phase == "", 4.0)
	check("  and left, which isn't a loss", c.phase == "" and c.game == null and c.lost[who] == 0 and not c.cover.visible)
	for i in 2:
		if i == 0:
			await talk_to(who)
		await accept()
		await finish_game(false)
		check("Losing gets them teased", arena.dialogue.active and arena.dialogue.lines == arena.dialogue.lines_for(who + ("_teases" if i == 0 else "_eases"), hero_of), arena.dialogue.full_text())
		check("  with the ability still locked, and no harm done", not arena.spell_open(hero_of, 1) and hero().hp == hero().max_hp and c.lost[who] == i + 1)
	for h in arena.heroes:
		h.mp = 0.0
	await accept()
	check("  and straight on to another go", c.game != null and c.game.losses == 2)
	await until(func(): return c.game.mode == "play", 6.0)
	await finish_game(true)
	check("Winning shows the picture with what was learned", c.picture.visible and c.picture.texture.get_size() == Vector2(1920, 1080) and "learned" in arena.dialogue.full_text(), arena.dialogue.full_text())
	check("  with the jingle, and no song under it", arena.jingle_t > 0.0 and arena.jingle.playing and absf(arena.jingle.stream.get_length() - 5.0) < 0.2 and not arena.player.playing)
	var song_back := await until(func(): return arena.player.playing, 6.0)
	check("  and then the road's song is back", song_back and arena.jingle_t <= 0.0 and arena.player.stream.get_length() > 45.0)
	await read_on()
	await until(func(): return c.phase == "lines", 3.0)
	await frames(3)
	check("  then the sore loser", arena.dialogue.full_text() == "Fine. I wasn't trying." and arena.dialogue.lines == arena.dialogue.lines_for(who + ("_beaten_second" if second else "_beaten_first"), hero_of))
	check("  %s has it ready, with full magic for both" % hero_of.capitalize(), hero().spell_i == 1 and arena.spell_open(hero_of, 1) and arena.heroes.all(func(h): return h.mp == h.max_mp))
	await read_on()
	await frames(5)
	check("  and they can go", c.phase == "" and not c.picture.visible and not c.cover.visible and c.game == null)
	await talk_to(who)
	check("  %s has no second go for now" % who.capitalize(), arena.dialogue.lines == arena.dialogue.lines_for(who + "_after", hero_of))
	await read_on()
	await frames(3)
	check("  only words", c.phase == "")
	hero().position = where
	arena._rejoin()


func _beat_pyra_first() -> void:
	await on("C11", 34, 25.4)
	await _challenge("pyra", false)
	check("One win opens one dungeon", arena.spell_open("dani", 1) and not arena.spell_open("angela", 1))
	await tap("spell_next")
	check("Dani only turns to what is learned", hero().spell_i == 1)
	await tap("spell")
	await frames(5)
	check("Dani casts Inferno", hero().mp == hero().max_mp - 2)
	await frames(40)
	await _challenge("rime", true)
	await tap("spell_next")
	var thorn: int = hero().spell_i
	await tap("spell_next")
	check("Angela turns between Rose Thorn and Shatter Shot", thorn == 0 and hero().spell_i == 1)


func _beat_rime_first() -> void:
	await on("C11", 34, 25.4)
	await _challenge("rime", false)
	check("One win opens one dungeon", arena.spell_open("angela", 1) and not arena.spell_open("dani", 1))
	await _challenge("pyra", true)


## Real buttons in both games, and whole matches played to the end by the rivals' own brains.
func _games() -> void:
	await on("C11", 34, 25.4)
	var c: Node = arena.challenges
	await talk_to("pyra")
	await accept()
	var g: Node2D = c.game
	await until(func(): return g.mode == "play" and g.boards[0].phase == "fall", 6.0)
	var x: int = g.boards[0].at.x
	await tap("left")
	await frames(5)
	check("Left moves Dani's blocks", g.boards[0].at.x < x, [x, g.boards[0].at.x])
	var side: int = g.boards[0].side
	await tap("turn")
	check("A turns them", g.boards[0].side != side)
	g.testing = true
	var brain = c.Inferno.Rival.new()
	brain.board = g.boards[0]
	brain.speed = 6.0
	brain.slips = 0.0
	var ticks := 0
	while c.phase == "game" and ticks < 60 * 400:
		ticks += 1
		g.test_input = brain.step(1.0 / 60.0)
		await frames(1)
	check("A whole game of Inferno ends by itself", c.phase != "game" and c.won and g.boards[0].score >= 100, [ticks / 60.0, c.won])
	await until(func(): return c.phase == "lines" and arena.dialogue.active, 6.0)
	await read_on()
	await until(func(): return c.phase == "lines", 3.0)
	await read_on()
	await talk_to("rime")
	await accept()
	g = c.game
	await until(func(): return g.mode == "play", 6.0)
	Input.action_press("move_right")
	await frames(20)
	check("The stick tilts Angela's board", g.mine.tilt.x > 0.1, g.mine.tilt)
	let_go()
	g.auto_skill = 1.0
	g.autoplay = c.Shatter.Rival.new(g.mine, 1.0)
	ticks = 0
	while c.phase == "game" and ticks < 60 * 400:
		ticks += 1
		await frames(1)
	check("A whole race of Shatter Shot ends by itself", c.phase != "game" and maxi(g.wins, g.rival_wins) == 2, [ticks / 60.0, g.wins, g.rival_wins])


func _wager() -> void:
	fresh()
	await on("ICE", 9, 5.5)
	check("After one dungeon they are still at the fork", arena.level.siblings_at == "C11")
	arena.challenges.learned = {"pyra": true, "rime": true}
	for s in arena.level.screens:
		if s.id == "FIRE":
			hero().position = (Vector2(s.cells.position) + Vector2(10.5, 5.5)) * arena.level.tile
	arena._enter_screen()
	await frames(3)
	check("After both they go back to their camp, boards and all", arena.level.siblings_at == "C3" and arena._siblings().size() == 2 and arena.level.screen_at(arena._middle()).id == "C3" and "camp" in arena.end_words[1])
	for s in arena.level.screens:
		if s.id == "C3":
			hero().position = (Vector2(s.cells.position) + Vector2(40, 9)) * arena.level.tile
	arena._enter_screen()
	arena._rejoin()
	arena.met.erase("C3")
	await walk(here(20.5, 9.5))
	steer_to(here(20.5, 6), 2.0)
	await until(func(): return arena.dialogue.active, 4.0)
	let_go()
	check("The wager comes up by itself", arena.dialogue.active and arena.dialogue.lines == arena.dialogue.lines_for("wager_scene", "dani"))
	await frames(60)
	_everyone_shows()
	await read_on()
	var c: Node = arena.challenges
	for who in ["rime", "pyra"]:
		await talk_to(who)
		await read_on()
		check("%s's question is a bet" % who.capitalize(), c.phase == "ask" and c.question().begins_with("Bet"))
		await accept()
		check("  on the crown piece challenge", (c.game.go == 2) if who == "pyra" else (c.game.kind == "clock"))
		var pieces: int = arena.crowns
		await finish_game(false)
		check("Losing it only gets a gloat and another go", arena.dialogue.lines == arena.dialogue.lines_for(who + "_gloats", "dani") and arena.crowns == pieces and hero().hp == hero().max_hp, arena.dialogue.full_text())
		await accept()
		await finish_game(true)
		check("Winning it makes them pay up", arena.dialogue.lines == arena.dialogue.lines_for(who + "_pays", "dani"), arena.dialogue.full_text())
		await read_on()
		await frames(5)
		check("  with a crown piece", arena.crowns == pieces + 1 and arena.end_t > 0.0 and c.phase == "")
		await talk_to(who)
		await read_on()
		await frames(3)
		check("  only once", c.phase == "" and arena.crowns == pieces + 1)


func _gate() -> void:
	var h := await on("C2", 41, 11)
	Input.action_press("move_down")
	await frames(90)
	let_go()
	check("The snow gate is shut at first", arena.screen.id == "C2")
	await _use_post_lever()
	await walk(here(41, 11))
	Input.action_press("move_down")
	await until(func(): return arena.screen.id == "C3", 4.0)
	let_go()
	await frames(40)
	check("The lever opens it, and it leads to the camp", arena.screen.id == "C3" and arena.level.is_safe(h.position))
	await walk(here(40.5, 9))
	await walk(here(12, 10))
	await walk(here(12, 12.4))
	Input.action_press("move_down")
	await until(func(): return arena.screen.id == "C4", 4.0)
	let_go()
	check("The camp leads on to Ember Rise", arena.screen.id == "C4")


func _use_post_lever() -> void:
	hero().position = thing("lever", "C2").position + Vector2(0, -18)
	await frames(3)
	await press_x()


## The crows on, and nobody dodging. It should cost falls but still be possible.
func _with_crows() -> void:
	await on("C10", 43.5, 8)
	check("The road in with its crow and no dodging", await play_on(ROAD_IN, 0.3, 6), arena.falls_line())
	await on("C11", 45, 19)
	check("The ice road with its crows and no dodging", await play_on(TO_FORK, 0.3, 6) and await play_on(ICE_ROAD, 0.3, 25), arena.falls_line())
	await on("C11", 44, 4)
	check("The crown piece with its crow and no dodging", await play_on(CROWN_ROAD, 0.3, 25), arena.falls_line())


# --- Pictures ---

## Only draws the few frames before each picture. This relies on --fixed-fps, and would
## have to go if the game ever used GPU particles.
func snap(label: String) -> void:
	RenderingServer.render_loop_enabled = true
	await frames(5)
	await super.snap(label)
	RenderingServer.render_loop_enabled = false


func _take_shots() -> void:
	DirAccess.make_dir_recursive_absolute("user://shots")
	RenderingServer.render_loop_enabled = false
	await on("C10", 42, 9.5)
	await frames(40)
	await snap("01_road_in")
	await on("C10", 28.5, 18.7)
	await frames(40)
	await snap("01b_ledges")
	await on("C10", 25.5, 27)
	await until(func(): return arena.slimes[0].state == "call", 5.0)
	await frames(30)
	await snap("02_crow_calls")
	await on("C10", 19.5, 7.6)
	await frames(70)
	await snap("03_bridge")
	await on("C8", 41, 7.8)
	await frames(30)
	await snap("04_town")
	hero().position = thing("mallow", "C8").position + Vector2(0, 18)
	arena._rejoin()
	await frames(20)
	await press_x()
	await frames(200)
	await snap("05_mallow")
	arena.dialogue.close()
	await on("C11", 27, 18)
	arena.has_task = true
	await frames(40)
	await snap("06_shared_road")
	await on("C11", 13, 11.5)
	await frames(40)
	await snap("07_fork")
	await on("C11", 44, 4.4)
	await frames(60)
	await snap("08_crown_road")
	await on("C11", 59, 5)
	await frames(60)
	await snap("08b_crown")
	await on("C11", 5, 12.4)
	await until(func(): return arena.level.vents[0].state() == "blow", 6.0)
	await frames(12)
	await snap("09_fire_road")
	await on("C11", 27, 10.5)
	await frames(100)
	await snap("10_ice_first")
	var h := await on("C11", 37, 4)
	h.position = route_mover("C11", 2).at
	arena._rejoin()
	await until(func(): return arena.slimes.any(func(s): return s.state == "swoop"), 12.0)
	await frames(8)
	await snap("11_long_platform")
	h = await on("C10", 14.5, 15)
	arena.slimes[0].position = h.position + Vector2(66, 0)
	arena.slimes[0].home = h.position + Vector2(90, 0)
	arena.slimes[0].state_t = 0.0
	await until(func(): return arena.slimes[0].state == "circle", 3.0)
	await frames(50)
	await snap("12_circling")
	for shot in [["C2", 43, 6.5, "15_frost_start"], ["C2", 21.5, 4.2, "16_ice_dungeon"], ["C3", 40, 9, "17_camp_road"], ["C3", 21, 8.5, "17b_camp"], ["C2", 32, 6, "23_ice_halfway"], ["C4", 20, 5, "24_fire_halfway"],
		["C4", 12, 2.5, "18_ember_start"], ["C4", 29.5, 4.6, "19_fire_dungeon"], ["ICE", 11.5, 7.5, "20_ice_entrance"], ["FIRE", 10.5, 5.5, "21_fire_entrance"], ["C2", 40, 9, "22_gate"]]:
		await on(shot[0], shot[1], shot[2])
		await frames(40)
		await snap(shot[3])
	await _challenge_shots()
	arena.dialogue.close()
	arena.paused = true
	await frames(5)
	await snap("13_pause")
	arena.paused = false
	arena.panel.open()
	await frames(5)
	await snap("14_sliders")


## The argument, both games, both pictures and the wager.
func _challenge_shots() -> void:
	await on("C11", 39, 25.4)
	arena.met = {}
	await until(func(): return arena.dialogue.active, 3.0)
	await frames(200)
	await snap("30_argument")
	for i in 14:
		await tap("advance")
		await frames(60)
	arena.dialogue.close()
	await frames(90)
	await snap("31_fork_bank")
	for who in ["pyra", "rime"]:
		var c: Node = arena.challenges
		await talk_to(who)
		await frames(200)
		await snap("32_%s_dare" % who)
		await read_on()
		await frames(20)
		await snap("33_%s_asks" % who)
		await accept()
		await until(func(): return c.game.mode == "play", 6.0)
		await frames(240)
		await snap("34_%s_game" % who)
		await tap("pause")
		await frames(3)
		await snap("34b_%s_pause" % who)
		await tap("pause")
		await finish_game(false)
		await frames(200)
		await snap("35_%s_teases" % who)
		await accept()
		await finish_game(true)
		await frames(200)
		await snap("36_%s_picture" % who)
		await read_on()
		await until(func(): return c.phase == "lines", 3.0)
		await frames(120)
		await snap("37_%s_sore" % who)
		await read_on()
	for shot in [["C2", 21.5, 5.0, "pyra", "38_ice_wall"], ["C4", 29.5, 5.0, "rime", "39_flame_wall"]]:
		var h := await on(shot[0], shot[1], shot[2], Vector2.UP)
		await frames(40)
		await snap(shot[4])
		arena.challenges.learned[shot[3]] = true
		arena.lead_with("dani" if shot[3] == "pyra" else "angela")
		arena.learn(hero().who)
		h = hero()
		h.facing = Vector2.UP
		await tap("spell")
		await frames(12)
		await snap(shot[4] + "_hit")
	await on("C4", 40.5, 12.6)
	await frames(40)
	await snap("40_cave")
	fresh()
	F.put("start_with", 2)
	F.put("start_at", 4)
	arena.reset()
	hero().position = here(20.5, 8)
	arena._rejoin()
	await until(func(): return arena.dialogue.active, 3.0)
	await frames(200)
	await snap("41_wager")
	await read_on()
	await talk_to("rime")
	await accept()
	await until(func(): return arena.challenges.game.mode == "play", 6.0)
	await frames(60)
	await snap("42_rematch")
	await finish_game(true)
	await read_on()
	await frames(20)
	await snap("43_crown")


## The longest jump there is, a full run and a late press, must not skip a part of a road.
## [screen, the edge to leave from, the ground nobody should reach from there]
const TOO_FAR := [
	["C10", 26.2, 12.7, 20.6, 13.4], ["C10", 26.2, 10.3, 20.6, 8.6], ["C10", 26.2, 18.2, 20.8, 16.8], ["C10", 20.7, 16.8, 26.2, 18.2],
	["C10", 30, 20.8, 30.5, 26.3], ["C10", 10, 24.2, 10, 17.7],
	["C11", 24.5, 24.2, 24.5, 18.7], ["C11", 19.4, 24.2, 16.6, 19.5], ["C11", 20.5, 24.2, 20.5, 18.7], ["C11", 15.5, 16.2, 15.5, 10.6],
	["C11", 28, 10.2, 28, 4.5], ["C11", 42, 12.2, 42.5, 7], ["C11", 44.2, 4.8, 48.5, 8.5], ["C11", 54.5, 9.8, 58.6, 5.6],
]


func _skips() -> void:
	for s in TOO_FAR:
		var made := 0
		var far := 0.0
		for late in range(0, 16):
			var h := await on(s[0], s[1], s[2])
			calm_crows()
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
				far = maxf(far, h.position.distance_to(here(s[1], s[2])))
			let_go()
			await frames(8)
			made += int(h.fall_t <= 0.0 and total_falls() == 0 and h.position.distance_to(here(s[1], s[2])) > arena.level.tile * 2.0)
		check("No jump from %s %s to %s" % [s[0], Vector2(s[1], s[2]), Vector2(s[3], s[4])], made == 0, [made, far])


## Jared saw the picture jump sideways on the ledge above Pyra and Rime.
func _camera() -> void:
	for x in [39.6, 42.0, 44.2]:
		await on("C11", x, 13)
		calm_crows()
		var last: Vector2 = arena.cam.get_screen_center_position()
		var most := 0.0
		for y in [15.6, 12.4, 15.6, 12.4]:
			for i in 60:
				steer_to(here(x, y), 2.5)
				await frames(1)
				var now: Vector2 = arena.cam.get_screen_center_position()
				most = maxf(most, now.distance_to(last))
				last = now
		check("The camera glides on the ledge above the siblings", most < 4.0, most)
