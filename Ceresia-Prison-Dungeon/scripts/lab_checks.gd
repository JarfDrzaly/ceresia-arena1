extends "res://scripts/dark_checks.gd"
## Plays Stolzar's Labyrinth through the real input actions and checks the results.
## Run with:  godot --headless --fixed-fps 60 --path . -- --lab-selftest
## Add --part=route to run one part. With --lab-shots instead (and without --headless), it
## saves pictures to user://shots.


const LabImp = preload("res://scripts/umbragen_imp.gd")


func _ready() -> void:
	await frames(5)
	if shots:
		await _take_shots()
		get_tree().quit()
		return
	var parts := {"map": _lab_map, "starts": _lab_starts, "rings": _rings_route, "powder": _powder_route, "flood": _flood_route, "shaft": _shaft_route, "blind": _blind_route, "rapids": _rapids_route, "engine": _engine_route, "seal": _seal_route, "foes": _lab_foes, "trialdani": _trial.bind("dani"), "trialangela": _trial.bind("angela"), "stoldani": _stol.bind("dani"), "stolangela": _stol.bind("angela"), "wyvdani": _wyv.bind("dani"), "wyvangela": _wyv.bind("angela"), "losing": _lab_lose, "moves": _moves, "whole": _whole_end, "stuck": _never_stuck}
	var wanted := parts.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			wanted = Array(a.trim_prefix("--part=").split(","))
	for key in wanted:
		unhurt = false
		await parts[key].call()
		let_go()
	print("Labyrinth checks: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


func lab_is(n: int) -> bool:
	return arena.screen.id == "LAB%d" % n


## Puts a tool in hand: 1 Latchline, 2 Springheels, 3 lantern, 0 bombs.
func tool(i: int) -> void:
	for n in 4:
		if arena.tool_display.selected.x != i:
			await tap("swap_item")
			await frames(2)


func _lab_map() -> void:
	F.reset_all()
	arena.reset()
	var l: Node2D = arena.level
	check("The rooms load with no problems", l.problems.is_empty(), l.problems)
	check("Two keys, two amulets, three braziers", l.lab_keys.size() == 2 and l.lab_amulets.size() == 2 and l.lab_braziers.size() == 3, [l.lab_keys, l.lab_amulets, l.lab_braziers.size()])
	check("One star stone, one powder line, both cells", l.risers.any(func(b): return b.room == "LAB9" and b.cells.size() == 4) and l.powder_line.size() == 7 and l.cell_wall.cells.size() == 2, [l.powder_line.size(), l.cell_wall.cells])
	l.skip_to_lab(4)
	for way in "㋪㋫㋬㋭㋮㋯㋰㋱㋲㋳":
		check("Way %s leads somewhere" % way, l.links.has(way))
		for from in l.links.get(way, []):
			var spot: Array = l.arrival(way, from)
			check("  and arrives where they can be in room %s" % l.screen_at(spot[0]).id, l.is_safe(spot[0]) and l.screen_at(spot[0]) != l.screen_at(from), [l.at(spot[0]), l.look_at_cell(l.cell_of(spot[0]))])
	for page in F.PAGES.size():
		if F.PAGES[page].begins_with("Labyrinth"):
			arena.panel.page = page
			check("Tuning page %d fits" % page, arena.panel.rows().size() <= 12, arena.panel.rows().size())
	arena.reset()


func _lab_starts() -> void:
	F.reset_all()
	arena.reset()
	await frames(3)
	check("The game starts at the Iron Gate", lab_is(1), arena.screen.id)
	var rooms := [1, 5, 2, 3, 5, 4, 7, 11, 6, 8, 5, 9, 9, 10, 10, 10, 12, 12]
	for i in rooms.size():
		await in_room(108 + i)
		check("Start at %d is room %d" % [108 + i, rooms[i]], lab_is(rooms[i]) and arena.level.is_safe(hero().position), [arena.screen.id, where(), arena.level.at(hero().position)])
		check("  with its song and nine slots", arena.song == arena.lab_song and hero().max_hp == 9 and hero().hp == 9 and arena.tool_display.bombs > 0, [arena.song, hero().max_hp, hero().hp, arena.tool_display.bombs])
	for i in [86, 90, 76, 66, 97, 105]:
		await in_room(i)
		check("Start at %d still goes to an older dungeon" % i, not arena.in_lab and hero().max_hp == 6, [arena.screen.id, hero().max_hp])


## Casts a spell of this hero, whichever comes first in their list at this place.
func spell(who: String, i: int, dir: Vector2) -> void:
	arena.lead_with(who)
	var h := hero()
	h.spell_i = i
	h.facing = dir
	await until(func(): return h.action == "" and h.z <= 0.0 and h.hurt_t <= 0.0, 2.0)
	await tap("spell")
	await frames(30)


# --- The way through, room by room, enemies taken away ---

func _rings_route() -> void:
	await in_room(108)
	var l: Node2D = arena.level
	if not await door(10.5, 0.3, "LAB5"):
		return
	quiet()
	check("Both gates are shut", l.at(here(15.5, 4.5)) == "#" and l.at(here(15.5, 16.5)) == "#" and l.at(here(15.5, 20.5)) == "#")
	await path([[3.5, 22.0], [3.5, 14.0], [2.0, 12.5]])
	await door(0.3, 12.5, "LAB2")
	quiet()
	await in_room(112)
	quiet()
	check("With two keys the first gate is open, the inner ones aren't", l.at(here(15.5, 4.5)) == "." and l.at(here(15.5, 16.5)) == "#")
	await path([[3.5, 12.5], [3.5, 2.5], [15.5, 2.5], [15.5, 6.5], [6.5, 6.5], [6.5, 16.0]])
	await door(6.5, 18.5, "LAB4")
	await in_room(112)
	quiet()
	await path([[3.5, 12.5], [3.5, 2.5], [15.5, 2.5], [15.5, 6.5], [24.5, 6.5], [24.5, 16.0]])
	await door(24.5, 18.5, "LAB6")
	await in_room(118)
	quiet()
	check("With both seals the inner gates are open", l.at(here(15.5, 16.5)) == "." and l.at(here(15.5, 20.5)) == ".")
	await path([[15.5, 14.0]])
	await door(15.5, 12.4, "LAB9")


func _powder_route() -> void:
	await in_room(110)
	var l: Node2D = arena.level
	quiet()
	await path([[18.0, 6.5]])
	await spell("angela", 1, Vector2.LEFT)
	check("Room 2: Shatter Shot breaks the wall of flame", await until(func(): return l.at(here(16.5, 6.5)) == ".", 2.0), [say(), hero().spell_i])
	await path([[12.0, 6.5], [9.4, 6.5]])
	check("  both cells are walled up", l.at(here(7.5, 3.5)) == "#" and l.at(here(7.5, 9.5)) == "#")
	await tool(0)
	hero().facing = Vector2.LEFT
	await tap("use_tool")
	await frames(5)
	await path([[13.0, 6.5]])
	check("  one bomb by the powder opens both", await until(func(): return l.cell_wall.open, 6.0) and l.at(here(7.5, 3.5)) == "." and l.at(here(7.5, 9.5)) == ".", [say(), arena.tool_display.bombs])
	await path([[9.5, 9.5], [6.0, 9.5], [3.5, 9.5]])
	check("  the key", l.keys_got.has("LAB2"), say())
	await path([[6.0, 9.5], [9.5, 9.5], [9.5, 3.5], [6.0, 3.5], [3.5, 3.5]])
	check("  and gold", l.gold_got.size() >= 1, l.gold_got)


func _flood_route() -> void:
	await in_room(111)
	var l: Node2D = arena.level
	quiet()
	var h := hero()
	await path([[2.5, 2.5], [4.0, 2.5]])
	check("Room 3: swimming goes under the arch", await path([[14.0, 1.6]]) and hero().swimming, where())
	check("  and past the whirlpool, along the wall", await path([[18.5, 1.4], [20.6, 2.5]]) and h.fall_t <= 0.0, [where(), h.fall_t])
	check("  up the steps onto the ledge", await path([[23.0, 2.5]]) and arena.high, [where(), arena.high])
	await path([[23.9, 3.9]])
	await spell("dani", 1, Vector2.DOWN)
	check("  Inferno melts the ice", await until(func(): return l.at(here(23.5, 5.5)) != "#", 2.0), l.at(here(23.5, 5.5)))
	await path([[24.0, 6.5], [24.5, 8.3]])
	check("  the key", l.keys_got.has("LAB3"), where())
	await path([[23.0, 10.4], [23.0, 12.5]])
	check("  down into the river back", h.swimming and not arena.high, [where(), h.swimming])
	await path([[13.0, 12.0], [12.5, 10.6]])
	await spell("dani", 1, Vector2.UP)
	await path([[12.5, 8.6], [12.5, 7.6]])
	check("  gold behind the second ice", l.gold_got.size() == 1, where())
	await path([[12.5, 10.6], [12.0, 12.0], [4.0, 12.5], [3.0, 8.0]])
	await door(0.3, 7.5, "LAB5")
	await in_room(111)
	quiet()
	await path([[4.0, 2.5]])
	await tool(2)
	hero().facing = Vector2.RIGHT
	Input.action_press("use_tool")
	var dry := false
	for i in 130:
		await frames(1)
		dry = dry or where().x > 12.1 and where().x < 12.9 and not hero().swimming
	check("  running over the water doesn't fit under it", not dry, where())
	let_go()


func _shaft_route() -> void:
	await in_room(113)
	var l: Node2D = arena.level
	quiet()
	await tool(1)
	for hop in [[23.4, 13.5, Vector2.LEFT], [16.5, 13.3, Vector2.UP]]:
		await path([[hop[0], hop[1]]])
		var got := await throw_line(hop[2])
		print("   hop to ", got, " ", say())
	check("Room 4: two throws to the north island", where().y < 8.0, where())
	await path([[14.7, 5.5]])
	check("  roots in the way", l.at(here(13.5, 5.5)) == "#")
	await spell("angela", 0, Vector2.LEFT)
	check("  Rose Thorn opens them", await until(func(): return l.at(here(13.5, 5.5)) == ".", 2.0), l.at(here(13.5, 5.5)))
	await path([[17.3, 4.5]])
	var side := await throw_line(Vector2.RIGHT)
	check("  the gold island", side.x > 21.8 and hero().fall_t <= 0.0, [side, say()])
	await path([[25.4, 4.5]])
	check("  has gold", l.gold_got.size() == 1, where())
	await path([[25.4, 5.7]])
	var back := await throw_line(Vector2.DOWN)
	check("  and a way back", back.y > 12.0, [back, say()])
	for hop in [[23.4, 13.5, Vector2.LEFT], [16.5, 13.3, Vector2.UP]]:
		await path([[hop[0], hop[1]]])
		await throw_line(hop[2])
	await path([[15.0, 5.5], [10.4, 5.5]])
	var last := await throw_line(Vector2.LEFT)
	check("  the last throw", last.x < 5.0, [last, say()])
	await path([[2.5, 2.0]])
	await door(2.5, 0.3, "LAB7")
	await in_room(114)
	quiet()
	await path([[3.5, 17.0]])
	await door(3.5, 18.7, "LAB4")
	await tool(1)
	await path([[4.2, 5.5]])
	var home := await throw_line(Vector2.RIGHT)
	check("  and the way home", home.x > 9.0, [home, say()])

func _blind_route() -> void:
	await in_room(114)
	var l: Node2D = arena.level
	quiet()
	check("Room 7: nothing but the drop without light", l.at(here(8.5, 14.5)) == "~")
	await tool(3)
	await path([[6.3, 14.5]])
	check("  the lantern shows floor", arena.tool_display.lantern and l.at(here(7.5, 14.5)) == ".")
	await path([[10.2, 14.5], [10.5, 13.0], [13.5, 13.0], [16.0, 13.5]])
	check("  to the middle island", where().x > 15.5, where())
	await path([[18.5, 13.5]])
	await spell("dani", 0, Vector2.RIGHT)
	check("  an arrow lights the brazier out there", await until(func(): return l.lit_l.has(0) or l.lit_l.has(1) or l.lit_l.has(2), 3.0), l.lit_l)
	await path([[16.0, 12.0], [16.0, 8.0], [10.5, 8.0], [10.0, 5.5], [9.5, 4.0]])
	check("  to the north island", where().y < 4.8, where())
	await path([[8.0, 3.0]])
	await spell("dani", 0, Vector2.LEFT)
	check("  the second", await until(func(): return l.lit_l.size() == 2, 3.0), l.lit_l)
	check("  and the hole is still shut", l.at(here(7.5, 4.5)) == ".")
	await path([[14.2, 2.5]])
	check("  a false wall opens in the light", l.at(here(15.5, 2.5)) == ".", l.at(here(15.5, 2.5)))
	await path([[16.5, 2.5]])
	await spell("dani", 0, Vector2.RIGHT)
	check("  the third breaks the west seal", await until(func(): return l.west_seal(), 3.0) and l.at(here(7.5, 4.5)) == "~", [l.lit_l, l.at(here(7.5, 4.5))])
	await path([[12.0, 2.5], [9.5, 2.9]])
	await tool(0)
	hero().facing = Vector2.UP
	await tap("use_tool")
	await path([[12.8, 3.8]])
	check("  a bomb opens the tomb", await until(func(): return l.tomb_wall.open, 5.0), say())
	await path([[9.5, 3.0]])
	if not await door(9.5, 0.4, "LAB11"):
		return
	await path([[6.5, 3.8]])
	await frames(10)
	check("Room 11: the Heart Amulet", arena.gift == "heart", arena.gift)
	arena.give_amulet("dani")
	await frames(60)
	check("  makes ten", hero().max_hp == 10, hero().max_hp)
	await door(6.5, 9.7, "LAB7")
	await path([[9.5, 3.5], [8.8, 4.5]])
	await door(7.5, 4.5, "LAB5")
	check("  the hole drops into the inner ring", await until(func(): return hero().z <= 0.0 and not arena.landing, 3.0) and where().distance_to(Vector2(15.5, 18.5)) < 1.0 and hero().modulate.a == 1.0, where())


func _rapids_route() -> void:
	await in_room(116)
	var l: Node2D = arena.level
	quiet()
	await tool(2)
	await path([[2.5, 7.5]])
	hero().facing = Vector2.RIGHT
	Input.action_press("use_tool")
	await until(func(): return where().x > 4.6, 3.0)
	await tap("jump")
	await until(func(): return where().x > 10.0, 3.0)
	let_go()
	check("Room 6: a running jump over the shaft", where().x > 9.0 and hero().fall_t <= 0.0, where())
	unhurt = true
	await path([[14.0, 10.0]])
	unhurt = false
	hero().safe_t = 0.0
	var hp: int = hero().hp
	await until(func(): return l.storm_now()[0] == "strike", 9.0)
	await frames(20)
	check("  a rubber pad is safe from the strike", hero().hp == hp, [hero().hp, hp])
	await until(func(): return l.storm_now()[0] == "hum", 9.0)
	await path([[14.0, 8.0]])
	hero().safe_t = 0.0
	await until(func(): return l.storm_now()[0] == "strike", 9.0)
	await frames(20)
	check("  the storm floor isn't", hero().hp < hp, [hero().hp, hp])
	unhurt = true
	await path([[21.0, 7.5]])
	hero().facing = Vector2.RIGHT
	await tool(2)
	Input.action_press("use_tool")
	await until(func(): return where().x > 29.5, 4.0)
	let_go()
	check("  a run breaks the cracked gold", where().x > 29.0 and l.at(here(28.5, 7.5)) == ".", where())
	await path([[31.2, 7.5]])
	await frames(10)
	check("  the Magic Amulet", arena.gift == "magic", arena.gift)
	arena.give_amulet("dani")
	await frames(40)
	await path([[27.0, 7.5], [25.5, 1.5]])
	await door(25.5, 0.3, "LAB8")


func _engine_route() -> void:
	await in_room(117)
	var l: Node2D = arena.level
	quiet()
	await path([[6.5, 8.5]])
	check("Room 8: the floor is live", l.at(here(10.5, 8.5)) == "z")
	await spell("angela", 2, Vector2.RIGHT)
	check("  the Prowler freezes it", l.at(here(8.5, 8.5)) == ".", [l.at(here(8.5, 8.5)), hero().spell_i])
	check("  across the first", await path([[15.5, 8.5]]), where())
	await frames(280)
	check("  it thaws again", l.at(here(10.5, 8.5)) == "z")
	await path([[16.8, 8.5]])
	await spell("angela", 2, Vector2.RIGHT)
	check("  and the second", await path([[25.0, 8.5], [26.5, 5.5], [26.5, 4.8]]), where())
	await frames(5)
	check("  the switch breaks the east seal", l.engine_off and l.at(here(26.5, 12.5)) == "~", [where(), l.engine_off, l.at(here(26.5, 12.5))])
	await path([[27.5, 10.0], [26.5, 11.3]])
	await door(26.5, 12.5, "LAB5")
	arena.level.skip_to_lab(3)


func _seal_route() -> void:
	await in_room(120)
	var l: Node2D = arena.level
	check("Room 9 after the trial: the throne door is open", not l.way_shut("㋳", "LAB9") and arena.guard == null)
	await path([[6.5, 2.8]])
	check("  a fountain on the ledge", hero().hp == hero().max_hp and arena.high, [hero().hp, arena.high])
	await path([[10.0, 3.0], [13.0, 3.0], [13.0, 6.6]])
	check("  down is a step", where().y > 5.8 and not arena.high, [where(), arena.high])
	await path([[13.0, 4.0]])
	check("  up isn't", where().y > 4.0 and not arena.high, where())
	await path([[13.0, 7.0]])
	await cast_star()
	check("  the star stones rise", await until(func(): return l.star_up > 0.0, 3.0), l.star_up)
	await frames(60)
	await path([[13.0, 7.5]])
	check("  from the floor they are walls", where().y > 5.9 and not arena.high, where())
	arena.lead().position = here(13.0, 5.0)
	await frames(400)
	await frames(300)
	await path([[13.0, 5.0]])
	await cast_star()
	check("  standing on them lifts", await until(func(): return arena.high, 3.0), arena.high)
	check("  and up to the throne door", await path([[13.0, 3.0], [12.5, 1.6]]), where())
	await door(12.5, 0.3, "LAB10")


# --- Fights ---

## How bad it is to be at this spot now or soon. 0 is safe.
func danger(p: Vector2) -> float:
	var bad := 0.0
	for n in arena.hazards:
		var soon: float = clampf(1.2 - (n.warn - n.t) * 0.5, 0.35, 1.0)
		match n.kind:
			"beam":
				if n._off_line(p, n.at, n.to) < n.wide + 9.0:
					bad += soon * 3.0
			"orbs":
				if n.t > n.fly * 0.6:
					for pair in n._pairs():
						if n._off_line(p, pair[0], pair[1]) < 17.0:
							bad += soon * 2.0
			"meteor", "slam":
				if p.distance_to(n.at) < n.reach + 8.0:
					bad += soon * (4.0 - 2.0 * p.distance_to(n.at) / n.reach)
			"fire":
				if n.box.grow(8.0).has_point(p):
					bad += soon * (3.0 + (n.box.size.x / 2.0 - absf(p.x - n.box.get_center().x)) / 60.0)
			"shot":
				if n._off_line(p, n.at, n.at + n.way * 70.0) < 15.0:
					bad += 1.5
	var box: Rect2 = arena.level.screen_box(arena.screen).grow(-32.0)
	if not box.has_point(p):
		bad += 6.0
	for s in arena.slimes:
		if s is LabImp and s.state in ["warn", "swoop"] and Geometry2D.get_closest_point_to_segment(p, s.position, s.goal).distance_to(p) < 24.0:
			bad += 2.0
	if arena.screen.id == "LAB9" and p.y < here(0, 5.4).y:
		bad += 6.0
	return bad


func must_jump() -> bool:
	var h := hero()
	for n in arena.hazards:
		var k: float = n.t - n.warn
		match n.kind:
			"ring":
				var gap: float = h.position.distance_to(n.at) - n.reach
				if k > -0.05 and gap > -4.0 and gap < 34.0:
					return true
			"sweep":
				if k > -0.1:
					var a: float = n._ray().angle_to(h.position - n.at) * n.turn
					if a > 0.0 and a < 0.5:
						return true
			"claw":
				if n.box.grow_individual(0, 6, 0, 6).has_point(h.position) and k > -0.1 and absf(h.position.x - n.claw_x()) < 105.0 and (h.position.x - n.claw_x()) * n.turn > -10.0:
					return true
	return false


## One tick of play: away from what is coming, otherwise to the goal, and a blow if in reach.
func step_fight(goal: Vector2, target: Node2D, reach := 30.0) -> void:
	var h := hero()
	var best := Vector2.ZERO
	var least := INF
	for i in 17:
		var way := Vector2.ZERO if i == 0 else Vector2.from_angle(i * TAU / 16.0)
		var cost := 0.0
		for far in [14.0, 45.0, 100.0]:
			cost += danger(h.position + way * far) * (60.0 if far < 20.0 else 40.0)
			if i == 0:
				cost += 0.0
		cost += (h.position + way * 20.0).distance_to(goal) * 0.4
		if cost < least:
			least = cost
			best = way
	if target and h.position.distance_to(target.position) < reach and danger(h.position) < 0.5:
		stop()
		h.facing = h.position.direction_to(target.position)
		if h.action == "" and h.z <= 0.0:
			await tap("attack")
	elif best == Vector2.ZERO or h.position.distance_to(goal) < 6.0 and danger(h.position) < 0.5:
		stop()
	else:
		steer_to(h.position + best * 60.0, 3.0)
	if must_jump():
		Input.action_press("jump")
		await frames(2)
		Input.action_release("jump")
	await frames(1)


## Fights until it is over. The one who fights has six slots of health added back only by the numbers.
func run_fight(who: String, boss: Callable, limit: float, aim: Callable) -> Array:
	arena.lead_with(who)
	var lost := 0
	var was: int = hero().hp
	var t := 0
	var start := Engine.get_physics_frames()
	while boss.call() and t < limit * 60.0:
		if arena.dialogue.active:
			stop()
			await hear_out()
		var h := hero()
		if h.hp < was:
			lost += was - h.hp
			h.hp = h.max_hp   # a loss is counted, not suffered
			if verbose:
				print("   hurt ", was - h.max_hp, " at ", where(), " by ", arena.hazards.filter(func(n): return n.hit).map(func(n): return n.kind), " z ", h.z, " ", arena.slimes.map(func(s): return s.state), " ", snappedf(t / 60.0, 0.1))
		was = h.hp
		await aim.call()
		t = Engine.get_physics_frames() - start
	let_go()
	return [not boss.call(), snappedf(t / 60.0, 0.1), lost]


var verbose := OS.get_cmdline_user_args().has("--verbose")


func _trial(who: String) -> void:
	await in_room(119)
	var g: Node2D = arena.guard
	await tool(3)
	var r := await run_fight(who, func(): return arena.guard != null, 260.0, func():
		var imps: Array = arena.slimes.filter(func(s): return s is LabImp)
		if g.state == "open":
			await step_fight(g.position, g, 38.0)
		elif g.state == "hide" and not imps.is_empty():
			imps.sort_custom(func(a, b): return a.position.distance_to(hero().position) < b.position.distance_to(hero().position))
			await step_fight(imps[0].position, imps[0])
		elif g.state == "dark":
			if not arena.tool_display.lantern:
				await lantern_up()
			var spots: Array = g.others + [g.position]
			spots.sort_custom(func(a, b): return a.distance_to(hero().position) < b.distance_to(hero().position))
			await step_fight(spots[0], null)
		else:
			var mid := here(12.5, 9.7)
			await step_fight(mid + mid.direction_to(hero().position) * 75.0, null))
	check("%s beats the Trial Guardian" % who, r[0], [r[1], "s, lost", r[2]])
	check("  the door opens, no Imps are left", arena.level.trial_won and arena.slimes.is_empty() and not arena.level.way_shut("㋳", "LAB9"), arena.slimes.size())


func lantern_up() -> void:
	arena.tool_display.hold_item(3)
	arena.tool_display.lantern = true


func _stol(who: String) -> void:
	await in_room(121)
	await frames(5)
	check("Stolzar speaks first", arena.dialogue.active and arena.dialogue.full_text().contains("two girls"), say())
	await hear_out()
	var s: Node2D = arena.stolzar
	s.take_hit(4, Vector2.UP)
	check("  a blow goes through the ghost", s.hp == s.full, s.hp)
	var r := await run_fight(who, func(): return arena.stolzar != null and arena.stolzar.state != "kneel", 260.0, func():
		if s.open():
			await step_fight(s.position, s)
		else:
			await step_fight(here(12.5, 8.5), null))
	check("%s beats Stolzar" % who, r[0], [r[1], "s, lost", r[2]])


func _wyv(who: String) -> void:
	await in_room(124)
	var w: Node2D = arena.wyvern
	var r := await run_fight(who, func(): return arena.wyvern != null and arena.wyvern.state != "fall", 300.0, func():
		if w.open():
			await step_fight(w.position + Vector2(0, 26), w, 40.0)
		else:
			await step_fight(here(12.5, 5.0), null))
	check("%s beats the wyvern" % who, r[0], [r[1], "s, lost", r[2]])


## What each attack does to someone who stands still.
func _moves() -> void:
	await in_room(121)
	await frames(5)
	await hear_out()
	arena.stolzar.ai_off = true
	var h := hero()
	for one in [["beam", {"at": here(5, 8), "to": here(20, 8)}, 2], ["meteor", {"at": here(12.5, 8), "warn": 0.3, "reach": 100.0, "damage": 5}, 5], ["fire", {"box": Rect2(here(9, 5), Vector2(200, 200)), "damage": 4}, 4],
			["claw", {"box": Rect2(here(1, 6.5), Vector2(576, 72)), "damage": 3}, 3], ["ring", {"at": here(8, 8), "reach": 10.0, "damage": 3}, 3], ["orbs", {"at": here(12, 4), "spots": [here(10, 8), here(15, 8), here(12, 12)]}, 2],
			["shot", {"at": here(9, 8), "way": Vector2.RIGHT}, 2], ["sweep", {"at": here(9, 8), "way": Vector2.UP, "live": 2.0, "reach": 200.0, "damage": 3}, 3]]:
		await put(12.5, 8.0)
		h.hp = h.max_hp
		h.safe_t = 0.0
		h.vel = Vector2.ZERO
		await frames(20)
		h.position = here(12.5, 8.0)
		arena.add_hazard(one[0], one[1])
		await until(func(): return arena.hazards.is_empty(), 9.0)
		check("Standing still in the %s costs %d" % [one[0], one[2]], h.hp == h.max_hp - one[2], h.max_hp - h.hp)


func _lab_lose() -> void:
	for one in [[119, "LAB5", "the Guardian"], [121, "LAB9", "Stolzar"], [124, "LAB12", "the wyvern"]]:
		await in_room(one[0])
		await frames(5)
		await hear_out()
		for h in arena.heroes:
			h.hp = 1
			h.safe_t = 0.0
		hero().hurt(1, Vector2.ZERO)
		await frames(10)
		hero().safe_t = 0.0
		hero().hurt(1, Vector2.ZERO)
		check("Losing to %s" % one[2], await until(func(): return arena.defeat_t <= 0.0 and hero().hp > 1, 5.0) and arena.screen.id == one[1], arena.screen.id)
		await frames(20)
		check("  leaves nothing behind", arena.hazards.is_empty() and (arena.wyvern != null) == (one[1] == "LAB12") and arena.guard == null and arena.stolzar == null and arena.level.is_safe(hero().position), [arena.hazards.size(), where()])
		if one[0] != 124:
			check("  and the way in is open", not arena.level.way_shut("㋯" if one[0] == 119 else "㋳", arena.screen.id))


## From Stolzar's last blow to the gate.
func _whole_end() -> void:
	await in_room(123)
	await frames(5)
	await hear_out()
	arena.stolzar._enter("walk", 3.0)
	arena.stolzar.take_hit(9, Vector2.UP)
	check("He kneels", arena.stolzar.state == "kneel" and arena.level.stolzar_down)
	await until(func(): return arena.dialogue.active, 5.0)
	check("  and says so", say().contains("knees") or arena.dialogue.full_text().contains("knees"), arena.dialogue.full_text())
	await hear_out()
	var before := Vector2.ZERO
	await until(func(): return arena.level.north_gone, 5.0)
	before = arena.on_screen(hero().position)
	check("The north half falls", arena.level.at(here(12.5, 4.5)) == "~" and arena.level.at(here(12.5, 7.5)) == ".")
	await until(func(): return arena.screen.id == "LAB12", 6.0)
	await frames(2)
	check("The change of rooms can't be seen", arena.on_screen(hero().position).distance_to(before) < 8.0, [before, arena.on_screen(hero().position)])
	await until(func(): return arena.dialogue.active, 6.0)
	await hear_out()
	check("The wyvern fight begins", await until(func(): return arena.scene.is_empty() and arena.wyvern.state == "orbs", 6.0) and arena.lab_tune == "boss-stolzar", [arena.lab_tune, arena.scene.size()])
	await until(func(): return arena.wyvern.state == "rest", 20.0)
	unhurt = true
	arena.wyvern.take_hit(99, Vector2.UP)
	check("  and ends", arena.level.wyvern_down)
	await until(func(): return arena.dialogue.active, 6.0)
	await hear_out()
	check("  back at the gate", await until(func(): return arena.screen.id == "LAB1" and arena.fade_t <= 0.0, 12.0), arena.screen.id)
	await path([[10.5, 3.0]])
	await door(10.5, 0.3, "LAB5")


## Every enemy of the labyrinth can hit and can be beaten, in its own room.
func _lab_foes() -> void:
	for one in [[109, 0], [109, 1], [109, 2], [110, 0], [110, 1], [110, 2], [111, 0], [113, 0], [114, 0], [116, 0], [117, 0]]:
		await in_room(one[0])
		var foes: Array = arena.slimes.duplicate()
		var s: Node2D = foes[one[1]]
		var name_of: String = s.get_script().resource_path.get_file().get_basename() + (" (cobalt)" if s.get("red") or s.modulate != Color.WHITE else "")
		quiet_but(s)
		for way in [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]:
			var spot: Vector2 = s.position + way * 44.0
			if arena.level.is_safe(spot):
				hero().position = spot
				arena._rejoin()
				arena.high = arena.level.tall(spot)
				break
		if s.get("no_hook") != null and "lit" in s:
			lantern_up()
		var h := hero()
		var hit := await until(func(): return h.hp < h.max_hp, 14.0)
		check("%s in %s hits someone who stands there" % [name_of, arena.screen.id], hit, [h.hp, s.state, where()])
		unhurt = true
		var t := 0
		var who := ["dani", "angela"]
		while is_instance_valid(s) and arena.slimes.has(s) and t < 40:
			t += 1
			for k in arena.heroes:
				k.hp = k.max_hp
			await until(func(): return not is_instance_valid(s) or s.state in ["rest", "open", "slam", "jolt", "hover", "plod", "stunned", "walk", "come", "guard", "sleep", "drift"], 3.0)
			if not is_instance_valid(s) or not arena.slimes.has(s):
				break
			arena.lead_with(who[t % 2])
			var behind: Vector2 = -s.look_dir if "look_dir" in s else -s.dir if s.dir != Vector2.ZERO else Vector2.DOWN
			for way in [behind, behind.orthogonal(), -behind.orthogonal(), -behind]:
				if arena.level.is_safe(s.position + way * 24.0) or arena.level.tall(s.position + way * 24.0):
					hero().position = s.position + way * 24.0
					break
			arena.high = arena.level.tall(hero().position)
			hero().facing = hero().position.direction_to(s.position)
			if t % 4 == 1:
				Input.action_press("attack")
				await frames(55)
				Input.action_release("attack")
			else:
				await tap("attack")
			await frames(22)
		check("  and can be beaten", not is_instance_valid(s) or not arena.slimes.has(s), [t, s.hp if is_instance_valid(s) else 0])
		await frames(30)
		unhurt = false
	await in_room(109)
	await path([[15.5, 22.0]])
	arena.slimes[0].take_hit(99, Vector2.UP)
	await door(15.5, 24.7, "LAB1")
	await path([[10.5, 2.0]])
	await door(10.5, 0.3, "LAB5")
	check("What was beaten on the rings stays gone", arena.slimes.size() == 2, arena.slimes.size())


## Without magic or bombs, a pot in the room gives back what the room asks for.
func _never_stuck() -> void:
	for one in [[110, "bomb"], [110, "magic"], [111, "magic"], [113, "magic"], [114, "magic"], [117, "magic"], [120, "magic"]]:
		await in_room(one[0])
		quiet()
		unhurt = true
		for round_no in 2:
			for p in arena.pots.duplicate():
				if not p.broken:
					p.smash()
			for d in arena.drops:
				d.dead = true
			for h in arena.heroes:
				h.mp = 0.0
			if one[1] == "bomb":
				arena.tool_display.bombs = 0
				for h in arena.heroes:
					h.mp = float(h.max_mp)
			await until(func(): return arena.pots.any(func(p): return not p.broken), 30.0)
		var whole: Array = arena.pots.filter(func(p): return not p.broken)
		check("%s in %s: a pot mends" % [one[1], arena.screen.id], not whole.is_empty(), arena.pots.size())
		if whole.is_empty():
			continue
		arena.break_pot(whole[0])
		await frames(3)
		check("  and holds it", arena.drops.any(func(d): return d.kind == one[1]), arena.drops.map(func(d): return d.kind))


func _take_shots() -> void:
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps; snap() turns it on
	var groups := {"rooms": _shoot_lab_rooms, "later": _shoot_lab_later, "guard": _shoot_trial, "stolzar": _shoot_stolzar, "fall": _shoot_fall_l, "wyvern": _shoot_wyvern}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			await groups[a.trim_prefix("--only=")].call()


func put(x: float, y: float) -> void:
	hero().position = here(x, y)
	arena._rejoin()
	arena.partner().modulate.a = 1.0
	arena.high = arena.level.tall(hero().position)
	await frames(2)


func _shoot_lab_rooms() -> void:
	for spot in [[108, "lab01", 10.5, 6.0], [109, "lab05-gate", 15.5, 6.5], [110, "lab02", 12.0, 6.0], [111, "lab03", 23.5, 5.0], [111, "lab03-west", 9.0, 8.0], [113, "lab04", 15.5, 14.5], [115, "lab11", 6.5, 6.0], [116, "lab06", 14.5, 7.5]]:
		await in_room(spot[0])
		await put(spot[2], spot[3])
		await frames(130)
		still()
		await snap(spot[1])


func _shoot_lab_later() -> void:
	for spot in [[118, "lab05-inner", 15.5, 14.0], [117, "lab08", 15.5, 8.0], [120, "lab09-after", 12.5, 9.0]]:
		await in_room(spot[0])
		quiet()
		await put(spot[2], spot[3])
		await frames(130)
		await snap(spot[1])
	await in_room(114, 5.5, 14.5)
	await snap("lab07-dark")
	await tool(3)
	await frames(60)
	await snap("lab07-light")


func when(cond: Callable, label: String, seconds := 14.0) -> void:
	if not await until(cond, seconds):
		print("NEVER ", label)
	await snap(label)


func hazard(kind: String, from: float, to: float) -> bool:
	return arena.hazards.any(func(n): return n.kind == kind and n.t - n.warn >= from and n.t - n.warn <= to)


func _shoot_trial() -> void:
	await in_room(119, 12.5, 13.0)
	unhurt = true
	var g: Node2D = arena.guard
	await when(func(): return hazard("sweep", 0.5, 0.6), "trial-light")
	await when(func(): return g.state == "dark" and hazard("ring", 0.5, 0.6), "trial-dark")
	g._enter("sink", 0.0)
	await when(func(): return g.state == "leap" and g.state_t < 0.4, "trial-stone")
	g.hp = 10
	g._enter("sink", 0.0)
	await when(func(): return g.state == "hide" and g.state_t < 10.5, "trial-imps")


func _shoot_stolzar() -> void:
	await in_room(121, 12.5, 10.0)
	await frames(10)
	await snap("stolzar-meets")
	await hear_out()
	unhurt = true
	var s: Node2D = arena.stolzar
	await when(func(): return hazard("beam", -0.3, -0.2), "stolzar-beam-warns")
	await when(func(): return hazard("beam", 0.1, 0.2), "stolzar-beam")
	await when(func(): return hazard("orbs", 0.5, 0.6), "stolzar-orbs", 20.0)
	await when(func(): return hazard("meteor", -0.5, -0.4), "stolzar-meteor", 20.0)
	await when(func(): return s.state == "walk" and s.state_t < 2.4, "stolzar-open")
	s.hp = 20
	await when(func(): return arena.hazards.size() > 2 and hazard("meteor", -0.5, -0.1), "stolzar-late", 40.0)


func _shoot_fall_l() -> void:
	await in_room(121, 12.5, 10.0)
	await frames(10)
	await hear_out()
	arena.stolzar.hp = 1
	arena.stolzar._enter("walk", 3.0)
	arena.stolzar.take_hit(1, Vector2.UP)
	await until(func(): return arena.dialogue.active, 5.0)
	await snap("fall-1")
	await hear_out()
	await when(func(): return arena.level.north_crack > 0.8, "fall-2")
	await when(func(): return arena.level.north_gone and arena.stolzar and arena.stolzar.sink > 0.3, "fall-3")
	await when(func(): return arena.stolzar and arena.stolzar.sink >= 1.0 and arena.scene.size() < 6, "fall-4")
	await when(func(): return arena.wyvern != null, "fall-5")
	await when(func(): return arena.wyvern.rise > 0.5, "fall-6")
	await when(func(): return arena.dialogue.active, "fall-7")


func _shoot_wyvern() -> void:
	await in_room(124, 12.5, 5.0)
	unhurt = true
	var w: Node2D = arena.wyvern
	await frames(60)
	await snap("wyvern-1")
	await when(func(): return hazard("orbs", 0.5, 0.6), "wyvern-orbs")
	await when(func(): return hazard("fire", -0.4, -0.3), "wyvern-fire-warns")
	await when(func(): return hazard("fire", 0.2, 0.3), "wyvern-fire")
	await when(func(): return w.state == "rest", "wyvern-rest")
	await put(3.0, 6.0)
	await frames(20)
	await snap("wyvern-rest-far")
	await when(func(): return hazard("claw", -0.3, -0.2), "wyvern-claw-warns")
	await when(func(): return hazard("claw", 0.3, 0.4), "wyvern-claw")

