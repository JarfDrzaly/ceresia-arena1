extends "res://scripts/windom_checks.gd"
## Plays the Nature Dungeon through the real input actions and checks the results.
## Run with:  godot --headless --fixed-fps 60 --path . -- --nature-selftest
## Add --part=route to run one part. With --nature-shots instead (and without --headless), it
## saves pictures to user://shots.

const Pebble = preload("res://scripts/pebble_golem.gd")
const NBeetle = preload("res://scripts/nature_beetle.gd")
const Golem = preload("res://scripts/stone_golem.gd")


func _ready() -> void:
	F.other_defaults = {"start_at": 87.0}   # as before the Dark Dungeon was here
	await frames(5)
	if shots:
		await _take_shots()
		get_tree().quit()
		return
	var parts := {"map": _nature_map, "starts": _nature_starts, "fall": _fall_checks, "maze": _maze_route, "shrine": _shrine_route, "back": _back_route, "lifts": _lifts_route,
		"steps": _steps_route, "end": _end_route, "sight": _sight_checks, "stones": _stone_checks, "pebbles": _pebble_checks, "beetles": _beetle_checks, "golems": _golem_checks,
		"star": _star_checks, "colossus": _colossus_dani, "colossusangela": _colossus_angela, "kaspienparts": _kaspien_parts, "kaspien": _kaspien_dani, "kaspienangela": _kaspien_angela, "lose": _nature_lose, "soak": _soak}
	var wanted := parts.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			wanted = Array(a.trim_prefix("--part=").split(","))
	for key in wanted:
		unhurt = false
		await parts[key].call()
		let_go()
	print("Nature Dungeon checks: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


# --- Helpers ---

## Finds the way over floor that is always there, and walks it.
func go(x: float, y: float) -> bool:
	var l: Node2D = arena.level
	var goal: Vector2i = Vector2i(int(x), int(y)) + arena.screen.cells.position
	var start: Vector2i = l.cell_of(hero().position)
	var from := {start: start}
	var line := [start]
	while not line.is_empty() and not from.has(goal):
		var c: Vector2i = line.pop_front()
		for side in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + side
			if from.has(n) or not arena.screen.cells.has_point(n) or not walkable(n):
				continue
			from[n] = c
			line.append(n)
	if not from.has(goal):
		return false
	var way := [here(x, y)]
	var c: Vector2i = goal
	while c != start:
		c = from[c]
		if c != start:
			way.push_front(l.middle(c))
	for p in way:
		if not await walk(p):
			return false
	return true


func walkable(cell: Vector2i) -> bool:
	var l: Node2D = arena.level
	var c: String = l.look_at_cell(cell)
	if (l.BEAT_A + l.BEAT_B + l.STAR_FLOOR).contains(c):
		return true
	return l.tile_at(cell) in [".", l.UP_LEDGE] and l.tall(hero().position) == l.tall(l.middle(cell)) and not (l.HOLE_BACK + l.LIFT_N).contains(c)


## What a scene says, all of it, until the world goes on.
func watch(seconds := 30.0) -> String:
	var out := ""
	var asleep := 0
	for i in int(seconds * 60.0):
		if arena.dialogue.active:
			out += arena.dialogue.full_text() + " / "
			await tap("advance")
			await tap("advance")
			await frames(3)
			continue
		if arena.scene.is_empty() and arena.fade_t <= 0.0 and not arena.challenges.holds():
			asleep += 1
			if asleep > 10:
				return out
		else:
			asleep = 0
		await frames(1)
	return out


func cast_star() -> void:
	arena.lead_with("dani")
	var h := hero()
	h.spell_i = 2
	h.mp = h.max_mp
	await until(func(): return h.action == "" and h.z <= 0.0, 2.0)
	await tap("spell")
	await frames(6)


# --- Maps and starts ---

func _nature_map() -> void:
	F.reset_all()
	arena.reset()
	var l: Node2D = arena.level
	check("The rooms load with no problems", l.problems.is_empty(), l.problems)
	check("Two amulets, two fountains, the lift, the seal", l.maze_amulets.size() == 2 and l.springs.has("NATURE2") and l.springs.has("NATURE4") and l.lift_n != Vector2.ZERO and l.seal_cells.size() == 3)
	l.skip_to_nature(5)
	for way in "㊀㊁㊂㊃㊄㊅":
		check("Way %s leads somewhere" % way, l.links.has(way))
		for from in l.links.get(way, []):
			var spot: Array = l.arrival(way, from)
			check("  and arrives where they can be in room %s" % l.screen_at(spot[0]).id, not l.solid(spot[0]) and not l.is_pit(spot[0]) and l.screen_at(spot[0]) != l.screen_at(from), l.at(spot[0]))
	for page in [33, 34, 35, 36]:
		arena.panel.page = page
		check("Tuning page %d fits" % page, arena.panel.rows().size() <= 12, arena.panel.rows().size())
	arena.reset()


func _nature_starts() -> void:
	F.reset_all()
	arena.reset()
	await frames(3)
	check("The game starts at the Moss Gate", arena.screen.id == "NATURE1")
	var rooms := [1, 2, 4, 2, 3, 5, 6, 9, 8, 8]
	for i in rooms.size():
		await in_room(87 + i)
		check("Start at %d is room %d" % [87 + i, rooms[i]], arena.screen.id == "NATURE%d" % rooms[i] and not arena.level.solid(hero().position) and not arena.level.is_pit(hero().position), [arena.screen.id, where(), arena.level.at(hero().position)])
		check("  with its song and the Springheels", arena.song == (14 if 87 + i in [89, 95, 96] else 13) and arena.tool_display.selected.x == 2, [arena.song, arena.tool_display.selected])
		await frames(60)
		check("  and it runs", arena.screen.id == "NATURE%d" % rooms[i])


# --- The way through ---

func _fall_checks() -> void:
	var h := await in_room(87)
	await walk(here(10.5, 9.5))
	check("Nothing here but ground", not arena.level.ground_open)
	Input.action_press("move_up")
	await until(func(): return not arena.scene.is_empty(), 3.0)
	let_go()
	check("They stop in the middle", not arena.scene.is_empty(), where())
	await until(func(): return arena.dialogue.active, 3.0)
	check("  and ask where it is", arena.dialogue.full_text().contains("map"), arena.dialogue.full_text())
	var said := await watch(20.0)
	check("  the ground gives way", said.contains("standing on it") and arena.level.ground_open, said)
	await until(func(): return arena.screen.id == "NATURE2" and hero().z <= 0.0, 4.0)
	said += await watch(6.0)
	h = hero()
	check("  and they land in the middle of the maze, unhurt", arena.screen.id == "NATURE2" and h.hp == h.max_hp and where().distance_to(Vector2(21.5, 14.6)) < 1.0, [arena.screen.id, where(), h.hp])
	check("  with a word about it", said.contains("found it"), said)
	await frames(40)
	await walk(here(22.5, 14.5))
	await walk(here(22.5, 13.5))
	await until(func(): return arena.screen.id == "NATURE1" and arena.fade_t <= 0.0, 4.0)
	check("The lift goes back up", arena.screen.id == "NATURE1", where())
	await frames(20)
	await walk(here(7.0, 6.5))
	Input.action_press("move_right")
	await until(func(): return arena.screen.id == "NATURE2", 5.0)
	let_go()
	await until(func(): return arena.fade_t <= 0.0 and hero().z <= 0.0, 3.0)
	await frames(30)
	check("The hole is open now, and nobody talks again", arena.screen.id == "NATURE2" and not arena.dialogue.active and hero().hp == hero().max_hp, [arena.screen.id, where(), hero().hp])


func _maze_route() -> void:
	await in_room(88)
	quiet()
	var l: Node2D = arena.level
	await until(func(): return hero().z <= 0.0, 3.0)
	await frames(10)
	check("From the middle to the upper left", await go(3.5, 2.5), where())
	await walk(l.maze_amulets["heart"])
	await frames(40)
	check("  the Heart Amulet", arena.gift == "heart", [arena.gift, where()])
	arena.give_amulet("dani")
	await frames(60)
	check("  is Dani's, and the other one is still there", l.amulets_taken.has("NATURE2heart") and not l.amulets_taken.has("NATURE2"), l.amulets_taken)
	check("  and to the lower right", await go(41.5, 25.5), where())
	await walk(l.maze_amulets["magic"])
	await frames(40)
	check("  the Magic Amulet", arena.gift == "magic", [arena.gift, where()])
	arena.give_amulet("angela")
	await frames(60)
	check("Neither comes back", arena.gift == "" and l.amulets_taken.has("NATURE2magic"), arena.gift)
	check("The seal is shut", l.solid(l.middle(l.seal_cells[1])))
	check("  and to the upper right", await go(42.5, 1.5), where())
	await door(42.5, 0.3, "NATURE4")


func _shrine_route() -> void:
	await in_room(89)
	var l: Node2D = arena.level
	check("The door shuts behind them", l.way_shut("㊀", "NATURE4") and arena.colossus != null)
	check("  no fountain yet", not l.fountain_runs("NATURE4"))
	arena.colossus.hp = 1
	arena.colossus._enter("stuck", 5.0)
	arena.slime_beaten(arena.colossus)
	await frames(5)
	check("The Colossus falls, the door and the fountain open", l.colossus_beaten and not l.way_shut("㊀", "NATURE4") and l.fountain_runs("NATURE4") and arena.colossus == null)
	await walk(l.volcano_at + Vector2(0, 14))
	await until(func(): return arena.dialogue.active, 9.0)
	check("Star Volcano", l.volcano_taken and arena.dialogue.full_text().contains("Star Volcano"), arena.dialogue.full_text())
	await hear_out()
	await until(func(): return not arena.challenges.holds(), 4.0)
	check("  is in Dani's hands", hero().who == "dani" and hero().spell_i == 2 and arena.spell_open("dani", 2), hero().spell_i)
	await until(func(): return not arena.scene.is_empty(), 2.0)
	await until(func(): return l.shown.id == "NATURE2", 3.0)
	check("  and far below the seal burns", l.shown.id == "NATURE2" and not l.seal_open, l.shown.id)
	await watch(12.0)
	check("  it is open, and so is the hole back", l.seal_open and l.hole_open and l.shown.id == "NATURE4" and arena.world.visible, [l.seal_open, l.hole_open, l.shown.id])
	check("  the camera is back", arena.cam.get_screen_center_position().distance_to(hero().position) < 260.0)
	quiet()
	await walk(here(18.0, 3.5))
	await walk(here(20.5, 3.5))
	await until(func(): return arena.screen.id == "NATURE2" and arena.fade_t <= 0.0 and hero().z <= 0.0, 4.0)
	check("Down the hole, to the middle of the maze", arena.screen.id == "NATURE2" and hero().hp == hero().max_hp, [arena.screen.id, where(), hero().hp])


func _back_route() -> void:
	await in_room(90)
	quiet()
	var l: Node2D = arena.level
	await until(func(): return hero().z <= 0.0, 3.0)
	await frames(10)
	if arena.dialogue.active:
		await hear_out()
	check("To the open seal", await go(2.5, 26.5), where())
	if not await door(2.5, 28.7, "NATURE3"):
		return
	check("Golem Yard: the door east is shut", l.way_shut("㊂", "NATURE3") and arena.slimes.size() == 1 and arena.slimes[0] is Golem and not arena.slimes[0].red)
	quiet()
	await until(func(): return not arena.slimes.is_empty(), 4.0)
	check("  then a cobalt golem", arena.slimes.size() == 1 and arena.slimes[0].red)
	quiet()
	await frames(5)
	check("  and it opens", l.yard_won and not l.way_shut("㊂", "NATURE3"))
	check("  to the door", await go(21.5, 6.5), where())
	await door(23.7, 6.5, "NATURE5")


## Steps onto a stone in the floor while it is down, and rides it up.
func ride_up(kind: String, x: float, y: float) -> void:
	var l: Node2D = arena.level
	await until(func(): return l.stays(kind) <= 0.0 and l.since_up(kind) < F.n("stone_up") + 1.0, 9.0)
	await walk(here(x, y))
	await until(func(): return l.stays(kind) > 0.0, 5.0)
	await frames(12)


func _lifts_route() -> void:
	await in_room(92)
	quiet()
	var l: Node2D = arena.level
	check("They start down on the floor... ", not l.is_pit(hero().position), [where(), l.at(hero().position), arena.high])
	await walk(here(2.5, 7.5))
	await go(5.0, 10.9)
	check("  a ledge is a wall from below", await _walled(here(9.5, 5.5)), where())
	await go(5.0, 10.9)
	await ride_up("A", 7.0, 11.0)
	check("The stone lifts them", arena.high and l.tall(hero().position), [where(), arena.high])
	await walk(here(9.0, 10.9))
	check("  onto the ledge", l.at(hero().position) == l.UP_LEDGE and arena.high, where())
	await walk(here(9.5, 9.5))
	await until(func(): return l.since_up("A") < 0.3, 9.0)
	await walk(here(12.5, 9.5))
	await until(func(): return l.since_up("B") < 0.3, 9.0)
	await walk(here(15.5, 9.5))
	await walk(here(18.5, 9.5))
	check("Over the first hole", l.at(hero().position) == l.UP_LEDGE and where().x > 17.0, where())
	await walk(here(18.5, 5.5))
	await until(func(): return l.since_up("A") < 0.3, 9.0)
	await walk(here(21.5, 5.5))
	await until(func(): return l.since_up("B") < 0.3, 9.0)
	await walk(here(24.5, 5.5))
	await walk(here(27.5, 5.5))
	check("  and the second, never hurt", l.at(hero().position) == l.UP_LEDGE and where().x > 26.0 and hero().hp == hero().max_hp, [where(), hero().hp])
	check("  the door is shut", l.way_shut("㊃", "NATURE5"))
	await go(32.5, 7.5)
	await frames(5)
	check("The switch opens it", l.switch_on and not l.way_shut("㊃", "NATURE5"), where())
	await frames(300)
	check("  and holds the stones over the holes", l.risers.filter(func(b): return b.room == "NATURE5" and b.over).all(func(b): return b.up))
	if not await door(34.7, 7.5, "NATURE6"):
		return
	check("Sleeping Court: four of them", arena.slimes.size() == 4)
	quiet()
	check("  to the star stone", await go(11.9, 6.4), where())
	await walk(here(12.0, 5.0))
	await cast_star()
	await frames(50)
	check("Star Volcano lifts it, and them", arena.high and l.star_up > 0.0, [where(), arena.high, l.star_up])
	await walk(here(12.4, 2.5))
	check("  onto the ledge", l.at(hero().position) == l.UP_LEDGE, where())
	await door(12.5, 0.3, "NATURE9")


func _walled(p: Vector2) -> bool:
	var h := hero()
	steer_to(p, 2.0)
	for i in 60:
		steer_to(p, 2.0)
		await frames(1)
	stop()
	return not arena.level.tall(h.position) and h.position.distance_to(p) > 20.0


func _steps_route() -> void:
	await in_room(94)
	var l: Node2D = arena.level
	check("Star Steps: they arrive on the first island", where().x < 5.0, where())
	await go(3.5, 6.5)
	check("  no stones yet", l.is_pit(here(6.5, 6.5)))
	await cast_star()
	await frames(40)
	var t0: float = l.star_up
	for leg in _legs(3.5, 6.5, 14.5):
		await walk(leg)
	check("Over to the second island in one call", where().x > 13.0 and hero().hp == hero().max_hp, [where(), t0, l.star_up])
	var left: float = l.star_up
	print("   time left after the first: ", snappedf(left, 0.1))
	await until(func(): return l.star_up <= 0.0, 12.0)
	await go(16.5, where().y)
	await cast_star()
	await frames(40)
	for leg in _legs(16.5, where().y, 28.5):
		await walk(leg)
	check("  and to the third", where().x > 27.0 and hero().hp == hero().max_hp, [where(), l.star_up])
	print("   time left after the second: ", snappedf(l.star_up, 0.1))
	await go(30.5, 1.5)
	await door(30.5, 0.3, "NATURE8")
	await frames(10)
	check("Kaspien waits there", arena.kaspien != null and l.way_shut("㊅", "NATURE8"))


## Where to walk over the star stones, up to island x.
func _legs(x: float, y: float, to: float) -> Array:
	var l: Node2D = arena.level
	var goal := int(to)
	var off: Vector2i = arena.screen.cells.position
	var start := Vector2i(int(x), int(y)) + off
	var from := {start: start}
	var line := [start]
	var end := start
	while not line.is_empty():
		var c: Vector2i = line.pop_front()
		if c.x - off.x == goal:
			end = c
			break
		for side in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + side
			if not from.has(n) and l.tile_at(n) == ".":
				from[n] = c
				line.append(n)
	var out := []
	while end != start:
		out.push_front(l.middle(end))
		end = from[end]
	return out


func _end_route() -> void:
	await in_room(96)
	var l: Node2D = arena.level
	quiet_but(arena.kaspien)
	await frames(10)
	check("Kaspien is dazed", arena.kaspien.dazed() and not arena.dialogue.active, arena.kaspien.state)
	arena.kaspien.take_hit(4, Vector2.UP)
	await until(func(): return not arena.scene.is_empty(), 2.0)
	check("The last blow starts the scene", not arena.scene.is_empty())
	var said := await watch(30.0)
	check("  he gives up, warns Stolzar, and they know it", said.contains("he will hear") and said.contains("coming to stop you") and said.contains("Stolzar knows"), said)
	check("The crystal is there and he is not", l.nature_crystal_out and arena.kaspien == null and not l.way_shut("㊅", "NATURE8"))
	await frames(10)
	await go(14.0, 11.0)
	await walk(arena.crystal_spot())
	await frames(10)
	check("The Nature crystal ends the dungeon", l.nature_crystal_taken and arena.end_words[0].contains("Nature crystal"), [where(), arena.end_words])


func quiet_but(one: Node2D) -> void:
	for s in arena.slimes.duplicate():
		if s != one:
			arena.slimes.erase(s)
			s.queue_free()


# --- Part by part ---

func add_foe(kind: String, x: float, y: float, asleep := true) -> Node2D:
	var n: Node2D = arena._add_nature_foe(kind, here(x, y))
	n.ai_off = asleep
	return n


func strike_with(who: String, action := "attack") -> void:
	arena.lead_with(who)
	await until(func(): return hero().action == "" and hero().z <= 0.0 and hero().hurt_t <= 0.0, 2.0)
	hero().facing = hero().position.direction_to(arena.slimes[0].position)
	if action == "heavy":
		Input.action_press("attack")
		await frames(60)
		Input.action_release("attack")
	else:
		await tap(action)
	await frames(45)


func _sight_checks() -> void:
	var h := await in_room(88)
	quiet()
	await until(func(): return h.z <= 0.0, 3.0)
	await hear_out()
	await frames(30)
	var d: Node2D = arena.dark
	check("The middle of the maze shows, the corners don't", d.shows(here(19.5, 14.5)) and not d.shows(here(3.5, 2.5)) and not d.shows(here(42.5, 1.5)))
	var wrong := 0
	var l: Node2D = arena.level
	for spot in [Vector2(21.5, 14.6), Vector2(10.5, 10.5), Vector2(36.5, 12.0), Vector2(42.5, 24.5), Vector2(2.5, 6.5), Vector2(26.5, 26.5)]:
		h.position = here(spot.x, spot.y)
		await frames(20)
		for cell in d.seen:
			if not l._blocks_sight(cell) and not l.sees_cell(h.position, cell) and not [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN, Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)].any(func(s): return l.sees_cell(h.position, cell + s)):
				wrong += 1
		check("  from %s: %d cells clear, its own always" % [spot, d.seen.size()], d.shows(h.position) and d.seen.size() > 15)
	check("Nothing shows through a wall", wrong == 0, wrong)
	F.put("maze_dark", 0)
	await frames(5)
	check("The slider turns the dark off", not d.visible)
	F.put("maze_dark", 1)
	await in_room(91)
	await frames(5)
	check("No dark in the other rooms", not d.visible)


