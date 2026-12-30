extends "res://scripts/earth_checks.gd"
## Plays the Bandit Hideout through the real input actions and checks the results.
## Run with:  godot --headless --fixed-fps 60 --path . -- --hideout-selftest
## Add --part=ropes to run one part. With --hideout-shots instead (and without --headless), it
## saves pictures to user://shots. The others keep their own: --earth-, --fire-, --ice- and --roads-selftest.

const Lookout = preload("res://scripts/lookout.gd")
const Clubber = preload("res://scripts/clubber.gd")
const Slinger = preload("res://scripts/slinger.gd")
const Mole = preload("res://scripts/mound_mole.gd")
const Bat = preload("res://scripts/cave_bat.gd")


func _ready() -> void:
	F.other_defaults = {"start_at": 43.0}   # as before the Water Dungeon was here
	await frames(5)
	if shots:
		await _take_shots()
		get_tree().quit()
		return
	var parts := {"map": _hide_map, "starts": _hide_starts, "mouth": _mouth, "hall": _hall, "nook": _nook, "store": _store, "store2": _store_again, "ropes": _ropes, "skips": _rope_skips, "side": _side_rock, "bats": _bats,
		"bunks": _bunks, "vault": _vault, "vaultlose": _vault_lose, "lookout": _lookout, "mole": _mole, "slinger": _slinger, "clubber": _clubber, "turns": _turns,
		"playdani": _play_dani, "playangela": _play_angela, "old": _old_songs, "notes": _notes, "scene": _scene}
	var wanted := parts.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			wanted = Array(a.trim_prefix("--part=").split(","))
	for key in wanted:
		await parts[key].call()
		let_go()
	print("Bandit Hideout checks: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


## At this spot of a hideout room, with everything before it done.
func in_room(from: int, x := -1.0, y := -1.0, who := "dani") -> Node2D:
	let_go()
	F.reset_all()
	F.put("start_at", from)
	arena.reset()
	arena.lead_with(who)
	if x >= 0.0:
		hero().position = here(x, y)
		arena.safe_spot = hero().position
		arena._rejoin()
	hero().safe_t = 0.0
	await frames(3)
	return hero()


## Only one enemy of this kind in this room, here.
func only(script: Script, x: float, y: float) -> Node2D:
	for s in arena.slimes:
		s.queue_free()
	arena.slimes.clear()
	arena.fight_wave = 2
	return arena._add_hide_foe(script, here(x, y))


func beat_everyone() -> void:
	for s in arena.slimes.duplicate():
		s.hp = 0
		arena.slime_beaten(s)


func _hide_map() -> void:
	F.reset_all()
	arena.reset()
	var l: Node2D = arena.level
	check("The rooms load with no problems", l.problems.is_empty(), l.problems)
	check("Enemies, hay, crates, bunks, amulets", [l.hide_foes.size(), l.hay.size(), l.crates.size(), l.bunk_beds.size(), l.hide_amulets.size()] == [10, 4, 2, 4, 2] and l.heaps.size() > 30 and l.coins.size() == 8, [l.hide_foes.size(), l.hay.size(), l.crates.size(), l.bunk_beds.size(), l.hide_amulets.size()])
	l.skip_to_hide("HIDE9")
	for way in ["㉘", "㉙", "㉚", "㉛", "㉜", "㉝", "㉞", "㊱", "㊲"]:
		check("Door %s leads somewhere" % way, l.links.has(way))
		for side in l.links.get(way, []):
			var spot: Array = l.arrival(way, side)
			check("  and arrives on solid floor", l.is_safe(spot[0]) and l.screen_at(spot[0]) != l.screen_at(side), l.at(spot[0]))
	for page in [18, 19]:
		arena.panel.page = page
		check("Tuning page %d fits" % page, arena.panel.rows().size() <= 12 and arena.panel.rows().size() > 8, arena.panel.rows().size())
	arena.reset()


func _hide_starts() -> void:
	F.reset_all()
	arena.reset()
	await frames(3)
	check("The game starts in the Cave Mouth", arena.screen.id == "HIDE1")
	for i in 9:
		await in_room(43 + i)
		check("Start at %d is room %d" % [43 + i, i + 1], arena.screen.id == "HIDE%d" % (i + 1) and arena.level.is_safe(hero().position), arena.screen.id)
		check("  with the hideout song", arena.song == 9)
		for who in ["dani", "angela"]:
			arena.lead_with(who)
			var mp: float = hero().mp
			await tap("spell")
			await frames(20)
			check("  and no magic for %s" % who.capitalize(), hero().mp == mp and say().contains("No magic") and arena.effects.all(func(e): return not e.kind in ["arrow", "thorn", "inferno", "shatter"]), say())
		check("  and no bombs", not arena.tool_display.has_bombs())


# --- 1 Cave Mouth ---

func _mouth() -> void:
	var h := await in_room(43)
	check("Three signs", arena.npcs.filter(func(n): return arena.level.screen_at(n.position) == arena.screen).size() == 3)
	for spot in [[9.5, 2.6, "Jump"], [3.5, 2.6, "dummy"], [17.5, 2.6, "Y"]]:
		h.position = here(spot[0], spot[1])
		h.facing = Vector2.UP
		await frames(3)
		await press_x()
		await frames(3)
		check("The sign says something about %s" % spot[2], arena.dialogue.active and arena.dialogue.lines[0]["text"].to_lower().contains(spot[2].to_lower()), arena.dialogue.lines)
		arena.dialogue.close()
		await frames(3)
	h.position = here(2.3, 3.6)
	h.facing = Vector2.RIGHT
	await tap("attack")
	await frames(6)
	check("The dummy wobbles when struck", arena.hide_things[0].wobble > 0.0)
	await frames(60)
	h.position = here(16.5, 4.5)
	await walk(here(18.6, 5.5))
	await frames(10)
	check("The bridge door is shut at first", arena.level.solid(here(19.5, 5.5)) and say().contains("Barred"), say())
	h.position = here(11.5, 4.5)
	arena.safe_spot = h.position
	var hp: int = h.hp
	Input.action_press("move_right")
	await until(func(): return h.fall_t > 0.0, 2.0)
	let_go()
	check("The trench has to be jumped", h.fall_t > 0.0)
	await until(func(): return h.fall_t <= 0.0, 2.0)
	check("  and falling there costs nothing", h.hp == hp, h.hp)
	await frames(60)
	h.position = here(10.5, 4.5)
	check("One jump crosses it", await run_jump(here(16.0, 4.5)) and h.position.x > here(15, 0).x, h.position)
	h.position = here(10.5, 7.5)
	await walk(here(10.5, 8.4))
	await walk(here(10.5, 9.4))
	await frames(5)
	check("South is the way out of the test", arena.end_words[0].contains("Outside"), arena.end_words)


# --- 2 Guard Hall ---

func _hall() -> void:
	var h := await in_room(44)
	check("Two Lookouts first", arena.slimes.size() == 2 and arena.slimes.all(func(s): return s is Lookout and s.hp == 4))
	h.safe_t = 99.0
	beat_everyone()
	await frames(5)
	check("They leave a last picture", arena.fallen.size() == 2)
	await until(func(): return not arena.slimes.is_empty(), 3.0)
	check("Then a Mound Mole", arena.slimes.size() == 1 and arena.slimes[0] is Mole and arena.slimes[0].hp == 6)
	check("  and the bridge door is still shut", not arena.level.cleared.has("HIDE2"))
	beat_everyone()
	await until(func(): return arena.level.cleared.has("HIDE2"), 3.0)
	check("Beating it opens the bridge door", not arena.level.solid(arena.level.door_at("㉚", "HIDE1")), say())
	h.position = here(17.5, 4.5)
	await walk(here(18.6, 4.5))
	await frames(5)
	check("The bunkhouse door is barred from this side", arena.level.solid(here(19.5, 4.5)) and say().contains("other side"), say())
	h.position = here(10.5, 2.5)
	await walk(here(10.5, 1.4))
	await frames(5)
	check("The vault is locked", arena.level.solid(here(10.5, 0.5)) and say().contains("padlock"), say())
	check("The way back works", await _go_door(10.5, 8.6, "HIDE1"))
	check("  and the hall stays quiet", await _go_door(10.5, 0.4, "HIDE2") and arena.slimes.is_empty())


# --- 6 Hidden Nook ---

func _nook() -> void:
	var h := await in_room(44)
	beat_everyone()
	arena.level.win_room("HIDE2")
	h.position = here(2.5, 4.5)
	check("West, through the banner, is the Hidden Nook", await _go_door(0.4, 4.5, "HIDE6"))
	h = hero()
	await walk(here(6.6, 3.6))
	await frames(5)
	check("The Magic Amulet is there", arena.gift == "magic", h.position)
	await frames(40)
	await tap("jump")
	await frames(5)
	check("Dani takes it", arena.gift == "" and arena.level.amulets_taken.has("HIDE6") and arena.heroes[0].max_mp == 7, arena.heroes[0].max_mp)
	check("  and back", await _go_door(19.4, 4.5, "HIDE2"))


# --- 3 Storeroom ---

func quiet_store(who := "dani") -> Node2D:
	var h := await in_room(45, 17.0, 4.5, who)
	beat_everyone()
	await frames(3)
	return h


func strike_at(x: float, y: float, face: Vector2) -> void:
	await walk(here(x, y))
	hero().facing = face
	await tap("attack")
	await frames(60)


func _store() -> void:
	for who in ["dani", "angela"]:
		var h := await quiet_store(who)
		var l: Node2D = arena.level
		check("The gate is shut", l.solid(here(4.5, 4.5)))
		check("  and the plate is under hay", arena.pots.size() == 4 and arena.plate_near(l.plate) == l.plate and arena.plate_near(l.plate + Vector2(4, 0)) != l.plate)
		await strike_at(15.6, 6.5, Vector2.LEFT)
		check("%s's strike scatters the hay" % who.capitalize(), arena.pots.any(func(p): return p.broken), say())
		await walk(l.plate)
		await frames(5)
		check("Standing on the plate opens the gate", l.gate_up and not l.solid(here(4.5, 4.5)), say())
		await walk(here(14.5, 5.0))
		await frames(5)
		check("  and stepping off shuts it", not l.gate_up and l.solid(here(4.5, 4.5)))
		await walk(here(12.3, 3.5))
		h.facing = Vector2.LEFT
		await frames(2)
		await press_x()
		await frames(30)
		check("A crate can be lifted", arena.carried != null)
		await walk(here(13.6, 6.5))
		h.facing = Vector2.RIGHT
		await frames(3)
		await press_x()
		await frames(40)
		check("  and set down on the plate", arena.carried == null and arena.stones.any(func(s): return s.position.distance_to(l.plate) < 2.0), arena.stones.map(func(s): return s.position / 24.0))
		check("  which holds the gate open", l.gate_up, say())
		await walk(here(7.0, 4.5))
		await walk(here(3.0, 4.5))
		await frames(5)
		check("The Heart Amulet is behind it", arena.gift == "heart", h.position / 24.0)
		await frames(40)
		await tap("spell")
		await frames(5)
		check("Angela takes it", l.amulets_taken.has("HIDE3") and arena.heroes[1].max_hp == 7)
		await walk(here(7.0, 4.5))
		await walk(here(16.0, 4.5))
		check("And out again", await _go_door(19.4, 4.5, "HIDE1"))
		check("Later the gate is still open", await _go_door(0.4, 5.5, "HIDE3") and l.gate_up)


## Leaving puts the crates back, and the gate shuts.
func _store_again() -> void:
	await quiet_store()
	var l: Node2D = arena.level
	arena.stones[0].position = l.plate
	for p in arena.pots:
		p.smash()
	await frames(5)
	check("A crate on the plate opens the gate", l.gate_up)
	await _go_door(19.4, 4.5, "HIDE1")
	await _go_door(0.4, 5.5, "HIDE3")
	check("After leaving, the crates are back and the gate is shut", not l.gate_up and arena.stones[0].position == l.crates[0] and arena.pots.size() == 4)
	check("The Mound Mole stays beaten", arena.slimes.is_empty())
	# Thrown from everywhere, a crate ends up somewhere it can be lifted again.
	var h := hero()
	for i in 24:
		h.position = here(8.0 + (i * 5) % 9, 2.0 + (i * 3) % 6)
		h.position = arena.collide(h.position, 6.0)
		arena._lift(h, arena.stones[i % 2])
		await frames(4)
		h.facing = Vector2.from_angle(i * PI / 4.0)
		Input.action_press(["move_right", "move_down", "move_left", "move_up"][i % 4])
		await press_x()
		let_go()
		await frames(45)
		var s: Node2D = arena.stones[i % 2]
		if s.state != "rest" or not l.is_safe(s.position) or l.screen_at(s.position) != arena.screen or s.position.x < here(5, 0).x and not l.gate_up:
			check("A thrown crate stays in reach", false, [i, s.state, s.position / 24.0])
	check("Thrown crates stay in the room", arena.stones.all(func(s): return s.state == "rest"))


# --- 4 Rope Bridge ---

const ROPES_ROUTE := [["run", 9.5, 9.0], ["run", 14.2, 9.0], ["run", 22.2, 8.8], ["run", 23.8, 3.4]]
const ROPES_BACK := [["run", 23.5, 6.8], ["run", 16.8, 8.8], ["run", 10.4, 9.0], ["run", 5.0, 9.0]]


func play_ropes(route: Array, react: float, early: float) -> String:
	for step in route:
		await frames(int(react * 60.0))
		if not await run_jump(here(step[1], step[2]), early):
			return "%s at %s" % [step, hero().position / 24.0 - Vector2(arena.screen.cells.position)]
	return ""


func _ropes() -> void:
	for try in [[0.0, 6.0], [0.0, 2.0], [0.0, 10.0], [0.1, 6.0], [0.25, 14.0]]:
		var h := await in_room(46)
		beat_everyone()
		await walk(here(3.0, 9.0))
		var wrong := await play_ropes(ROPES_ROUTE, try[0], try[1])
		check("The bridge room can be crossed, waiting %.2f s, jumping %d px early" % try, wrong == "" and h.hp == h.max_hp, wrong)
		wrong = await play_ropes(ROPES_BACK, try[0], minf(try[1], 10.0))
		check("  and back", wrong == "", wrong)
	var h := await in_room(46)
	var hp: int = h.hp
	Input.action_press("move_right")
	await until(func(): return h.fall_t > 0.0, 4.0)
	let_go()
	await until(func(): return h.fall_t <= 0.0, 2.0)
	check("A fall here costs one slot", h.hp == hp - 1, h.hp)


func _rope_skips() -> void:
	for s in [[5.8, 9.0, 13.2, 9.0], [10.8, 9.0, 21.2, 9.0], [17.8, 7.4, 22.2, 3.8], [10.8, 9.8, 13.2, 13.2], [15.8, 13.2, 21.2, 10.8], [17.8, 7.2, 21.6, 3.9]]:
		var made := 0
		for late in range(0, 14, 2):
			var h := await in_room(46, s[0], s[1])
			beat_everyone()
			var to := here(s[2], s[3])
			h.run_t = 2.0
			h.vel = h.position.direction_to(to) * 138.0
			for i in 80:
				if i == late:
					Input.action_press("jump")
				if i > late + 4 and h.z <= 0.0 or h.fall_t > 0.0:
					break
				steer_to(to, 2.0)
				await frames(1)
			let_go()
			await frames(8)
			made += int(h.fall_t <= 0.0 and h.position.distance_to(to) < 22.0)
		check("No single jump from %s to %s" % [Vector2(s[0], s[1]), Vector2(s[2], s[3])], made == 0, made)


func _side_rock() -> void:
	var h := await in_room(46, 15.0, 9.6)
	check("The side rock can be reached", await run_jump(here(14.5, 13.4)), h.position / 24.0)
	check("Two pots on it", arena.pots.size() == 2)
	await walk(here(14.5, 14.4))
	for face in [Vector2.LEFT, Vector2.RIGHT]:
		h.facing = face
		await tap("attack")
		await frames(50)
	check("  hold gold", arena.gold > 0 or arena.drops.all(func(d): return d.kind == "gold") and arena.drops.size() > 0, arena.gold)
	check("  and there is a way back", await run_jump(here(15.0, 9.6)), h.position / 24.0)


func _bats() -> void:
	var h := await in_room(46, 16.0, 8.5)
	check("Two Cave Bats", arena.slimes.size() == 2 and arena.slimes.all(func(s): return s is Bat and s.hp == 3))
	await frames(240)
	check("They sleep while nobody is on their bank", arena.slimes.all(func(s): return s.state == "hang") and h.hp == h.max_hp)
	await run_jump(here(22.5, 8.8))
	await until(func(): return arena.slimes.any(func(s): return s.state == "tell"), 3.0)
	check("Landing wakes them", arena.slimes.any(func(s): return s.state == "tell"))
	h.position = here(23.5, 9.5)
	var at: Vector2 = h.position
	var hits := 0
	for i in 1800:
		var before: int = h.hp
		await frames(1)
		hits += int(h.hp < before)
		h.hp = 6
	check("A hero who stands still gets hit", hits >= 3, hits)
	check("  but is never pushed", h.position.distance_to(at) < 1.0, h.position - at)
	h.safe_t = 0.0
	var close := 0
	for i in 900:
		await frames(1)
		h.hp = 6
		if arena.slimes.any(func(s): return s.state == "hover" and s.position.distance_to(h.position) < 60.0 and s.position.x > here(20.5, 0).x):
			close += 1
	check("They hover where a sword can reach them", close > 200, close)


# --- 5 Bunkhouse ---

func _bunks() -> void:
	var h := await in_room(47)
	var l: Node2D = arena.level
	check("A Slinger and a sleeping Clubber", arena.slimes.size() == 2 and arena.slimes.any(func(s): return s is Clubber and s.state == "sleep" and s.hp == 7) and arena.slimes.any(func(s): return s is Slinger and s.hp == 5))
	check("Both doors are shut", l.solid(l.door_at("㉛", "HIDE5")) and l.solid(l.door_at("㉜", "HIDE5")))
	h.safe_t = 99.0
	await until(func(): return arena.slimes.any(func(s): return s is Clubber and s.state == "come"), 7.0)
	check("The Clubber wakes up", arena.slimes.any(func(s): return s is Clubber and s.state == "come"))
	beat_everyone()
	await frames(5)
	check("Then the doors open and the key lies there", not l.solid(l.door_at("㉛", "HIDE5")) and not l.solid(l.door_at("㉜", "HIDE5")) and l.key_out)
	check("South is the bridge room", await _go_door(9.5, 8.6, "HIDE4"))
	check("  and back", await _go_door(24.5, 0.4, "HIDE5") and l.key_out and arena.slimes.is_empty())
	await walk(here(9.5, 5.5))
	await frames(5)
	check("The key can be taken", l.has_key and not l.key_out, say())
	hero().hp = 2
	await walk(here(9.5, 2.5))
	await walk(here(2.6, 1.6))
	check("The fountain heals", hero().hp == hero().max_hp)
	await walk(here(2.5, 4.5))
	check("West is the Guard Hall", await _go_door(0.4, 4.5, "HIDE2"))
	await walk(here(10.5, 3.0))
	await walk(here(10.5, 1.4))
	await frames(5)
	check("The key opens the vault", l.vault_open and not l.has_key and not l.solid(here(10.5, 0.5)), say())
	check("  and in", await _go_door(10.5, 0.4, "HIDE7"))


# --- 7 Crystal Vault ---

func _vault() -> void:
	var h := await in_room(49)
	var l: Node2D = arena.level
	h.safe_t = 999.0
	check("The door shuts behind them", l.solid(l.door_at("㉞", "HIDE7")))
	check("A Clubber and a Slinger", arena.slimes.size() == 2 and arena.slimes.any(func(s): return s is Clubber) and arena.slimes.any(func(s): return s is Slinger))
	check("Nothing shows in the north wall", l.solid(l.door_at("㊱", "HIDE7")))
	beat_everyone()
	await until(func(): return not arena.slimes.is_empty(), 3.0)
	check("Then a Clubber and a Mound Mole", arena.slimes.size() == 2 and arena.slimes.any(func(s): return s is Clubber) and arena.slimes.any(func(s): return s is Mole))
	check("  the Clubber well away from the hero", arena.slimes.all(func(s): return s.position.distance_to(h.position) > 100.0))
	beat_everyone()
	await frames(20)
	check("The way out opens, and one in the wall", not l.solid(l.door_at("㉞", "HIDE7")) and not l.solid(l.door_at("㊱", "HIDE7")) and say().contains("secret"), say())
	await walk(here(13.5, 5.0))
	await walk(here(13.5, 1.5))
	check("  into a passage, with no gold heaps in sight", await _go_door(13.5, 0.4, "HIDE8") and l.heaps.all(func(p): return l.screen_at(p).id == "HIDE9"))
	var gold: int = arena.gold
	await _through_passage()
	check("Loose coins on the way go into the purse, once", arena.gold == gold + 5 * l.coins_taken.size() and l.coins_taken.size() >= 2, [arena.gold - gold, l.coins_taken.size()])
	check("  and at its end the gold", await _go_door(14.5, 0.4, "HIDE9"))
	check("The crystal lies on the giant heap, two empty cages beside it", l.screen_at(l.hoard.get_center()).id == "HIDE9" and l.solid(l.hoard.get_center()) and l.cages.size() == 2 and arena.slimes.is_empty() and not l.aurora_taken)
	await walk(here(10.0, 8.0))
	check("Not taken from afar", not l.aurora_taken)
	await walk(here(10.0, 6.3))
	await frames(5)
	check("At the foot of the heap it is theirs", l.aurora_taken and arena.end_words[0].contains("Aurora") and arena.jingle_t > 0.0, arena.end_words)
	await walk(here(10.4, 9.4))
	check("Back into the passage", await _go_door(10.5, 10.6, "HIDE8"))


## The nine pictures: one in the passage, four at the gold, four as the crystal breaks.
func _scene() -> void:
	var c: Node = arena.challenges
	check("Nine pictures", arena.story_files(arena.SCENE).size() == 9 and arena.story_files("res://art/none/").is_empty())
	await in_room(50)
	arena.stories = true
	arena.scenes_told.clear()
	check("One in the passage", await _watch_scene() == ["01"])
	await _through_passage()
	await _go_door(14.5, 0.4, "HIDE9")
	check("Four on seeing the gold", await _watch_scene() == ["02", "03", "04", "05"] and not arena.level.aurora_taken)
	await walk(here(10.4, 9.4))
	await _go_door(10.5, 10.6, "HIDE8")
	await walk(here(14.5, 1.5))
	await _through_passage()
	await _go_door(14.5, 0.4, "HIDE9")
	await frames(60)
	check("  only once", not c.holds())
	await walk(here(10.0, 8.0))
	Input.action_press("move_up")
	await until(func(): return arena.level.aurora_taken, 3.0)
	let_go()
	check("Four as the crystal is taken and breaks", await _watch_scene() == ["06", "07", "08", "09"])
	await frames(5)
	check("  and the words after it", arena.end_words[0].contains("broke") and arena.end_t > 7.0, arena.end_words)
	await in_room(51)
	arena.scenes_told.clear()
	await until(func(): return c.phase == "story", 3.0)
	await frames(40)
	var first: Texture2D = c.picture.texture
	await tap("jump")
	await until(func(): return c.picture.texture != first, 2.0)
	check("A goes on to the next picture", c.picture.texture != first)
	arena.stories = false
	await until(func(): return not c.holds(), 25.0)


## The numbers of the pictures shown until the game goes on.
func _watch_scene() -> Array:
	var c: Node = arena.challenges
	var seen := []
	await until(func(): return c.holds(), 3.0)
	while c.holds() and seen.size() < 20:
		if c.phase == "story":
			var n: String = c.picture.texture.resource_path.get_file().left(2)
			if not seen.has(n):
				seen.append(n)
		await frames(1)
	return seen


func _through_passage() -> void:
	for p in [[7.5, 11.0], [5.5, 10.0], [5.5, 5.5], [14.5, 5.5], [14.5, 1.5]]:
		await walk(here(p[0], p[1]))


func _vault_lose() -> void:
	var h := await in_room(49)
	for x in arena.heroes:
		x.hp = 1
	h.hurt(1, Vector2.ZERO)
	await frames(5)
	hero().safe_t = 0.0
	hero().hurt(1, Vector2.ZERO)
	await until(func(): return arena.screen.id == "HIDE2" and arena.defeat_t <= 0.0, 6.0)
	check("Losing puts them outside the vault with full health", arena.screen.id == "HIDE2" and hero().hp == hero().max_hp and hero().position.distance_to(here(10.5, 2.1)) < 20.0, hero().position / 24.0)
	await walk(here(10.5, 1.5))
	check("  and the fight starts again", await _go_door(10.5, 0.4, "HIDE7") and arena.slimes.size() == 2)


# --- Enemies ---

func _lookout() -> void:
	var h := await in_room(44, 10.5, 4.5)
	var s := only(Lookout, 14.0, 4.5)
	var hp: int = h.hp
	await until(func(): return s.state == "tell", 5.0)
	check("The Lookout backs up first", s.state == "tell")
	await until(func(): return h.hp < hp, 3.0)
	check("  then its jab costs one slot", h.hp == hp - 1, h.hp)
	await until(func(): return s.state == "rest", 2.0)
	check("  and it stands still after it", s.state == "rest")
	# Jumping as it steps in.
	hp = h.hp
	h.safe_t = 0.0
	await until(func(): return s.state == "tell", 5.0)
	h.safe_t = 0.0
	await until(func(): return s.state_t < 0.08, 3.0)
	await tap("jump")
	await until(func(): return s.state == "rest", 2.0)
	check("A jump goes over the jab", h.hp == hp, h.hp)
	hp = h.hp
	await until(func(): return s.state == "come", 3.0)
	s.ai_off = true
	s.position = h.position + Vector2(8, 0)
	await frames(30)
	check("Touching it doesn't hurt", h.hp == hp)
	s.position = h.position + Vector2(24, 0)
	h.facing = Vector2.RIGHT
	for i in 4:
		s.position = h.position + Vector2(24, 0)
		await tap("attack")
		await frames(35)
	check("Four sword strikes beat it", not arena.slimes.has(s))


func _mole() -> void:
	var h := await in_room(44, 10.5, 4.5)
	var s := only(Mole, 16.0, 4.5)
	h.facing = Vector2.RIGHT
	var hp: int = h.hp
	await until(func(): return s.position.distance_to(h.position) < 24.0, 6.0)
	await tap("attack")
	await frames(10)
	check("Nothing hurts the mound", s.hp == 6 and say().contains("dirt"), say())
	await until(func(): return s.state == "tell", 5.0)
	check("It stops and shakes", s.state == "tell")
	await until(func(): return h.hp < hp, 3.0)
	check("Popping up costs one slot", h.hp == hp - 1)
	await until(func(): return s.state == "dazed", 2.0)
	h.safe_t = 0.0
	s.position = h.position + Vector2(24, 0)
	await tap("attack")
	await frames(20)
	check("While it is up it can be hurt", s.hp < 6, s.hp)
	await until(func(): return s.state == "tell", 9.0)
	hp = h.hp
	h.safe_t = 0.0
	await walk(s.position + Vector2(-60, 0))
	await until(func(): return s.state == "dazed", 3.0)
	check("Walking off the shaking ground is enough", h.hp == hp)
	# Angela's slam.
	h = await in_room(44, 10.5, 4.5, "angela")
	s = only(Mole, 12.0, 4.5)
	s.ai_off = true
	h.facing = Vector2.RIGHT
	Input.action_press("attack")
	await frames(80)
	Input.action_release("attack")
	await frames(24)
	check("Angela's slam knocks it out of the ground", s.state == "dazed" and s.hp == 2, [s.state, s.hp])


func _slinger() -> void:
	var h := await in_room(47, 6.5, 7.5)
	var s := only(Slinger, 13.0, 7.5)
	var hp: int = h.hp
	await until(func(): return s.state == "tell", 5.0)
	check("The Slinger stops to aim", s.state == "tell")
	await until(func(): return h.hp < hp, 5.0)
	check("  and its stone costs one slot", h.hp == hp - 1)
	await until(func(): return s.state == "tell", 6.0)
	hp = h.hp
	h.safe_t = 0.0
	await until(func(): return not arena.embers.is_empty(), 3.0)
	await until(func(): return arena.embers.is_empty() or arena.embers[0].position.distance_to(h.position) < 26.0, 3.0)
	await tap("jump")
	await frames(40)
	check("A jump goes over a stone", h.hp == hp, h.hp)
	h.position = here(4.0, 2.5)
	h.safe_t = 0.0
	arena.sling_stone(here(9.0, 2.5), Vector2.LEFT)
	await frames(80)
	check("Bunks stop a stone", h.hp == hp and arena.embers.is_empty())
	h.position = here(9.0, 7.5)
	s.position = here(13.0, 7.5)
	s.state = "move"
	s.state_t = 1.6
	var far := 0.0
	for i in 60:
		await frames(1)
		far = maxf(far, s.position.distance_to(h.position))
	check("It backs away from a hero", far > 24.0 * 4.2, far)
	await until(func(): return s.state == "tell", 5.0)
	s.take_hit(2, Vector2.ZERO)
	check("A strong hit spoils its aim", s.state == "rest")
	var most := 0.0
	for i in 900:
		h.hp = 6
		await frames(1)
		most = maxf(most, 0.0 if arena.level.is_safe(s.position) else 1.0)
	check("It never ends up in a wall", most == 0.0)


func _clubber() -> void:
	var h := await in_room(49, 14.0, 10.5)
	var s := only(Clubber, 19.0, 10.5)
	var hp: int = h.hp
	await until(func(): return s.state == "raise", 8.0)
	check("The Clubber raises its club", s.state == "raise")
	await until(func(): return h.hp < hp, 3.0)
	check("  and the swing costs two slots", h.hp == hp - 2, h.hp)
	await until(func(): return s.state == "rest", 2.0)
	check("  then the club lies on the ground", s.state == "rest")
	await until(func(): return s.state == "raise", 9.0)
	h.safe_t = 0.0
	hp = h.hp
	await walk(h.position + s.position.direction_to(h.position) * 60.0)
	await until(func(): return s.state == "rest", 3.0)
	check("Stepping back is enough", h.hp == hp, h.hp)
	await until(func(): return s.state == "raise", 9.0)
	s.take_hit(1, Vector2.ZERO)
	check("A light hit doesn't stop it", s.state == "raise")
	s.take_hit(4, Vector2.ZERO)
	check("Angela's slam does", s.state == "rest" and s.hp == 2, [s.state, s.hp])


## However many there are, only one attacks at a time, and nobody ends up in a wall.
func _turns() -> void:
	for from in [44, 47, 49]:
		var h := await in_room(from)
		if from == 49:
			arena._add_hide_foe(Mole, here(10, 10))
			arena._add_hide_foe(Lookout, here(20, 10))
		var most := 0
		var astray := 0
		for i in 1500:
			h.hp = 6
			await frames(1)
			most = maxi(most, arena.slimes.filter(func(s): return s.busy()).size())
			astray += int(arena.slimes.any(func(s): return arena.level.solid(s.position)))
		check("Room %d: one attack at a time" % (from - 42), most == 1, most)
		check("  and nobody in a wall", astray == 0, astray)


func _old_songs() -> void:
	await in_room(37)
	check("The Earth song plays in the Earth Dungeon", arena.song == 8)
	await in_room(43)
	check("  and the hideout song here", arena.song == 9)
	await in_room(5)
	check("  and another one outside", not arena.song in [8, 9], arena.song)


# --- Playing it like a person would ---

var lost := 0
var watch_hp := 0


func count_lost() -> void:
	if hero().hp < watch_hp:
		lost += watch_hp - hero().hp
	watch_hp = hero().hp


## Fights until the room is quiet. Reacts a quarter of a second late, strikes when nothing is
## coming, and steps out of the way of what is.
func brawl(limit: float) -> bool:
	var seen := {}
	var wait := 0
	var t := 0
	watch_hp = hero().hp
	while t < int(limit * 60.0):
		t += 1
		var h := hero()
		if t % 120 == 0 and OS.has_environment("TALK"):
			print([t, h.position / 24.0 - Vector2(arena.screen.cells.position), h.action, h.hp, arena.slimes.map(func(s): return [s.state, s.hp, s.position / 24.0 - Vector2(arena.screen.cells.position)])])
		count_lost()
		if arena.level.cleared.has(arena.screen.id):
			stop()
			return true
		if arena.defeat_t > 0.0:
			stop()
			return false
		if h.down_t > 0.0 or h.fall_t > 0.0 or h.hurt_t > 0.0:
			await frames(1)
			continue
		var threat: Node2D = null
		for s in arena.slimes:
			if s.busy():
				seen[s] = seen.get(s, 0) + 1
				if seen[s] > 15 and s.position.distance_to(h.position) < 110.0:
					threat = s
			else:
				seen.erase(s)
		if h.action != "":
			await frames(1)
			continue
		var goal := Vector2.INF
		if threat is Slinger or threat is Bat:
			if threat is Slinger and threat.state == "tell" and threat.position.distance_to(h.position) < 45.0:
				goal = threat.position   # close enough to hit it first
			elif threat is Slinger:
				goal = h.position + threat.dir.orthogonal() * 40.0
			else:
				if threat.state == "swoop" and threat.position.distance_to(h.position) < 34.0 and h.z <= 0.0:
					await tap("jump")
				goal = h.position
		elif threat:
			goal = h.position + threat.position.direction_to(h.position) * 60.0
			if threat.state_t < 0.1 and threat.position.distance_to(h.position) < 44.0 and h.z <= 0.0:
				await tap("jump")
		for e in arena.embers:
			if "dir" in e and e.position.distance_to(h.position) < 34.0 and (h.position - e.position).dot(e.dir) > 0.0 and h.z <= 0.0:
				await tap("jump")
		if goal == Vector2.INF or goal == threat.position:
			var target: Node2D = null
			for s in arena.slimes:
				if s is Mole and s.under():
					continue
				if target == null or s.position.distance_to(h.position) < target.position.distance_to(h.position):
					target = s
			if target == null:
				stop()
				await frames(1)
				continue
			var reach := 30.0 if h.who == "dani" else 38.0
			if target.position.distance_to(h.position) < reach:
				stop()
				h.facing = Vector2.from_angle(snappedf((target.position - h.position).angle(), PI / 4.0))
				wait -= 1
				if wait <= 0:
					await tap("attack")
					wait = 12
				else:
					await frames(1)
				continue
			goal = arena.level.next_step(h.position, target.position)
		if goal != Vector2.INF:
			# Not out of the door, and not over an edge.
			var inside: Rect2 = arena.level.screen_box(arena.screen).grow(-42.0)
			goal = goal.clamp(inside.position, inside.end)
			var ahead := h.position + h.position.direction_to(goal) * 14.0
			if arena.level.is_pit(ahead):
				stop()
			else:
				steer_to(goal, 3.0)
		await frames(1)
	stop()
	return false


func _play_dani() -> void:
	await play_all("dani")


func _play_angela() -> void:
	await play_all("angela")


func play_all(who: String) -> void:
	F.reset_all()
	arena.reset()
	arena.lead_with(who)
	await frames(5)
	lost = 0
	fight_from = Engine.get_physics_frames()
	var l: Node2D = arena.level
	await walk(here(10.5, 5.0))
	check("%s: into the Guard Hall" % who.capitalize(), await _go_door(10.5, 0.4, "HIDE2"))
	check("  wins there", await brawl(90.0), [clock_now(0.0), lost])
	print("  Guard Hall: %d slots lost, %.0f s" % [lost, clock_now(0.0)])
	await walk(here(10.5, 7.0))
	await _go_door(10.5, 8.6, "HIDE1")
	await walk(here(10.5, 5.5))
	await run_jump(here(16.5, 5.5))
	check("  over the trench to the bridge", await _go_door(19.4, 5.5, "HIDE4"))
	await walk(here(3.0, 9.0))
	var wrong := await play_ropes(ROPES_ROUTE.slice(0, 3), 0.1, 6.0)
	check("  across the drop", wrong == "", wrong)
	lost = 0
	var ok := await brawl(60.0)
	print("  Cave Bats: %d slots lost, %.0f s" % [lost, clock_now(0.0)])
	check("  beats the bats", ok, arena.slimes.map(func(s): return [s.hp, s.state]))
	await walk(here(23.6, 7.6))
	await run_jump(here(23.8, 3.4))
	await walk(here(24.5, 2.0))
	check("  into the Bunkhouse", await _go_door(24.5, 0.4, "HIDE5"))
	for tries in 4:
		lost = 0
		ok = await brawl(90.0)
		print("  Bunkhouse: %s, %d slots lost, %.0f s" % [ok, lost, clock_now(0.0)])
		if ok:
			break
		await until(func(): return arena.defeat_t <= 0.0, 5.0)
	check("  wins there", ok)
	arena.lead_with(who)
	await walk(arena.level.next_step(hero().position, l.key_spot))
	for i in 6:
		if not l.has_key:
			await walk(l.next_step(hero().position, l.key_spot))
	check("  takes the key", l.has_key)
	for goal in [here(2.6, 1.7), here(2.0, 4.5)]:
		for i in 8:
			if hero().position.distance_to(goal) > 8.0:
				await walk(l.next_step(hero().position, goal))
	check("  back to the hall", hero().hp == hero().max_hp and await _go_door(0.4, 4.5, "HIDE2"), hero().hp)
	await walk(here(10.5, 4.0))
	await walk(here(10.5, 1.4))
	await frames(5)
	check("  into the vault", await _go_door(10.5, 0.4, "HIDE7"))
	for tries in 4:
		lost = 0
		ok = await brawl(150.0)
		print("  Vault: %s, %d slots lost, %.0f s" % [ok, lost, clock_now(0.0)])
		if ok:
			break
		await until(func(): return arena.screen.id == "HIDE2" and arena.defeat_t <= 0.0, 8.0)
		arena.lead_with(who)
		await walk(here(10.5, 1.4))
		await _go_door(10.5, 0.4, "HIDE7")
	check("  wins the last stand", ok)
	for i in 14:
		if arena.screen.id == "HIDE7" and hero().position.distance_to(here(13.5, 1.5)) > 8.0:
			await walk(l.next_step(hero().position, here(13.5, 1.5)))
	check("  finds the passage", await _go_door(13.5, 0.4, "HIDE8"))
	await _through_passage()
	check("  and the gold", await _go_door(14.5, 0.4, "HIDE9"))
	await walk(here(10.0, 8.0))
	await walk(here(10.0, 6.3))
	await frames(5)
	check("  and takes the Aurora Crystal", l.aurora_taken, hero().position)
	print("  All done after %.0f s" % clock_now(0.0))


## Jared's notes of 12-28: bombs, the stance on ice, and the crate over the head.
func _notes() -> void:
	F.reset_all()
	var h := await on("FIRE4", 8, 2.5)
	bombs_ready()
	var tools: Node2D = arena.tool_display
	for s in arena.slimes:
		s.queue_free()
	arena.slimes.clear()
	var at := here(9.5, 4.5)
	var foes := []
	var spots := [Vector2(0, 0), Vector2(24, 24), Vector2(-24, -24), Vector2(40, 0), Vector2(0, 46), Vector2(-40, 40), Vector2(60, 0), Vector2(0, -60)]
	for v in spots:
		var s: Node2D = arena.spawn_slime(at + v)
		s.set_process(false)
		foes.append(s)
	tools.bomb_pos = at
	check("A bomb reaches the 3 by 3 tiles around it, and no further", foes.map(func(s):
		s.position = at + spots[foes.find(s)]
		return tools.blast_hits(s)) == [true, true, true, true, true, true, false, false], foes.map(func(s): return tools.blast_hits(s)))
	var hp: int = foes[1].hp
	tools.bomb_left = 0.01
	await frames(3)
	check("  and hurts them", not is_instance_valid(foes[1]) or foes[1].hp < hp, hp)
	for who in ["dani", "angela"]:
		h = await on("ICE2", 12.5, 4.5, Vector2.LEFT)
		arena.lead_with(who)
		await frames(40)
		h = hero()
		check("%s stands carefully on ice" % who.capitalize(), not h.moving and HeroSprites.pose(h)[0] == "ice" and HeroSprites.pose(h)[2] in [1, 3], HeroSprites.pose(h))
		check("  and so does the other one", HeroSprites.pose(arena.partner())[0] == "ice", arena.level.at(arena.partner().position))


# --- Pictures ---

func _take_shots() -> void:
	DirAccess.make_dir_recursive_absolute("user://shots")
	RenderingServer.render_loop_enabled = false
	if OS.get_cmdline_user_args().has("--gold"):
		await in_room(51, 10.0, 8.0)
		arena.title_t = 0.0
		await frames(30)
		await snap("h9b_giant_heap")
		arena.stories = true
		arena.scenes_told.clear()
		await until(func(): return arena.challenges.phase == "story", 3.0)
		await frames(60)
		await snap("s1_story")
		await until(func(): return not arena.challenges.holds(), 30.0)
		await walk(here(10.0, 6.3))
		await until(func(): return not arena.challenges.holds(), 30.0)
		await frames(20)
		await snap("s2_after")
		arena.stories = false
		return
	await in_room(43)
	arena.title_t = 0.0
	await frames(30)
	await snap("h1a_cave_mouth")
	var h := await in_room(43, 2.3, 3.6)
	h.facing = Vector2.RIGHT
	arena.title_t = 0.0
	await tap("attack")
	await frames(3)
	await snap("h1b_dummy")
	h = await in_room(44, 8.5, 5.5)
	arena.title_t = 0.0
	await until(func(): return arena.slimes.any(func(s): return s.state == "tell"), 5.0)
	await frames(20)
	await snap("h2a_lookouts")
	h.safe_t = 99.0
	beat_everyone()
	await until(func(): return not arena.slimes.is_empty(), 3.0)
	await until(func(): return arena.slimes[0].state == "tell", 9.0)
	await frames(20)
	await snap("h2b_mole_shakes")
	await until(func(): return arena.slimes[0].state == "dazed", 9.0)
	await frames(10)
	await snap("h2c_mole_up")
	h = await in_room(44, 4.5, 4.5)
	arena.title_t = 0.0
	beat_everyone()
	await frames(20)
	await snap("h2d_hidden_way")
	h = await in_room(45, 12.0, 5.0)
	arena.title_t = 0.0
	arena.slimes[0].ai_off = true
	await frames(20)
	await snap("h3a_storeroom")
	beat_everyone()
	await walk(here(12.3, 3.5))
	h.facing = Vector2.LEFT
	await press_x()
	await frames(30)
	await snap("h3b_crate")
	for p in arena.pots:
		arena.break_pot(p)
	arena.stones[1].position = arena.level.plate
	await walk(here(7.0, 4.5))
	await frames(20)
	await snap("h3c_gate_open")
	h = await in_room(46, 4.5, 9.0)
	arena.title_t = 0.0
	await frames(50)
	await snap("h4a_bridge_west")
	h = await in_room(46, 14.6, 9.0)
	arena.title_t = 0.0
	await frames(50)
	await snap("h4b_bridge_middle")
	await run_jump(here(22.5, 8.8))
	await until(func(): return arena.slimes.any(func(s): return s.state == "tell"), 3.0)
	await frames(15)
	await snap("h4c_bats_squeak")
	await until(func(): return arena.slimes.any(func(s): return s.state == "swoop"), 3.0)
	await frames(8)
	await snap("h4d_bats_swoop")
	h = await in_room(47, 9.5, 7.2)
	arena.title_t = 0.0
	await until(func(): return arena.slimes.any(func(s): return s.state == "tell"), 5.0)
	await frames(30)
	await snap("h5a_bunkhouse")
	await until(func(): return not arena.embers.is_empty(), 5.0)
	await frames(8)
	await snap("h5b_stone")
	beat_everyone()
	await frames(20)
	await snap("h5c_key")
	h = await in_room(48, 9.5, 4.5)
	arena.title_t = 0.0
	await frames(30)
	await snap("h6_nook")
	h = await in_room(49, 13.5, 10.0)
	arena.title_t = 0.0
	await frames(30)
	await snap("h7a_vault")
	h.safe_t = 0.0
	for s in arena.slimes:
		if s is Clubber:
			s.position = here(15.5, 9.5)
	await until(func(): return arena.slimes.any(func(s): return s is Clubber and s.state == "raise"), 9.0)
	await frames(40)
	await snap("h7b_club_up")
	await until(func(): return arena.slimes.any(func(s): return s is Clubber and s.state == "rest"), 9.0)
	await snap("h7c_club_down")
	for x in arena.heroes:
		x.hp = 6
	hero().safe_t = 99.0
	beat_everyone()
	await until(func(): return not arena.slimes.is_empty(), 3.0)
	beat_everyone()
	await frames(6)
	await snap("h7d_wall_opens")
	await walk(here(13.5, 9.0))
	await frames(60)
	await snap("h7e_secret_way")
	await walk(here(13.5, 3.5))
	await frames(30)
	await snap("h7f_secret_way_near")
	for who in ["dani", "angela"]:
		h = await on("ICE2", 12.5, 4.5, Vector2.DOWN)
		arena.lead_with(who)
		arena.title_t = 0.0
		await frames(40)
		await snap("j1_ice_stand_" + who)
		Input.action_press("move_up")
		await frames(16)
		await snap("j2_ice_walk_" + who)
		let_go()
	h = await on("FIRE4", 8, 4.5)
	arena.title_t = 0.0
	bombs_ready()
	await tap("use_tool")
	await until(func(): return arena.tool_display.bomb_left <= 0.0, 4.0)
	await frames(6)
	await snap("j3_bomb")
	h = await in_room(50)
	arena.title_t = 0.0
	await frames(40)
	await snap("h8a_passage")
	await walk(here(5.5, 5.5))
	await frames(10)
	await snap("h8b_passage_turn")
	h = await in_room(51)
	arena.title_t = 0.0
	await frames(40)
	await snap("h9a_hoard")
	await walk(here(10.0, 8.0))
	await frames(10)
	await snap("h9b_giant_heap")
	await walk(here(10.0, 6.3))
	await frames(60)
	await snap("h9c_crystal_taken")
	h = await in_room(44, 10.5, 3.5)
	arena.title_t = 0.0
	beat_everyone()
	arena.level.win_room("HIDE2")
	arena.level.has_key = true
	await frames(60)
	await snap("h2e_with_key")
	await walk(here(10.5, 1.5))
	await walk(here(11.5, 2.6))
	await frames(10)
	await snap("h2f_vault_open")
	h = await in_room(45, 15.6, 6.5)
	arena.title_t = 0.0
	beat_everyone()
	h.facing = Vector2.LEFT
	await frames(60)
	await tap("attack")
	await frames(14)
	await snap("h3d_plate")
	arena.panel.page = 18
	arena.panel.open()
	await frames(5)
	await snap("h8_sliders")
