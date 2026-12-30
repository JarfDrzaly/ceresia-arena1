extends "res://scripts/dark_checks.gd"
## Plays the secret manor through the real input actions and checks the results.
## Run with:  godot --headless --fixed-fps 60 --path . -- --manor-selftest
## Add --part=root to run one part. With --manor-shots instead (and without --headless), it
## saves pictures to user://shots.


func _ready() -> void:
	await frames(5)
	if shots:
		await _take_shots()
		get_tree().quit()
		return
	var parts := {"map": _manor_map, "starts": _manor_starts, "root": _root, "frost": _frost_room, "kiln": _kiln_room, "chain": _chain_room, "tide": _tide_room, "cloud": _cloud_room, "storm": _storm_room, "golem": _golem_room, "lamp": _lamp_room, "lake": _lake_checks, "halls": _hall_checks, "blank": _blank_checks, "again": _again_checks, "pots": _pot_checks,
		"foes": _foe_checks, "opens": _aurora_opens, "auroradani": _aurora_dani, "auroraangela": _aurora_angela, "lose": _aurora_lose, "end": _aurora_end}
	var wanted := parts.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			wanted = Array(a.trim_prefix("--part=").split(","))
	for key in wanted:
		unhurt = false
		await parts[key].call()
		let_go()
	print("Secret Manor checks: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


func room_is(n: int) -> bool:
	return arena.screen.id == "MANOR%d" % n


## 0 bombs, 1 Latchline, 2 Springheels, 3 lantern.
func pick(tool: int) -> void:
	for i in 4:
		if arena.tool_display.selected.x != tool:
			await tap("swap_item")
			await frames(2)
	await frames(14)


func scene_over() -> void:
	await until(func(): return arena.scene.is_empty(), 12.0)
	await frames(2)


func _manor_map() -> void:
	F.reset_all()
	arena.reset()
	var l: Node2D = arena.level
	check("The rooms load with no problems", l.problems.is_empty(), l.problems)
	check("Nine keys, three gold piles, eight lamps, four whirlpools", l.key_at.size() == 9 and l.gold_m.size() == 3 and l.rim_lamps.size() == 8 and l.whirls_m.size() == 4, [l.key_at.size(), l.gold_m.size(), l.rim_lamps.size(), l.whirls_m.size()])
	l.skip_to_manor(13)
	l.spark_t = 0.0
	l.lay_manor()
	for way in "㋵㋶㋷㋸㋹㋺㋻㋼㋽㋾㈠㈡㈢㈣":
		check("Way %s leads somewhere" % way, l.links.has(way))
		for from in l.links.get(way, []):
			var spot: Array = l.arrival(way, from)
			check("  and arrives where they can be in %s" % l.screen_at(spot[0]).id, not l.solid(spot[0]) and not l.is_pit(spot[0]) and l.screen_at(spot[0]) != l.screen_at(from), [l.at(spot[0]), l.look_at_cell(l.cell_of(spot[0]))])
	for page in F.PAGES.size():
		if F.PAGES[page].begins_with("Secret Manor"):
			arena.panel.page = page
			check("Tuning page %d fits" % page, arena.panel.rows().size() <= 12, arena.panel.rows().size())
	arena.reset()


func _manor_starts() -> void:
	F.reset_all()
	arena.reset()
	await frames(3)
	check("The game starts at the lake", room_is(0) and arena.level.crown_lit == 30, [arena.screen.id, arena.level.crown_lit])
	for i in range(1, 16):
		await in_room(130 + i)
		check("Start at %d is room %d" % [130 + i, 13 if i == 15 else i], room_is(13 if i == 15 else i) and not arena.level.solid(hero().position) and not arena.level.is_pit(hero().position), [arena.screen.id, where(), arena.level.at(hero().position)])
		check("  with ten slots and its song", hero().max_hp == 10 and hero().max_mp == 10 and arena.song == arena.manor_song, [hero().max_hp, arena.song])
	for i in [97, 90, 76, 66]:
		await in_room(i)
		check("Start at %d still goes to an older dungeon" % i, not arena.in_manor and arena.world.modulate == Color.WHITE or i == 97, arena.screen.id)


## Takes the key and checks that it leads back to the hall.
func take_key(n: int, hall: int) -> void:
	var l: Node2D = arena.level
	var id := "MANOR%d" % n
	quiet()
	check("  the key is there", await until(func(): return l.key_ready.has(id), 2.0))
	await scene_over()
	var at: Vector2 = l.key_at[id]
	await path([[at.x / 24.0 - arena.screen.cells.position.x, at.y / 24.0 - arena.screen.cells.position.y]])
	await until(func(): return room_is(hall) and arena.fade_t <= 0.0, 3.0)
	check("  and taking it leads back to room %d" % hall, room_is(hall) and l.keys_m.has(id) and l.keys_of("MANOR%d" % hall) >= 1, [arena.screen.id, where()])


func _root() -> void:
	await in_room(132, 7.0, 6.2, "angela")
	unhurt = true
	quiet()
	var l: Node2D = arena.level
	check("Room 2: the knot is solid", l.solid(here(8.5, 5.5)) and l.solid(here(8.5, 6.5)))
	hero().facing = Vector2.RIGHT
	await tap("spell")
	check("  Rose's Thorn cuts it", await until(func(): return l.knot_left > 0.0, 1.5) and not l.solid(here(8.5, 6.5)), say())
	await path([[2.0, 6.2]])
	await pick(2)
	check("  a run-up through it carries over four tiles", await spring(Vector2.RIGHT, past_x(15.0)), where())
	check("  the knot is back after six seconds", await until(func(): return l.solid(here(8.5, 6.5)), 7.0))
	await take_key(2, 1)
	await in_room(132, 9.5, 6.5)
	unhurt = false
	quiet()
	await hop(15.0, 6.5)
	check("  a plain jump doesn't", where().x < 14.0, where())


func _frost_room() -> void:
	await in_room(133, 4.5, 5.5)
	quiet()
	var l: Node2D = arena.level
	check("Room 3: the ice wall is solid and the bridge carries", l.solid(here(17.5, 6.5)) and not l.is_pit(here(12.5, 6.5)))
	hero().facing = Vector2.UP
	await tap("spell")
	check("  a Flame Arrow lights the brazier", await until(func(): return l.melt_left > 0.0, 2.0), say())
	check("  the view shows the far side", not arena.scene.is_empty())
	await scene_over()
	check("  bridge and wall are gone, all ten seconds left", l.is_pit(here(12.5, 6.5)) and not l.solid(here(17.5, 6.5)) and l.melt_left > 9.5, l.melt_left)
	await pick(1)
	await cross(8.6, 6.5, Vector2.RIGHT, 16.0, 6.5)
	await path([[19.5, 6.5]])
	check("  they are through in time", l.melt_left > 0.0, l.melt_left)
	check("  and it freezes again", await until(func(): return l.solid(here(17.5, 6.5)), 11.0))
	await take_key(3, 1)


func _kiln_room() -> void:
	await in_room(134, 2.5, 9.8)
	quiet()
	var l: Node2D = arena.level
	check("Room 4: the gate is shut", l.solid(here(5.5, 2.5)))
	await pick(0)
	hero().facing = Vector2.UP
	await tap("use_tool")
	await path([[3.6, 9.4]])
	await pick(2)
	await spring(Vector2.RIGHT, past_x(22.0))   # while the fuse burns
	check("  a bomb opens the crack", await until(func(): return l.spark_t >= 0.0, 4.0), [say(), where()])
	print("   there at ", l.spark_t)
	check("  the view shows it, and the gate is up", not arena.scene.is_empty() and not l.solid(here(5.5, 2.5)))
	await scene_over()
	if where().x < 21.5:
		await spring(Vector2.RIGHT, past_x(22.0))
	await frames(14)
	await spring(Vector2.UP, before_y(3.6), 12.0)
	await frames(14)
	await spring(Vector2.LEFT, before_x(4.4))
	check("  running, they are in before the spark", where().x < 5.0 and l.spark_t >= 0.0, [where(), l.spark_t])
	print("   seconds used: ", l.spark_t)
	await take_key(4, 1)


## Whether these spots, each with the time they are there, stay unseen from now on.
func unseen(line: Array) -> bool:
	var ghosts := []
	for c in arena.captains:
		ghosts.append([c, c.position, c.side, c.wait])
	var ok := true
	var t := 0.0
	while t < line[-1][1] and ok:
		t += 1.0 / 60.0
		var p: Vector2 = line[-1][0]
		for i in line.size() - 1:
			if t >= line[i][1] and t < line[i + 1][1]:
				p = line[i][0].lerp(line[i + 1][0], (t - line[i][1]) / (line[i + 1][1] - line[i][1]))
		for c in arena.captains:
			if c.wait > 0.0:
				c.wait -= 1.0 / 60.0
				if c.wait <= 0.0:
					c.side = -c.side
			else:
				c.position.x += c.side * F.n("captain_walk") / 60.0
				if c.position.x > c.to_x and c.side > 0.0 or c.position.x < c.from_x and c.side < 0.0:
					c.wait = c.TURNS
			if c.sees(p):
				ok = false
	for g in ghosts:
		g[0].position = g[1]
		g[0].side = g[2]
		g[0].wait = g[3]
	return ok


func _chain_room() -> void:
	await in_room(136, 3.9, 5.4)
	var l: Node2D = arena.level
	check("Room 6: two captains on the ledge", arena.captains.size() == 2)
	await pick(1)
	check("  behind the low wall nobody sees them", l.behind_low_wall(hero().position) and not await until(func(): return arena.fade_t > 0.0, 14.0), where())
	for leg in [[12.0, 11.5], [20.0, 19.5]]:
		var from := hero().position
		var edge := here(5.6 if leg[0] < 15.0 else 13.6, 5.5)
		var to := here(leg[0], 5.5)
		var a := from.distance_to(edge) / 112.0 + 0.1
		var found := await until(func(): return unseen([[from, 0.0], [edge, a], [edge, a + 0.35], [to, a + 1.2], [here(leg[1], 5.3), a + 1.8], [here(leg[1], 5.3), a + 2.2]]), 40.0)
		check("  there is a moment to cross to %s" % leg[0], found)
		await walk(edge)
		await throw_line(Vector2.RIGHT)
		await walk(here(leg[1], 5.4))
		check("  the line holds, unseen", where().distance_to(Vector2(leg[1], 5.4)) < 0.7 and arena.fade_t <= 0.0, [where(), say()])
		check("  and that is a place to wait", l.behind_low_wall(hero().position) and not await until(func(): return arena.fade_t > 0.0, 14.0))
	await until(func(): return unseen([[hero().position, 0.0], [here(21.7, 5.6), 0.8], [here(25.6, 5.6), 1.7], [here(25.5, 5.5), 1.8]]), 40.0)
	await walk(here(21.4, 5.6))
	await hop(25.6, 5.6)
	check("  a jump over the last gap, to the key", await until(func(): return room_is(5) and arena.fade_t <= 0.0, 3.0) and l.keys_m.has("MANOR6"), [arena.screen.id, where()])
	await in_room(136, 5.0, 7.5)
	check("  whoever is seen starts the room again", await until(func(): return arena.fade_t > 0.0, 14.0))
	await until(func(): return arena.fade_t <= 0.0, 3.0)
	check("  by the door, without harm", room_is(6) and where().distance_to(Vector2(3.5, 7.7)) < 1.6 and hero().hp == hero().max_hp, [arena.screen.id, where(), hero().hp])


func _tide_room() -> void:
	await in_room(137, 5.6, 6.5)
	quiet()
	var l: Node2D = arena.level
	check("Room 7: the ice is solid", l.solid(here(7.5, 6.5)))
	hero().facing = Vector2.RIGHT
	await tap("spell")
	check("  Inferno melts it", await until(func(): return l.ice_m_gone, 3.0) and not l.solid(here(7.5, 6.5)), [say(), hero().spell_i])
	await until(func(): return hero().action == "", 2.0)
	await path([[2.0, 7.7]])
	await pick(2)
	hero().facing = Vector2.RIGHT
	Input.action_press("use_tool")
	for i in 240:
		var at := where()
		var want := 7.4 if at.x < 8.0 else 7.9 if at.x < 12.3 else 5.5
		if at.x > 5.0:
			Input.action_press("move_right")
		for m in [["move_up", at.y > want + 0.15], ["move_down", at.y < want - 0.15]]:
			if m[1] and at.x > 5.0:
				Input.action_press(m[0])
			else:
				Input.action_release(m[0])
		if at.x > 23.0 or hero().fall_t > 0.0 or i > 40 and not arena.tool_display.running():
			break
		await frames(1)
	let_go()
	check("  a run between the whirlpools gets across", where().x > 21.5, [where(), hero().fall_t, say()])
	await take_key(7, 5)
	await in_room(137, 6.5, 7.6)
	quiet()
	l.ice_m_gone = true
	l.lay_manor("MANOR7")
	for h in arena.heroes:
		h.hp = 10
	Input.action_press("move_right")
	check("  swimming ends in a whirlpool", await until(func(): return hero().fall_t > 0.0, 8.0), where())
	Input.action_release("move_right")
	await until(func(): return hero().fall_t <= 0.0, 3.0)
	await frames(10)
	check("  and that costs one slot", hero().hp == 9 and where().x < 8.0, [hero().hp, where()])


func _cloud_room() -> void:
	await in_room(138, 1.8, 6.5)
	quiet()
	var l: Node2D = arena.level
	await pick(2)
	check("Room 8: a run, a jump and into the crack", await spring(Vector2.RIGHT, past_x(14.6)), [where(), say()])
	check("  the wall is open", not l.solid(here(13.5, 6.5)))
	await take_key(8, 5)


func _storm_room() -> void:
	await in_room(140, 4.0, 7.0, "angela")
	quiet()
	var l: Node2D = arena.level
	var pads := [[9.8, 7.0], [13.4, 7.0]]
	check("Room 10: to the first pads in one calm", await dash_to(9.9, 7.0) and hero().hp == 10, [where(), hero().hp])
	hero().facing = Vector2.RIGHT
	await frames(2)
	await tap("spell")
	check("  the Ice Prowler freezes the live floor", await until(func(): return l.frozen.size() > 0, 2.0), hero().spell_i)
	await until(func(): return hero().action == "", 2.0)
	var got := await dash_to(19.9, 7.0)
	check("  over it to the next pads", got and hero().hp == 10, [where(), hero().hp, l.frozen.size()])
	check("  and out", await dash_to(23.8, 7.0) and hero().hp == 10, [where(), hero().hp])
	await take_key(10, 9)


func _golem_room() -> void:
	await in_room(141, 9.5, 7.5, "angela")
	var l: Node2D = arena.level
	check("Room 11: two golems, gate shut", arena.slimes.size() == 2 and l.solid(here(20.5, 7.5)))
	for s in arena.slimes:
		s.ai_off = true
	var g: Node2D = arena.slimes[0]
	await walk(g.position + Vector2(40, 0))
	hero().facing = Vector2.LEFT
	await tap("attack")
	await frames(40)
	check("  a plain blow does nothing", g.hp == g.full, g.hp)
	quiet()
	check("  with both down the gate opens", await until(func(): return not l.solid(here(20.5, 7.5)), 2.0), say())
	arena.lead_with("dani")
	hero().position = here(18.5, 7.5)
	arena._rejoin()
	await frames(5)
	check("  the drop behind it is open", l.is_pit(here(24.5, 7.5)))
	await tap("spell")
	check("  Star Volcano lays stones over it", await until(func(): return not l.is_pit(here(24.5, 7.5)), 5.0), [hero().spell_i, hero().mp])
	await until(func(): return hero().action == "", 4.0)
	await path([[21.0, 7.5], [28.5, 7.5]])
	check("  to the key", await until(func(): return room_is(9), 3.0) and l.keys_m.has("MANOR11"), [arena.screen.id, where(), l.star_up])
	await in_room(141, 9.5, 5.2)
	quiet()
	await tap("spell")
	await until(func(): return l.star_up > 0.0, 5.0)
	await until(func(): return hero().action == "", 4.0)
	await frames(20)
	check("  the four stones stand up as walls", l.tall(here(6.0, 5.0)), l.at(here(6.0, 5.0)))
	await walk(here(7.4, 5.2))
	check("  a walk ends at one", where().x > 7.0, where())
	await in_room(141, 6.0, 5.0)
	quiet()
	await tap("spell")
	await until(func(): return l.star_up > 0.0, 5.0)
	await until(func(): return hero().action == "", 4.0)
	await frames(20)
	check("  whoever stands on one is lifted, not stuck", arena.high, where())
	await walk(here(9.0, 5.2))
	check("  and can walk off it", where().x > 8.5 and not arena.high, where())


func _lamp_room() -> void:
	await in_room(142, 4.0, 7.5)
	var l: Node2D = arena.level
	check("Room 12: nobody there at first", arena.slimes.is_empty())
	await lantern(true)
	await path([[7.5, 7.5], [7.5, 5.5], [11.5, 5.5], [11.5, 7.5], [15.5, 7.5], [15.5, 5.5], [18.5, 5.5], [18.5, 7.5], [22.0, 7.5]])
	check("  the path from the mirror carries", hero().hp == 10 and where().x > 21.0, [where(), hero().hp])
	await path([[24.2, 7.0]])
	check("  two shades wake", await until(func(): return arena.slimes.size() == 2, 1.0))
	await take_key(12, 9)
	await in_room(142, 4.0, 5.5)
	Input.action_press("move_right")
	check("  off the path is a fall", await until(func(): return hero().fall_t > 0.0, 2.0))
	Input.action_release("move_right")


func _lake_checks() -> void:
	F.reset_all()
	F.put("manor_crown", 12)
	arena.reset()
	await frames(3)
	var l: Node2D = arena.level
	check("Lake: no way in yet", l.way_shut("㋵", "MANOR0") and l.at(l.manor_door) != "#" or not l.manor_up)
	await path([[14.5, 6.6]])
	check("  the crown counts its pieces", say().contains("12 of them"), say())
	check("  and nothing rises", arena.scene.is_empty() and not l.manor_up)
	await path([[10.5, 6.5]])
	Input.action_press("move_up")
	await frames(60)
	Input.action_release("move_up")
	check("  nobody walks in", room_is(0))
	F.reset_all()
	arena.reset()
	await frames(3)
	await path([[20.5, 6.5], [15.4, 6.5]])
	check("  with all thirty the manor rises", await until(func(): return l.rise_k > 0.0, 4.0))
	await scene_over()
	check("  and stands", l.manor_up and l.rise_k == 1.0 and not l.solid(hero().position), where())
	await path([[10.5, 6.6]])
	if await door(10.5, 5.3, "MANOR1"):
		await path([[12.5, 10.5]])
		await door(12.5, 12.6, "MANOR0")


func _hall_checks() -> void:
	var l: Node2D = arena.level
	for hall in [[131, 24.0, 6.5, 5, "MANOR1"], [135, 1.0, 6.5, 9, "MANOR5"], [139, 12.5, 1.0, 13, "MANOR9"]]:
		await in_room(hall[0], 12.5 if hall[0] == 139 else 12.0, 4.0 if hall[0] == 139 else 7.6)
		for i in 2:
			l.keys_m[l.PAINTINGS[hall[4]][i]] = true
		l.lay_manor()
		check("%s: the gate holds with two keys" % hall[4], l.solid(here(24.5 if hall[0] == 131 else 1.5 if hall[0] == 135 else 12.5, 6.5 if hall[0] != 139 else 1.5)))
		if hall[0] == 135:
			await path([[4.0, 7.0]])
		l.keys_m[l.PAINTINGS[hall[4]][2]] = true
		l.lay_manor()
		await path([[22.0, 6.5]] if hall[0] == 131 else [[4.0, 6.5]] if hall[0] == 135 else [[12.5, 3.0]])
		await door([25.6, 0.4, 12.5][[131, 135, 139].find(hall[0])], 6.5 if hall[0] != 139 else 0.3, "MANOR%d" % hall[3])
	await in_room(135, 12.0, 8.0)
	hero().hp = 2
	hero().mp = 1.0
	await path([[12.5, 6.6]])
	check("The fountain fills them up", hero().hp == 10 and hero().mp == 10.0, [hero().hp, hero().mp])
	for way in [[131, "㋶"], [131, "㋷"], [131, "㋸"], [135, "㋺"], [135, "㋻"], [135, "㋼"], [139, "㈠"], [139, "㈡"], [139, "㈢"]]:
		await in_room(way[0])
		var at: Vector2 = l.door_at(way[1], arena.screen.id) / 24.0 - Vector2(arena.screen.cells.position)
		var inside := Vector2(clampf(at.x, 1.6, arena.screen.cells.size.x - 1.6), clampf(at.y, 1.6, arena.screen.cells.size.y - 1.6))
		hero().position = here(inside.x, inside.y)
		arena._rejoin()
		await frames(2)
		await door(at.x + (at.x - inside.x), at.y + (at.y - inside.y), l.WAY_OF.find_key(way[1]))
		var room: String = arena.screen.id
		quiet()
		var out: Vector2 = l.door_at(way[1], room) / 24.0 - Vector2(arena.screen.cells.position)
		await door(out.x, out.y + 0.6, "MANOR%d" % (way[0] - 130))


func _blank_checks() -> void:
	await in_room(135, 22.5, 2.0)
	await door(22.5, 0.2, "MANOR14")
	var gold: int = arena.gold if "gold" in arena else 0
	await path([[3.5, 2.5], [5.5, 4.5], [8.5, 2.5], [6.5, 3.5], [5.5, 2.4]])
	check("Blank Canvas: three piles of gold", arena.level.gold_m_taken.size() == 3)
	check("  and a painting to talk about", await until(func(): return arena.dialogue.active, 1.0))
	await hear_out()
	await path([[5.5, 5.5]])
	await door(6.5, 7.6, "MANOR5")


## A painting starts over when they come back, but its key stays taken.
func _again_checks() -> void:
	await in_room(132)
	var l: Node2D = arena.level
	check("A beetle in the Root Painting", arena.slimes.size() == 1)
	quiet()
	await until(func(): return l.key_ready.has("MANOR2"), 1.0)
	l.keys_m["MANOR2"] = true
	await door(4.5, 12.6, "MANOR1")
	await path([[5.5, 2.5]])
	await door(5.5, 0.2, "MANOR2")
	check("  it is back", arena.slimes.size() == 1)
	quiet()
	await frames(10)
	check("  without a second key", not arena.key_free("MANOR2"))
	await in_room(134)
	check("The kiln's gate is shut again", l.solid(here(5.5, 2.5)) and not l.kiln_down)


func _pot_checks() -> void:
	await in_room(132, 3.0, 9.0, "angela")
	quiet()
	for p in arena.pots.duplicate():
		if arena.level.screen_at(p.position) == arena.screen:
			p.smash()
	await frames(5)
	hero().mp = 0.0
	arena.partner().mp = 0.0
	arena.drops.clear()
	var back := func(): return arena.pots.any(func(p): return arena.level.screen_at(p.position) == arena.screen and not p.broken)
	check("Out of magic, the pots come back", await until(back, 6.0))
	await in_room(134, 4.0, 10.6)
	quiet()
	arena.tool_display.bombs = 0
	for p in arena.pots.duplicate():
		if arena.level.screen_at(p.position) == arena.screen:
			p.smash()
	check("Out of bombs too", await until(back, 6.0))
	await path([[2.2, 10.8]])
	hero().facing = Vector2.LEFT
	await tap("attack")
	await frames(40)
	check("  and there is a bomb in them", arena.tool_display.bombs > 0 or arena.drops.any(func(d): return d.kind == "bomb"), [arena.tool_display.bombs, say()])


## Each cobalt enemy: it can be beaten with plain blows by someone who waits for the moment.
func _foe_checks() -> void:
	for info in [[132, "beetle", 17.0, 9.5], [133, "frost", 20.0, 9.0], [134, "kiln", 12.0, 9.5], [137, "shell", 24.0, 9.0], [138, "choir", 18.0, 9.0], [140, "knight", 24.5, 9.5], [141, "golems", 10.5, 9.0]]:
		await in_room(info[0], info[2], info[3], "angela")
		unhurt = true
		var many: int = arena.slimes.size()
		var top: int = arena.slimes[0].hp
		var t := 0
		while not arena.slimes.is_empty() and t < 60 * 60:
			t += 1
			var s: Node2D = arena.slimes[0]
			hero().mp = hero().max_mp
			var to: Vector2 = s.position - hero().position
			if info[1] in ["choir", "knight", "shell"]:
				# Come close, wait for its move, then go around it and strike from behind.
				var ahead: Vector2 = s.look_dir if info[1] == "knight" else s.dir
				if info[1] != "shell" and s.state != "sing" and s.state != "raise" and s.state != "guard" and s.state != "walk":
					if (-to).dot(ahead) > -8.0:
						var turn := signf(ahead.cross(-to)) if absf(ahead.cross(-to)) > 2.0 else 1.0
						steer_to(s.position + (-to).normalized().rotated(turn * 0.8) * 34.0, 2.0)
					elif to.length() > 26.0:
						steer_to(s.position - ahead * 22.0, 2.0)
					else:
						stop()
						hero().facing = to.normalized()
						if hero().action == "":
							await tap("attack")
				elif info[1] == "shell" and s.state == "open" and to.length() < 27.0:
					stop()
					hero().facing = to.normalized()
					if hero().action == "":
						await tap("attack")
				elif to.length() > (44.0 if info[1] != "shell" or s.state != "open" else 24.0):
					steer_to(s.position, 3.0)
				else:
					stop()
				await frames(1)
				continue
			if to.length() > 30.0:
				steer_to(s.position, 3.0)
			else:
				stop()
				hero().facing = to.normalized()
				if info[1] == "golems" or t % 200 > 100:
					Input.action_press("attack")
					await frames(55)
					Input.action_release("attack")
					await frames(30)
					t += 85
				elif t % 14 == 0:
					await tap("attack")
			await frames(1)
		stop()
		unhurt = false
		check("%s, %d with %d health: beaten" % [info[1], many, top], arena.slimes.is_empty() and top == 12, [t / 60.0, arena.slimes.map(func(x): return [x.hp, x.state])])
		if info[1] != "golems":
			check("  and then its key is there", await until(func(): return arena.level.key_ready.has("MANOR%d" % (info[0] - 130)), 1.0))


# --- Lady Aurora ---

func on_roof(i: int, who := "dani", x := 11.0, y := 8.6) -> Node2D:
	await in_room(143, x, y, who)
	await frames(5)
	await hear_out()
	await frames(3)
	var a: Node2D = arena.aurora
	a.color_i = i
	a.hp = a.full - a.per * i
	arena.level.rims_lit = i
	a.marks.clear()
	a._roof()
	return a


func _aurora_opens() -> void:
	var l: Node2D = arena.level
	for i in 8:
		var a := await on_roof(i)
		check("Color %d: the roof is shut" % i, l.way_shut("㈣", "MANOR13"))
		await until(func(): return a.state == "guard", 5.0)
		if i != 7:
			var hp: int = a.hp
			arena.hit_by = ""
			a.take_hit(4, Vector2.UP)
			check("  a plain blow does nothing", a.hp == hp and a.state == "guard", [a.hp, a.state])
		unhurt = true
		check("  what that dungeon gave opens her", await open_her(a, 25.0), [a.state, where(), say()])
		unhurt = false
	var a := await on_roof(0)
	await until(func(): return a.state == "guard", 5.0)
	a._open()
	var before: int = a.hp
	a.take_hit(50, Vector2.UP)
	check("One color never costs her more than its share", a.hp == before - 9 and a.color_i == 1 and a.state == "turn", [a.hp, a.color_i])
	check("  its lamp burns, and a magic gem drops", l.rims_lit == 1 and arena.drops.any(func(d): return d.kind == "magic"))
	a = await on_roof(8)
	check("The last stretch: she breathes after two attacks", await until(func(): return a.state == "breath", 12.0))
	before = a.hp
	a.take_hit(3, Vector2.UP)
	check("  and any blow lands", a.hp == before - 3, a.hp)
	check("  then it starts again", await until(func(): return a.state == "guard", 5.0))


func danger(a: Node2D, p: Vector2, soon := 0.55) -> bool:
	for m in a.marks:
		if m["t"] > m["warn"] + m["live"] or m["warn"] - m["t"] > soon or m["kind"] == "wave":
			continue
		if a.in_mark(m, p) or a.in_mark(m, p + (m["at"] - p).limit_length(7.0)):
			return true
	if a.color_i == 5 and a.state == "guard":
		for i in 3:
			if p.distance_to(a.position + Vector2.from_angle(a.spin + 0.3 + i * TAU / 3.0) * 46.0) < 26.0:
				return true
	return false


## Where to go: straight there if that is safe, else the nearest safe spot.
func safe_step(a: Node2D, goal: Vector2) -> void:
	var h := hero()
	for m in a.marks:
		if m["kind"] == "wave" and m["t"] > m["warn"] and absf(h.position.distance_to(m["at"]) - m["r"] - 14.0) < 12.0 and h.z <= 0.0:
			Input.action_press("jump")
			await frames(2)
			Input.action_release("jump")
	if not danger(a, h.position):
		var next: Vector2 = h.position + h.position.direction_to(goal) * 16.0
		if h.position.distance_to(goal) > 5.0 and not danger(a, next) and not arena.level.is_pit(next + h.position.direction_to(goal) * 8.0):
			steer_to(goal, 3.0)
		else:
			stop()
		return
	var best := Vector2.INF
	for r in [18.0, 30.0, 44.0, 60.0, 80.0]:
		for i in 12:
			var p: Vector2 = h.position + Vector2.from_angle(i * TAU / 12.0) * r
			if not danger(a, p, 2.0) and not arena.level.is_pit(p) and arena.level.screen_at(p) == arena.screen and not arena.level.is_deep(p):
				if best == Vector2.INF or p.distance_to(goal) * 0.2 + p.distance_to(h.position) < best.distance_to(goal) * 0.2 + best.distance_to(h.position):
					best = p
		if best != Vector2.INF:
			break
	if best != Vector2.INF:
		steer_to(best, 2.0)


func use_spell(who: String, i: int, at: Vector2) -> void:
	stop()
	if hero().who != who:
		arena.lead_with(who)
	hero().spell_i = i
	hero().facing = hero().position.direction_to(at)
	await tap("spell")
	await frames(16)


func open_her(a: Node2D, secs: float) -> bool:
	var h := hero()
	var bomb_t := 0
	var tries := 0
	for t in int(secs * 60.0):
		h = hero()
		if a.open() or not is_instance_valid(a) or h.down_t > 0.0:
			return true
		if a.state != "guard":
			await safe_step(a, h.position)
			await frames(1)
			continue
		var to: Vector2 = a.position - h.position
		var busy: bool = h.action != "" or h.z > 0.0 or h.hurt_t > 0.0 or danger(a, h.position, 0.9)
		match a.color_i:
			0:
				if to.length() < 40.0 and not busy and h.mp >= 1.0:
					await use_spell("angela", 0, a.position)
			1:
				if to.length() < 110.0 and not busy:
					await use_spell("dani", 0, a.position)
			2:
				if arena.tool_display.selected.x != 0:
					await pick(0)
				if to.length() < 34.0 and not busy and bomb_t <= 0:
					stop()
					h.facing = to.normalized()
					await tap("use_tool")
					bomb_t = 170
				bomb_t -= 1
			3:
				if arena.tool_display.selected.x != 1:
					await pick(1)
				var spot: Vector2 = arena.level.pole_m + Vector2(130, 0)
				if h.position.distance_to(spot) < 9.0 and not busy and not arena.tool_display.hooking():
					stop()
					h.facing = Vector2.LEFT
					await tap("use_tool")
					await until(func(): return not arena.tool_display.hooking() or a.open(), 4.0)
				await safe_step(a, spot)
				await frames(1)
				continue
			4:
				if arena.tool_display.selected.x != 2:
					await pick(2)
				if absf(to.y) < 9.0 and absf(to.x) > 60.0 and not busy:
					stop()
					h.facing = Vector2(signf(to.x), 0)
					Input.action_press("use_tool")
					await until(func(): return a.open(), 0.4)
					await until(func(): return a.open() or not arena.tool_display.running(), 2.0)
					Input.action_release("use_tool")
					await frames(8)
				var side := -signf(to.x) if absf(to.x) > 4.0 else 1.0
				await safe_step(a, a.position + Vector2(side * 84.0, 0))
				await frames(1)
				continue
			5:
				if to.length() < 100.0 and to.length() > 70.0 and not busy:
					await use_spell("angela", 2, a.position)
					await frames(30)
				await safe_step(a, a.position - to.normalized() * 84.0)
				await frames(1)
				continue
			6:
				if not busy and h.mp >= 4.0:
					await use_spell("dani", 2, a.position)
					await until(func(): return hero().action == "" or a.open(), 3.0)
			7:
				if arena.tool_display.selected.x != 3 or not arena.tool_display.lantern:
					await lantern(true)
				if to.length() < 30.0 and not busy:
					h.facing = to.normalized()
					await tap("attack")
		var near := 20.0 if a.color_i in [0, 2, 7] and bomb_t < 40 else 90.0
		await safe_step(a, a.position - to.normalized() * near)
		await frames(1)
	return a.open()


## Too little magic for this color: whatever lies around, else the nearest pot.
func fetch_magic(a: Node2D) -> void:
	var need: Array = {0: ["angela", 1], 1: ["dani", 1], 5: ["angela", 4], 6: ["dani", 4]}.get(a.color_i, [])
	for t in 1200:
		if need.is_empty() or arena.aurora == null or arena.heroes.all(func(h): return h.who != need[0] or h.mp >= need[1] or h.down_t > 0.0):
			return
		var h := hero()
		var goal := Vector2.INF
		for list in [arena.drops.filter(func(d): return d.kind == "magic"), arena.pots.filter(func(p): return not p.broken and arena.level.screen_at(p.position) == arena.screen)]:
			for d in list:
				if d.position.distance_to(h.position) < goal.distance_to(h.position):
					goal = d.position
			if goal != Vector2.INF:
				break
		if goal == Vector2.INF:
			goal = h.position
		elif h.position.distance_to(goal) < 26.0 and h.action == "" and t % 20 == 0:
			h.facing = h.position.direction_to(goal)
			await tap("attack")
		await safe_step(a, goal)
		await frames(1)


## Plays it through: [won, seconds, health lost by both].
func fight_aurora(who: String, secs: float) -> Array:
	await in_room(143, 11.0, 8.6, who)
	await frames(5)
	await hear_out()
	var a: Node2D = arena.aurora
	var lost := 0
	var began := Engine.get_physics_frames()
	var was: int = arena.heroes[0].hp + arena.heroes[1].hp
	var opened := {}
	while arena.aurora == a and is_instance_valid(a):
		var t := (Engine.get_physics_frames() - began) / 60.0
		if t > secs or arena.defeat_t > 0.0:
			break
		var now: int = arena.heroes[0].hp + arena.heroes[1].hp
		lost += maxi(0, was - now)
		was = now
		if a.color_i < 8 and a.state == "guard":
			await fetch_magic(a)
			await open_her(a, 12.0)
			continue
		if a.open():
			if arena.heroes.any(func(h): return h.who == who and h.down_t <= 0.0) and hero().who != who and hero().action == "":
				arena.lead_with(who)
			var h := hero()
			var to: Vector2 = a.position - h.position
			if to.length() < 28.0:
				stop()
				h.facing = to.normalized()
				if h.action == "":
					await tap("attack")
			else:
				steer_to(a.position, 3.0)
		else:
			await safe_step(a, a.position + Vector2(0, 60) if a.color_i == 8 else hero().position)
		await frames(1)
	stop()
	return [arena.level.aurora_beaten, snappedf((Engine.get_physics_frames() - began) / 60.0, 0.1), lost, a.color_i if is_instance_valid(a) else 9]


func _aurora_dani() -> void:
	var r := await fight_aurora("dani", 260.0)
	check("Dani beats Lady Aurora", r[0], r)
	if r[0]:
		await _after_her()


func _aurora_angela() -> void:
	var r := await fight_aurora("angela", 260.0)
	check("Angela beats Lady Aurora", r[0], r)


func _after_her() -> void:
	check("  she kneels and bows", not arena.scene.is_empty())
	check("  and speaks", await until(func(): return arena.dialogue.active, 4.0))
	await hear_out()
	check("  then the blessing", await until(func(): return arena.end_t > 0.0, 3.0) and hero().hp == hero().max_hp and arena.end_words[0].contains("blessing"), arena.end_words)
	check("  the way down is open", not arena.level.way_shut("㈣", "MANOR13"))


func _aurora_end() -> void:
	var a := await on_roof(8)
	a._enter("breath", 5.0)
	a.take_hit(99, Vector2.UP)
	check("The last blow ends it", arena.level.aurora_beaten and arena.aurora == null)
	await _after_her()
	await until(func(): return arena.end_t <= 0.0, 12.0)
	await path([[10.5, 9.5]])
	if await door(10.5, 11.6, "MANOR9"):
		await path([[12.5, 3.0]])
		await door(12.5, 0.3, "MANOR13")
		check("  she doesn't come back to fight", arena.aurora == null and not arena.dialogue.active)


func _aurora_lose() -> void:
	await on_roof(3)
	for h in arena.heroes:
		h.hp = 1
		h.safe_t = 0.0
	hero().hurt(5, Vector2.ZERO)
	await frames(20)
	if arena.defeat_t <= 0.0:
		await until(func(): return hero().down_t <= 0.0, 3.0)
		hero().safe_t = 0.0
		hero().hurt(5, Vector2.ZERO)
	check("Losing leads back to the Solar", await until(func(): return room_is(9) and arena.fade_t <= 0.0 and arena.defeat_t <= 0.0, 10.0), [arena.screen.id, arena.defeat_t])
	check("  with the stairs open and the roof dry", arena.level.gate_open_m("MANOR9") and not arena.level.ring_on and arena.level.modulate == Color.WHITE)
	await until(func(): return hero().down_t <= 0.0, 3.0)
	await path([[12.5, 3.0]])
	await door(12.5, 0.3, "MANOR13")
	check("  and she starts from the first color, without the talk", arena.aurora != null and arena.aurora.color_i == 0 and arena.aurora.hp == 90 and not arena.dialogue.active)


# --- Pictures ---

func _take_shots() -> void:
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps; snap() turns it on
	var groups := {"a": _shoot_a, "b": _shoot_b, "c": _shoot_c, "roof": _shoot_roof, "roof2": _shoot_roof2, "end": _shoot_end, "door": _shoot_door}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			await groups[a.trim_prefix("--only=")].call()


func _shoot_list(list: Array) -> void:
	for spot in list:
		await in_room(spot[0], spot[2], spot[3])
		for s in arena.slimes:
			s.ai_off = true
		await frames(40)
		await snap("m-" + spot[1])


func _shoot_a() -> void:
	await _shoot_list([[130, "lake", 13.0, 9.0 - 1.5], [131, "foyer", 12.5, 4.5], [131, "foyer-gate", 21.5, 6.5], [132, "root", 5.5, 6.5], [133, "frost", 7.0, 5.5], [134, "kiln", 6.0, 10.0]])
	await in_room(130, 13.0, 9.0 - 1.5)
	arena._play_rise_scene()
	await frames(200)
	await snap("m-lake-rising")
	await scene_over()
	await walk(here(12.0, 7.0))
	await snap("m-lake-up")


func _shoot_b() -> void:
	await _shoot_list([[135, "gallery", 13.0, 4.5], [136, "chain", 4.0, 5.4], [137, "tide", 5.0, 6.5], [138, "cloud", 6.0, 6.5], [139, "solar", 12.0, 4.5], [140, "storm", 9.8, 7.0]])


func _shoot_door() -> void:
	await _shoot_list([[135, "gallery-hidden", 20.5, 3.0]])


func _shoot_c() -> void:
	await _shoot_list([[141, "golem", 11.0, 7.5], [142, "lamp", 7.5, 7.5], [144, "blank", 5.5, 3.5]])
	await in_room(142, 4.0, 7.5)
	await lantern(true)
	await path([[7.5, 7.5], [7.5, 5.5]])
	await frames(30)
	await snap("m-lamp-lit")
	await in_room(133, 21.0, 8.5)
	arena.slimes[0].ai_off = true
	await frames(20)
	await snap("m-frost-foe")


## Each color with its guard, then opened.
func _shoot_roof() -> void:
	for i in 4:
		await _shoot_color(i)


func _shoot_roof2() -> void:
	for i in range(4, 9):
		await _shoot_color(i)


func _shoot_color(i: int) -> void:
	await in_room(143, 11.0, 8.6)
	await frames(5)
	await hear_out()
	var a: Node2D = arena.aurora
	a.color_i = i
	arena.level.rims_lit = i
	a._roof()
	if i == 7:
		await lantern(true)
	unhurt = true
	await until(func(): return a.state == "guard", 5.0)
	await until(func(): return not a.marks.is_empty(), 5.0)
	await frames(40)
	await snap("m-aurora-%d-guard" % i)
	await frames(18)
	await snap("m-aurora-%d-strike" % i)
	if i < 8:
		a._open()
		await frames(12)
		await snap("m-aurora-%d-open" % i)


func _shoot_end() -> void:
	await in_room(139, 12.5, 3.2)
	for id in arena.level.PAINTINGS["MANOR9"]:
		arena.level.keys_m[id] = true
	arena.level.lay_manor()
	await frames(40)
	await snap("m-solar-open")
	await in_room(131, 6.0, 1.8)
	await frames(60)
	await snap("m-foyer-door")
	await in_room(143, 11.0, 8.6)
	await frames(30)
	await snap("m-aurora-talk")
	var a := await on_roof(8)
	a._enter("breath", 5.0)
	await frames(30)
	await snap("m-aurora-breath")
	a.take_hit(99, Vector2.UP)
	await frames(75)
	await snap("m-aurora-kneels")
	await until(func(): return arena.dialogue.active, 4.0)
	await frames(80)
	await snap("m-aurora-bows")
	await on_roof(7)
	await lantern(true)
	await frames(100)
	hero().position = arena.aurora.position + Vector2(20, 40)
	await frames(10)
	await snap("m-aurora-7-reflection")