func _stone_checks() -> void:
	var h := await in_room(89, 12, 13)
	quiet()
	arena.colossus = null
	var l: Node2D = arena.level
	var b: RefCounted = l.riser_at(here(5.5, 5.5))
	check("Stones of two by two", b != null and b.cells.size() == 4, b.cells.size() if b else 0)
	var seen := {}
	var both := 0
	var none := 0
	for i in 480:
		await frames(1)
		var a: bool = l.stays("A") > 0.0
		var o: bool = l.stays("B") > 0.0
		both += int(a and o)
		none += int(not a and not o)
	check("One second of both, never none", absi(both - 120) < 6 and none == 0, [both, none])
	await until(func(): return l.stays("A") <= 0.0, 9.0)
	await until(func(): return l.since_up("A") < 0.2, 9.0)
	h.position = here(5.5, 8.4)
	await frames(2)
	steer_to(here(6, 5), 2.0)
	await frames(50)
	stop()
	check("A raised stone is a wall from the floor", not arena.high and not l.tall(h.position), where())
	await until(func(): return not b.up, 9.0)
	await walk(here(6, 6))
	await until(func(): return b.up, 9.0)
	await frames(15)
	check("It lifts whoever stands on it", arena.high and h.hp == h.max_hp)
	await walk(here(8.0, 6))
	check("  who can hop down anytime", not arena.high and not l.tall(h.position), where())
	await until(func(): return not b.up, 9.0)
	await walk(here(6, 6))
	await until(func(): return b.up, 9.0)
	await until(func(): return not b.up, 9.0)
	await frames(5)
	check("  and gets carried down unhurt", not arena.high and h.hp == h.max_hp)
	h = await in_room(92)
	quiet()
	h.position = here(12.5, 9.5)
	arena.high = true
	l.beat_t = 4.9
	await until(func(): return h.fall_t > 0.0, 3.0)
	await until(func(): return h.fall_t <= 0.0, 3.0)
	await frames(5)
	check("Sinking over a hole costs one heart slot and puts them back on solid ground", h.hp == h.max_hp - 1 and l.is_safe(h.position), [h.hp, where()])
	h = await in_room(92)
	quiet()
	h.position = here(9.5, 9.5)
	await frames(3)
	await walk(here(9.5, 6.5))
	await until(func(): return l.since_up("A") < 0.2, 9.0)
	await walk(here(12.5, 9.5))
	await frames(5)
	check("The partner comes along", arena.partner().position.distance_to(h.position) < 100.0, arena.partner().position)
	var bad := 0
	for i in 900:
		await frames(1)
		if arena.partner().fall_t > 0.0:
			bad += 1
	check("  and never falls", bad == 0 or arena.partner().hp == arena.partner().max_hp, bad)


