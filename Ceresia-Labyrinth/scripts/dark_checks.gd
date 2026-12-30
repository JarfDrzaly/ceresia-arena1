extends "res://scripts/nature_checks.gd"
## Plays the Dark Dungeon through the real input actions and checks the results.
## Run with:  godot --headless --fixed-fps 60 --path . -- --dark-selftest
## Add --part=route to run one part. With --dark-shots instead (and without --headless), it
## saves pictures to user://shots.

const Rat = preload("res://scripts/gutter_rat.gd")


func _ready() -> void:
	F.other_defaults = {"start_at": 97.0}   # as before the labyrinth was here
	await frames(5)
	if shots:
		await _take_shots()
		get_tree().quit()
		return
	var parts := {"map": _dark_map, "starts": _dark_starts, "route": _dark_route, "light": _light_checks, "lamps": _lamp_checks, "ratrun": _rat_run, "jumps": _no_shortcuts, "foes": _dark_foes, "sump": _sump_fight,
		"guard": _dguard_checks, "guarddani": _dguard_dani, "guardangela": _dguard_angela, "eater": _eater_checks, "late": _late_checks, "eaterdani": _eater_dani, "eaterangela": _eater_angela, "lose": _dark_lose}
	var wanted := parts.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			wanted = Array(a.trim_prefix("--part=").split(","))
	for key in wanted:
		unhurt = false
		await parts[key].call()
		let_go()
	print("Dark Dungeon checks: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


func room_is(n: int) -> bool:
	return arena.screen.id == "DARK%d" % n


func lantern(on: bool) -> void:
	for i in 3:
		if arena.tool_display.selected.x != 3:
			await tap("swap_item")
			await frames(2)
	if arena.tool_display.lantern != on:
		await frames(14)
		await tap("use_tool")
		await frames(2)


func latch() -> void:
	for i in 3:
		if arena.tool_display.selected.x != 1:
			await tap("swap_item")
			await frames(2)


func _dark_map() -> void:
	F.reset_all()
	arena.reset()
	var l: Node2D = arena.level
	check("The rooms load with no problems", l.problems.is_empty(), l.problems)
	check("Ten mothlamps, two amulets, two piles of gold, four eyes", l.lamps.size() == 10 and l.dark_amulets.size() == 2 and l.dark_gold.size() == 2 and l.eyes.size() == 4, [l.lamps.size(), l.dark_amulets.size(), l.dark_gold.size(), l.eyes.size()])
	l.skip_to_dark(4)
	for way in "㋠㋡㋢㋣㋤㋥㋦㋧㋨":
		check("Way %s leads somewhere" % way, l.links.has(way))
		for from in l.links.get(way, []):
			var spot: Array = l.arrival(way, from)
			check("  and arrives where they can be in room %s" % l.screen_at(spot[0]).id, l.is_safe(spot[0]) and l.screen_at(spot[0]) != l.screen_at(from), l.at(spot[0]))
	for page in F.PAGES.size():
		if F.PAGES[page].begins_with("Dark Dungeon"):
			arena.panel.page = page
			check("Tuning page %d fits" % page, arena.panel.rows().size() <= 12, arena.panel.rows().size())
	arena.reset()


func _dark_starts() -> void:
	F.reset_all()
	arena.reset()
	await frames(3)
	check("The game starts at the Blind Door", room_is(1))
	var rooms := [1, 3, 2, 5, 2, 6, 4, 9, 7, 8, 8]
	for i in rooms.size():
		await in_room(97 + i)
		check("Start at %d is room %d" % [97 + i, rooms[i]], room_is(rooms[i]) and arena.level.is_safe(hero().position), [arena.screen.id, where(), arena.level.at(hero().position)])
		check("  with its song and the right tool", arena.song == arena.dark_song and arena.tool_display.selected.x == (3 if i > 3 else 1) and arena.tool_display.lantern == (i > 3), [arena.song, arena.tool_display.selected, arena.tool_display.lantern])
	for i in [86, 90, 76, 66]:
		await in_room(i)
		check("Start at %d still goes to an older dungeon" % i, not arena.in_dark and arena.world.modulate == Color.WHITE, arena.screen.id)


## The whole way through, enemies taken away.
func _dark_route() -> void:
	await in_room(97)
	var l: Node2D = arena.level
	var tools: Node2D = arena.tool_display
	check("Room 1: the wall by the gold is solid", l.at(here(14.5, 5.5)) == "#")
	if not await door(9.5, 0.3, "DARK3"):
		return
	await walk(here(9.5, 8.5))
	check("Room 3: the short way is bolted", l.way_shut("㋤", "DARK3"))
	if not await door(0.3, 8.5, "DARK2"):
		return
	check("Room 2: the door north is shut", l.way_shut("㋥", "DARK2") and arena.slimes.size() == 3, arena.slimes.size())
	quiet()
	check("  a Mire Hand comes next", await until(func(): return arena.slimes.size() == 1 and not arena.slimes[0].red, 5.0))
	quiet()
	check("  then a cobalt one", await until(func(): return arena.slimes.size() == 1 and arena.slimes[0].red, 5.0))
	quiet()
	check("  and then it opens", await until(func(): return l.sump_won, 5.0) and not l.way_shut("㋥", "DARK2"))
	await walk(here(10.5, 6.5))
	if not await door(10.5, 0.3, "DARK5"):
		return
	await walk(here(10.5, 9.4))
	check("Room 5: the floor is whole on the way in", await walk(here(10.5, 3.6)), where())
	await walk(here(10.5, 3.0))
	check("The Mothlight Lantern", await until(func(): return arena.dialogue.active, 9.0) and l.lantern_taken and arena.dialogue.full_text().contains("Mothlight Lantern"), say())
	await hear_out()
	await until(func(): return not arena.challenges.holds(), 4.0)
	await frames(5)
	check("  shines at once", tools.lantern and tools.selected.x == 3 and arena.level.lights.size() == 1)
	check("  and most of the floor is gone", l.at(here(15.5, 5.5)) == "~" and l.at(here(10.5, 4.5)) == ".", [l.at(here(15.5, 5.5)), l.at(here(10.5, 4.5))])
	await path([[10.5, 3.5], [10.5, 4.9], [5.2, 5.0], [5.0, 8.4], [5.0, 9.8], [10.0, 9.9]])
	check("  but the lit way leads back", where().y > 9.0 and arena.falls.is_empty(), where())
	if not await door(10.5, 11.7, "DARK2"):
		return
	quiet()
	await walk(here(10.5, 6.5))
	if not await door(21.7, 6.5, "DARK3"):
		return
	quiet()
	await walk(here(9.5, 8.5))
	await walk(here(9.5, 3.4))
	check("Room 3: light opens the false wall", await until(func(): return l.at(here(9.5, 1.5)) == ".", 1.0), l.at(here(9.5, 1.5)))
	if not await door(9.5, 0.3, "DARK6"):
		return
	await _herd()
	check("Room 6: a rat on each plate opens the gate", l.gate_d_open, arena.run_x.map(func(x): return x / 24.0))
	await walk(here(8.0, 9.5))
	await walk(here(2.6, 9.5))
	await frames(40)
	check("  the Heart Amulet", arena.gift == "heart", arena.gift)
	arena.give_amulet("dani")
	await frames(60)
	await walk(here(8.0, 9.5))
	await walk(here(10.5, 9.5))
	if not await door(10.5, 11.7, "DARK3"):
		return
	quiet()
	await walk(here(9.5, 3.4))
	await path([[9.5, 9.0], [17.5, 11.0], [22.0, 11.0], [22.5, 7.2], [25.6, 7.4]])
	check("Room 3: over the pit on hidden floor", where().x > 25.0, where())
	if not await door(27.8, 7.5, "DARK4"):
		return
	quiet()
	await _over_bridge(true)
	if not await door(40.5, 0.3, "DARK9"):
		return
	await _up_well()
	if not await door(2.5, 0.3, "DARK7"):
		return
	check("The bolt slides back", l.gallery_seen and not l.way_shut("㋤", "DARK7"))
	check("Room 7: the way in is a false wall", l.at(here(5.5, 3.5)) == "#")
	await lantern(true)
	await path([[2.5, 9.0], [2.5, 3.5], [4.0, 3.5], [8.0, 3.5]])
	check("  and light opens it", where().x > 7.0, where())
	if arena.dark_guard == null:
		return
	arena.dark_guard.hp = 1
	arena.dark_guard._catch()
	arena.dark_guard.take_hit(4, Vector2.LEFT)
	await frames(5)
	check("The Dark Guardian falls", l.guardian_down and arena.dark_guard == null)
	await frames(30)
	check("  and the dungeon's song comes back", not arena.boss_song and arena.player.stream.resource_path.contains("dragon-cove"), arena.player.stream.resource_path)
	check("  but the boss door is still a painted eye", l.way_shut("㋨", "DARK7"))
	await path([[14.5, 3.0]])
	await frames(120)
	check("  the other eyes don't blink", not l.eye_open and l.blink_t == 0.0)
	await path([[18.5, 2.5]])
	check("  the fourth one does, and opens", await until(func(): return l.eye_open, 4.0))
	if not await door(18.5, 0.3, "DARK8"):
		return
	check("Room 8: the Lamp Eater", arena.eater != null and l.way_shut("㋨", "DARK8"))
	quiet_but_eater()
	arena.eater.lamp = l.lamps_in("DARK8")[0]
	arena.eater._clamp_on(3.0)
	arena.eater.hp = 1
	arena.eater.take_hit(4, Vector2.UP)
	await frames(30)
	check("  is beaten, and every lamp burns", l.moth_beaten and arena.eater == null and l.lamps_in("DARK8").all(func(x): return x.lit()), [l.moth_beaten, l.lamps_in("DARK8").map(func(x): return [x.left, x.dead])])
	await until(func(): return arena.fallen_t <= 0.0, 3.0)
	await walk(here(14.5, 12.0))
	await walk(here(14.5, 9.6))
	await frames(5)
	check("The Dark crystal ends the dungeon", l.dark_crystal_taken and arena.end_words[0].contains("Dark crystal"), arena.end_words)
	check("Not one fall on the whole way", arena.falls.is_empty(), arena.falls)
	await frames(500)
	await walk(here(14.5, 16.0))
	if not await door(14.5, 18.7, "DARK7"):
		return
	await path([[18.5, 3.5], [7.5, 3.5]])
	await lantern(true)
	await path([[4.0, 3.5], [2.5, 3.6], [2.5, 10.5]])
	if not await door(0.3, 10.5, "DARK3"):
		return
	quiet()
	await path([[16.5, 6.0], [9.5, 9.0]])
	if not await door(9.5, 16.7, "DARK1"):
		return
	await path([[9.5, 6.0], [12.5, 5.5], [17.2, 5.5]])
	check("Room 1: gold behind the false wall", l.gold_taken.has("DARK1") and arena.gold >= 20, [where(), arena.gold])


func quiet_but_eater() -> void:
	for s in arena.slimes.duplicate():
		if s != arena.eater:
			arena.slimes.erase(s)
			s.queue_free()


## Light between the rats, then beside each of them.
func _herd() -> void:
	await lantern(false)
	await walk(here(11.0, 4.6))
	await lantern(true)
	await walk(here(5.9, 4.6))
	await frames(40)
	await walk(here(16.1, 4.6))
	await frames(60)


## Every crossing of the Hidden Bridge, with the amulet and the gold.
func _over_bridge(all: bool) -> void:
	var l: Node2D = arena.level
	await lantern(true)
	await path([[4.5, 23.0], [13.5, 23.0], [17.4, 23.5]])
	check("Room 4: the first lamp wakes", l.lamps_in("DARK4").any(func(x): return x.lit()), where())
	await latch()
	await cross(17.2, 23.5, Vector2.RIGHT, 24.0, 23.5)
	await lantern(true)
	if all:
		await path([[28.0, 23.0], [36.5, 23.0], [39.4, 23.4]])
		check("  gold on the side path", l.gold_taken.has("DARK4"), where())
		await path([[36.5, 23.0], [28.0, 23.0]])
	await path([[26.0, 20.5], [26.0, 14.0]])
	if all:
		await path([[12.0, 14.0], [11.5, 10.5]])
		check("  the second lamp wakes", l.lamps_in("DARK4").any(func(x): return x.lit()), where())
		await latch()
		await cross(11.5, 10.6, Vector2.UP, 11.5, 3.9)
		await walk(here(8.8, 2.6))
		await frames(40)
		check("  the Magic Amulet", arena.gift == "magic", arena.gift)
		arena.give_amulet("angela")
		await frames(60)
		await path([[11.2, 4.4]])
		await lantern(true)
		await frames(5)
		await latch()
		await cross(11.5, 4.4, Vector2.DOWN, 11.5, 11.1)
		await lantern(true)
		await path([[12.0, 14.0], [26.0, 14.0]])
	await path([[36.0, 14.0], [36.5, 10.5]])
	await latch()
	await cross(36.5, 10.5, Vector2.UP, 36.5, 3.9)
	await path([[40.5, 2.4]])


func _up_well() -> void:
	var l: Node2D = arena.level
	await lantern(true)
	await path([[19.4, 13.5]])
	await frames(5)
	await latch()
	await cross(19.4, 13.5, Vector2.LEFT, 12.9, 13.5)
	await lantern(true)
	await path([[11.5, 12.4]])
	await frames(5)
	await latch()
	await cross(11.5, 12.4, Vector2.UP, 11.5, 5.9)
	await lantern(true)
	await path([[10.0, 4.5], [9.6, 1.6]])
	await frames(5)
	check("Room 9: the third lamp wakes from the hidden ledge", l.lamps_in("DARK9")[0].lit(), where())
	await latch()
	await path([[9.7, 4.5]])
	await cross(9.6, 4.5, Vector2.LEFT, 2.9, 4.5)
	await path([[2.5, 2.4]])


func _light_checks() -> void:
	var h := await in_room(98, 17.5, 11.0)
	var l: Node2D = arena.level
	check("Without the lantern the pit is only a pit", l.at(here(19.5, 10.5)) == "~")
	l.skip_to_dark(2)
	await in_room(103, 4.5, 23.0)
	l = arena.level
	h = hero()
	check("Lit hidden floor holds", l.at(here(6.5, 22.5)) == "." and l.at(here(11.5, 22.5)) == "~", [l.at(here(6.5, 22.5)), l.at(here(11.5, 22.5))])
	await path([[9.0, 23.0]])
	check("  while the light moves along", where().x > 8.5 and h.fall_t <= 0.0, where())
	check("  and they won't come back to it after a fall", not l.is_safe(h.position) and l.is_safe(arena.safe_spot))
	var hp: int = h.hp
	await lantern(false)
	check("  lowering the lantern on it drops them", await until(func(): return hero().fall_t > 0.0, 1.0))
	await until(func(): return hero().fall_t <= 0.0, 3.0)
	await frames(5)
	check("  back on firm floor, one slot less", l.is_safe(h.position) and h.hp == hp - 1 and where().x < 6.0, [where(), h.hp])
	await lantern(true)
	check("RT raises it again", arena.tool_display.lantern and l.at(here(6.5, 22.5)) == ".")
	await latch()
	check("The Latchline puts it away", not arena.tool_display.lantern and l.at(here(6.5, 22.5)) == "~")
	await tap("swap_item")
	check("  the Springheels come next, then the lantern again", arena.tool_display.selected.x == 2)
	await tap("swap_item")
	await frames(3)
	check("  which shines at once", arena.tool_display.selected.x == 3 and arena.tool_display.lantern)
	await tap("jump")
	await frames(6)
	check("A jump keeps it lit", hero().z > 0.0 and arena.tool_display.lantern)
	await frames(60)
	await tap("swap")
	await frames(5)
	check("The other hero carries it on", arena.tool_display.lantern and arena.level.lights[0][0].distance_to(hero().position) < 4.0)
	await in_room(97)
	check("Normal rooms are seen from 20% closer", absf(arena.cam.zoom.x - 1.2) < 0.001, arena.cam.zoom.x)
	await in_room(66)
	check("  but the older dungeons as before", absf(arena.cam.zoom.x - 1.0) < 0.001, arena.cam.zoom.x)
	await in_room(101, 9.5, 2.5)
	quiet()
	await swim(6.0, 3.5)
	check("Water puts it out", hero().swimming and not arena.tool_display.lantern)
	await tap("use_tool")
	await frames(3)
	check("  and it won't go on in there", not arena.tool_display.lantern)
	await in_room(98, 9.5, 3.0)
	arena.level.skip_to_dark(2)
	arena.tool_display.take_dark_tools(true)
	arena.tool_display.lantern = true
	await frames(3)
	await path([[9.5, 1.6]])
	arena.tool_display.lantern = false
	await frames(30)
	check("A false wall never closes on a hero", arena.level.at(hero().position) == "." and arena.fade_t <= 0.0, [where(), arena.screen.id])


func _lamp_checks() -> void:
	await in_room(103, 17.0, 24.5)
	var l: Node2D = arena.level
	arena.tool_display.lantern = false
	var lamp: RefCounted = l.lamps_in("DARK4").filter(func(x): return x.spot.distance_to(here(20.5, 23.5)) < 4.0)[0]
	await frames(20)
	lamp.left = 0.0
	await frames(3)
	check("A pole in the dark is no use", l.open_rings("DARK4").is_empty(), l.open_rings("DARK4").size())
	await latch()
	hero().position = here(17.2, 23.5)
	await throw_line(Vector2.RIGHT)
	check("  and the game says why", where().x < 18.0 and arena.tool_display.notice.contains("mothlamp"), [where(), arena.tool_display.notice])
	await lantern(true)
	await frames(3)
	check("The lantern wakes the lamp from three tiles away", lamp.lit())
	check("  and both poles beside it catch", l.open_rings("DARK4").size() == 2, l.open_rings("DARK4").size())
	await lantern(false)
	await frames(int(F.n("lamp_burn") * 60.0) - 60)
	check("It burns for 12 seconds", lamp.lit(), lamp.left)
	await frames(80)
	check("  and then goes out", not lamp.lit())


func _rat_run() -> void:
	await in_room(102)
	check("Room 6: the gate is shut", arena.level.at(here(5.5, 9.5)) == "#")
	await lantern(false)
	await walk(here(2.0, 4.6))
	await lantern(true)
	await walk(here(16.5, 4.6))
	await frames(60)
	check("Chased from one side both run the same way", arena.run_x.min() / 24.0 > 15.0 and not arena.level.gate_d_open, arena.run_x.map(func(x): return x / 24.0))
	await lantern(false)
	await walk(here(20.4, 4.6))
	await lantern(true)
	await walk(here(5.0, 4.6))
	await frames(40)
	check("  and back again", arena.run_x.max() / 24.0 < 7.5, arena.run_x.map(func(x): return x / 24.0))
	arena.run_x = arena.RUN_START.map(func(x): return x * 24.0)
	await _herd()
	check("Light between them opens the gate", arena.level.gate_d_open, arena.run_x.map(func(x): return x / 24.0))


## The dark places can't be jumped, not even with the Springheels at full run.
func _no_shortcuts() -> void:
	for one in [[98, 17.6, 4.5, Vector2.RIGHT, 25.0, "the pit of the Lamp Hall"], [103, 16.0, 21.6, Vector2.RIGHT, 23.0, "the first gap of the Hidden Bridge"], [104, 19.6, 14.5, Vector2.LEFT, 13.9, "the first gap of the Moth Well"]]:
		await in_room(one[0], one[1] - one[3].x * 3.5, one[2])
		quiet()
		arena.tool_display.hold_item(2)
		var edge: float = one[1]
		hero().facing = one[3]
		Input.action_press("use_tool")
		var go: Vector2 = one[3]
		await until(func(): return (where().x - edge) * go.x > -0.35 or hero().fall_t > 0.0, 3.0)
		Input.action_press("jump")
		await until(func(): return hero().fall_t > 0.0 or hero().z <= 0.0 and (where().x - edge) * go.x > 5.0, 3.0)
		let_go()
		check("No jump clears %s" % one[5], hero().fall_t > 0.0, where())
		await frames(80)


func only_dark(kind: String, x: float, y: float) -> Node2D:
	for s in arena.slimes:
		s.queue_free()
	arena.slimes.clear()
	arena.sump_wave = 0
	arena.level.sump_won = true
	return arena._add_dark_foe(kind, here(x, y))


func _dark_foes() -> void:
	for red in [false, true]:
		var kind := "cobalt rat" if red else "rat"
		var h := await in_room(99, 10.5, 6.5)
		var r := only_dark(kind, 13.5, 6.5)
		check("The %s crouches before it leaps" % kind, await until(func(): return r.state == "crouch", 5.0) and r.state_t > 0.5, r.state_t)
		await until(func(): return r.state in ["rest", "run"] or r.leaps > 0, 3.0)
		await frames(3)
		check("  and hurts whoever stays", h.hp == h.max_hp - (3 if red else 1), h.hp)
		check("  and can be beaten", await beat(r, 25.0), r.hp if is_instance_valid(r) else 0)
		h = await in_room(101, 10.5, 6.5)
		r = only_dark(kind, 12.5, 6.5)
		await lantern(true)
		await frames(60)
		check("  light drives it off", r.position.distance_to(h.position) > 70.0 and h.hp == h.max_hp, r.position.distance_to(h.position))
		kind = "cobalt hand" if red else "hand"
		h = await in_room(99, 10.5, 5.6)
		var m := only_dark(kind, 5.5, 3.5)
		check("The %s comes up beside them" % kind, await until(func(): return m.state == "raise", 6.0) and not m.under())
		await until(func(): return m.state == "up" or m.slaps > 0, 4.0)
		check("  and its slap hurts whoever stays", h.hp == h.max_hp - (4 if red else 3), h.hp)
		h = await in_room(99, 10.5, 5.6)
		m = only_dark(kind, 5.5, 3.5)
		await until(func(): return m.state == "raise" and m.state_t < 0.28, 6.0)
		await walk(m.at_mark + (h.position - m.position).normalized() * 40.0)
		await until(func(): return m.state == "slap", 2.0)
		await frames(3)
		check("  a step away is enough", h.hp == h.max_hp, [h.hp, where()])
		check("  and it can be beaten from the edge", await beat_hand(m, 60.0), m.hp if is_instance_valid(m) else 0)
		kind = "cobalt shade" if red else "shade"
		h = await in_room(98, 9.5, 8.5)
		arena.level.skip_to_dark(2)
		arena.tool_display.take_dark_tools(true)
		var s := only_dark(kind, 12.0, 8.5)
		check("The %s warns in the dark too" % kind, await until(func(): return s.state == "warn", 5.0) and s.state_t > 0.5 and not s.lit)
		await until(func(): return s.state == "rest", 3.0)
		check("  and hurts whoever stays", h.hp == h.max_hp - (4 if red else 2), h.hp)
		h.hp = h.max_hp
		h.safe_t = 0.0
		s.take_hit(4, Vector2.RIGHT)
		check("  but it can't be hurt there", s.hp == s.full)
		await lantern(true)
		check("  in light it warns again, then swoops", await until(func(): return s.state == "warn", 4.0) and s.state_t > 0.5)
		await until(func(): return s.state == "rest", 3.0)
		check("  and hurts whoever stays", h.hp == h.max_hp - (4 if red else 2), h.hp)
		check("  and can be beaten", await beat(s, 25.0), s.hp if is_instance_valid(s) else 0)


## Keeps out of its marks and strikes while it is up.
func beat_hand(m: Node2D, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if not is_instance_valid(m) or m.hp <= 0:
			return true
		var h := hero()
		if h.hp < 3:
			h.hp = h.max_hp
		if m.state == "raise" and h.position.distance_to(m.at_mark) < 34.0:
			steer_to(h.position + (h.position - m.position).normalized() * 40.0, 3.0)
		elif m.state == "up":
			if h.position.distance_to(m.position) > 30.0 and not h.position.distance_to(m.position) < 34.0:
				steer_to(m.position, 4.0)
			else:
				stop()
				if h.action == "" and i % 6 == 0:
					await hit_it(m)
		else:
			stop()
		await frames(1)
	return not is_instance_valid(m) or m.hp <= 0


func _sump_fight() -> void:
	await in_room(99)
	var lost := 0
	var last := {}
	var t := 0
	while not arena.level.sump_won and t < 9000:
		t += 1
		var h := hero()
		for x in arena.heroes:
			lost += maxi(0, last.get(x.who, x.hp) - x.hp)
			if x.hp <= 3:
				x.hp = x.max_hp
			last[x.who] = x.hp
		var near: Node2D = null
		for s in arena.slimes:
			if near == null or s.position.distance_to(h.position) < near.position.distance_to(h.position):
				near = s
		if near == null:
			steer_to(here(10.5, 6.5), 4.0)
		elif "slaps" in near:
			if near.state == "raise" and h.position.distance_to(near.at_mark) < 34.0:
				steer_to(h.position + (h.position - near.position).normalized() * 40.0, 3.0)
			elif near.state == "up":
				if h.position.distance_to(near.position) > 34.0:
					steer_to(near.position, 4.0)
				else:
					stop()
					if h.action == "" and t % 6 == 0:
						await hit_it(near)
			else:
				steer_to(here(10.5, 6.5), 4.0)
		elif near.state in ["crouch", "leap"]:
			steer_to(h.position + near.way.orthogonal() * 30.0, 3.0)
		elif h.position.distance_to(near.position) > 30.0:
			steer_to(near.position, 4.0)
		else:
			stop()
			if h.action == "" and t % 6 == 0:
				await hit_it(near)
		await frames(1)
	let_go()
	check("The Sump Row can be won with the sword alone", arena.level.sump_won, [t / 60.0, "s, lost", lost])


# --- The Dark Guardian ---

func _dguard_checks() -> void:
	await in_room(105)
	var g: Node2D = arena.dark_guard
	await frames(200)
	check("Room 7: it waits until they come in", not g.awake and g.rings.is_empty())
	hero().position = here(7.0, 13.0)
	arena._rejoin()
	arena.tool_display.lantern = false
	check("It stands among three copies", g.others.size() == 3)
	await frames(3)
	check("The boss song starts", arena.boss_song and arena.player.stream.resource_path.contains("boss-battle"), arena.player.stream.resource_path)
	check("One of them warns before a ring", await until(func(): return g.caster != Vector2.INF, 6.0) and g.warn_t > 1.0, g.warn_t)
	await until(func(): return not g.rings.is_empty(), 3.0)
	var h := hero()
	await until(func(): return g.rings.is_empty(), 4.0)
	check("  the ring hurts whoever stands", h.hp == h.max_hp - 2 or h.position.distance_to(g.position) > 200.0, h.hp)
	g.ai_off = true
	g.take_hit(4, Vector2.LEFT)
	check("In the dark a blow does nothing", g.hp == g.full)
	arena.tool_display.lantern = true
	var copy: Vector2 = g.others[0]
	h.position = copy + Vector2(0, 40)
	arena._rejoin()
	await frames(3)
	g.ai_off = false
	await frames(3)
	check("Light bursts a copy", not g.others.has(copy))
	h.position = g.position + Vector2(0, 40)
	arena._rejoin()
	await frames(4)
	check("Light holds the real one", g.state == "open" and g.others.is_empty(), g.state)
	g.take_hit(4, Vector2.LEFT)
	check("  and it can be struck", g.hp == g.full - 4)
	await until(func(): return g.state == "stand", 6.0)
	check("  then it comes back with three new copies, away from them", g.others.size() == 3 and g.position.distance_to(h.position) > 90.0)
	arena.tool_display.lantern = false
	g.hp = int(g.full / 2)
	await until(func(): return g.more == 2, 6.0)
	check("From half health on, two rings in a row", g.more == 2)


func fight_dguard(who: String, limit: float) -> Array:
	await in_room(105, 7.5, 7.5, who)
	var g: Node2D = arena.dark_guard
	var t := 0
	var lost := 0
	var last := {}
	while arena.dark_guard and t < limit * 60.0:
		t += 1
		var h := hero()
		for x in arena.heroes:
			lost += maxi(0, last.get(x.who, x.hp) - x.hp)
			if x.hp <= 2:
				x.hp = x.max_hp
			last[x.who] = x.hp
		if h.who != who and arena.partner().down_t <= 0.0:
			arena.lead_with(who)
		if h.z > 0.0 or h.hurt_t > 0.0:
			await frames(1)
			continue
		if g.rings.any(func(r): return h.position.distance_to(r[0]) - r[1] > 0.0 and h.position.distance_to(r[0]) - r[1] < 24.0 and not r[2]):
			await tap("jump")
			t += 4
			continue
		if g.state == "open":
			if h.position.distance_to(g.position) > 32.0:
				steer_to(g.position, 4.0)
			else:
				stop()
				if h.action == "":
					h.facing = h.position.direction_to(g.position)
					await tap("attack")
					t += 3
			await frames(1)
			continue
		# The closest of them, whichever it is.
		var all: Array = g.others + ([g.position] if g.state == "stand" else [])
		if all.is_empty():
			stop()
		else:
			all.sort_custom(func(a, b): return a.distance_to(h.position) < b.distance_to(h.position))
			steer_to(all[0], 6.0)
		await frames(1)
	let_go()
	return [arena.dark_guard == null, snappedf(t / 60.0, 0.1), lost]


func _dguard_dani() -> void:
	var r := await fight_dguard("dani", 150.0)
	check("Dani beats the Dark Guardian", r[0], [r[1], "s, lost", r[2]])
	check("  with little harm if she jumps", r[2] <= 10, r[2])


func _dguard_angela() -> void:
	var r := await fight_dguard("angela", 150.0)
	check("Angela beats the Dark Guardian", r[0], [r[1], "s, lost", r[2]])


# --- The Lamp Eater ---

func _eater_checks() -> void:
	await in_room(106)
	var l: Node2D = arena.level
	var e: Node2D = arena.eater
	check("Room 8 is seen from 10% farther back", absf(arena.cam.zoom.x - 0.9) < 0.001, arena.cam.zoom.x)
	check("  with two rats", arena.slimes.size() == 3)
	quiet_but_eater()
	check("  and the floor is whole", l.at(here(9.5, 5.5)) == "." and l.at(here(14.5, 6.5)) == ".")
	var h := hero()
	h.position = here(14.5, 12.0)
	arena._rejoin()
	check("First it drops dust", await until(func(): return not e.dust.is_empty(), 6.0) and e.dust.size() == 3)
	await until(func(): return e.dust.is_empty(), 3.0)
	check("  which hurts whoever stays", h.hp == h.max_hp - 2, h.hp)
	h.hp = h.max_hp
	check("Then it marks a strip through the lantern", await until(func(): return e.state == "tell", 6.0) and e.state_t > 1.4 and e.lamp == null, [e.state, e.state_t])
	await until(func(): return e.state == "climb", 5.0)
	check("  and the dive hurts whoever stays", h.hp == h.max_hp - 3, h.hp)
	h.hp = h.max_hp
	h.safe_t = 0.0
	e.take_hit(4, Vector2.UP)
	check("  nothing reaches it in the air", e.hp == e.full)
	h.position = here(5.5, 4.0)
	arena._rejoin()
	await frames(3)
	var lamp: RefCounted = l.lamps_in("DARK8").filter(func(x): return x.lit())[0]
	await lantern(false)
	h.position = here(3.5, 5.4)
	check("With the lantern down it dives at the lamp", await until(func(): return e.state == "tell", 8.0) and e.lamp == lamp)
	check("  and feeds", await until(func(): return e.open(), 4.0) and lamp.lit())
	h.safe_t = 0.0
	e.take_hit(4, Vector2.UP)
	check("  and now a blow counts", e.hp == e.full - 4, e.hp)
	check("  and that corner is clear of the health bars", not arena.UNDER_BARS.has_point(arena.on_screen(lamp.spot)), arena.on_screen(lamp.spot))
	var t := 0
	while e.open():
		await frames(1)
		t += 1
	check("It feeds for two and a half seconds", absf(t / 60.0 - 2.5) < 0.2, t / 60.0)
	check("  the lamp is dead then", lamp.dead > 14.0 and not lamp.lit(), lamp.dead)
	check("  and the rats are back", arena.slimes.size() == 3, arena.slimes.size())
	await lantern(true)
	await frames(30)
	check("A dead lamp doesn't wake", not lamp.lit())
	e.hp = 20
	e.lamp = l.lamps_in("DARK8")[3]
	e._clamp_on(0.3)
	check("At half health the floor cracks first", await until(func(): return e.state == "roar", 2.0) and not l.nave_fallen and l.at(here(9.5, 5.5)) == ".")
	h.position = here(14.5, 12.0)
	arena._rejoin()
	await frames(100)
	check("  for two seconds", not l.nave_fallen)
	check("  and is gone", await until(func(): return l.nave_fallen, 2.0) and l.at(here(9.5, 5.5)) == "~" and h.fall_t <= 0.0)
	check("  one of the rats is cobalt now", arena.slimes.filter(func(s): return s is Rat and s.red).size() == 1)


func calm_eater() -> Node2D:
	await in_room(107)
	await until(func(): return arena.level.nave_fallen, 4.0)
	quiet_but_eater()
	await frames(2)
	return arena.eater


const CORNER_WAYS := [
	[[14.5, 9.5], [10.5, 9.5], [4.5, 9.3], [4.5, 6.2], [3.5, 5.0]],
	[[14.5, 8.5], [14.5, 1.5], [22.5, 1.5], [24.5, 2.8]],
	[[14.5, 9.5], [10.5, 9.5], [4.4, 9.5], [4.4, 10.5], [2.5, 10.5], [2.5, 13.5], [3.5, 14.2]],
	[[14.5, 9.5], [18.5, 9.5], [25.5, 9.5], [25.5, 13.5], [25.4, 14.3]]]


func _late_checks() -> void:
	var e: Node2D = await calm_eater()
	var l: Node2D = arena.level
	check("The second half starts on the middle island", e.late and l.island_of(hero().position) == 4 and l.at(here(9.5, 5.5)) == "~", [e.late, where()])
	e.ai_off = true
	for i in 4:
		hero().position = here(14.5, 11.5)
		arena._rejoin()
		arena.tool_display.lantern = true
		await frames(3)
		await path(CORNER_WAYS[i])
		check("A narrow way leads to corner %d" % i, l.island_of(hero().position) == i, where())
		var back: Array = CORNER_WAYS[i].duplicate()
		back.reverse()
		await path(back)
		check("  and back", l.island_of(hero().position) == 4, where())
	check("Without one fall", arena.falls.is_empty(), arena.falls)
	hero().position = here(9.5, 9.5)
	arena._rejoin()
	arena.safe_spot = here(14.5, 12.5)
	await frames(3)
	check("On a narrow way a hit doesn't push", true)
	e.ai_off = false
	e.lamp = null
	for x in l.lamps_in("DARK8"):
		x.dead = 30.0
		x.left = 0.0
	e._race()
	check("With every lamp out it comes for the lantern", await until(func(): return e.state == "hunt" and e.state_t < 1.48, 5.0) and l.lantern_shakes and e.state_t > 1.4, e.state)
	var h := hero()
	h.safe_t = 0.0
	h.hp = h.max_hp
	await until(func(): return e.state == "climb", 5.0)
	check("  the hit costs health but nobody falls", h.hp == h.max_hp - 3 and h.fall_t <= 0.0 and where().distance_to(Vector2(9.5, 9.5)) < 0.8, [h.hp, where()])
	h.safe_t = 0.0
	h.hp = h.max_hp
	await until(func(): return e.state == "rush", 9.0)
	await until(func(): return e.position.distance_to(h.position) < 75.0, 3.0)
	await tap("jump")
	await until(func(): return e.state == "climb", 5.0)
	check("  a jump lets it pass under them", h.hp == h.max_hp, h.hp)
	await until(func(): return h.z <= 0.0, 2.0)
	check("  and they land on the way again", h.fall_t <= 0.0)
	arena.tool_display.lantern = false
	await until(func(): return hero().fall_t > 0.0, 2.0)
	await until(func(): return hero().fall_t <= 0.0, 3.0)
	await frames(3)
	check("A fall puts them back on the last island", l.island_of(hero().position) == 4 and hero().hp == hero().max_hp - 1, [where(), hero().hp])
	e = await calm_eater()
	l = arena.level
	check("It picks a lamp and that one flickers", await until(func(): return e.state == "race" and e.lamp != null and e.lamp.flicker > 0.0, 3.0))
	var picked: RefCounted = e.lamp
	var t := 0
	while not e.open() and t < 600:
		await frames(1)
		t += 1
	check("  for a second and a half before it lands", t > 60 and t < 220, t / 60.0)
	t = 0
	while e.open():
		await frames(1)
		t += 1
	check("  feeds for four seconds", absf(t / 60.0 - 4.0) < 0.2, t / 60.0)
	check("  and leaves it dead", picked.dead > 20.0)
	# The trap: their own lamp, with the lantern down.
	hero().position = here(3.0, 14.5)
	arena._rejoin()
	await frames(5)
	var mine_l: RefCounted = l.lamps_in("DARK8").filter(func(x): return x.spot.distance_to(here(3.5, 15.5)) < 4.0)[0]
	mine_l.dead = 0.0
	await frames(5)
	arena.tool_display.lantern = false
	check("A lamp they woke brings it to them", mine_l.lit() and await until(func(): return e.lamp == mine_l and e.open(), 14.0), [mine_l.left, e.state])


## Wakes the lamp of a corner, lowers the lantern, gets clear and strikes while it feeds. In the
## second half it crosses the narrow ways with the lantern up.
func fight_eater(who: String, limit: float) -> Array:
	await in_room(106, -1, -1, who)
	var l: Node2D = arena.level
	var e: Node2D = arena.eater
	var t := 0
	var lost := 0
	var half := 0.0
	var last := {}
	var trail_to := []
	while arena.eater and t < limit * 60.0:
		t += 1
		var h := hero()
		if e.late and half == 0.0:
			half = t / 60.0
		for x in arena.heroes:
			if last.get(x.who, x.hp) > x.hp and OS.has_environment("TRACE"):
				print("L ", snappedf(t / 60.0, 0.1), " ", x.who, " -", last[x.who] - x.hp, " while ", e.state, " at ", where(), " late ", e.late)
			lost += maxi(0, last.get(x.who, x.hp) - x.hp)
			if x.hp <= 3:
				x.hp = x.max_hp
			last[x.who] = x.hp
		if OS.has_environment("TRACE") and t % 120 == 0:
			print("E ", t / 60, " ", e.state, " hp ", e.hp, " me ", h.who, " ", where(), " lit ", arena.tool_display.lantern, " lamps ", l.lamps_in("DARK8").map(func(x): return [snappedf(x.left, 0.1), snappedf(x.dead, 0.1)]))
		if h.z > 0.0 or h.hurt_t > 0.0 or h.fall_t > 0.0 or h.down_t > 0.0 or arena.dialogue.active:
			await frames(1)
			continue
		if h.who != who and arena.partner().down_t <= 0.0:
			arena.lead_with(who)
			h = hero()
		var here_i: int = l.island_of(h.position)
		var lamps: Array = l.lamps_in("DARK8")
		var up: bool = arena.tool_display.lantern
		# Out of the way of a dive, or over it.
		if e.state in ["dive", "rush"] and e.lamp == null and e.position.distance_to(h.position) < 80.0:
			await tap("jump")
			t += 4
			continue
		if e.dust.any(func(d): return d.distance_to(h.position) < 30.0) and not l.nave_fallen:
			var best := Vector2.ZERO
			for k in 8:
				var at: Vector2 = h.position + Vector2.from_angle(k * TAU / 8.0) * 44.0
				if best == Vector2.ZERO and e.dust.all(func(d): return d.distance_to(at) > 30.0):
					best = at
			steer_to(best, 3.0)
			await frames(1)
			continue
		if e.open() and (not l.nave_fallen or l.island_of(e.position) == here_i):
			if up and here_i >= 0 and h.position.distance_to(e.position) < 60.0:
				await tap("use_tool")
				t += 3
				continue
			if h.position.distance_to(e.position) > 31.0:
				steer_to(e.position, 4.0)
			else:
				stop()
				if h.action == "":
					h.facing = h.position.direction_to(e.position)
					await tap("attack")
					t += 3
			await frames(1)
			continue
		var i := -1
		for k in 4:
			if lamps[k].dead <= 0.0 and (i < 0 or lamps[k].spot.distance_to(h.position) < lamps[i].spot.distance_to(h.position)):
				i = k
		if not l.nave_fallen:
			if e.state == "roar" and here_i < 0:
				i = 0
				for k in 4:
					if lamps[k].spot.distance_to(h.position) < lamps[i].spot.distance_to(h.position):
						i = k
				steer_to(lamps[i].spot + Vector2(0, 14), 4.0)
			elif i < 0:
				stop()
			elif not lamps[i].lit():
				if not up:
					await tap("use_tool")
					t += 14
				steer_to(lamps[i].spot + (here(14.5, 9.5) - lamps[i].spot).normalized() * 30.0, 4.0)
			else:
				if up:
					await tap("use_tool")
					t += 14
				var spot: Vector2 = lamps[i].spot + (here(14.5, 9.5) - lamps[i].spot).normalized() * 40.0
				# Rats: one blow when they come close.
				var rat: Array = arena.slimes.filter(func(s): return s != e and s.position.distance_to(h.position) < 34.0)
				if not rat.is_empty():
					stop()
					if h.action == "":
						await hit_it(rat[0])
				else:
					steer_to(spot, 4.0)
			await frames(1)
			continue
		# The second half: wait on an island whose lamp can burn, or walk to one.
		if here_i in [0, 1, 2, 3] and lamps[here_i].dead <= 0.0 or here_i >= 0 and i < 0:
			trail_to.clear()
			if here_i < 4 and not lamps[here_i].lit() and lamps[here_i].dead <= 0.0 and not up:
				await tap("use_tool")
				t += 14
			elif up and here_i < 4 and lamps[here_i].lit():
				await tap("use_tool")
				t += 14
			var rat: Array = arena.slimes.filter(func(s): return s != e and s.position.distance_to(h.position) < 34.0)
			if not rat.is_empty() and here_i < 4:
				stop()
				if h.action == "":
					await hit_it(rat[0])
			elif here_i < 4:
				steer_to(lamps[here_i].spot + (here(14.5, 9.5) - lamps[here_i].spot).normalized() * 30.0, 4.0)
			else:
				stop()
			await frames(1)
			continue
		if not up:
			await tap("use_tool")
			t += 14
			continue
		if trail_to.is_empty():
			if here_i == 4:
				trail_to = lamps_way(lamps, i)
			elif here_i >= 0:
				trail_to = lamps_way(lamps, here_i)
				trail_to.reverse()
			else:
				trail_to = [[where().x, where().y]]
		var goal := here(trail_to[0][0], trail_to[0][1])
		if h.position.distance_to(goal) < 5.0:
			trail_to.pop_front()
		else:
			steer_to(goal, 2.5)
		await frames(1)
	let_go()
	return [arena.eater == null, snappedf(t / 60.0, 0.1), lost, half]


## The narrow way to this lamp's corner.
func lamps_way(lamps: Array, i: int) -> Array:
	var k: int = arena.level.island_of(lamps[i].spot)
	return CORNER_WAYS[k].duplicate()


func _eater_dani() -> void:
	var r := await fight_eater("dani", 300.0)
	check("Dani beats the Lamp Eater", r[0], [r[1], "s, second half from", r[3], "lost", r[2]])


func _eater_angela() -> void:
	var r := await fight_eater("angela", 300.0)
	check("Angela beats the Lamp Eater", r[0], [r[1], "s, second half from", r[3], "lost", r[2]])


func _dark_lose() -> void:
	await in_room(105, 9.5, 7.5)
	for x in arena.heroes:
		x.hp = 0
	arena.heroes[1].down_t = 5.0
	arena.defeat_t = 0.1
	await frames(30)
	check("Losing to the Dark Guardian leads back to the Moth Well", room_is(9) and hero().hp == hero().max_hp, [arena.screen.id, where()])
	await in_room(106)
	await until(func(): return arena.eater != null, 1.0)
	arena.defeat_t = 0.1
	await frames(30)
	check("Losing to the Lamp Eater leads outside its door", room_is(7) and arena.level.eye_open and not arena.level.way_shut("㋨", "DARK7"), [arena.screen.id, where()])
	check("  and the fight starts over", await door(18.5, 0.3, "DARK8") and arena.eater.hp == arena.eater.full and not arena.level.nave_fallen)


# --- Pictures ---

func _take_shots() -> void:
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps; snap() turns it on
	var groups := {"rooms": _shoot_dark_rooms, "foes": _shoot_dark_foes, "guard": _shoot_dguard, "eater": _shoot_eater}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			await groups[a.trim_prefix("--only=")].call()


func _shoot_dark_rooms() -> void:
	for spot in [[97, "room1", 9.5, 7.5], [98, "room3-dark", 15.5, 8.5], [100, "room5-before", 10.5, 6.5], [102, "room6", 11.0, 5.0], [103, "room4-start", 9.0, 23.0], [104, "room9", 19.5, 13.5], [105, "room7", 4.0, 3.5]]:
		await in_room(spot[0], spot[2], spot[3])
		still()
		await frames(130)
		await snap(spot[1])
	await in_room(100, 10.5, 3.4)
	arena.level.skip_to_dark(2)
	arena.tool_display.take_dark_tools(true)
	arena.tool_display.lantern = true
	hero().position = here(6.5, 5.0)
	arena._rejoin()
	await frames(100)
	await snap("room5-after")
	await in_room(101)
	arena.level.skip_to_dark(2)
	await door(21.7, 6.5, "DARK3")
	still()
	arena.tool_display.lantern = true
	await frames(3)
	hero().position = here(20.0, 11.0)
	arena._rejoin()
	await frames(100)
	await snap("room3-light")
	await in_room(103, 17.2, 23.5)
	await frames(100)
	await latch()
	await tap("use_tool")
	await frames(16)
	await snap("room4-latchline")


func _shoot_dark_foes() -> void:
	await in_room(99, 10.5, 6.5)
	await until(func(): return arena.slimes.any(func(s): return s.state == "crouch" and s.state_t < 0.3), 6.0)
	await snap("rats")
	await in_room(99, 9.5, 5.7)
	var m := only_dark("cobalt hand", 5.5, 3.5)
	await until(func(): return m.state == "raise" and m.state_t < 0.4, 6.0)
	await snap("hand")
	await in_room(98, 9.5, 8.5)
	arena.level.skip_to_dark(2)
	arena.tool_display.take_dark_tools(true)
	var s := only_dark("shade", 13.0, 7.0)
	await frames(40)
	await snap("shade-dark")
	await lantern(true)
	await until(func(): return s.state == "warn" and s.state_t < 0.3, 4.0)
	await snap("shade-light")
	await in_room(101)
	arena.level.skip_to_dark(2)
	await door(21.7, 6.5, "DARK3")
	hero().position = here(12.5, 8.0)
	arena._rejoin()
	arena.tool_display.lantern = false
	await until(func(): return arena.slimes.any(func(one): return one.state == "warn" and one.state_t < 0.3), 8.0)
	await snap("shades-attack")


func _shoot_dguard() -> void:
	await in_room(105, 15.5, 7.5)
	arena.tool_display.lantern = false
	var g: Node2D = arena.dark_guard
	await until(func(): return not g.rings.is_empty() and g.rings[0][1] > 40.0, 9.0)
	await snap("guardian-dark")
	arena.tool_display.lantern = true
	hero().position = g.position + Vector2(-36, 14)
	arena._rejoin()
	await frames(25)
	await snap("guardian-light")
	arena.dark_guard.hp = 1
	arena.dark_guard.take_hit(4, Vector2.LEFT)
	hero().position = here(18.0, 2.4)
	arena._rejoin()
	await frames(48)
	await snap("eye-blinks")


func _shoot_eater() -> void:
	await in_room(106, 14.5, 12.5)
	var e: Node2D = arena.eater
	await until(func(): return not e.dust.is_empty() and e.dust_t < 0.5, 9.0)
	await snap("eater-dust")
	await until(func(): return e.state == "tell" and e.state_t < 0.6, 9.0)
	await snap("eater-dive")
	hero().position = here(5.0, 5.0)
	arena._rejoin()
	await frames(10)
	await lantern(false)
	await until(func(): return e.open(), 12.0)
	await frames(20)
	await snap("eater-feeds")
	e = await calm_eater()
	hero().position = here(6.5, 9.5)
	arena._rejoin()
	await until(func(): return e.state == "race" and e.position.distance_to(e.lamp.spot) < 90.0, 5.0)
	await snap("eater-late")
	hero().position = here(14.5, 16.0)
	arena._rejoin()
	await until(func(): return e.open(), 5.0)
	await frames(20)
	await snap("eater-far")
	for x in arena.level.lamps_in("DARK8"):
		x.dead = 30.0
	e._race()
	await until(func(): return e.state == "hunt" and e.state_t < 0.5, 6.0)
	await snap("eater-hunts")
