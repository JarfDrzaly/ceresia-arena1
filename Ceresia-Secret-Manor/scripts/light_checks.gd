extends "res://scripts/water_checks.gd"
## Plays the Light Dungeon through the real input actions and checks the results.
## Run with:  godot --headless --fixed-fps 60 --path . -- --light-selftest
## Add --part=route to run one part. With --light-shots instead (and without --headless), it
## saves pictures to user://shots. The others keep their own: --water-, --hideout-, --earth-,
## --fire-, --ice- and --roads-selftest.

const Wisp = preload("res://scripts/halo_wisp.gd")
const Sentry = preload("res://scripts/choir_sentry.gd")
const Avain = preload("res://scripts/avain_skirmisher.gd")


func _ready() -> void:
	F.other_defaults = {"start_at": 66.0}   # as before the Windom Dungeon was here
	await frames(5)
	if shots:
		await _take_shots()
		get_tree().quit()
		return
	var parts := {"map": _light_map, "starts": _light_starts, "route": _light_route, "routefoes": _light_route_foes, "river": _river, "ram": _ram_checks, "plates": _plates, "tools": _tools_here,
		"wisp": _wisp, "sentry": _sentry, "avain": _avain, "pair": _pair_checks, "pairfight": _pair_fight, "pairangela": _pair_angela, "pairlose": _pair_lose, "tower": _tower, "solar": _solar_checks, "solarfight": _solar_fight, "solarangela": _solar_angela, "solarlose": _solar_lose}
	var wanted := parts.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			wanted = Array(a.trim_prefix("--part=").split(","))
	for key in wanted:
		unhurt = false
		await parts[key].call()
		let_go()
	print("Light Dungeon checks: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


func let_go() -> void:
	super.let_go()
	Input.action_release("use_tool")
	Input.action_release("jump")


func clear_foes() -> void:
	if foes_stay:
		return
	for s in arena.slimes.duplicate():
		if s != arena.solar and not (arena.pair and arena.pair.members.has(s)):
			arena.slimes.erase(s)
			s.queue_free()


## Runs this way with the Springheels and jumps `early` pixels before every drop, until
## `done` says so. Then lets go.
func spring(dir: Vector2, done: Callable, early := 12.0, seconds := 6.0) -> bool:
	stop()
	await until(func(): return hero().hurt_t <= 0.0 and hero().z <= 0.0, 1.0)
	var h := hero()
	h.facing = dir
	Input.action_press("use_tool")
	await frames(2)
	var ok := false
	for i in int(seconds * 60.0):
		h = hero()
		if done.call():
			ok = true
			break
		if h.fall_t > 0.0 or arena.fade_t > 0.0 or i > 25 and not arena.tool_display.running():
			break
		if h.z <= 0.0 and arena.tool_display.running() and arena.tool_display.run_wind <= 0.0 and arena.level.is_pit(h.position + dir * early) and arena.level.deck_at(h.position + dir * early) == null:
			Input.action_press("jump")
		else:
			Input.action_release("jump")
		await frames(1)
	Input.action_release("use_tool")
	Input.action_release("jump")
	await until(func(): return hero().z <= 0.0 or arena.fade_t > 0.0, 1.0)
	if done.call():
		ok = true
	return ok


func past_x(x: float) -> Callable:
	return func(): return where().x >= x


func before_x(x: float) -> Callable:
	return func(): return where().x <= x


func before_y(y: float) -> Callable:
	return func(): return where().y <= y


## A plain jump over the drop ahead, at full walking speed.
func hop(x: float, y: float) -> bool:
	var ok := await run_jump(here(x, y))
	stop()
	return ok


func _light_map() -> void:
	F.reset_all()
	arena.reset()
	var l: Node2D = arena.level
	check("The rooms load with no problems", l.problems.is_empty(), l.problems)
	var plates := [l.sun_plates["LIGHT7"].size(), l.sun_plates["LIGHT10"].size(), l.sun_plates["LIGHT8"].size(), l.sun_plates["LIGHT9"].size()]
	check("Three gates, twelve sun plates, a bell, two amulets, one fountain", l.gates.size() == 7 and plates == [3, 4, 3, 2] and l.bell != Vector2.ZERO and l.light_amulets.size() == 2 and l.springs.has("LIGHT3"), [l.gates.size(), plates])
	check("Three doors are shut at first", ["㋅", "㋄", "㋆", "㋇"].all(func(w): return l.way_shut(w, "LIGHT3")) and l.way_shut("㋋", "LIGHT10"))
	l.skip_to_light(true, true, true, true)
	for way in "㋁㋂㋃㋄㋅㋆㋇㋈㋉㋊㋋":
		check("Way %s leads somewhere" % way, l.links.has(way))
		for from in l.links.get(way, []):
			var spot: Array = l.arrival(way, from)
			check("  and arrives where they can be in room %s" % l.screen_at(spot[0]).id, not l.solid(spot[0]) and not l.is_pit(spot[0]) and l.screen_at(spot[0]) != l.screen_at(from), l.at(spot[0]))
	for page in [25, 26, 27, 28]:
		arena.panel.page = page
		check("Tuning page %d fits" % page, arena.panel.rows().size() <= 12, arena.panel.rows().size())
	arena.reset()


func _light_starts() -> void:
	F.reset_all()
	arena.reset()
	await frames(3)
	check("The game starts on the Cloud Stair", arena.screen.id == "LIGHT1")
	var rooms := [1, 3, 2, 5, 7, 4, 10, 6, 9, 8]
	for i in rooms.size():
		await in_room(66 + i)
		check("Start at %d is room %d" % [66 + i, rooms[i]], arena.screen.id == "LIGHT%d" % rooms[i] and arena.level.is_safe(hero().position), [arena.screen.id, where()])
		check("  with its song and the right tool", arena.song == 11 and arena.tool_display.selected.x == (2 if i >= 4 else 1) and arena.spell_open("dani", 1) and arena.spell_open("angela", 0), [arena.song, arena.tool_display.selected])
	await in_room(52)
	check("The Water Dungeon keeps the Latchline and its song", arena.tool_display.selected.x == 1 and arena.song == 10 and not arena.in_sun, [arena.tool_display.selected, arena.song])
	F.put("start_at", 16)
	arena.reset()
	await frames(3)
	check("The Fire Dungeon has no tool at first", arena.tool_display.selected.x < 0 and arena.song != 11, [arena.tool_display.selected, arena.song])


func _light_route_foes() -> void:
	foes_stay = true
	await _light_route()
	foes_stay = false


## The whole way, with nothing in it that hurts. The fights have their own parts.
func _light_route() -> void:
	await in_room(66)
	unhurt = true
	var l: Node2D = arena.level
	await walk(here(10.5, 11.4))
	check("A plain jump up to the middle landing", await hop(10.5, 8.2), where())
	check("  and up to the door", await hop(10.5, 3.2), where())
	if not await door(10.5, 0.3, "LIGHT3"):
		return
	check("The fountain is here", l.springs.has("LIGHT3"))
	await walk(here(20, 10.8))
	await walk(here(2, 12.5))
	if not await door(0.3, 12.5, "LIGHT2"):
		return
	clear_foes()
	await walk(here(21.6, 6.5))
	check("Room 2: over to the first pillar", await hop(18.0, 6.5), where())
	await walk(here(16.4, 7.0))
	var m: RefCounted = l.movers.filter(func(d): return l.screen_at(d.home).id == "LIGHT2")[0]
	await until(func(): return m.at.x > here(14.8, 0).x and m.wait > 0.5, 12.0)
	await ride_on(m)
	check("  onto the platform", l.deck_at(hero().position) == m, where())
	await until(func(): return m.at.x < here(11.2, 0).x and m.wait > 0.3, 12.0)
	await hop(8.4, 7.0)
	check("  off on the far pillar", l.at(hero().position) == "." and where().x < 10.0, where())
	check("  and on", await hop(3.6, 7.2), where())
	await walk(here(3.5, 6.4))
	check("  up to the last ledge", await hop(3.5, 3.2), where())
	if not await door(4.5, 0.3, "LIGHT5"):
		return
	await walk(here(6.5, 12.5))
	check("They have no Springheels yet", not l.heels_taken and arena.tool_display.selected.x == 1)
	await walk(here(4.5, 9.9))
	await until(func(): return arena.dialogue.active, 8.0)
	check("The Springheels", l.heels_taken and arena.dialogue.active and arena.dialogue.full_text().contains("Springheels"))
	await hear_out()
	await until(func(): return not arena.challenges.holds(), 4.0)
	await frames(5)
	check("  are in their hands", arena.tool_display.selected == Vector2i(2, 0), arena.tool_display.selected)
	await walk(here(1.6, 11.5))
	check("  and clear the four-tile gap", await spring(Vector2.RIGHT, past_x(13.5)) and hero().fall_t <= 0.0, where())
	await walk(here(17.5, 12.6))
	check("The gate breaks", await spring(Vector2.UP, before_y(4.5)) and l.gates.values().has(true), where())
	if not await door(17.5, 0.3, "LIGHT7"):
		return
	clear_foes()
	check("The way back to the court is shut", l.way_shut("㋄", "LIGHT7"))
	await walk(here(1.6, 10.5))
	check("One run lights all three plates", await spring(Vector2.RIGHT, past_x(23.3)), [where(), l.glow["LIGHT7"]])
	check("  and their light is out", not arena.pair.on)
	for s in arena.pair.members.duplicate():
		s._enter("open", 2.0)
		s.take_hit(99, Vector2.ZERO)
	await frames(5)
	check("Beaten, two ways open", l.pair_beaten and not l.way_shut("㋄", "LIGHT7") and not l.way_shut("㋅", "LIGHT3"))
	await walk(here(23.3, 14.8))
	await walk(here(13.5, 14.8))
	await walk(here(13.5, 12.0))
	check("The alcove: a run north", await spring(Vector2.UP, before_y(2.6)), where())
	await walk(here(13.5, 1.6))
	await frames(40)
	check("  the Magic Amulet", arena.gift == "magic", arena.gift)
	arena.give_amulet("dani")
	await frames(60)
	check("  and back", await spring(Vector2.DOWN, func(): return where().y > 7.5), [where(), say()])
	await walk(here(13.5, 14.5))
	await walk(here(28.5, 14.9))
	if not await door(28.5, 16.7, "LIGHT3"):
		return
	await walk(here(7.0, 5.0))
	await walk(here(7.0, 12.5))
	await walk(here(20, 12.5))
	if not await door(27.7, 12.5, "LIGHT4"):
		return
	clear_foes()
	await walk(here(1.6, 2.5))
	check("Over the first river", await spring(Vector2.RIGHT, past_x(13.4)) and l.at(hero().position) == ".", where())
	await walk(here(13.6, 4.5))
	check("Over the second", await spring(Vector2.RIGHT, past_x(25.3)) and l.at(hero().position) == ".", where())
	await walk(here(28.5, 2.0))
	if not await door(28.5, 0.3, "LIGHT10"):
		return
	check("The door north is shut", l.way_shut("㋋", "LIGHT10"))
	await walk(here(1.6, 12.5))
	check("One run over three suns", await spring(Vector2.RIGHT, past_x(22.4)), [where(), l.glow["LIGHT10"]])
	await walk(here(22.5, 13.0))
	check("  then north to the fourth", await spring(Vector2.UP, before_y(3.8)), [where(), l.glow["LIGHT10"]])
	await frames(3)
	check("  opens the door", l.dial_done and not l.way_shut("㋋", "LIGHT10"), l.glow["LIGHT10"])
	await walk(here(22.5, 2.0))
	if not await door(22.5, 0.3, "LIGHT6"):
		return
	clear_foes()
	await walk(here(26.5, 11.5))
	check("The first gate from the east", await spring(Vector2.LEFT, before_x(16.0)), where())
	await walk(here(16.5, 9.6))
	await walk(here(16.5, 4.5))
	await spring(Vector2.LEFT, func(): return l.bell_rung)
	check("Over the gap, through the gate and into the bell", l.bell_rung, where())
	await frames(20)
	check("  the way to the court is open", not l.way_shut("㋆", "LIGHT6") and not l.way_shut("㋇", "LIGHT3"))
	await walk(here(3.5, 8.0))
	if not await door(0.3, 8.5, "LIGHT3"):
		return
	await walk(here(14.5, 6.0))
	if not await door(14.5, 0.3, "LIGHT8"):
		return
	check("The Solar Guardian waits, and speaks", arena.solar != null and arena.dialogue.active)
	await hear_out()
	arena.solar._enter("bare", 2.0)
	arena.solar.take_hit(99, Vector2.ZERO)
	check("Beaten, it is sorry", await until(func(): return arena.dialogue.active, 5.0) and l.solar_beaten)
	await hear_out()
	await walk(here(12.5, 12.8))
	await walk(l.crystal_at)
	await frames(5)
	check("The Light crystal ends the dungeon", l.light_crystal_taken and arena.end_words[0].contains("Light crystal"), arena.end_words)
	await walk(here(12.5, 12.8))
	if not await door(12.5, 14.7, "LIGHT3"):
		return
	await walk(here(14.5, 14.5))
	if not await door(14.5, 16.7, "LIGHT1"):
		return
	await hop(12.5, 7.5)
	await walk(here(15.4, 7.5))
	check("The gate on the Cloud Stair", await spring(Vector2.LEFT, before_x(2.4)) or arena.screen.id == "LIGHT9" or arena.fade_t > 0.0, where())
	if not await door(0.3, 7.5, "LIGHT9"):
		return
	await both_suns()
	check("Both suns of the bell tower, the bridge is there", l.tower_done, l.glow["LIGHT9"])
	await walk(here(14.3, 15.4))
	await spring(Vector2.RIGHT, past_x(23.6))
	await walk(here(24.5, 10.5))
	check("Over the bridge and the pit in one run", await spring(Vector2.LEFT, before_x(4.2)), where())
	await walk(here(2.6, 10.5))
	await frames(40)
	check("  the Heart Amulet", arena.gift == "heart", arena.gift)
	arena.give_amulet("angela")
	unhurt = false


func ride_on(m: RefCounted) -> void:
	for i in 90:
		if hero().z <= 0.0 and arena.level.deck_at(hero().position) == m:
			break
		steer_to(m.at, 3.0)
		if hero().z <= 0.0 and arena.level.is_pit(hero().position + hero().position.direction_to(m.at) * 8.0):
			Input.action_press("jump")
		else:
			Input.action_release("jump")
		await frames(1)
	stop()
	Input.action_release("jump")
	await frames(3)


func _river() -> void:
	var h := await in_room(71, 3.5, 6.5)
	clear_foes()
	var l: Node2D = arena.level
	var hp: int = h.hp
	steer_to(here(12, 6.5), 3.0)
	await until(func(): return hero().swimming, 3.0)
	var was := hero().position.y
	check("Whoever walks in swims, and the river takes them", await until(func(): return hero().fall_t > 0.0, 4.0), where())
	stop()
	await until(func(): return hero().fall_t <= 0.0, 3.0)
	check("  off the south edge, for one slot, back on the bank", hero().position.y > 0 and h.hp == hp - 1 and where().x < 5.0 and was > 0.0, [h.hp, where()])
	h = await in_room(71, 1.6, 2.5)
	clear_foes()
	var y := where().y
	await spring(Vector2.RIGHT, past_x(13.3))
	check("A run drifts about two tiles", l.at(hero().position) == "." and where().y - y > 1.0 and where().y - y < 3.0, where().y - y)
	h = await in_room(71, 1.6, 2.5)
	clear_foes()
	await spring(Vector2.RIGHT, past_x(8.0))
	check("Letting go halfway: the river takes them", await until(func(): return hero().fall_t > 0.0, 4.0), where())
	h = await in_room(71, 1.6, 1.5)
	clear_foes()
	await spring(Vector2.RIGHT, past_x(8.0))
	Input.action_press("move_right")
	check("  even swimming on", await until(func(): return hero().fall_t > 0.0 or where().x > 13.0, 4.0) and hero().fall_t > 0.0, where())
	stop()


func _ram_checks() -> void:
	var h := await in_room(73, 19.6, 11.5)
	clear_foes()
	var l: Node2D = arena.level
	var cell: Vector2i = l.gates.keys().filter(func(c): return l.screen_at(l.middle(c)).id == "LIGHT6" and c.y - arena.screen.cells.position.y == 11)[0]
	h.facing = Vector2.LEFT
	await tap("attack")
	await frames(30)
	check("A strike doesn't break a gate", not l.gates[cell])
	await spring(Vector2.LEFT, before_x(17.5), 12.0, 1.5)
	check("A run without a run-up only bonks", not l.gates[cell], where())
	await walk(here(24.0, 11.2))
	await spring(Vector2.LEFT, before_x(17.2))
	check("Four steps of run-up break it, a bit off the middle too", l.gates[cell] and where().x < 18.0, where())
	await walk(here(24.0, 11.9))
	l.gates[cell] = false
	l.lay_light_floor()
	await spring(Vector2.LEFT, before_x(17.2))
	check("  on the other side too", l.gates[cell] and where().x < 18.0, where())
	h = await in_room(73, 5.6, 4.5)
	clear_foes()
	await spring(Vector2.LEFT, func(): return l.bell_rung)
	check("Two steps before the bell are enough", l.bell_rung, where())
	await frames(3)
	check("  and they bounce off it", where().x > 3.0 and not arena.tool_display.running(), where())


func _plates() -> void:
	var h := await in_room(72, 4.5, 12.5)
	var l: Node2D = arena.level
	await frames(3)
	check("Standing on a plate lights it", l.glow["LIGHT10"].count(0.0) == 3)
	await frames(400)
	check("  and keeps it lit", l.glow["LIGHT10"].count(0.0) == 3)
	await walk(here(2.0, 14.5))
	check("Then it goes out", await until(func(): return l.glow["LIGHT10"].count(0.0) == 4, 6.0))
	h = await in_room(72, 1.6, 12.5)
	h.position = here(1.6, 12.5)
	await walk(here(4.5, 12.5))
	await hop(8.0, 12.5)
	check("Walking doesn't get over the gap", l.glow["LIGHT10"].count(0.0) >= 3)


func _tools_here() -> void:
	await in_room(69)
	await tap("swap_item")
	check("Only the Latchline before the Springheels", arena.tool_display.selected.x == 1)
	await in_room(71)
	check("Springheels in hand", arena.tool_display.selected.x == 2)
	await tap("swap_item")
	check("LT turns to the Latchline", arena.tool_display.selected == Vector2i(1, 0), arena.tool_display.selected)
	await tap("swap_item")
	check("  and back", arena.tool_display.selected == Vector2i(2, 0))
	arena.lead().position = here(3, 8)
	await tap("use_tool")
	Input.action_press("use_tool")
	await frames(1)
	Input.action_release("use_tool")
	arena.swap_hero()
	await frames(20)
	check("Changing hero keeps the tool", arena.tool_display.selected.x == 2 and not arena.tool_display.running())
	var rows: Array = arena.control_list(arena.ROAD_ROWS)
	check("The control list names both", rows.any(func(r): return r[2].contains("Springheels or")) and rows.size() <= 11, rows.map(func(r): return r[2]))


func only_light(kind: String, x: float, y: float) -> Node2D:
	for s in arena.slimes:
		s.queue_free()
	arena.slimes.clear()
	return arena._add_light_foe(kind, here(x, y))


func _wisp() -> void:
	for red in [false, true]:
		var name_of := "red wisp" if red else "wisp"
		var h := await in_room(67, 14.5, 12.5)
		var w := only_light(name_of, 17.5, 11.0)
		check("The %s flares up before it darts" % name_of, await until(func(): return w.state == "flare", 5.0) and w.state_t > 0.5, w.state_t)
		await until(func(): return w.state == "rest", 3.0)
		check("  and hurts whoever stays", h.hp == h.max_hp - (2 if red else 1), h.hp)
		h = await in_room(67, 14.5, 12.5)
		w = only_light(name_of, 17.5, 11.0)
		await until(func(): return w.state == "flare" and w.state_t < 0.15, 5.0)
		await walk(h.position + w.dir.orthogonal() * 34.0)
		await until(func(): return w.state == "rest", 2.0)
		check("  a step aside is enough", h.hp == h.max_hp, h.hp)
		check("  and it can be struck then", await beat(w, 12.0))


## Walks up and strikes until it is gone.
func beat(s: Node2D, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if not is_instance_valid(s) or s.hp <= 0:
			return true
		var h := hero()
		if h.hp < 3:
			h.hp = h.max_hp
		if h.position.distance_to(s.position) > 25.0:
			steer_to(s.position, 4.0)
		else:
			stop()
			if h.action == "" and i % 8 == 0:
				await hit_it(s)
		await frames(1)
	return not is_instance_valid(s) or s.hp <= 0


func _sentry() -> void:
	for red in [false, true]:
		var name_of := "red sentry" if red else "sentry"
		var h := await in_room(71, 25.5, 6.5)
		var s := only_light(name_of, 28.5, 6.5)
		s.dir = Vector2.LEFT
		s.ai_off = true
		s.take_hit(4, Vector2.RIGHT * 50.0)
		check("From the front nothing gets past the shield of the " + name_of, s.hp == s.full)
		s.take_hit(4, Vector2.LEFT * 50.0)
		check("  from behind it does", s.hp == s.full - 4, s.hp)
		s.ai_off = false
		check("It raises the shield before it sings", await until(func(): return s.state == "sing", 6.0) and s.state_t > 0.6, s.state)
		await until(func(): return s.state == "rest", 2.0)
		check("  and hurts whoever stays in front", h.hp == h.max_hp - (3 if red else 2), h.hp)
		h = await in_room(71, 25.3, 6.5)
		s = only_light(name_of, 29.5, 6.5)
		s.ai_off = true
		s.dir = Vector2.LEFT
		await frames(2)
		await spring(Vector2.RIGHT, func(): return s.state == "open")
		check("A run knocks the shield aside", s.state == "open" and h.hp == h.max_hp, [s.state, where(), h.hp])
		s.ai_off = false
		await until(func(): return s.knock.length() < 5.0, 1.0)
		await walk(s.position - Vector2(24, 0))
		var before: int = s.hp
		await hit_it(s)
		await frames(15)
		check("  then every blow counts", s.hp < before, [s.hp, s.state, s.state_t, where(), s.position / 24.0 - Vector2(arena.screen.cells.position)])


func _avain() -> void:
	var h := await in_room(71, 28.0, 7.5)
	var a := only_light("avain", 27, 4)
	a.take_hit(4, Vector2.RIGHT)
	check("Overhead nothing reaches it", a.hp == a.full)
	check("It marks its lane before it dives", await until(func(): return a.state == "mark", 8.0) and a.state_t > 0.7, a.state)
	await until(func(): return a.state == "land", 3.0)
	check("  and hurts whoever stays", h.hp == h.max_hp - 2, h.hp)
	h = await in_room(71, 28.0, 7.5)
	a = only_light("avain", 27, 4)
	await until(func(): return a.state == "mark" and a.state_t < 0.2, 8.0)
	await walk(h.position + a.dir.orthogonal() * (38.0 if arena.level.at(h.position + a.dir.orthogonal() * 40.0) == "." else -38.0))
	await until(func(): return a.state == "land", 3.0)
	check("  steps aside are enough", h.hp == h.max_hp, h.hp)
	check("  it lands on floor", arena.level.at(a.position) == ".", arena.level.at(a.position))
	check("  and can be struck there", await beat(a, 25.0))


func _pair_checks() -> void:
	var h := await in_room(70, 1.6, 10.5)
	var l: Node2D = arena.level
	var p: Node2D = arena.pair
	check("Start at 70 is the Choir Pair with two wisps", p != null and p.members.size() == 2 and p.hp == 30 and arena.slimes.size() == 4)
	clear_foes()
	p.members[0].take_hit(4, Vector2.LEFT)
	p.members[1].take_hit(4, Vector2.RIGHT)
	check("Their light holds against every blow", p.hp == 30, p.hp)
	h.position = here(20.0, 10.5)
	await frames(2)
	await spring(Vector2.RIGHT, past_x(28.0), 12.0, 1.5)
	check("  and against a run without the suns", p.on and p.hp == 30 and where().x < 26.0, where())
	h = await in_room(70, 1.6, 10.5)
	p = arena.pair
	clear_foes()
	unhurt = true
	await spring(Vector2.RIGHT, func(): return p.members[0].state == "open")
	check("One run over all three and into the first", not p.on and p.members[0].state == "open", [p.on, where(), l.glow["LIGHT7"]])
	p.members[0].take_hit(4, Vector2.RIGHT * 9.0)
	check("  then every blow counts", p.hp == 26, p.hp)
	h.position = here(28.5, 10.5)
	await until(func(): return p.on, 7.0)
	await frames(45)
	check("Their light comes back and pushes them out", p.on and h.position.distance_to(p.position) > 60.0 and l.at(h.position) == ".", where())
	check("  and the suns go dark", l.glow["LIGHT7"] == [0.0, 0.0, 0.0], l.glow["LIGHT7"])
	unhurt = false
	h.hp = h.max_hp
	h.safe_t = 0.0
	h.position = here(25.6, 10.5)
	check("Whoever stays close is sung at", await until(func(): return h.hp < h.max_hp, 9.0), [h.hp, where(), p.position / 24.0, p.members.map(func(s): return [s.state, s.state_t, s.position.distance_to(h.position), s.ai_off])])


## Runs from the west end when their light is on, and fights them when it is out.
func fight_pair(who: String, limit: float) -> Array:
	var h := await in_room(70, 1.6, 10.5, who)
	var p: Node2D = arena.pair
	var t0 := Engine.get_physics_frames()
	var lost := 0
	var last: int = h.hp
	var runs := 0
	while arena.pair and (Engine.get_physics_frames() - t0) / 60.0 < limit:
		h = hero()
		if h.hp < last:
			lost += last - h.hp
		if h.hp <= 3:
			h.hp = h.max_hp
		last = h.hp
		if p.on:
			if where().x > 5.0:
				await walk(here(clampf(where().x, 2.0, 30.0), 14.8))
				await walk(here(1.7, 14.8))
			await walk(here(1.7, 10.5))
			runs += 1
			await spring(Vector2.RIGHT, func(): return not is_instance_valid(p) or not p.on and p.members.any(func(s): return s.state == "open"))
		else:
			var near: Node2D = null
			for s in p.members:
				if near == null or s.state == "open" and near.state != "open":
					near = s
			if near == null:
				break
			var to: Vector2 = near.position - h.position
			if near.state == "sing" and to.length() < 64.0:
				steer_to(h.position - to.normalized() * 40.0, 3.0)
			elif to.length() > 27.0:
				# With room to run, ram it. Without, walk up.
				if near.state != "open" and to.length() > 74.0 and absf(to.y) < 9.0:
					await spring(Vector2(signf(to.x), 0), func(): return not is_instance_valid(near) or near.state == "open", 12.0, 1.2)
				elif near.state != "open":
					var side := here(20.8 if where().x < 26.0 else 30.0, 0).x
					steer_to(Vector2(side, near.position.y), 3.0)
				else:
					steer_to(near.position, 4.0)
			else:
				stop()
				if near.state == "open" and h.action == "":
					await hit_it(near)
				elif near.state != "open":
					steer_to(Vector2(here(20.8, 0).x, near.position.y), 3.0)
		await frames(1)
	let_go()
	print("   runs ", runs)
	return [arena.pair == null, (Engine.get_physics_frames() - t0) / 60.0, lost]


func _pair_fight() -> void:
	var out := await fight_pair("dani", 150.0)
	check("Dani beats the Choir Pair", out[0], "%.0f s, %d slots lost" % [out[1], out[2]])
	print("   %.0f s, %d slots lost" % [out[1], out[2]])
	check("  and two doors open", arena.level.pair_beaten and not arena.level.way_shut("㋅", "LIGHT3"))


func _pair_angela() -> void:
	var out := await fight_pair("angela", 150.0)
	check("Angela beats the Choir Pair", out[0], "%.0f s, %d slots lost" % [out[1], out[2]])
	print("   %.0f s, %d slots lost" % [out[1], out[2]])


func _pair_lose() -> void:
	var h := await in_room(70, 22, 14)
	arena.heroes[1].hp = 0
	arena.heroes[1].down_t = 99.0
	h.hp = 1
	h.hurt(3, Vector2.ZERO)
	await until(func(): return arena.screen.id == "LIGHT5", 5.0)
	check("Losing to them puts the heroes outside the door", arena.screen.id == "LIGHT5" and hero().hp == hero().max_hp and arena.pair == null, where())
	check("  still with the Springheels", arena.tool_display.selected.x == 2 and arena.level.heels_taken)
	await walk(here(17.5, 1.6))
	if await door(17.5, 0.3, "LIGHT7"):
		check("  and both are whole again", arena.pair.hp == 30)


## The two runs in the Bell Tower, each a little north of its sun, and back.
func both_suns() -> void:
	await walk(here(24.5, 2.4))
	await spring(Vector2.LEFT, before_x(13.4))
	await frames(20)
	await walk(here(14.3, 3.4))
	await spring(Vector2.RIGHT, past_x(23.6))
	await walk(here(24.5, 14.4))
	await spring(Vector2.LEFT, before_x(13.4))
	await frames(5)


func _tower() -> void:
	var h := await in_room(74)
	var l: Node2D = arena.level
	unhurt = true
	check("No bridge at first", l.at(here(20, 10.5)) == "~" and not l.tower_done)
	await walk(here(24.5, 10.5))
	await spring(Vector2.LEFT, func(): return hero().fall_t > 0.0)
	check("  and no jump reaches the walkway", hero().fall_t > 0.0 or where().x > 22.0, where())
	await until(func(): return hero().fall_t <= 0.0, 3.0)
	await frames(30)
	await walk(here(24.5, 4.5))
	await spring(Vector2.LEFT, before_x(13.4))
	check("A run level with the sun misses it", l.glow["LIGHT9"].max() <= 0.0, [where(), l.glow["LIGHT9"]])
	await frames(150)
	h = await in_room(74)
	unhurt = true
	await walk(here(24.5, 2.4))
	await spring(Vector2.LEFT, before_x(13.4))
	await frames(10)
	check("One from two steps north of it hits", l.glow["LIGHT9"].max() > 0.0, [where(), l.glow["LIGHT9"]])
	h = await in_room(74)
	unhurt = true
	await both_suns()
	check("Both within the time, and the bridge opens", l.tower_done and l.at(here(20, 10.5)) == ".", [where(), l.glow["LIGHT9"]])
	await until(func(): return l.glow["LIGHT9"].max() <= 0.0, 14.0)
	check("  and stays", l.at(here(20, 10.5)) == ".")
	await walk(here(14.3, 15.4))
	check("The way back from the south sun", await spring(Vector2.RIGHT, past_x(23.6)) and l.at(hero().position) == ".", where())
	await walk(here(24.5, 10.5))
	check("Over the bridge and the pit to the Heart Amulet", await spring(Vector2.LEFT, before_x(4.2)), where())
	await walk(here(2.6, 10.5))
	await frames(40)
	check("  there it is", arena.gift == "heart", arena.gift)
	arena.give_amulet("angela")
	await frames(60)
	await walk(here(1.5, 10.5))
	check("  and back", await spring(Vector2.RIGHT, past_x(23.6)), where())
	unhurt = false


## Into the Halo Ring, past its first words.
func at_solar(x := -1.0, y := -1.0, who := "dani") -> Node2D:
	var h := await in_room(75, -1, -1, who)
	await until(func(): return arena.dialogue.active, 2.0)
	await hear_out()
	if x >= 0.0:
		h.position = here(x, y)
	return h


func kinds_here() -> Array:
	return arena.slimes.filter(func(s): return s != arena.solar).map(func(s): return ("red " if s.red else "") + ("wisp" if s is Wisp else "sentry" if s is Sentry else "avain"))


func _solar_checks() -> void:
	var h := await in_room(75)
	var l: Node2D = arena.level
	check("It speaks first", await until(func(): return arena.dialogue.active, 2.0))
	await hear_out()
	var g: Node2D = arena.solar
	check("Start at 75 is the Solar Guardian, the door shut", g != null and g.hp == 50 and l.way_shut("㋇", "LIGHT8"))
	check("  with two Halo Wisps and a Choir Sentry", kinds_here() == ["wisp", "wisp", "sentry"], kinds_here())
	h = await at_solar(12.5, 9.0)
	g = arena.solar
	clear_foes()
	await frames(2)
	g.take_hit(4, Vector2.UP)
	check("Its shield holds against blows", g.hp == 50)
	check("The beam warns", await until(func(): return g.state == "warn", 5.0) and g.state_t > 0.8)
	await until(func(): return g.state == "calm", 4.0)
	check("  and hurts whoever stands in its way", h.hp == h.max_hp - 2, h.hp)
	h = await at_solar(12.5, 9.0)
	g = arena.solar
	clear_foes()
	await until(func(): return g.state == "sweep" and absf(angle_difference(g.turn, l.solar_home().angle_to_point(h.position))) < 0.25, 8.0)
	await tap("jump")
	await until(func(): return g.state != "sweep", 4.0)
	check("A jump clears the beam", h.hp == h.max_hp, h.hp)
	for way in [Vector2.RIGHT, Vector2.LEFT]:
		h = await at_solar(1.6 if way.x > 0.0 else 23.4, 7.5)
		unhurt = true
		g = arena.solar
		var done := await spring(way, func(): return g.state == "bare")
		check("One run over all three suns, past the helpers, puts its shield out", done, [g.state, where(), l.glow["LIGHT8"]])
		clear_foes()
		var t0 := Engine.get_physics_frames()
		await until(func():
			steer_to(Vector2(h.position.x, here(0, 3.7).y), 3.0)
			return where().y < 4.1, 3.0)
		stop()
		var took := (Engine.get_physics_frames() - t0) / 60.0
		await hit_it(g)
		await frames(12)
		check("  from there it is close enough to strike", g.state == "open" and g.hp < 50, [g.state, g.hp, where()])
		check("  with time to spare", took < 1.5 and g.state_t > 1.8, [took, g.state_t])
		await until(func(): return g.state == "calm", 6.0)
		check("  then its shield and its helpers come back", g.shielded() and kinds_here().size() == 3 and l.glow["LIGHT8"].min() == 0.0, [kinds_here(), l.glow["LIGHT8"]])
	for x in [3.5, 12.5, 21.5]:
		h.position = here(x, 3.7)
		await frames(3)
		g._enter("bare", 3.0)
		var was: int = g.hp
		await hit_it(g)
		await frames(12)
		check("It can be struck from the landing at %.0f" % x, g.hp < was, g.hp)
	g.hp = 25
	g._enter("open", 0.1)
	await until(func(): return g.called, 2.0)
	clear_foes()
	arena.call_helpers(true)
	check("From half health the red ones come, and an Avain", kinds_here() == ["red wisp", "red wisp", "red sentry", "avain"], kinds_here())
	clear_foes()
	check("  and it gathers the sun", await until(func(): return g.state == "sun", 20.0), g.state)
	g.go_dark()
	check("  lighting the suns stops that", g.state == "bare")
	unhurt = false
	for jumps in [false, true]:
		h = await at_solar(3.0, 9.0)
		g = arena.solar
		clear_foes()
		g.hp = 25
		g.beams = 2
		g._enter("calm", 0.1)
		await until(func(): return g.state == "burst", 9.0)
		h.hp = h.max_hp
		h.safe_t = 0.0
		if jumps:
			await until(func(): return g.ring > g.ring_from.distance_to(h.position) - 26.0, 5.0)
			await tap("jump")
		await until(func(): return g.ring < 0.0 or h.hp < h.max_hp, 5.0)
		check("A jump clears the ring of light" if jumps else "If nobody comes, a ring of light hurts", h.hp == h.max_hp - (0 if jumps else 3), h.hp)
	h = await at_solar(21.0, 7.5)
	g = arena.solar
	g._enter("bare", 5.0)
	g.take_hit(99, Vector2.ZERO)
	check("Beaten, it bows and its helpers go", g.state == "kneel" and arena.slimes.size() == 1 and l.solar_beaten and not l.way_shut("㋇", "LIGHT8"))
	check("  it says so", await until(func(): return arena.dialogue.active, 3.0))
	await hear_out()
	g.take_hit(4, Vector2.ZERO)
	check("  and can't be hurt any more", g.state == "kneel" and g.hp == 1)
	check("  the crystal lies on floor", l.at(l.crystal_at) == ".", l.at(l.crystal_at))


## Runs over the three suns from one end or the other, then goes north and strikes.
func fight_solar(who: String, limit: float) -> Array:
	var h := await at_solar(1.7, 7.5, who)
	var g: Node2D = arena.solar
	var l: Node2D = arena.level
	var t0 := Engine.get_physics_frames()
	var lost := 0
	var last: int = h.hp
	var runs := 0
	var opened := 0
	var was := ""
	var seen := {}
	var over := func(): return l.solar_beaten
	while not over.call() and (Engine.get_physics_frames() - t0) / 60.0 < limit:
		h = hero()
		if h.hp < last:
			lost += last - h.hp
			seen[g.state] = seen.get(g.state, 0) + last - h.hp
		if h.hp <= 3:
			h.hp = h.max_hp
		last = h.hp
		if g.state != was:
			was = g.state
			opened += int(was == "open")
		if g.state in ["open", "bare"]:
			if where().y > 4.1:
				steer_to(Vector2(l.landing_mid(clampi(roundi((h.position.x - l.landing_mid(0).x) / 216.0), 0, 2)).x, here(0, 3.7).y), 3.0)
			else:
				stop()
				if h.action == "":
					await hit_it(g)
		elif g.ring > 0.0 and absf(g.ring - g.ring_from.distance_to(h.position)) < 28.0 and g.ring < g.ring_from.distance_to(h.position):
			stop()
			await tap("jump")
		else:
			var west: bool = h.position.x < l.landing_mid(1).x
			var start := here(1.7 if west else 23.3, 7.5)
			if h.position.distance_to(start) > 8.0:
				if absf(h.position.x - start.x) > 80.0:
					await walk_safe(Vector2(h.position.x if absf(where().y - 12.5) > 0.4 else start.x, here(0, 12.5).y), 40)
				else:
					await walk_safe(start, 40)
			elif g.state in ["calm", "sun"] and g.state_t > 1.2 or g.state == "sweep" and g.state_t < 0.2:
				runs += 1
				await spring(Vector2.RIGHT if west else Vector2.LEFT, func(): return over.call() or not g.shielded())
			else:
				await walk_safe(start, 1)
		await frames(1)
	let_go()
	print("   runs ", runs, " openings ", opened, " hurt in ", seen)
	return [over.call(), (Engine.get_physics_frames() - t0) / 60.0, lost]


## Walks there, and jumps when the beam comes near.
func walk_safe(p: Vector2, ticks: int) -> void:
	for i in ticks:
		var h := hero()
		if h.position.distance_to(p) < 5.0 or h.fall_t > 0.0:
			stop()
			break
		steer_to(p, 2.5)
		await _dodge(h)
	await _dodge(hero())
	Input.action_release("jump")


func _dodge(h: Node2D) -> void:
	var g: Node2D = arena.solar
	if g and g.state == "sweep" and h.z <= 0.0 and absf(angle_difference(g.turn, arena.level.solar_home().angle_to_point(h.position))) < 0.35:
		Input.action_press("jump")
	else:
		Input.action_release("jump")
	await frames(1)


func _beat_solar(who: String) -> void:
	var out := await fight_solar(who, 200.0)
	check("%s beats the Solar Guardian" % who.capitalize(), out[0], "%.0f s, %d slots lost, it has %d" % [out[1], out[2], arena.solar.hp])
	print("   %.0f s, %d slots lost" % [out[1], out[2]])


func _solar_fight() -> void:
	await _beat_solar("dani")


func _solar_angela() -> void:
	await _beat_solar("angela")


func _solar_lose() -> void:
	var h := await at_solar()
	arena.heroes[1].hp = 0
	arena.heroes[1].down_t = 99.0
	arena.solar.hp = 9
	h.hp = 1
	h.hurt(3, Vector2.ZERO)
	await until(func(): return arena.screen.id == "LIGHT3", 5.0)
	check("Losing to it puts them outside its door", arena.screen.id == "LIGHT3" and hero().hp == hero().max_hp and arena.solar == null, where())
	await frames(60)
	unhurt = true
	await walk(here(14.5, 2.0))
	unhurt = false
	if await door(14.5, 0.3, "LIGHT8"):
		check("  and it waits, whole again, with nothing more to say", arena.solar.hp == 50 and not arena.dialogue.active)


func _take_shots() -> void:
	DirAccess.make_dir_recursive_absolute("user://shots")
	RenderingServer.render_loop_enabled = false
	var h := await in_room(66)
	await frames(150)
	await snap("01_cloud_stair")
	h = await in_room(68, 8.4, 7.0)
	await frames(150)
	await snap("02_pillar_walk")
	h = await in_room(67)
	await frames(150)
	await snap("03_sun_court_south")
	h.position = here(14.5, 4.0)
	await frames(60)
	await snap("04_sun_court_north")
	h = await in_room(69, 6.5, 11.5)
	await frames(150)
	await snap("05_heel_shrine")
	await walk(here(4.5, 9.9))
	await until(func(): return arena.dialogue.active, 8.0)
	await frames(120)
	await snap("06_springheels")
	h = await in_room(69, 17.5, 12.0)
	arena.level.heels_taken = true
	arena.tool_display.take_light_tools(true)
	await frames(150)
	Input.action_press("use_tool")
	h.facing = Vector2.UP
	await until(func(): return arena.level.gates.values().has(true), 3.0)
	await frames(3)
	await snap("07_ram_gate")
	let_go()
	h = await in_room(70, 1.6, 10.5)
	unhurt = true
	await frames(150)
	await snap("08_choir_loft_west")
	h.position = here(22.0, 12.5)
	await frames(40)
	await snap("09_choir_pair")
	h.position = here(1.6, 10.5)
	await frames(30)
	await spring(Vector2.RIGHT, func(): return arena.pair.members[0].state == "open")
	await frames(6)
	await snap("10_choir_open")
	h = await in_room(71, 1.6, 2.5)
	await frames(150)
	spring(Vector2.RIGHT, past_x(9.5))
	await until(past_x(8.5), 3.0)
	await snap("11_sky_river")
	await frames(60)
	h = await in_room(71, 28.5, 9.0)
	var a: Node2D = arena.slimes.filter(func(s): return s is Avain)[0]
	await until(func(): return a.state == "mark" and a.state_t < 0.3, 9.0)
	await snap("12_avain_marks")
	await until(func(): return a.state == "land" and a.state_t < 1.4, 9.0)
	await snap("12b_avain_down")
	h = await in_room(72, 1.6, 12.5)
	await frames(100)
	await spring(Vector2.RIGHT, past_x(22.4))
	await snap("13_sun_dial")
	h = await in_room(73, 23.5, 9.6)
	var s2: Node2D = arena.slimes[0]
	await until(func(): return s2.state == "sing" and s2.state_t < 0.3, 12.0)
	await snap("14_choir_sentry")
	h = await in_room(73, 9.5, 9.5)
	await frames(150)
	await snap("15_ram_hall")
	h.position = here(5.6, 4.5)
	clear_foes()
	await spring(Vector2.LEFT, func(): return arena.level.bell_rung)
	await frames(25)
	await snap("16_bell")
	h = await in_room(74)
	unhurt = true
	await frames(150)
	await snap("17_bell_tower")
	await walk(here(24.5, 2.4))
	await spring(Vector2.LEFT, before_x(17.0))
	Input.action_press("use_tool")
	await snap("17b_run_to_the_sun")
	h = await in_room(74)
	unhurt = true
	await both_suns()
	await snap("17c_south_sun")
	await walk(here(14.3, 15.4))
	await spring(Vector2.RIGHT, past_x(23.6))
	await walk(here(24.5, 10.5))
	await walk(here(20.0, 10.5))
	await frames(30)
	await snap("17d_bridge")
	unhurt = false
	h = await in_room(67, 14.5, 3.0)
	arena.level.skip_to_light(true, true, true, true)
	await frames(150)
	await snap("18_great_door_open")
	h = await in_room(75)
	await until(func(): return arena.dialogue.active, 3.0)
	await frames(100)
	await snap("19_guardian_speaks")
	h = await at_solar(11.0, 9.5)
	unhurt = true
	var g: Node2D = arena.solar
	await until(func(): return g.state == "sweep" and g.state_t < 1.1, 8.0)
	await snap("20_guardian_beam")
	h.position = here(1.6, 7.5)
	await until(func(): return g.state == "calm" and g.state_t > 2.3, 8.0)
	await spring(Vector2.RIGHT, func(): return g.state == "bare")
	await frames(12)
	await snap("21_shield_out")
	await walk(here(21.5, 3.7))
	await hit_it(g)
	await frames(8)
	await snap("22_guardian_open")
	g.hp = 25
	await until(func(): return g.called, 5.0)
	h.position = here(3.0, 9.0)
	clear_foes()
	arena.call_helpers(true)
	await frames(90)
	await snap("23_red_ones")
	g._enter("sun", 3.0)
	await until(func(): return g.state == "sun" and g.state_t < 0.8, 9.0)
	await snap("24_sunburst")
	await until(func(): return g.ring > 130.0, 5.0)
	await snap("25_ring_of_light")
	g._enter("bare", 5.0)
	h.position = here(11.0, 8.0)
	g.take_hit(99, Vector2.ZERO)
	await until(func(): return arena.dialogue.active, 4.0)
	await frames(150)
	await snap("26_guardian_sorry")
	await hear_out()
	await frames(20)
	await snap("27_crystal")
	await walk(arena.level.crystal_at + Vector2(0, 8))
	await frames(60)
	await snap("28_crystal_taken")