func _pebble_checks() -> void:
	var h := await in_room(91, 12.5, 10)
	quiet()
	arena.yard_wave = 0
	var p: Node2D = add_foe("pebble", 12.5, 6.5, false)
	await frames(30)
	check("A Pebble Golem lies there as a rock", p.state == "sleep" and p.under())
	await walk(here(12.5, 8.8))
	check("  wakes as they come close", await until(func(): return p.state == "wake", 2.0), p.state)
	check("  warns, then punches for 2", await until(func(): return p.state == "raise", 6.0) and await until(func(): return h.hp < h.max_hp, 2.0) and h.hp == h.max_hp - 2, [p.state, h.hp])
	quiet()
	h = await in_room(91, 12.5, 11.5)
	quiet()
	arena.yard_wave = 0
	p = add_foe("cobalt pebble", 12.5, 7.0, false)
	p.wake()
	check("The cobalt one rolls", await until(func(): return p.state == "roll", 4.0), p.state)
	await until(func(): return h.hp < h.max_hp, 2.0)
	check("  for 4", h.hp == h.max_hp - 4, h.hp)
	var n := 0
	while is_instance_valid(p) and p.hp > 0 and n < 20:
		n += 1
		p.ai_off = true
		h.hp = h.max_hp
		h.position = p.position + Vector2(0, 24)
		await strike_with("dani")
	check("Dani's sword beats it in ten", n == 10, n)
	await in_room(93, 12, 11.5)
	await frames(10)
	check("Sleeping Court: all asleep", arena.slimes.all(func(s): return s.state == "sleep"))
	await walk(here(8.2, 10.5))
	await frames(5)
	check("  one wakes, all wake", arena.slimes.all(func(s): return s.state != "sleep"), arena.slimes.map(func(s): return s.state))
	var most := 0
	hero().safe_t = 99.0
	for i in 600:
		hero().safe_t = 9.0
		await frames(1)
		most = maxi(most, arena.slimes.filter(func(s): return s.busy()).size())
	check("  but only one attacks at a time", most == 1, most)


