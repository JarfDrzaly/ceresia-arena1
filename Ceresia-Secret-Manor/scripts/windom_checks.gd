extends "res://scripts/light_checks.gd"
## Plays the Windom Dungeon through the real input actions and checks the results.
## Run with:  godot --headless --fixed-fps 60 --path . -- --windom-selftest
## Add --part=route to run one part. With --windom-shots instead (and without --headless), it
## saves pictures to user://shots.

const Hare = preload("res://scripts/volt_hare.gd")


func _ready() -> void:
	F.other_defaults = {"start_at": 76.0}   # as before the Nature Dungeon was here
	await frames(5)
	if shots:
		await _take_shots()
		get_tree().quit()
		return
	var parts := {"map": _windom_map, "starts": _windom_starts, "route": _windom_route, "storm": _storm_checks, "floor": _floor_checks, "chain": _chain_checks, "apart": _apart, "foes": _foe_checks, "knights": _knights, "hall": _hall_fight, "guard": _guard_checks, "guardfight": _guard_fight,
		"ram": _ram_parts, "ramdani": _ram_dani, "ramangela": _ram_angela, "duel": _duel_dani, "duelangela": _duel_angela, "lose": _forge_lose}
	var wanted := parts.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			wanted = Array(a.trim_prefix("--part=").split(","))
	for key in wanted:
		unhurt = false
		await parts[key].call()
		let_go()
	print("Windom Dungeon checks: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


func _windom_map() -> void:
	F.reset_all()
	arena.reset()
	var l: Node2D = arena.level
	check("The rooms load with no problems", l.problems.is_empty(), l.problems)
	check("Four shock coils, two amulets, one fountain", l.coils.size() == 4 and l.windom_amulets.size() == 2 and l.springs.has("WINDOM2"), l.coils)
	l.skip_to_windom(5)
	for way in "㋐㋑㋒㋓㋔㋕㋖㋗㋘㋙":
		check("Way %s leads somewhere" % way, l.links.has(way))
		for from in l.links.get(way, []):
			var spot: Array = l.arrival(way, from)
			check("  and arrives where they can be in room %s" % l.screen_at(spot[0]).id, not l.solid(spot[0]) and not l.is_pit(spot[0]) and l.screen_at(spot[0]) != l.screen_at(from), l.at(spot[0]))
	for page in [29, 30, 31, 32]:
		arena.panel.page = page
		check("Tuning page %d fits" % page, arena.panel.rows().size() <= 12, arena.panel.rows().size())
	arena.reset()


func _windom_starts() -> void:
	F.reset_all()
	arena.reset()
	await frames(3)
	check("The game starts at the Mill Door", arena.screen.id == "WINDOM1")
	var rooms := [1, 4, 3, 5, 2, 10, 6, 7, 8, 8, 9]
	for i in rooms.size():
		await in_room(76 + i)
		check("Start at %d is room %d" % [76 + i, rooms[i]], arena.screen.id == "WINDOM%d" % rooms[i] and arena.level.is_safe(hero().position), [arena.screen.id, where(), arena.level.at(hero().position)])
		check("  with its song and the Latchline", arena.song == 12 and arena.tool_display.selected.x == 1)


## Waits for the moment after a strike, then walks.
func dash_to(x: float, y: float) -> bool:
	await until(func(): return arena.level.storm_now()[0] == "calm" and arena.level.storm_t < 0.15, 6.0)
	return await walk(here(x, y))


func cast_cold(dir: Vector2) -> void:
	arena.lead_with("angela")
	hero().mp = hero().max_mp
	hero().facing = dir
	await frames(2)
	await tap("spell")
	await frames(20)


func quiet() -> void:
	for s in arena.slimes.duplicate():
		arena.slimes.erase(s)
		s.queue_free()


## The whole way through, enemies taken away, with the lightning and the live floor on.
func _windom_route() -> void:
	await in_room(76)
	var l: Node2D = arena.level
	for h in arena.heroes:
		h.hp = h.max_hp
	await walk(here(10.5, 5.5))
	check("The door to the hub is barred at first", l.way_shut("㋐", "WINDOM1"))
	await walk(here(13.4, 5.5))
	check("Room 1: over the storm floor in one calm", await dash_to(18.6, 5.5), where())
	if not await door(21.7, 5.5, "WINDOM4"):
		return
	quiet()
	await dash_to(8.9, 15.0)
	await dash_to(16.9, 15.0)
	await dash_to(24.9, 15.0)
	check("Room 4: pad to pad along the south", l.look_at_cell(l.cell_of(hero().position)) == "イ", where())
	await dash_to(23.9, 8.0)
	await dash_to(16.9, 8.0)
	check("  and back west along the north", where().x < 17.5, where())
	await cross(15.5, 8.4, Vector2.UP, 15.5, 2.0)
	await walk(here(16.4, 1.9))
	await frames(40)
	check("  the Heart Amulet behind the pole", arena.gift == "heart", arena.gift)
	arena.give_amulet("dani")
	await frames(60)
	await cross(15.5, 1.6, Vector2.DOWN, 15.5, 7.6)
	await dash_to(9.5, 8.5)
	if not await door(9.5, 6.3, "WINDOM3"):
		return
	check("Not one strike so far", arena.heroes.all(func(h): return h.hp == h.max_hp), arena.heroes.map(func(h): return h.hp))
	unhurt = true
	quiet()
	check("Room 3: the door north is shut", l.way_shut("㋔", "WINDOM3"))
	await until(func(): return arena.hall_wave == 2 and not arena.slimes.is_empty(), 5.0)
	check("  a Coil Knight and a red Volt Hare come next", arena.slimes.size() == 2, arena.slimes.size())
	quiet()
	await frames(5)
	check("  and then it opens", l.hall_won and not l.way_shut("㋔", "WINDOM3"))
	unhurt = false
	await walk(here(10, 6))
	await walk(here(17.5, 6))
	if not await door(17.5, 0.3, "WINDOM5"):
		return
	await walk(here(17.5, 3.6))
	await until(func(): return arena.dialogue.active, 9.0)
	check("The Ice Prowler", l.prowler_taken and arena.dialogue.active and arena.dialogue.full_text().contains("Ice Prowler"), say())
	await hear_out()
	await until(func(): return not arena.challenges.holds(), 4.0)
	await frames(5)
	check("  is in Angela's hands", hero().who == "angela" and hero().spell_i == 2, [hero().who, hero().spell_i])
	check("  and the floor behind them is live now", l.at(here(17.5, 6.5)) == "z")
	await walk(here(17.5, 3.5))
	await walk(here(11.0, 3.5))
	await walk(here(11.0, 2.6))
	await cast_cold(Vector2.LEFT)
	await until(func(): return l.gate_w_open, 2.0)
	check("Frozen from afar, the post opens the gate", l.gate_w_open, where())
	await frames(60)
	await walk(here(11.0, 3.6))
	await walk(here(17.5, 3.6))
	if not await door(17.5, 0.3, "WINDOM9"):
		return
	await walk(here(9.5, 2.9))
	await frames(40)
	check("The Magic Amulet", arena.gift == "magic", arena.gift)
	arena.give_amulet("angela")
	await frames(60)
	if not await door(9.5, 6.7, "WINDOM5"):
		return
	await walk(here(17.5, 4.4))
	await cast_cold(Vector2.DOWN)
	check("The live floor freezes", l.at(here(17.5, 6.5)) == ".", where())
	await walk(here(17.5, 9.4))
	if not await door(17.5, 10.7, "WINDOM3"):
		return
	await walk(here(17.5, 6.2))
	await walk(here(7.6, 6.5))
	await cast_cold(Vector2.LEFT)
	if not await door(0.0, 6.5, "WINDOM2"):
		return
	check("No live floor touched them", arena.heroes.all(func(h): return h.hp == h.max_hp), arena.heroes.map(func(h): return h.hp))
	check("The hub's way to the entrance is open now", l.eye_seen and not l.way_shut("㋐", "WINDOM1"))
	if not await door(21.7, 6.5, "WINDOM3"):
		return
	await frames(30)
	check("Back in the hall they stand on the sill, unhurt", arena.screen.id == "WINDOM3" and hero().hp == hero().max_hp, [arena.screen.id, where()])
	await cast_cold(Vector2.RIGHT)
	await walk(here(8.0, 6.5))
	check("  and can freeze their way in", where().x > 7.0, where())
	await cast_cold(Vector2.LEFT)
	if not await door(0.0, 6.5, "WINDOM2"):
		return
	await walk(here(16.0, 7.5))
	await walk(here(10.5, 7.5))
	await frames(20)
	check("The lift's door has no power", l.way_shut("㋘", "WINDOM2"))
	await walk(here(6.0, 6.5))
	await walk(here(4.5, 5.0))
	await walk(here(2.0, 5.0))
	await walk(here(2.0, 1.5))
	if not await door(4.5, 0.3, "WINDOM10"):
		return
	await _rod_walk()
	if not await door(4.5, 15.7, "WINDOM2"):
		return
	await walk(here(2.0, 1.6))
	await walk(here(2.0, 6.5))
	if not await door(0.3, 6.5, "WINDOM6"):
		return
	quiet_but_guard()
	await cast_cold(Vector2.LEFT)
	await until(func(): return not arena.thunder.shielded, 2.0)
	check("One cast from the east freezes both wires, if both are in front of her", l.frozen_part("WINDOM6") == 1.0 and not arena.thunder.shielded, [l.frozen_part("WINDOM6"), where()])
	arena.thunder.hp = 1
	arena.thunder.take_hit(4, Vector2.LEFT)
	await frames(5)
	check("The guardian falls, the lift has power", l.conduit_done and not l.way_shut("㋘", "WINDOM2"))
	if not await door(19.7, 5.5, "WINDOM2"):
		return
	await walk(here(2.0, 5.2))
	await walk(here(6.0, 5.2))
	await walk(here(15.5, 2.0))
	if not await door(15.5, 0.3, "WINDOM7"):
		return
	quiet()
	await cross(4.5, 9.5, Vector2.UP, 4.5, 4.0)
	await walk(here(4.8, 3.5))
	await cross(4.8, 3.5, Vector2.RIGHT, 11.9, 3.5)
	await walk(here(13.0, 3.0))
	check("Room 7: a jump onto the lift", await hop(18.6, 3.0), where())
	await until(func(): return arena.screen.id == "WINDOM8" and arena.fade_t <= 0.0, 5.0)
	check("  and up to the Sky Forge", arena.screen.id == "WINDOM8" and arena.ram != null, arena.screen.id)
	check("Kelsira speaks first", await until(func(): return arena.dialogue.active, 3.0))
	await hear_out()
	arena.ram.hp = 1
	arena.ram.dir = Vector2.UP
	arena.ram.take_hit(4, Vector2.UP)
	check("The ram falls, Kelsira gets up", await until(func(): return arena.kelsira != null, 5.0) and l.ram_beaten and arena.ram == null)
	unhurt = true
	check("  and speaks", await until(func(): return arena.dialogue.active, 5.0))
	await hear_out()
	arena.kelsira.hp = 1
	arena.kelsira._enter("stun", 2.0)
	arena.kelsira.take_hit(4, Vector2.UP)
	check("  and yields", await until(func(): return l.duel_won, 6.0) and arena.kelsira == null)
	hero().position = l.platform_w(7)
	arena._rejoin()
	await frames(5)
	await throw_line(Vector2.UP)
	check("The Latchline still reaches the middle platform", l.platform_at(l.cell_of(hero().position)) == 4 or l.windom_crystal_taken, where())
	if not l.windom_crystal_taken:
		await walk(l.crystal_w())
	await frames(5)
	check("The Windom crystal ends the dungeon", l.windom_crystal_taken and arena.end_words[0].contains("Windom crystal"), arena.end_words)
	unhurt = false


func quiet_but_guard() -> void:
	for s in arena.slimes.duplicate():
		if s != arena.thunder:
			arena.slimes.erase(s)
			s.queue_free()


func take_rod() -> void:
	if arena.carried != null or arena.stones.is_empty():
		return
	var h := hero()
	h.facing = Vector2.from_angle(snappedf(h.position.direction_to(arena.stones[0].position).angle(), PI / 4.0))
	await frames(2)
	await press_x()
	await frames(16)


## Carries the rod in short walks, and stands beside it through every strike.
func _rod_walk() -> void:
	var l: Node2D = arena.level
	await walk(here(3.5, 13.4))
	hero().facing = Vector2.UP
	await press_x()
	await frames(30)
	check("Room 10: X lifts the rod", arena.carried != null, [where(), arena.stones.map(func(s): return s.position / 24.0)])
	await walk(here(5.0, 12.5))
	for leg in [[8.4, 12.5, "walk"], [11.8, 12.5, "jump"], [15.5, 12.5, "walk"], [18.0, 11.5, "walk"], [18.0, 7.5, "walk"], [18.0, 4.0, "walk"], [14.5, 4.0, "walk"], [12.4, 4.0, "walk"], [8.6, 4.0, "jump"], [6.0, 4.0, "walk"], [3.0, 4.2, "walk"]]:
		await until(func(): return l.storm_now()[0] == "calm" and l.storm_t < 0.15, 6.0)
		await take_rod()
		if leg[2] == "jump":
			await run_jump(here(leg[0], leg[1]))
		else:
			await walk(here(leg[0], leg[1]))
		if l.look_at_cell(l.cell_of(hero().position)) == "ヤ" or arena.carried == null or l.storm_now()[0] != "calm":
			print("   leg ", leg, " at ", where(), " storm ", l.storm_now(), " carried ", arena.carried != null)
		if OS.has_environment("TRACE"):
			print("   leg ", leg, " at ", where(), " storm ", l.storm_now(), " carried ", arena.carried != null, " hp ", hero().hp)
		await until(func(): return l.storm_now()[0] == "hum", 4.0)
		await press_x()
		await frames(30)
	await until(func(): return l.storm_now()[0] == "calm", 4.0)
	await take_rod()
	await walk(here(2.5, 5.6))
	hero().facing = Vector2.UP
	await press_x()
	await frames(10)
	check("  and sets it in its socket", l.rod_done, [where(), arena.carried])
	check("  with no strike on the way", hero().hp == hero().max_hp, arena.heroes.map(func(h): return h.hp))
	await dash_to(6.5, 4.0)
	hero().position = here(4.5, 14.0)


func _storm_checks() -> void:
	var h := await in_room(76, 15.5, 5.5)
	var l: Node2D = arena.level
	l.storm_t = 2.4
	await until(func(): return l.storm_now()[0] == "strike", 3.0)
	await frames(4)
	check("Storm floor strikes who stands on it, once", h.hp == h.max_hp - 1, h.hp)
	await frames(20)
	check("  not twice", h.hp == h.max_hp - 1, h.hp)
	h = await in_room(76, 15.5, 5.5)
	l.storm_t = 3.2
	await frames(4)
	await tap("jump")
	await until(func(): return l.storm_now()[0] == "calm", 3.0)
	print("   hp after a jump over the strike: ", h.hp)
	h = await in_room(77, 9.0, 15.0)
	quiet()
	l.storm_t = 2.4
	await until(func(): return l.storm_now()[0] == "strike", 3.0)
	await frames(20)
	check("A rubber pad is safe", h.hp == h.max_hp, h.hp)
	h = await in_room(81, 7.5, 12.5)
	arena.stones[0].position = here(6.5, 12.5)
	l.storm_t = 2.4
	await until(func(): return l.storm_now()[0] == "strike", 3.0)
	await frames(20)
	check("Beside the rod is safe", h.hp == h.max_hp, h.hp)
	h.position = here(9.5, 12.5)
	arena.stones[0].position = here(9.5, 12.5)


func _floor_checks() -> void:
	var h := await in_room(80)
	var l: Node2D = arena.level
	h.position = here(19.9, 6.5)
	await door(21.7, 6.5, "WINDOM3")
	quiet()
	h = hero()
	await until(func(): return h.safe_t <= 0.0, 3.0)
	steer_to(here(5, 6.5), 3.0)
	await until(func(): return h.hp < h.max_hp, 2.0)
	stop()
	await frames(3)
	check("Live floor hurts and sends them back", h.hp == h.max_hp - 1 and where().x < 1.0, [h.hp, where()])
	await frames(60)
	check("  to a spot that is safe", h.hp == h.max_hp - 1 and arena.screen.id == "WINDOM3", h.hp)
	# Nobody runs and jumps over it before they have the Ice Prowler.
	for early in [1.0, 4.0, 8.0, 12.0]:
		h = await in_room(78, 16.0, 6.5)
		quiet()
		l.hall_won = false
		arena.tool_display.selected = Vector2i(2, 0)
		h.facing = Vector2.LEFT
		Input.action_press("use_tool")
		for i in 240:
			if h.z <= 0.0 and h.position.x < here(7.0, 0).x + early + 0.5:
				Input.action_press("jump")
			await frames(1)
			if arena.screen.id != "WINDOM3" or h.hp < h.max_hp:
				break
		let_go()
		check("Springheels, jumping %d early, don't clear it" % early, arena.screen.id == "WINDOM3" and h.hp < h.max_hp, [arena.screen.id, where()])


## The Latchline goes through lightning and water spouts, at any moment, and nobody is hurt.
func _chain_checks() -> void:
	var l: Node2D = arena.level
	for wait in [0.0, 0.3, 0.6, 0.9, 1.2, 1.8]:
		await in_room(83, 4.8, 3.5)
		quiet()
		await until(func(): return l.arc_state() == "on", 6.0)
		await frames(int(wait * 60.0))
		await throw_line(Vector2.RIGHT)
		check("Through the spark arc, %.1f s after it starts" % wait, where().x > 11.0 and hero().hp == hero().max_hp, [where(), hero().hp])
	for wait in [0.0, 0.3, 0.6, 0.9, 1.2, 1.8]:
		await in_room(61, 5.0, 14.5)
		clear_foes()
		await until(func(): return range(l.spouts["WATER12"].size()).any(func(i): return l.spout_state("WATER12", i) == "blow"), 6.0)
		await frames(int(wait * 60.0))
		await throw_line(Vector2.RIGHT)
		check("Through a water spout, %.1f s after it starts" % wait, where().x > 9.0 and hero().hp == hero().max_hp, [where(), hero().hp, say()])


func empty_forge(i: int) -> void:
	await in_room(84)
	arena.level.ram_met = true
	quiet()
	arena.ram = null
	await hear_out()
	hero().position = arena.level.platform_w(i)
	arena._rejoin()
	await frames(5)


## Nobody jumps between the platforms of the Sky Forge, but the Latchline reaches every neighbor.
func _apart() -> void:
	var l: Node2D = arena.level
	var jumped := []
	var short := []
	for i in 9:
		for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var c: Vector2 = Vector2(i % 3, i / 3) + d
			if c.x < 0 or c.x > 2 or c.y < 0 or c.y > 2:
				continue
			var to := int(c.y) * 3 + int(c.x)
			await empty_forge(i)
			await throw_line(d)
			if l.platform_by(hero().position) != to or hero().fall_t > 0.0:
				short.append([i, to])
			for off in [Vector2(-50, -50), Vector2(50, -50), Vector2(-50, 50), Vector2(50, 50)]:   # from every corner too
				await empty_forge(i)
				hero().position += off
				await throw_line(d)
				if l.platform_at(l.cell_of(hero().position)) != to or hero().fall_t > 0.0:
					short.append([i, to, off])
			if i in [0, 4]:
				for early in [1.0, 4.0]:
					await empty_forge(i)
					await run_jump(l.platform_w(to), early)
					await frames(30)
					if l.platform_at(l.cell_of(hero().position)) == to and hero().fall_t <= 0.0:
						jumped.append([i, to, early])
					await empty_forge(i)
					arena.tool_display.selected = Vector2i(2, 0)
					hero().position -= d * 30.0
					hero().facing = d
					Input.action_press("use_tool")
					for n in 50:
						if l.is_pit(hero().position + d * early):
							Input.action_press("jump")
						await frames(1)
					let_go()
					await frames(40)
					if l.platform_at(l.cell_of(hero().position)) == to and hero().fall_t <= 0.0:
						jumped.append([i, to, early, "heels"])
	check("The Latchline reaches every neighbor", short.is_empty(), short)
	check("No jump does, not even with the Springheels", jumped.is_empty(), jumped)


func only_windom(kind: String, x: float, y: float) -> Node2D:
	quiet()
	arena.hall_wave = 0
	return arena._add_windom_foe(kind, here(x, y))


func _foe_checks() -> void:
	for red in [false, true]:
		var word := "red " if red else ""
		var h := await in_room(78, 16.5, 5.5)
		var s := only_windom(word + "mote", 18.0, 5.5)
		check("The %smote flashes before it pops" % word, await until(func(): return s.state == "flash", 6.0) and s.state_t > 0.6, s.state_t)
		await until(func(): return s.state == "drift", 3.0)
		check("  and hurts whoever stays", h.hp == h.max_hp - (2 if red else 1), h.hp)
		h = await in_room(78, 16.5, 5.5)
		s = only_windom(word + "mote", 18.0, 5.5)
		await until(func(): return s.state == "flash", 6.0)
		await walk(h.position + s.position.direction_to(h.position) * 40.0)
		await until(func(): return s.state == "drift", 3.0)
		check("  a few steps back are enough", h.hp == h.max_hp, h.hp)
		check("  and it can be beaten", await beat(s, 15.0))
		h = await in_room(78, 16.5, 5.5)
		s = only_windom(word + "hare", 19.0, 5.5)
		check("The %share crouches before it darts" % word, await until(func(): return s.state == "crouch", 8.0) and s.state_t > 0.5, s.state_t)
		await until(func(): return s.state == "recharge", 4.0)
		check("  and hurts whoever stays", h.hp < h.max_hp, h.hp)
		h = await in_room(78, 16.5, 5.5)
		s = only_windom(word + "hare", 19.0, 5.5)
		for n in (2 if red else 1):
			await until(func(): return s.state == "crouch" and s.state_t < 0.17, 8.0)
			await walk(h.position + s.way.orthogonal() * 34.0)
			await until(func(): return s.state != "crouch", 2.0)
			await until(func(): return s.state != "dart", 2.0)
		check("  a step aside after it has aimed is enough", h.hp == h.max_hp, h.hp)
		check("  and it can be beaten", await beat(s, 20.0))


func _knights() -> void:
	for red in [false, true]:
		var word := "cobalt " if red else ""
		var h := await in_room(78, 16.5, 5.5)
		var s := only_windom(word + "knight", 18.4, 5.5)
		check("The %sCoil Knight raises its arm first" % word, await until(func(): return s.state == "raise", 9.0) and s.state_t > 0.7, s.state_t)
		await until(func(): return s.state == "rest", 3.0)
		check("  the slam hurts", h.hp == h.max_hp - (4 if red else 3), h.hp)
		h = await in_room(78, 16.5, 5.5)
		s = only_windom(word + "knight", 18.4, 5.5)
		s.ai_off = true
		s.look_dir = Vector2.LEFT
		s.take_hit(2, Vector2.RIGHT * 100.0)
		check("  plates in front", s.hp == s.full, s.hp)
		s.take_hit(2, Vector2.LEFT * 100.0)
		check("  bare behind", s.hp == s.full - 2, s.hp)
		s.take_hit(2, Vector2.LEFT * 100.0)
		check("  the cobalt one shuts after a hit" if red else "  and stays bare", s.hp == s.full - (2 if red else 4), s.hp)
		h = await in_room(78, 16.5, 5.5)
		s = only_windom(word + "knight", 18.4, 5.5)
		s.shocked()
		s.look_dir = Vector2.LEFT
		s.take_hit(2, Vector2.RIGHT * 100.0)
		check("  a coil's shock opens it in front too", s.hp == s.full - 2, s.hp)
		for who in ["dani", "angela"]:
			h = await in_room(78, 16.5, 5.5, who)
			s = only_windom(word + "knight", 19.4, 5.5)
			var out := await fight_knight_w(s, 60.0)
			check("  %s beats it by going around it" % who.capitalize(), out[0], "%.0f s, %d slots lost" % [out[1], out[2]])
	var h2 := await in_room(78, 21.9, 6.6)
	var k := only_windom("knight", 21.9, 4.6)
	k.ai_off = true
	h2.safe_t = 99.0
	check("A coil in the hall shocks a knight that stands by it", await until(func(): return k.open_t > 0.0, 9.0) and k.hp < k.full, k.hp)


## Waits out the slam, then goes around it and strikes its back.
func fight_knight_w(s: Node2D, limit: float) -> Array:
	var t := 0
	var lost := 0
	var last: int = hero().hp
	while is_instance_valid(s) and s.hp > 0 and t < limit * 60.0:
		t += 1
		var h := hero()
		if h.hp < last:
			lost += last - h.hp
		if h.hp <= 4:
			h.hp = h.max_hp
		last = h.hp
		var from: Vector2 = h.position - s.position
		var goal: Vector2 = s.position - s.look_dir * 24.0
		if OS.has_environment("TRACE") and t % 20 == 0:
			print("N ", t, " ", s.state, " ", s.hp, " look ", snappedf(s.look_dir.angle(), 0.1), " from ", from.round(), " hp ", h.hp, " ", h.action)
		if s.state == "raise":
			goal = s.position - s.look_dir * 40.0 if from.dot(s.look_dir) < 0.0 else h.position + (from.normalized() + s.look_dir) * 60.0
		elif from.dot(s.look_dir) > -8.0:
			# Around it, not through it.
			var turn := signf(s.look_dir.cross(from)) if absf(s.look_dir.cross(from)) > 2.0 else 1.0
			goal = s.position + from.normalized().rotated(turn * 0.8) * 38.0
		elif from.length() < 34.0 and s.shut_t <= 0.0:
			stop()
			if h.action == "":
				h.facing = -from.normalized()
				await tap("attack")
				t += 3
			await frames(1)
			continue
		steer_to(goal, 4.0)
		await frames(1)
	let_go()
	return [not is_instance_valid(s) or s.hp <= 0, t / 60.0, lost]


## The Coil Hall as it is, both waves.
func _hall_fight() -> void:
	for who in ["dani", "angela"]:
		await in_room(78, -1, -1, who)
		var lost := 0
		var t := 0
		while not arena.level.hall_won and t < 200:
			t += 1
			if arena.slimes.is_empty():
				await frames(20)
				continue
			var near: Node2D = arena.slimes[0]
			for s in arena.slimes:
				if s is Hare and not near is Hare:
					near = s
			var had: int = hero().hp
			if near is Hare:
				await beat(near, 1.0)
			else:
				lost += (await fight_knight_w(near, 60.0))[2]
				continue
			lost += maxi(0, had - hero().hp)
			let_go()
		check("%s wins the Coil Hall, both waves" % who.capitalize(), arena.level.hall_won, "%d slots lost" % lost)


func _guard_checks() -> void:
	var h := await in_room(82, 17.5, 5.5)
	var g: Node2D = arena.thunder
	g.take_hit(4, Vector2.LEFT)
	check("The shield holds while the wires are live", g.hp == g.full)
	await cast_cold(Vector2.LEFT)
	await until(func(): return g.state == "open", 2.0)
	check("Both wires frozen, the shield breaks", g.state == "open" and g.state_t > 2.0, g.state)
	var had: int = g.hp
	g.take_hit(4, Vector2.LEFT)
	check("  and blows land", g.hp == had - 4, [had, g.hp])
	await until(func(): return g.state != "open", 4.0)
	check("  until it is back", g.shielded)
	await until(func(): return arena.level.frozen.is_empty(), 6.0)
	hero().position = here(17.5, 5.5)
	await cast_cold(Vector2.UP)
	await frames(60)
	check("A cast to the north only freezes the wire in front of her", g.shielded and arena.level.frozen_part("WINDOM6") == 0.5, arena.level.frozen_part("WINDOM6"))
	h = await in_room(82, 13.0, 5.5)
	quiet_but_guard()
	g = arena.thunder
	await until(func(): return g.state == "pulse", 6.0)
	await until(func(): return g.state != "pulse", 2.0)
	check("The ring hurts whoever stands", h.hp == h.max_hp - 2, h.hp)
	h = await in_room(82, 13.0, 5.5)
	quiet_but_guard()
	g = arena.thunder
	await until(func(): return not g.rings.is_empty() and h.position.distance_to(g.position) - g.rings[0][0] < 24.0, 6.0)
	await tap("jump")
	await frames(40)
	check("  and a jump clears it", h.hp == h.max_hp, h.hp)
	await until(func(): return g.state == "aim" and g.state_t < 0.35, 6.0)
	await walk(h.position + Vector2(36, 0))
	await until(func(): return g.state == "calm", 2.0)
	check("  the bolt comes down where they were", h.hp == h.max_hp, h.hp)


func _guard_fight() -> void:
	for who in ["dani", "angela"]:
		var out := await fight_thunder(who, 150.0)
		check("%s beats the Thunder Guardian" % who.capitalize(), out[0] and arena.level.conduit_done, "%.0f s, %d slots lost, %d casts" % [out[1], out[2], out[3]])
	await in_room(82)
	for x in arena.heroes:
		x.hp = 1
	arena.heroes[1].hp = 0
	arena.heroes[1].down_t = 99.0
	hero().hurt(3, Vector2.ZERO)
	await until(func(): return arena.screen.id == "WINDOM2", 5.0)
	check("Losing to it puts them outside its door", arena.screen.id == "WINDOM2" and hero().hp == hero().max_hp, where())


## Real play: magic only comes from the pots. Angela casts from the east side.
func fight_thunder(who: String, limit: float) -> Array:
	await in_room(82, -1, -1, who)
	var g: Node2D = arena.thunder
	var t := 0
	var lost := 0
	var casts := 0
	var last := {}
	while arena.thunder and t < limit * 60.0:
		t += 1
		var h := hero()
		for x in arena.heroes:
			if last.get(x.who, x.hp) > x.hp and OS.has_environment("TRACE"):
				print("L ", snappedf(t / 60.0, 0.1), " ", x.who, " -", last[x.who] - x.hp, " while ", g.state, " at ", where(), " z ", x.z, " rings ", g.rings, " far ", x.position.distance_to(g.position))
			lost += maxi(0, last.get(x.who, x.hp) - x.hp)
			if x.hp <= 2:
				x.hp = x.max_hp
			last[x.who] = x.hp
		if OS.has_environment("TRACE") and t % 60 == 0:
			print("G ", t / 60, " ", g.state, " hp ", g.hp, " me ", h.who, " ", where(), " mp ", arena.heroes.map(func(x): return snappedf(x.mp, 0.1)), " pots ", arena.pots.filter(func(p): return arena.level.screen_at(p.position) == arena.screen and not p.broken).size() if "broken" in arena.pots[0] else "")
		if h.z > 0.0 or h.hurt_t > 0.0:
			await frames(1)
			continue
		var far: float = h.position.distance_to(g.position)
		if g.rings.any(func(r): return far - r[0] > 0.0 and far - r[0] < 24.0 and not r[1]):
			stop()
			await tap("jump")
			t += 4
			continue
		if g.state == "open":
			if h.who != who:
				arena.lead_with(who)
				h = hero()
			if far > 34.0:
				steer_to(Vector2(g.position.x + 30.0, g.position.y), 4.0)
			else:
				stop()
				if h.action == "":
					h.facing = h.position.direction_to(g.position)
					await tap("attack")
					t += 3
			await frames(1)
			continue
		var angela: Node2D = arena.heroes.filter(func(x): return x.who == "angela")[0]
		if angela.mp >= 4.0:
			if h.who != "angela":
				arena.lead_with("angela")
				h = hero()
			var spot := here(16.8, 5.5)
			if h.position.distance_to(spot) > 6.0:
				steer_to(spot, 3.0)
			elif g.state in ["calm", "charge"]:
				stop()
				h.facing = Vector2.LEFT
				casts += 1
				await tap("spell")
				await frames(12)
				t += 14
			await frames(1)
			continue
		# Magic from a drop on the floor, or from the nearest pot.
		var gems: Array = arena.drops.filter(func(d): return d.kind == "magic" and at_side(d.position))
		var goal := h.position
		if not gems.is_empty():
			arena.lead_with("angela")
			h = hero()
			goal = gems[0].position
		else:
			var best := 9999.0
			for p in arena.pots:
				if arena.level.screen_at(p.position) == arena.screen and p.visible and p.position.distance_to(h.position) < best:
					best = p.position.distance_to(h.position)
					goal = p.position
			if best < 26.0:
				stop()
				if h.action == "":
					h.facing = h.position.direction_to(goal)
					await tap("attack")
					t += 3
				await frames(1)
				continue
		# Around the live wires: along x 16.8 to the row they need.
		if not at_side(h.position):
			goal = here(16.5, 5.5)
		elif goal == h.position or not at_side(goal):   # a broken pot only comes back once nobody stands on it
			goal = here(16.8, 5.5)
		steer_to(goal, 4.0)
		await frames(1)
	let_go()
	return [arena.thunder == null, t / 60.0, lost, casts]


func at_side(p: Vector2) -> bool:
	return p.x > here(15.0, 0).x


# --- The ram ---

func at_ram(who := "dani") -> Node2D:
	await in_room(84, -1, -1, who)
	arena.level.ram_met = true
	await until(func(): return arena.dialogue.active, 1.0)
	await hear_out()
	return arena.ram


func _ram_parts() -> void:
	var l: Node2D = arena.level
	var r: Node2D = await at_ram()
	r.dir = Vector2.DOWN
	r.take_hit(4, Vector2.UP * 100.0)
	check("Kelsira's shield covers the front", r.hp == r.full, r.hp)
	r.take_hit(4, Vector2.DOWN * 100.0)
	check("  not the back", r.hp == r.full - 4, r.hp)
	# Every charge can be jumped from every platform.
	for i in 9:
		r = await at_ram()
		var h := hero()
		h.position = l.platform_w(i)
		arena._rejoin()
		r.move_i = 0
		r._enter("stand", 0.05)
		await until(func(): return r.state == "charge" and h.position.distance_to(r.position) < 78.0, 6.0)
		await tap("jump")
		await until(func(): return r.state != "charge", 3.0)
		await until(func(): return h.z <= 0.0, 1.0)
		check("On platform %d a jump clears the charge" % i, h.hp == h.max_hp and h.fall_t <= 0.0, h.hp)
	r = await at_ram()
	r.move_i = 0
	r._enter("stand", 0.05)
	await until(func(): return r.state == "charge", 6.0)
	await until(func(): return r.state != "charge", 4.0)
	for off in [Vector2(0, 50), Vector2(0, -50)]:   # it follows them to the edge of the platform
		r = await at_ram()
		hero().position = l.platform_w(4) + off
		arena._rejoin()
		r.position = l.platform_w(3)
		r._enter("paw", F.n("ram_warn"))
		await until(func(): return r.state == "stand", 5.0)
		check("  also at the edge %s" % off, hero().hp == hero().max_hp - 3, [hero().hp, where(), r.position])
	hero().hp = hero().max_hp - 3
	check("The charge hurts whoever stays", hero().hp == hero().max_hp - 3, hero().hp)
	# Wherever they stand, two platforms that the Latchline reaches stay free of lightning.
	var always := true
	for n in 90:
		var i := n % 9
		hero().position = l.platform_w(i)
		r.hp = r.full if n % 2 else r.full / 2
		r._mark(hero())
		var near := range(9).filter(func(p): return absi(p / 3 - i / 3) + absi(p % 3 - i % 3) == 1 and not r.marks.has(p))
		always = always and r.marks.has(i) and near.size() >= 2 and r.marks.size() == (3 if n % 2 else 4)
	check("Their platform is marked, and two neighbors are always free", always)
	# And the way over there is short enough: whoever starts half a second after the ram has landed gets away.
	for i in [0, 4, 7]:
		r = await at_ram()
		hero().position = l.platform_w(i)
		arena._rejoin()
		r.move_i = 1
		r._enter("stand", 0.05)
		await until(func(): return r.leapt and r.state != "leap", 7.0)
		hero().hp = hero().max_hp
		await frames(30)
		await chain_to(range(9).filter(func(p): return not r.marks.has(p)))
		var left: float = r.mark_t
		await until(func(): return r.marks.is_empty(), 5.0)
		await frames(5)
		check("From platform %d there is time to get away, %.1f s to spare" % [i, left], hero().hp == hero().max_hp and left > 0.0, [hero().hp, where(), r.state])
	r = await at_ram()
	r.move_i = 1
	r._enter("stand", 0.05)
	await until(func(): return r.leapt and r.state != "leap", 6.0)
	await until(func(): return r.state == "stall", 3.0)
	check("Lured onto a marked platform, the lightning stalls it", r.state == "stall" and r.state_t > 2.0, r.state)
	for state in ["paw", "charge"]:
		r = await at_ram("angela")
		r.move_i = 0
		r._enter("stand", 0.05)
		await until(func(): return r.state == state, 6.0)
		hero().facing = Vector2.UP if absf(r.position.y - hero().position.y) > 40.0 else Vector2(signf(r.position.x - hero().position.x), 0)
		await tap("spell")
		check("The Ice Prowler freezes it in its %s" % state, await until(func(): return r.state == "frozen", 1.5) and r.hp < r.full, [r.state, r.hp])
	# The Latchline: only when it is open.
	r = await at_ram()
	r.ai_off = true
	r.position = l.platform_w(6)
	await throw_line(Vector2.LEFT)
	check("The Latchline slips off while it is not open", arena.level.platform_by(hero().position) == 7 and say().contains("bats"), say())
	r.ai_off = false
	r._enter("worn", 3.0)
	await throw_line(Vector2.LEFT)
	check("  and pulls them over when it is worn out", l.platform_by(hero().position) == 6 and hero().fall_t <= 0.0 and r.state == "caught", [where(), r.state])
	# The storm, for someone who only holds against the wind and jumps.
	for w in 4:
		r = await at_ram()
		hero().position = l.platform_w(4)
		arena._rejoin()
		seed(w)
		r.position = l.platform_w(3)
		r._enter("call", 30.0)
		r._call(hero())
		r._turn_wind(w)
		var falls := total_falls()
		var ok := await ride_storm(r)
		check("The storm from wall %d can be ridden out unhurt" % w, ok and hero().hp == hero().max_hp and total_falls() == falls and r.state == "worn", [hero().hp, r.state, where()])
	r = await at_ram()
	hero().position = l.platform_w(4)
	r.position = l.platform_w(3)
	r._call(hero())
	await until(func(): return hero().hp < hero().max_hp, 12.0)
	check("  and hurts whoever does nothing", hero().hp < hero().max_hp, hero().hp)


## Stays around the middle of its platform against the wind, and jumps the waves.
func ride_storm(r: Node2D) -> bool:
	for i in 60 * 20:
		if r.state != "call":
			break
		await storm_step(r)
	let_go()
	return r.state != "call"


func storm_step(r: Node2D) -> void:
	var h := hero()
	var l: Node2D = arena.level
	var mid: Vector2 = l.platform_w(l.platform_by(h.position))
	if h.z <= 0.0 and r.zap_t >= 0.0 and r.zap_t <= 2.4 and r.zap_i == l.platform_by(h.position) and h.fall_t <= 0.0:
		# Beside the ram if they can, so it is in reach when it is worn out.
		var i: int = l.platform_by(h.position)
		var its: int = l.platform_by(r.position)
		var ways := range(9).filter(func(p): return p != its)
		ways.sort_custom(func(a, b): return absi(a / 3 - its / 3) + absi(a % 3 - its % 3) < absi(b / 3 - its / 3) + absi(b % 3 - its % 3))
		await chain_to(ways)
		return
	steer_to(mid - r.wind() * 0.12, 3.0)
	if OS.has_environment("TRACE") and not r.waves.is_empty():
		print("S ", h.position.round(), " z ", snappedf(h.z, 0.1), " waves ", r.waves.map(func(w): return snappedf((h.position - w["at"]).dot(w["dir"]), 1.0)), " act ", h.action, " hurt ", snappedf(h.hurt_t, 0.01))
	if h.z <= 0.0 and r.waves.any(func(w): return not w["hit"] and (h.position - w["at"]).dot(w["dir"]) > 0.0 and (h.position - w["at"]).dot(w["dir"]) < 48.0):
		Input.action_press("jump")
		await frames(2)
		Input.action_release("jump")
	await frames(1)


## Over to one of these platforms, or to any neighbor, with the Latchline.
func chain_to(goals: Array) -> bool:
	var l: Node2D = arena.level
	var i: int = l.platform_by(hero().position)
	for to in goals:
		if absi(to / 3 - i / 3) + absi(to % 3 - i % 3) != 1:
			continue
		var mid: Vector2 = l.platform_w(i)
		var d := Vector2(to % 3 - i % 3, to / 3 - i / 3)
		for n in 40:   # in line with the pole over there
			if absf((hero().position - mid).cross(d)) < 45.0:
				break
			steer_to(mid, 4.0)
			await frames(1)
		stop()
		await throw_line(d)
		return true
	return false


func fight_ram(who: String, limit: float) -> Array:
	var r: Node2D = await at_ram(who)
	var l: Node2D = arena.level
	var t := 0
	var lost := 0
	var last := {}
	var was := ""
	var opens := {}
	while arena.ram and r.hp > 0 and t < limit * 60.0:
		t += 1
		var h := hero()
		for x in arena.heroes:
			if last.get(x.who, x.hp) > x.hp and OS.has_environment("TRACE"):
				print("L ", snappedf(t / 60.0, 0.1), " ", x.who, " -", last[x.who] - x.hp, " while ", r.state, " marks ", r.marks, " waves ", r.waves.map(func(w): return ((x.position - w["at"]).dot(w["dir"]))), " wind ", r.wind(), " fall ", x.fall_t, " zap ", r.zap_t)
			lost += maxi(0, last.get(x.who, x.hp) - x.hp)
			if x.hp <= 3:
				x.hp = x.max_hp
			last[x.who] = x.hp
		if r.state != was:
			was = r.state
			if r.open():
				opens[was] = opens.get(was, 0) + 1
		if OS.has_environment("TRACE") and t % 20 == 0:
			print("R ", t / 60.0, " ", r.state, " ", r.hp, " on ", l.platform_by(r.position), " me ", l.platform_by(h.position), " ", where(), " z ", h.z, " fall ", h.fall_t, " ", say())
		if (h.z > 0.0 and r.state != "call") or h.fall_t > 0.0 or h.hurt_t > 0.0 or arena.tool_display.hooking():
			await frames(1)
			continue
		var mine: int = l.platform_by(h.position)
		var its: int = l.platform_by(r.position)
		if r.open():
			if mine == its:
				var side: Vector2 = r.position + r.position.direction_to(h.position) * 26.0
				if h.position.distance_to(r.position) > 32.0:
					steer_to(side, 4.0)
				else:
					stop()
					if h.action == "":
						h.facing = h.position.direction_to(r.position)
						await tap("attack")
						t += 3
			elif false:
				stop()
				if absf(h.position.y - r.position.y) > 6.0:
					steer_to(Vector2(h.position.x, r.position.y), 3.0)
				else:
					await throw_line(Vector2(signf(r.position.x - h.position.x), 0))
					t += 40
			elif absi(mine / 3 - its / 3) + absi(mine % 3 - its % 3) == 1:
				await chain_to([its])
				t += 60
			elif r.state_t > 1.0:
				await chain_to([its / 3 * 3 + mine % 3, mine / 3 * 3 + its % 3, mine / 3 * 3 + 1, 3 + mine % 3])
				t += 60
			await frames(1)
			continue
		if r.state == "charge" and h.position.distance_to(r.position) < 78.0 and (h.position - r.position).dot(r.way) > 0.0:
			stop()
			await tap("jump")
			t += 4
			continue
		if r.state == "call":
			await storm_step(r)
			continue
		if r.marks.has(mine) and (r.leapt or r.mark_t < 2.0):
			if await chain_to(range(9).filter(func(p): return not r.marks.has(p))):
				t += 60
				continue
		if h.position.distance_to(l.platform_w(mine)) > 12.0:
			steer_to(l.platform_w(mine), 4.0)
		else:
			stop()
		await frames(1)
	let_go()
	print("   opened by ", opens)
	return [not is_instance_valid(r) or r.hp <= 0, t / 60.0, lost]


func _ram_dani() -> void:
	var out := await fight_ram("dani", 200.0)
	check("Dani beats the Thunder Ram", out[0], "%.0f s, %d slots lost" % [out[1], out[2]])


func _ram_angela() -> void:
	var out := await fight_ram("angela", 200.0)
	check("Angela beats the Thunder Ram", out[0], "%.0f s, %d slots lost" % [out[1], out[2]])


# --- Kelsira on foot ---

func fight_duel(who: String, limit: float) -> Array:
	await in_room(85, -1, -1, who)
	await until(func(): return arena.dialogue.active, 4.0)
	await hear_out()
	var l: Node2D = arena.level
	var k: Node2D = arena.kelsira
	var t := 0
	var lost := 0
	var last := {}
	while arena.kelsira and k.hp > 0 and t < limit * 60.0:
		t += 1
		var h := hero()
		for x in arena.heroes:
			if last.get(x.who, x.hp) > x.hp and OS.has_environment("TRACE"):
				print("L ", snappedf(t / 60.0, 0.1), " ", x.who, " -", last[x.who] - x.hp, " ", k.state, " lead ", h.who, " act ", h.action, " z ", snappedf(x.z, 0.1), " shield t ", snappedf(k.shield_t, 0.01), " off ", (x.position - k.shield_at).round(), " her ", (x.position - k.position).round())
			lost += maxi(0, last.get(x.who, x.hp) - x.hp)
			if x.hp <= 2:
				x.hp = x.max_hp
			last[x.who] = x.hp
		if OS.has_environment("TRACE") and t % 15 == 0:
			print("D ", snappedf(t / 60.0, 0.1), " ", k.state, " ", k.hp, " on ", l.platform_by(k.position), " me ", l.platform_by(h.position), " ", where(), " out ", k.shield_out, " ", say())
		if h.z > 0.0 or h.fall_t > 0.0 or h.hurt_t > 0.0 or arena.tool_display.hooking():
			await frames(1)
			continue
		var mine: int = l.platform_by(h.position)
		var hers: int = l.platform_by(k.position)
		if k.shield_out:
			var gap: Vector2 = h.position - k.shield_at
			var flies: Vector2 = k.way if k.shield_t < 0.9 else k.shield_at.direction_to(k.position)
			if gap.length() < 74.0 and gap.dot(flies) > 0.0 and absf(gap.cross(flies)) < 22.0 and k.shield_at != k.shield_to:
				stop()
				await tap("jump")
				t += 4
				continue
		if k.state in ["stun", "empty"] and mine == hers:
			if h.position.distance_to(k.position) > 27.0:
				steer_to(k.position, 4.0)
			else:
				stop()
				if h.action == "":
					h.facing = h.position.direction_to(k.position)
					await tap("attack")
					t += 3
			await frames(1)
			continue
		if k.state == "empty" and k.shield_t > h.position.distance_to(k.position) / F.n("duel_speed") + 0.15 and mine != hers:
			stop()
			await throw_line(Vector2.from_angle(snappedf(h.position.direction_to(k.position).angle(), PI / 2.0)))
			t += 30
			continue
		if h.position.distance_to(l.platform_w(mine)) > 12.0:
			steer_to(l.platform_w(mine), 4.0)
		else:
			stop()
		await frames(1)
	let_go()
	return [not is_instance_valid(k) or k.hp <= 0, t / 60.0, lost]


func _duel_dani() -> void:
	var out := await fight_duel("dani", 90.0)
	check("Dani wins the duel", out[0], "%.0f s, %d slots lost" % [out[1], out[2]])


func _duel_angela() -> void:
	var out := await fight_duel("angela", 90.0)
	check("Angela wins the duel", out[0], "%.0f s, %d slots lost" % [out[1], out[2]])


func _forge_lose() -> void:
	for beaten in [false, true]:
		await in_room(85 if beaten else 84)
		await frames(30)
		await hear_out()
		arena.level.duel_met = true
		arena.heroes[1].hp = 0
		arena.heroes[1].down_t = 99.0
		hero().hp = 1
		hero().hurt(3, Vector2.ZERO)
		await until(func(): return arena.screen.id == "WINDOM1", 5.0)
		check("Losing to %s puts them at the way into the dungeon" % ("Kelsira" if beaten else "the ram"), arena.screen.id == "WINDOM1" and hero().hp == hero().max_hp and arena.ram == null and arena.kelsira == null, where())
		check("  with the ram still %s" % ("beaten" if beaten else "there"), arena.level.ram_beaten == beaten)
		await frames(60)
		hero().position = here(10.5, 2.0)
		await door(10.5, 0.3, "WINDOM2")
		hero().position = here(15.5, 2.0)
		await door(15.5, 0.3, "WINDOM7")
		quiet()
		hero().position = here(14.8, 3.0)
		await frames(3)
		hero().position = here(19.5, 2.4)
		await until(func(): return arena.screen.id == "WINDOM8" and arena.fade_t <= 0.0, 5.0)
		await frames(5)
		check("  and the right one waits up there, without the talk", arena.screen.id == "WINDOM8" and (arena.kelsira != null) == beaten and (arena.ram != null) != beaten and not arena.dialogue.active)


## Several pictures, one group for each word after --only=.
func _take_shots() -> void:
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps; snap() turns it on
	var groups := {"rooms": _shoot_rooms, "guard": _shoot_guard, "ram": _shoot_ram, "duel": _shoot_duel, "foes": _shoot_foes}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			await groups[a.trim_prefix("--only=")].call()


func still() -> void:
	for s in arena.slimes:
		s.ai_off = true


func _shoot_rooms() -> void:
	var l: Node2D = arena.level
	await in_room(76)
	await frames(40)
	await snap("room1")
	hero().position = here(15.5, 6)
	l.storm_t = 3.0
	await frames(6)
	await snap("room1-hum")
	hero().safe_t = 3.0
	l.storm_t = 3.49
	await frames(5)
	await snap("room1-strike")
	for spot in [[77, "room4", 9, 14.5], [78, "room3", 13, 6.5], [79, "room5", 17.5, 9.3], [80, "room2", 10.5, 8], [81, "room10", 5.0, 12.5], [82, "room6", 17.5, 5.5], [83, "room7", 13.5, 10.5], [86, "room9", 9.5, 4.5]]:
		await in_room(spot[0], spot[2], spot[3])
		still()
		await frames(50)
		await snap(spot[1])
	await in_room(77, 16, 8.6)
	await frames(30)
	await snap("room4-north")
	await in_room(81, 4.5, 5.5)
	await frames(30)
	await snap("room10-socket")
	await in_room(83, 14.8, 3.2)
	still()
	await frames(100)
	await snap("room7-lift")
	await in_room(83, 6, 9.5)
	still()
	await frames(100)
	await snap("room7-west")
	var h := await in_room(80, 19.9, 6.5)
	await door(21.7, 6.5, "WINDOM3")
	quiet()
	arena.lead_with("angela")
	hero().mp = hero().max_mp
	hero().facing = Vector2.RIGHT
	await tap("spell")
	await frames(14)
	await snap("prowler-1")
	await frames(10)
	await snap("prowler-2")
	await frames(30)
	await snap("prowler-3")


func _shoot_foes() -> void:
	await in_room(78, 16, 8)
	quiet()
	var kinds := ["mote", "red mote", "hare", "red hare", "knight", "cobalt knight"]
	for i in 6:
		arena._add_windom_foe(kinds[i], here(12 + i * 2.0, 5.5))
	still()
	await frames(20)
	await snap("foes")
	await in_room(78, 16, 8)
	quiet()
	var k: Node2D = arena._add_windom_foe("knight", here(16, 6))
	await until(func(): return k.state == "raise" and k.state_t < 0.3, 6.0)
	await snap("knight-raise")
	quiet()
	k = arena._add_windom_foe("hare", here(19, 6))
	await until(func(): return k.state == "crouch" and k.state_t < 0.2, 6.0)
	await snap("hare-crouch")


func _shoot_guard() -> void:
	await in_room(82, 16, 5.5)
	unhurt = true
	quiet_but_guard()
	var g: Node2D = arena.thunder
	await until(func(): return g.state == "pulse", 9.0)
	await frames(16)
	await snap("guard-ring")
	await until(func(): return g.state == "aim" and g.state_t < 0.3, 9.0)
	await snap("guard-aim")
	hero().position = here(17.5, 5.5)
	await cast_cold(Vector2.LEFT)
	await until(func(): return g.state == "open", 2.0)
	await frames(30)
	await snap("guard-open")
	unhurt = false


func _shoot_ram() -> void:
	await in_room(84)
	unhurt = true
	await until(func(): return arena.dialogue.active, 3.0)
	await frames(60)
	await snap("ram-talk")
	await hear_out()
	var r: Node2D = arena.ram
	await frames(40)
	await snap("ram-stand")
	for want in [["paw", 0.3, "ram-paw"], ["charge", 3.8, "ram-charge"], ["mark", 9.0, "ram-mark"], ["call", 30.0, "ram-call"]]:
		r.move_i = {"paw": 0, "charge": 0, "mark": 1, "call": 3}[want[0]]
		r._enter("stand", 0.1)
		await until(func(): return r.state == want[0] and r.state_t < want[1], 12.0)
		await frames(20 if want[0] == "mark" else 1)
		if want[0] == "call":
			await until(func(): return r.waves.size() >= 2 or r.sent >= 2, 9.0)
		await snap(want[2])
		if want[0] == "mark":
			await until(func(): return r.marks.is_empty(), 5.0)
			await frames(4)
			await snap("ram-bolts")
			await frames(30)
			await snap("ram-stall")
	await until(func(): return r.state == "worn", 9.0)
	await frames(10)
	await snap("ram-worn")
	r.hp = 1
	r.take_hit(4, Vector2.UP)
	await frames(60)
	await snap("ram-down")
	unhurt = false


func _shoot_duel() -> void:
	await in_room(85)
	unhurt = true
	arena.level.duel_met = true
	var k: Node2D = arena.kelsira
	await until(func(): return k.state == "aim" and k.state_t < 0.3, 12.0)
	await snap("duel-aim")
	await until(func(): return k.state == "empty" and k.shield_t > 0.35, 5.0)
	await snap("duel-empty")
	k.hp = 1
	k._enter("stun", 2.0)
	k.take_hit(4, Vector2.UP)
	await until(func(): return arena.level.duel_won, 6.0)
	await frames(60)
	await snap("duel-won")
	hero().position = arena.level.platform_w(4) + Vector2(0, 28)
	await walk(arena.level.platform_w(4) + Vector2(0, 10))
	await frames(60)
	await snap("crystal")
	unhurt = false