func _beetle_checks() -> void:
	for kind in ["red", "cobalt"]:
		var h := await in_room(91, 12.5, 10.5)
		quiet()
		arena.yard_wave = 0
		var b: Node2D = add_foe(kind + " beetle", 12.5, 6.5, false)
		check("The %s beetle charges" % kind, await until(func(): return b.state == "charge", 12.0), b.state)
		await until(func(): return h.hp < h.max_hp, 3.0)
		check("  for %d" % (3 if kind == "red" else 4), h.hp == h.max_hp - (3 if kind == "red" else 4), h.hp)
		if kind == "cobalt":
			h.safe_t = 9.0
			b.again = true
			await until(func(): return b.state != "charge", 3.0)
			check("  and turns around for another", b.state in ["tell", "stun"], b.state)
		h.safe_t = 99.0
		var states := {}
		for i in 1500:
			await frames(1)
			states[b.state] = true
		check("  it keeps going", states.has("charge") and states.has("tell"), states.keys())
	var h := await in_room(89, 12, 13)
	quiet()
	arena.colossus = null
	var b: Node2D = add_foe("red beetle", 2.5, 6.0, false)
	h.position = here(10, 6)
	var l: Node2D = arena.level
	await until(func(): return l.since_up("A") < 0.2 and l.stays("A") > 0.0, 9.0)
	b._enter("tell", 0.3)
	b.dir = Vector2.RIGHT
	await until(func(): return b.state in ["stun", "daze"], 4.0)
	check("A raised stone knocks a beetle out", b.state == "stun", [b.state, (b.position / 24.0) - Vector2(arena.screen.cells.position)])


func _golem_checks() -> void:
	var h := await in_room(91, 12.5, 8.0)
	quiet()
	arena.yard_wave = 0
	var g: Node2D = add_foe("golem", 12.5, 6.5)
	await strike_with("dani")
	check("The sword bounces off a Stone Golem", g.hp == 12 and not g.cracked, g.hp)
	await strike_with("angela")
	check("  the hammer cracks it", g.cracked and g.hp == 10, [g.cracked, g.hp])
	h = hero()
	h.position = g.position + Vector2(0, 34)
	await strike_with("dani")
	check("  and now the sword hurts it", g.hp == 9, g.hp)
	quiet()
	g = add_foe("cobalt golem", 12.5, 6.5)
	hero().position = here(12.5, 8.0)
	await strike_with("angela")
	check("The hammer doesn't crack the cobalt one", g.hp == 12 and not g.cracked, g.hp)
	hero().position = here(12.5, 8.0)
	await strike_with("angela", "heavy")
	check("  the slam does", g.cracked and g.hp == 8, [g.cracked, g.hp])
	h = hero()
	h.position = here(12.5, 9)
	h.safe_t = 0.0
	g.ai_off = false
	check("It lifts its fists and slams for 4", await until(func(): return g.state == "raise", 8.0) and await until(func(): return h.hp < h.max_hp, 2.0) and h.hp == h.max_hp - 4, [g.state, h.hp])
	await in_room(92)
	var up: Node2D = arena.slimes[0]
	hero().safe_t = 99.0
	arena.level.switch_on = true
	hero().position = here(24.5, 5.5)
	arena.high = true
	var off := 0
	for i in 900:
		hero().safe_t = 9.0
		await frames(1)
		off += int(not arena.level.tall(up.position) or arena.level.riser_at(up.position) != null)
	check("The golem in the Lifts never leaves its ledge", off == 0, off)


func _star_checks() -> void:
	var h := await in_room(94, 3, 6)
	var l: Node2D = arena.level
	h.mp = 3.0
	h.spell_i = 2
	await tap("spell")
	await frames(20)
	check("No Star Volcano with three slots of magic", l.star_up <= 0.0)
	await frames(60)
	check("The pots come back when Dani is short", not arena.pots.is_empty(), arena.pots.size())
	var pot: Node2D = arena.pots[0]
	h.position = pot.position + Vector2(0, 20) if not l.solid(pot.position + Vector2(0, 20)) else pot.position + Vector2(20, 0)
	h.facing = h.position.direction_to(pot.position)
	await tap("attack")
	await frames(40)
	check("  with magic in them", h.mp > 3.0 or arena.drops.any(func(d): return d.kind == "magic"), [h.mp, arena.drops.map(func(d): return d.kind)])
	await cast_star()
	await frames(10)
	check("The stones come up", l.star_up > 9.0 and not l.is_pit(here(6.5, 9.5)), [l.star_up, l.at(here(6.5, 9.5))])
	await until(func(): return l.star_up <= 0.0, 12.0)
	await frames(5)
	check("  and go down", l.is_pit(here(6.5, 9.5)))


# --- The Stone Colossus ---

func duel_log(b: Node2D, t: int, last: Dictionary) -> int:
	var lost := 0
	for x in arena.heroes:
		if last.get(x.who, x.hp) > x.hp:
			lost += last[x.who] - x.hp
			if OS.has_environment("TRACE"):
				print("L ", snappedf(t / 60.0, 0.1), " ", x.who, " -", last[x.who] - x.hp, " ", b.state, " ", snappedf(b.state_t, 0.01), " at ", where(), " z ", x.z)
		if x.hp <= 4:
			x.hp = x.max_hp
		last[x.who] = x.hp
	return lost


## Walks to p for one tick, but never into one of the bad places [where, how far].
func dodge_to(p: Vector2, bad: Array) -> void:
	var h := hero()
	for b in bad:
		if h.position.distance_to(b[0]) < b[1]:
			var off: Vector2 = h.position - b[0]
			if off.length() < 1.0:
				off = Vector2.RIGHT
			var mid: Vector2 = arena.level.screen_box(arena.screen).get_center()
			steer_to(h.position + off.normalized() * 40.0 + h.position.direction_to(mid) * 12.0, 3.0)
			return
	steer_to(p, 4.0)


func fight_colossus(who: String, limit: float, from_stone := false) -> Array:
	await in_room(89, -1, -1, who)
	var c: Node2D = arena.colossus
	var l: Node2D = arena.level
	var t := 0
	var lost := 0
	var last := {}
	var opens := 0
	var was := ""
	while arena.colossus and t < limit * 60.0:
		t += 1
		lost += duel_log(c, t, last)
		if c.state != was:
			was = c.state
			opens += int(was == "stuck")
			if OS.has_environment("TRACE"):
				print("C ", snappedf(t / 60.0, 0.1), " ", was, " hp ", c.hp, " me ", where(), " it ", (c.position / 24.0 - Vector2(arena.screen.cells.position)).snapped(Vector2(0.1, 0.1)), " high ", arena.high)
		var h := hero()
		if h.z > 0.0 or h.hurt_t > 0.0 or h.action != "":
			stop()
			await frames(1)
			continue
		var far: float = h.position.distance_to(c.position)
		if c.rings.any(func(r): return far - r[0] > 0.0 and far - r[0] < 24.0):
			stop()
			await tap("jump")
			t += 3
			continue
		if c.open():
			if h.position.distance_to(c.fist_at) > 26.0:
				steer_to(c.fist_at, 4.0)
			else:
				stop()
				h.facing = h.position.direction_to(c.fist_at)
				await tap("attack")
				t += 3
			await frames(1)
			continue
		var bad := []
		if c.state in ["raise", "down"]:
			bad.append([c.fist_at, 46.0])
		var away: Vector2 = c.position.direction_to(h.position)
		dodge_to(c.position + away * 92.0, bad)
		await frames(1)
	stop()
	return [arena.colossus == null and l.colossus_beaten, t / 60.0, lost, opens]


func _colossus_dani() -> void:
	var out := await fight_colossus("dani", 150.0)
	check("Dani beats the Stone Colossus", out[0], out)
	print("   Dani and the Colossus: %.0f s, %d slots lost, %d openings" % out.slice(1))
	var h := await in_room(89, 6, 6)
	var l: Node2D = arena.level
	arena.high = true
	var c: Node2D = arena.colossus
	c.ai_off = true
	l.beat_t = 0.0
	await until(func(): return arena.high, 2.0)
	c.position = here(8.4, 6.0)
	c.fist_at = here(8.4, 8.6)
	c.slams = 1
	c._slam(h)
	c.state_t = 9.0
	h.facing = Vector2.RIGHT
	h.position = here(6.6, 6.0)
	await frames(3)
	var before: int = c.hp
	await tap("attack")
	await frames(30)
	check("From a raised stone the star on its forehead takes double", c.hp == before - 2, [before, c.hp, arena.high, where()])
	c._drop_fist()
	c.state = "walk"
	await tap("attack")
	await frames(30)
	check("  but not while it is on its feet", c.hp == before - 2, c.hp)


func _colossus_angela() -> void:
	var out := await fight_colossus("angela", 150.0)
	check("Angela beats the Stone Colossus", out[0], out)
	print("   Angela and the Colossus: %.0f s, %d slots lost, %d openings" % out.slice(1))


# --- Kaspien ---

func _kaspien_parts() -> void:
	await in_room(95)
	await frames(10)
	check("Kaspien speaks first", arena.dialogue.active and arena.dialogue.full_text().contains("Children"), arena.dialogue.full_text())
	await hear_out()
	var k: Node2D = arena.kaspien
	var h := hero()
	check("The whole room shows", absf(arena.cam.zoom.x - 0.66) < 0.01)
	k.ai_off = true
	h.position = k.position + Vector2(0, 26)
	h.facing = Vector2.UP
	await tap("attack")
	await frames(30)
	check("Up there he turns everything away", k.hp == k.full, k.hp)
	h.position = here(14, 13)
	k.ai_off = false
	check("He hops onto a stone", await until(func(): return k.state == "stand", 6.0) and arena.level.tall(k.position), k.state)
	h.safe_t = 99.0
	check("  casts spikes", await until(func(): return k.state == "spikes", 4.0) and k.lanes_at.size() == 1)
	check("  then three skulls", await until(func(): return k.state == "skulls", 12.0))
	await until(func(): return k.skulls.size() == 3, 3.0)
	check("  that fly slowly", k.skulls.size() == 3, k.skulls.size())
	check("  then he digs", await until(func(): return k.state == "dig", 6.0) and k.under(), k.state)
	h.safe_t = 99.0
	h.position = k.position + Vector2(0, 20)
	h.facing = Vector2.UP
	await tap("attack")
	await frames(30)
	check("A sword doesn't reach him down there", k.hp == k.full, k.hp)
	await cast_star()
	await until(func(): return k.dazed(), 1.0)
	check("Star Volcano throws him out, for 5", k.dazed() and k.hp == k.full - 5, [k.state, k.hp])
	h = hero()
	h.position = k.position + Vector2(0, 22)
	h.facing = Vector2.UP
	await until(func(): return h.action == "", 2.0)
	var had: int = k.hp
	await tap("attack")
	await frames(20)
	check("  and now the sword hurts him", k.hp < had, k.hp)
	k.hp = 15
	k._enter("sink", 0.05)
	await until(func(): return k.state == "dig", 2.0)
	check("From half health on, two Pebble Golems help him", arena.slimes.filter(func(s): return s is Pebble).size() == 2)
	k._enter("stand", 0.05)
	k.casts = 0
	await until(func(): return k.state == "spikes", 2.0)
	check("  and there are two lanes of spikes", k.lanes_at.size() == 2, k.lanes_at.size())


func fight_kaspien(who: String, limit: float) -> Array:
	await in_room(95, -1, -1, who)
	await frames(10)
	await hear_out()
	var k: Node2D = arena.kaspien
	var l: Node2D = arena.level
	var t := 0
	var lost := 0
	var last := {}
	var was := ""
	var opens := 0
	while arena.kaspien and not k.gone and t < limit * 60.0:
		t += 1
		lost += duel_log(k, t, last)
		if k.state != was:
			was = k.state
			opens += int(was == "dazed")
			if OS.has_environment("TRACE"):
				print("K ", snappedf(t / 60.0, 0.1), " ", was, " hp ", k.hp, " me ", where(), " he ", (k.position / 24.0 - Vector2(arena.screen.cells.position)).snapped(Vector2(0.1, 0.1)), " mp ", arena.heroes[0].mp, " pots ", arena.pots.size(), " foes ", arena.slimes.size())
		var h := hero()
		if h.z > 0.0 or h.hurt_t > 0.0 or h.action != "":
			stop()
			await frames(1)
			continue
		var dani: Node2D = arena.heroes[0] if arena.heroes[0].who == "dani" else arena.heroes[1]
		var mid: Vector2 = l.screen_box(arena.screen).get_center()
		if k.dazed():
			if arena.lead().who != who:
				arena.lead_with(who)
			h = hero()
			if h.position.distance_to(k.position) > 26.0:
				steer_to(k.position, 4.0)
			else:
				stop()
				h.facing = h.position.direction_to(k.position)
				await tap("attack")
				t += 3
			await frames(1)
			continue
		if k.state in ["dig"] and dani.mp >= 4.0:
			stop()
			await cast_star()
			t += 8
			continue
		var bad := []
		if k.state in ["dig", "rumble"]:
			bad.append([k.position, 60.0])
		for s in k.skulls:
			bad.append([s[0] + s[1] * 14.0, 34.0])
		for s in arena.slimes:
			if s is Pebble and s.busy():
				bad.append([s.position, 44.0])
		if k.lanes_at.size() > 0:
			var out := Vector2.ZERO
			for lane_of in k.lanes_at:
				var dir: Vector2 = lane_of[0].direction_to(lane_of[1])
				var over: float = (h.position - lane_of[0]).cross(dir)
				if absf(over) < 48.0:
					var side := signf(over + 0.01)
					var step: Vector2 = dir.orthogonal() * side
					if l.solid(h.position + step * 60.0):
						step = -step
					out += step
			if out != Vector2.ZERO:
				steer_to(h.position + out * 40.0, 3.0)
				await frames(1)
				continue
		var goal := mid + Vector2(0, 60)
		var hit := false
		if dani.mp < 4.0:
			for d in arena.drops:
				if d.kind == "magic":
					goal = d.position
					if arena.lead().who != "dani":
						arena.lead_with("dani")
			if goal == mid + Vector2(0, 60) and not arena.pots.is_empty():
				var pots: Array = arena.pots.duplicate()
				pots.sort_custom(func(a, b): return a.position.distance_to(h.position) < b.position.distance_to(h.position))
				goal = pots[0].position
				hit = true
		else:
			for s in arena.slimes:
				if s is Pebble and not l.tall(s.position):
					goal = s.position
					hit = true
					break
		if hit and h.position.distance_to(goal) < 27.0 and not bad.any(func(b): return h.position.distance_to(b[0]) < b[1]):
			stop()
			h.facing = h.position.direction_to(goal)
			await tap("attack")
			t += 3
			continue
		dodge_to(goal, bad)
		await frames(1)
	stop()
	return [k == null or not is_instance_valid(k) or k.gone, t / 60.0, lost, opens]


func _kaspien_dani() -> void:
	var out := await fight_kaspien("dani", 240.0)
	check("Dani beats Kaspien", out[0], out)
	print("   Dani and Kaspien: %.0f s, %d slots lost, %d openings" % out.slice(1))


func _kaspien_angela() -> void:
	var out := await fight_kaspien("angela", 240.0)
	check("Angela beats Kaspien", out[0], out)
	print("   Angela and Kaspien: %.0f s, %d slots lost, %d openings" % out.slice(1))


func _nature_lose() -> void:
	for boss in [[89, "NATURE2", Vector2(42.5, 0.3), "NATURE4"], [95, "NATURE9", Vector2(30.5, 0.3), "NATURE8"]]:
		await in_room(boss[0])
		await frames(10)
		await hear_out()
		arena.heroes[1].hp = 0
		arena.heroes[1].down_t = 99.0
		hero().hp = 1
		hero().hurt(3, Vector2.ZERO)
		await until(func(): return arena.screen.id == boss[1], 6.0)
		check("Losing in %s puts them outside its door" % boss[3], arena.screen.id == boss[1] and arena.heroes.all(func(h): return h.hp == h.max_hp) and arena.colossus == null and arena.kaspien == null, [arena.screen.id, where()])
		await frames(60)
		await door(boss[2].x, boss[2].y, boss[3])
		await frames(10)
		check("  and the boss is back at full health, without the talk", not arena.dialogue.active and (arena.colossus if boss[0] == 89 else arena.kaspien) != null)


## Random buttons in every room, to see that nobody ends up inside a wall or stuck.
func _soak() -> void:
	seed(7)
	var acts := ["attack", "jump", "spell", "use_tool", "swap", "item_swap", "advance", "attack", "attack"].filter(func(a): return InputMap.has_action(a))
	for from in range(87, 97) if not OS.has_environment("SOAK") else [int(OS.get_environment("SOAK"))]:
		await in_room(from)
		var walled := 0
		var still_t := 0
		var worst := 0
		var was := Vector2.ZERO
		for i in 330:
			var h := hero()
			for m in ["move_left", "move_right", "move_up", "move_down"]:
				Input.action_release(m)
			steer_to(h.position + Vector2.from_angle(randf() * TAU) * 60.0, 14.0)
			if randf() < 0.75:
				await tap(acts.pick_random())
			await frames(8 + randi() % 14)
			h = hero()
			if h.hp <= 2:
				h.hp = h.max_hp
			h.mp = h.max_mp
			if arena.level.solid(h.position):
				walled += 1
			still_t = still_t + 1 if h.position.distance_to(was) < 1.0 and not arena.dialogue.active else 0
			worst = maxi(worst, still_t)
			if still_t == 41 and OS.has_environment("TRACE"):
				print("   stuck: scene ", arena.scene.size(), " say ", arena.dialogue.active, " panel ", arena.panel.active, " paused ", arena.paused, " fade ", arena.fade_t, " holds ", arena.challenges.holds(), " act ", h.action, " hp ", arena.heroes.map(func(x): return [x.hp, x.down_t, x.fall_t, x.hurt_t]), " at ", where(), " gift ", arena.gift, " falling ", arena.falling, " landing ", arena.landing, " z ", h.z)
			was = h.position
		let_go()
		check("Random play from %d: never in a wall, never stuck" % from, walled == 0 and worst < 40, [walled, worst, arena.screen.id, where()])


# --- Pictures ---

func _take_shots() -> void:
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps; snap() turns it on
	var groups := {"rooms": _shoot_nature, "fall": _shoot_fall, "seal": _shoot_seal, "bosses": _shoot_bosses, "end": _shoot_end, "foes": _shoot_foes_n}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			await groups[a.trim_prefix("--only=")].call()


func _shoot_nature() -> void:
	for spot in [[88, "room2-middle", 21.5, 14.6], [88, "room2-upper-left", 5.5, 9.5], [88, "room2-stones", 14.5, 12.0], [90, "room2-seal", 6.0, 26.5], [89, "room4", 12, 12.5], [91, "room3", 12.5, 10], [92, "room5", 4.5, 9.5], [92, "room5-east", 26.5, 7.5], [93, "room6", 12, 10], [94, "room9", 3, 6], [95, "room8", 14, 12]]:
		await in_room(spot[0], spot[2], spot[3])
		for i in 40:
			hero().z = 0.0
			if arena.dialogue.active:
				await hear_out()
			await frames(1)
		still()
		await frames(50)
		await snap(spot[1])


func when(cond: Callable, label: String, seconds := 12.0) -> void:
	await until(cond, seconds)
	await snap(label)


func _shoot_fall() -> void:
	await in_room(87, 5.0, 9.5)
	await frames(40)
	await snap("room1")
	hero().position = here(10.5, 7.5)
	await when(func(): return arena.dialogue.active, "fall-1-where")
	await tap("advance")
	await tap("advance")
	await tap("advance")
	await tap("advance")
	await when(func(): return arena.dialogue.active and arena.level.ground_crack > 0.6, "fall-2-cracks")
	while arena.dialogue.active:
		await tap("advance")
	await until(func(): return arena.level.ground_open, 5.0)
	await frames(14)
	await snap("fall-3-falling")
	await when(func(): return arena.screen.id == "NATURE2" and hero().z < 60.0 and arena.fade_t < 0.1, "fall-4-landing")
	await when(func(): return arena.dialogue.active, "fall-5-landed")


func _shoot_seal() -> void:
	await in_room(89)
	arena.slime_beaten(arena.colossus)
	await frames(50)
	hero().position = arena.level.volcano_at + Vector2(0, 40)
	await frames(5)
	await snap("volcano-1-there")
	await walk(arena.level.volcano_at + Vector2(0, 14))
	await until(func(): return arena.dialogue.active, 9.0)
	await frames(60)
	await snap("volcano-2-get")
	await hear_out()
	await when(func(): return arena.level.seal_gone > 0.02, "seal-1")
	await when(func(): return arena.level.seal_gone > 0.55, "seal-2")
	await until(func(): return arena.scene.is_empty(), 6.0)
	await frames(20)
	await snap("seal-3-back")


func _shoot_bosses() -> void:
	await in_room(89, 12, 10.5)
	var c: Node2D = arena.colossus
	hero().safe_t = 0.0
	await when(func(): return c.state == "raise" and c.state_t < 0.4, "colossus-1-raise")
	hero().position += Vector2(60, 30)
	await until(func(): return c.state == "stuck", 3.0)
	await frames(16)
	await snap("colossus-2-stuck")
	hero().hp = hero().max_hp
	c._drop_fist()
	hero().position = c.position + Vector2(20, 90)
	c._enter("lift", 0.9)
	await frames(80)
	await snap("colossus-3-ring")
	await in_room(95)
	await when(func(): return arena.dialogue.active, "kaspien-1-meets")
	await hear_out()
	var k: Node2D = arena.kaspien
	hero().position = here(15, 12)
	await when(func(): return k.state == "spikes" and k.state_t < 0.5, "kaspien-2-warns")
	hero().position = here(3, 9)
	await until(func(): return k.run_t >= 0.0, 3.0)
	await frames(26)
	await snap("kaspien-3-spikes")
	await until(func(): return k.state == "after" and k.skulls.size() == 3, 12.0)
	await snap("kaspien-4-skulls")
	hero().safe_t = 9.0
	await until(func(): return k.state == "dig", 5.0)
	await frames(60)
	hero().safe_t = 0.0
	await snap("kaspien-5-digs")
	hero().position = here(8, 9)
	await cast_star()
	await until(func(): return k.dazed(), 1.0)
	await frames(12)
	await snap("kaspien-6-out")
	k.hp = 15
	k._enter("sink", 0.05)
	await frames(60)
	k._enter("stand", 0.05)
	k.casts = 0
	hero().safe_t = 5.0
	await when(func(): return k.state == "spikes" and k.state_t < 0.5, "kaspien-7-second-half")


func _shoot_end() -> void:
	await in_room(96)
	await frames(10)
	arena.kaspien.take_hit(4, Vector2.UP)
	await when(func(): return arena.dialogue.active, "end-1-beaten")
	await hear_out()
	await when(func(): return arena.kaspien.sunk > 0.5, "end-2-sinks")
	await until(func(): return arena.dialogue.active, 6.0)
	await frames(30)
	await snap("end-3-warns")
	for i in 6:
		if arena.dialogue.speaker() == "Stolzar":
			break
		await tap("advance")
		await frames(20)
	await frames(60)
	await snap("end-3-stolzar")
	await hear_out()
	await when(func(): return arena.dialogue.active, "end-4-gone")
	await hear_out()
	await frames(50)
	await snap("end-5-crystal")
	await walk(arena.crystal_spot())
	await frames(60)
	await snap("end-6-got-it")


func _shoot_foes_n() -> void:
	await in_room(91, 12.5, 11)
	quiet()
	arena.yard_wave = 0
	var list := [["pebble", 8.5], ["cobalt pebble", 10.5], ["golem", 13], ["cobalt golem", 15.5], ["red beetle", 6.0], ["cobalt beetle", 18]]
	for x in list:
		var n: Node2D = add_foe(x[0], x[1], 6.5)
		if n is Pebble:
			n._enter("walk", 1.0)
	await frames(5)
	await snap("foes-1")
	for n in arena.slimes:
		if n is Pebble or n is Golem:
			n._enter("raise", 0.4)
			n.look_dir = Vector2.DOWN
		if n is Golem and not n.red:
			n.cracked = true
	await frames(5)
	await snap("foes-2")
	await in_room(94, 3, 6)
	await cast_star()
	await frames(40)
	await snap("room9-stones-up")
	await in_room(93, 12.0, 5.0)
	await cast_star()
	await frames(60)
	await snap("room6-star-stone")
	await in_room(92, 18.5, 5.5)
	still()
	await frames(60)
	await snap("room5-middle")
