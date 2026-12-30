extends "res://scripts/roads_checks.gd"
## Plays the Ice Dungeon through the real input actions and checks the results.
## Run with:  godot --headless --fixed-fps 60 --path . -- --ice-selftest
## Add --part=blocks to run one part. With --ice-shots instead (and without --headless), it
## saves pictures to user://shots. The roads keep their own checks: --roads-selftest.

func _ready() -> void:
	F.other_defaults = {"start_at": 15.0}   # as before the Earth Dungeon was here
	await frames(5)
	if shots:
		await _take_shots()
		get_tree().quit()
		return
	var parts := {"rooms": _rooms, "enter": _enter, "cold": _cold, "boss": _boss_door, "slip": _slip, "falls": _slip_falls, "blocks": _blocks,
		"reset": _block_resets, "hopper": _hopper, "shell": _shell, "arrows": _arrows, "short": _shortcuts, "icestart": _ice_start, "steps": _quick_steps,
		"cistern": _cistern, "amulet": _amulet_lane, "gaps": _cistern_gaps, "rink": _rink, "fires": _fires, "cache": _cache, "doors": _later_doors, "nunes": _nunes, "attacks": _nunes_attacks, "lose": _nunes_lose, "win": _nunes_win,
		"thaw": _thaw_hall, "wade": _thaw_wade, "lock": _frost_lock, "magic": _magic_pots, "floes": _drift, "great": _great, "greatlose": _great_lose, "greatwin": _great_win, "shadows": _shadows, "edges": _edges}
	var wanted := parts.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			wanted = Array(a.trim_prefix("--part=").split(","))
	for key in wanted:
		await parts[key].call()
		let_go()
	print("Ice Dungeon checks: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


func say() -> String:
	return arena.tool_display.status()


# --- The rooms ---

func _rooms() -> void:
	arena.reset()
	var l: Node2D = arena.level
	check("The rooms load with no problems", l.problems.is_empty() and l.screens.size() == 115, l.problems)
	check("Blocks, plates, enemies, braziers, amulets", l.blocks.size() == 9 and l.foes.size() == 9 and l.plates["ICE7"].size() == 2 and l.braziers.size() == 4 and l.amulets.size() == 2, [l.blocks.size(), l.foes.size()])
	for way in ["7", "9", "j", "k", "m", "d", "g", "s", "V", "z", "⑭", "⑮", "⑯", "⑰"]:
		check("Door %s leads somewhere" % way, l.links.has(way))
		for side in l.links.get(way, []):
			var spot: Array = l.arrival(way, side)
			check("  and arrives on dry floor", l.is_safe(spot[0]) and l.at(spot[0]) == "." and l.screen_at(spot[0]) != l.screen_at(side), l.at(spot[0]))
	check("The later doors are shut", l.solid(l.boss_door) and l.solid(l.crack) and l.solid(l.links["m"][0]) and l.solid(rink_door()) and l.links["s"].all(l.solid))
	check("The plate's door is shut on its own side only", l.links["k"].map(func(p): return l.solid(p)) == [true, false], l.links["k"].map(func(p): return l.solid(p)))


func _ice_start() -> void:
	for want in [[5, "C2"], [6, "ICE"], [7, "ICE2"], [8, "ICE3"], [9, "ICE4"], [10, "ICE5"], [11, "ICE6"], [12, "ICE7"], [13, "ICE"], [14, "ICE9"], [29, "ICE10"], [30, "ICE11"], [31, "ICE12"], [32, "ICE13"]]:
		F.reset_all()
		F.put("start_at", want[0])
		arena.reset()
		await frames(3)
		check("Start over at %d is %s" % want, arena.screen.id == want[1] and arena.level.is_safe(hero().position), arena.screen.id)
	F.reset_all()
	F.put("start_at", 5)
	arena.reset()
	check("It starts at the wall of ice, with both abilities", arena.screen.id == "C2" and arena.spell_open("dani", 1) and arena.spell_open("angela", 1))
	check("  but without Flame Arrows", not arena.spell_open("dani", 0) and arena.level.links.size() == 116, arena.level.links.keys())
	for page in [9, 10, 15]:
		arena.panel.page = page
		check("Tuning page %d fits" % page, arena.panel.rows().size() <= 12)


func _enter() -> void:
	F.reset_all()
	F.put("start_at", 5)
	arena.reset()
	await frames(3)
	await walk(here(21.5, 5.2))
	hero().facing = Vector2.UP
	await tap("spell")
	await frames(30)
	check("Inferno melts the wall of ice", arena.level.barriers.any(func(b): return b.open))
	await walk(here(21.5, 2.2))
	await until(func(): return arena.screen.id == "ICE", 3.0)
	await frames(40)
	check("The door leads to the Frozen Gate", arena.screen.id == "ICE" and arena.fade_t <= 0.0)
	check("The dungeon has its own song", arena.song == 6)
	await walk(here(4, 5.0))
	await walk(here(0.6, 4.5))
	await until(func(): return arena.screen.id == "ICE2", 3.0)
	check("West leads to the Slip Hall", arena.screen.id == "ICE2")
	await on("ICE", 10.5, 6.2)
	await walk(here(10.5, 7.6))
	await until(func(): return arena.screen.id == "C2", 3.0)
	await frames(40)
	check("Outside, the road's song goes on", arena.screen.id == "C2" and arena.song == 0)


func _cold() -> void:
	var h := await on("ICE", 5, 4.6)
	var hp: int = h.hp
	h.position = here(5, 2.8)
	arena.safe_spot = here(5, 4.5)
	await frames(38)
	check("A dip under 0.75 seconds is free", h.hp == hp)
	await frames(80)
	check("Then cold water takes a slot every 0.75 seconds", h.hp == hp - 2, h.hp)
	check("They wade, they don't swim or fall", not h.swimming and h.fall_t <= 0.0)
	await walk(here(5, 4.6))
	hp = h.hp
	await frames(120)
	check("On dry floor it stops", h.hp == hp)
	h = await on("ICE", 5, 2.8)
	h.hp = 1
	arena.safe_spot = here(5, 4.5)
	await until(func(): return hero() != h, 3.0)
	check("At no health the other hero takes over", hero() != h and h.down_t > 0.0)
	hero().hp = 1
	await until(func(): return arena.defeat_t > 0.0, 3.0)
	await until(func(): return arena.defeat_t <= 0.0, 4.0)
	await frames(3)
	check("With both down they start again on firm ground", arena.level.is_safe(hero().position) and hero().hp == hero().max_hp)


func _boss_door() -> void:
	F.reset_all()
	var h := await on("ICE", 10.5, 1.6, Vector2.UP)
	arena.learn("dani")
	arena.challenges.learned["pyra"] = true
	await tap("spell")
	await frames(20)
	check("Inferno fizzles on the great door", say().begins_with("Magic keeps") and arena.level.solid(arena.level.boss_door), say())
	await walk(here(10.5, 0.3))
	check("  and it stays shut", arena.screen.id == "ICE" and h.position.y > here(0, 1).y)


# --- Slip Hall ---

func _slip() -> void:
	for react in [0.0, 0.05, 0.1]:
		await on("ICE2", 28, 12.5)
		calm_crows()
		var wrong := await play_hall(react)
		check("The Slip Hall can be crossed, reacting in %.2f s" % react, wrong == "", wrong)


## Runs toward a spot, jumping (this many seconds late) at each edge on the way.
func dash(edges: Array, to: Vector2, react: float) -> bool:
	var h := hero()
	var way := (to - h.position).normalized()
	var i := 0
	for tick in 600:
		if h.fall_t > 0.0:
			break
		if h.position.distance_to(to) < 12.0 and h.z <= 0.0:
			stop()
			await until(func(): return h.vel.length() < 5.0 or h.fall_t > 0.0, 5.0)
			return h.fall_t <= 0.0
		steer_to(to, 3.0)
		if i < edges.size() and h.z <= 0.0 and (h.position - here(edges[i].x, edges[i].y)).dot(way) >= -10.0 + react * 138.0:
			i += 1
			Input.action_press("jump")
			await frames(2)
			Input.action_release("jump")
		else:
			await frames(1)
	stop()
	return false


## Like dash, then pushes against the glide to stop on the last piece of ice.
func dash_and_brake(edges: Array, x: float, y: float, react: float) -> void:
	var h := hero()
	var i := 0
	while i < edges.size() and h.fall_t <= 0.0:
		steer_to(here(x, y), 3.0)
		if h.z <= 0.0 and h.position.x >= here(edges[i], y).x - 10.0 + react * 138.0:
			i += 1
			Input.action_press("jump")
			await frames(2)
			Input.action_release("jump")
		else:
			await frames(1)
	await until(func(): return h.z <= 0.0, 2.0)
	await frames(int(react * 60.0))
	await glide(x, y)


func play_hall(react: float) -> String:
	await walk(here(26, 12.5))
	if not await dash([Vector2(24, 12.5), Vector2(15, 12.5)], here(3, 12.5), react):
		return "the two ice floors, at %s" % (hero().position / 24.0 - Vector2(arena.screen.cells.position))
	var ledge := await play([["walk", 3, 11.4], ["jump", 3, 8.5], ["walk", 3, 8.4], ["jump", 3, 5.4], ["walk", 3, 4.5]], react)
	if ledge != "":
		return ledge
	if hero().position.distance_to(here(3, 4.5)) > 8.0:
		return "the small ledge, at %s" % (hero().position / 24.0 - Vector2(arena.screen.cells.position))
	if not await dash([Vector2(14, 4.5)], here(18.6, 4.5), react):
		return "the last ice, at %s" % (hero().position / 24.0 - Vector2(arena.screen.cells.position))
	return ""


## The legs go faster on ice. The movement must not.
func _quick_steps() -> void:
	var gone := []
	var legs := []
	for rate in [1.0, 1.8]:
		var h := await on("ICE3", 11.5, 6.5)
		calm_crows()
		F.put("ice_steps", rate)
		var from := h.position
		var walked: float = h.walk_t
		Input.action_press("move_right")
		await frames(30)
		legs.append(h.walk_t - walked)
		gone.append(h.position.distance_to(from))
		let_go()
	check("Faster steps on ice", legs[1] > legs[0] * 1.7, legs)
	check("  with the same movement", absf(gone[0] - gone[1]) < 0.01 and gone[0] > 10.0, gone)


func _slip_falls() -> void:
	var h := await on("ICE2", 28, 12.5)
	calm_crows()
	await walk(here(24.4, 12.5))
	await leap(func(): return here(20, 12.5))
	check("They land on the ice", arena.level.at(h.position) == "=", arena.level.at(h.position))
	var hp: int = h.hp
	steer_to(here(20.5, 9), 2.0)
	await until(func(): return h.fall_t > 0.0, 4.0)
	let_go()
	await until(func(): return h.fall_t <= 0.0, 3.0)
	await frames(3)
	check("A fall costs one slot and goes back to dry floor", h.hp == hp - 1 and arena.level.at(h.position) == ".", arena.level.at(h.position))
	h = await on("ICE2", 20.5, 12.5)
	h.vel = Vector2(-120, 0)
	h.surface = "="
	await frames(20)
	check("On ice they keep gliding", h.vel.x < -60.0 or h.fall_t > 0.0, h.vel)


# --- Block Floor ---

## Goes to a spot on the ice and comes to rest there, braking against the glide.
func glide(x: float, y: float) -> void:
	var h := hero()
	var to := here(x, y)
	for i in 600:
		if h.position.distance_to(to) < 4.0 and h.vel.length() < 12.0:
			break
		if arena.level.at(h.position) == ".":
			steer_to(to, 2.5)
			await frames(1)
			continue
		var want := ((to - h.position) * 2.2).limit_length(110.0)
		for pair in [["move_left", h.vel.x - want.x > 6.0], ["move_right", want.x - h.vel.x > 6.0], ["move_up", h.vel.y - want.y > 6.0], ["move_down", want.y - h.vel.y > 6.0]]:
			if pair[1]:
				Input.action_press(pair[0])
			else:
				Input.action_release(pair[0])
		await frames(1)
	stop()


func push(from: Vector2, dir: String, seconds := 0.6) -> void:
	await glide(from.x, from.y)
	Input.action_press(dir)
	await frames(int(seconds * 60.0))
	Input.action_release(dir)
	await until(func(): return not arena.level.blocks.any(func(b): return b.moving), 3.0)
	await until(func(): return hero().vel.length() < 3.0, 4.0)


func spots() -> Array:
	return arena.level.blocks.filter(func(b): return arena.screen.cells.has_point(b.home)).map(func(b): return b.cell - arena.screen.cells.position)


func _blocks() -> void:
	var h := await on("ICE3", 10.5, 7.5, Vector2.UP)
	calm_crows()
	check("The blocks start in place", spots() == [Vector2i(3, 2), Vector2i(13, 2), Vector2i(8, 5)], spots())
	await glide(6.6, 7.2)
	await push(Vector2(7.2, 5.5), "move_right")
	check("Pushed east, it slides until the wall", spots()[2] == Vector2i(13, 5), spots())
	await push(Vector2(13.5, 6.8), "move_up")
	check("Pushed north, it stops under the other block", spots()[2] == Vector2i(13, 3), spots())
	check("The door is still shut", arena.level.solid(arena.level.links["k"][0]))
	for spot in [Vector2(12.4, 4.5), Vector2(12.2, 1.5), Vector2(14.6, 1.5)]:
		await glide(spot.x, spot.y)
	await push(Vector2(14.7, 3.5), "move_left")
	check("Pushed west, it stops on the plate", arena.level.plate_done and spots()[2] == Vector2i(9, 3), spots())
	check("  and the north door opens", not arena.level.solid(arena.level.links["k"][0]))
	await glide(11.5, 2.5)
	await glide(10.5, 1.5)
	await walk(here(10.5, 0.4))
	await until(func(): return arena.screen.id == "ICE4", 3.0)
	await frames(40)
	check("It leads to the Arrow Shrine", arena.screen.id == "ICE4")
	await walk(here(10.5, 8.6))
	await until(func(): return arena.screen.id == "ICE3", 3.0)
	await frames(40)
	check("Coming back, the puzzle stays done", arena.level.plate_done and spots()[2] == Vector2i(9, 3) and h != null)


func _block_resets() -> void:
	await on("ICE3", 10.5, 7.5, Vector2.UP)
	calm_crows()
	await glide(6.6, 7.2)
	await push(Vector2(7.2, 5.5), "move_right")
	check("One is moved", spots()[2] == Vector2i(13, 5))
	await glide(10.5, 7.5)
	await walk(here(10.5, 8.6))
	await until(func(): return arena.screen.id == "ICE2", 3.0)
	await frames(40)
	await walk(here(18.5, 0.6))
	await until(func(): return arena.screen.id == "ICE3", 3.0)
	await frames(40)
	check("Leaving puts the blocks back", spots() == [Vector2i(3, 2), Vector2i(13, 2), Vector2i(8, 5)], spots())
	# Shut in: the hero stands at the south door's cell with a block on each open side.
	var h := await on("ICE3", 5.5, 1.5)
	calm_crows()
	var l: Node2D = arena.level
	var corner: Vector2i = arena.screen.cells.position
	h.position = here(1.5, 1.5)
	for i in 2:
		l._put(l.blocks[i].cell, "=")
		l.blocks[i].cell = corner + [Vector2i(2, 1), Vector2i(1, 2)][i]
		l._put(l.blocks[i].cell, "#")
	check("The game sees when blocks shut them in", not l.can_leave(h.position))
	await frames(70)
	check("  and puts them back", spots() == [Vector2i(3, 2), Vector2i(13, 2), Vector2i(8, 5)] and l.can_leave(h.position), spots())
	h = await on("ICE3", 9.2, 5.5)
	calm_crows()
	Input.action_press("move_left")
	await frames(6)
	check("Brushing a block doesn't move it", not l.blocks[2].moving)
	let_go()
	# A hero in the way of a sliding block is moved, not buried.
	h = await on("ICE3", 11.5, 5.5)
	calm_crows()
	l.shove(l.blocks[2], Vector2i.RIGHT)
	await frames(60)
	check("A block that slides at a hero never buries them", l.push_out(h.position, 5.9).distance_to(h.position) < 0.5 and not l.solid(h.position), h.position / 24.0 - Vector2(corner))


# --- The enemies ---

func foe() -> Node2D:
	return arena.slimes[0]


func _hopper() -> void:
	var h := await on("ICE2", 31, 12.5)
	var f := foe()
	check("One Rime Hopper with 6 health", arena.slimes.size() == 1 and f.hp == 6 and f.HP == 6)
	var states := {}
	var hp: int = h.hp
	for i in 600:
		states[f.state] = true
		await frames(1)
		if h.hp < hp:
			break
	check("It rests, crouches, hops and slides", states.has_all(["rest", "tell", "lunge", "slide"]), states)
	check("Its touch costs one slot", h.hp == hp - 1, h.hp)
	var pit := 0
	for i in 900:
		h.safe_t = 1.0
		h.position = here(27.5 + 4.0 * sin(i / 90.0), 12.5)
		await frames(1)
		pit += int(arena.level.is_pit(f.position))
	check("It never leaves the floor", pit == 0, pit)
	f.ai_off = true
	h.position = f.position + Vector2(18, 0)
	h.facing = Vector2.LEFT
	for i in 12:
		if arena.slimes.is_empty():
			break
		h.position = arena.collide(f.position + Vector2(18, 0), 6.0)
		h.facing = Vector2.LEFT
		await tap("attack")
		await frames(20)
	check("Dani's sword beats it", arena.slimes.is_empty())


func _shell() -> void:
	var h := await on("ICE3", 11.5, 1.5)
	var f := foe()
	check("One Frost Shell with 10 health", arena.slimes.size() == 1 and f.hp == 10 and f.position.distance_to(here(5.5, 1.5)) < 1.0)
	await until(func(): return f.state == "tell", 5.0)
	f.take_hit(4, Vector2.ZERO)
	check("Shut, nothing hurts it", f.hp == 10)
	var hp: int = h.hp
	await until(func(): return f.state == "slide", 3.0)
	var y: float = f.position.y
	await until(func(): return f.state == "rest", 4.0)
	check("It slides in a straight line", absf(f.position.y - y) < 1.0, f.position.y - y)
	check("  for two slots", h.hp == hp - 2, h.hp)
	f.take_hit(4, Vector2.ZERO)
	check("Open, it can be hurt", f.hp == 6, f.hp)
	h = await on("ICE3", 7.5, 7.5)
	f = foe()
	var odd := 0
	var moved := false
	for i in 1500:
		h.safe_t = 1.0
		await frames(1)
		moved = moved or spots() != [Vector2i(3, 2), Vector2i(13, 2), Vector2i(8, 5)]
		odd += int(arena.level.solid(f.position))
	check("It doesn't move the blocks or enter walls", not moved and odd == 0, [moved, odd])


# --- Flame Arrows ---

func _arrows() -> void:
	F.reset_all()
	var h := await on("ICE4", 10.5, 7.4, Vector2.UP)
	arena.lead_with("angela")
	h = hero()
	check("Without them the brazier stays out", not arena.spell_open("dani", 0) and arena.level.solid(arena.level.links["m"][0]))
	arena.challenges.learned["pyra"] = true
	arena.lead_with("dani")
	arena.learn("dani")
	h = hero()
	h.position = here(17, 3.5)
	h.facing = Vector2.RIGHT
	await tap("spell")
	await frames(30)
	check("Inferno doesn't light it", not arena.level.brazier_lit and say().begins_with("Inferno dies"), say())
	arena.lead_with("angela")
	hero().position = here(9.5, 6.4)
	arena._rejoin()
	var c: Node = arena.challenges
	Input.action_press("move_up")
	await until(func(): return c.holds(), 3.0)
	Input.action_release("move_up")
	check("Walking up to them starts the picture", c.holds() and arena.level.arrows_taken)
	check("  with Dani in front", hero().who == "dani")
	await until(func(): return c.phase == "picture", 3.0)
	check("The picture shows and the jingle plays", c.picture.visible and c.picture.texture.get_width() == 1920 and arena.jingle.playing and not arena.player.playing)
	await until(func(): return arena.dialogue.active, 4.0)
	check("The text box says what was found", arena.dialogue.full_text().contains("Flame Arrows"), arena.dialogue.full_text())
	await read_on()
	await until(func(): return not c.holds(), 4.0)
	check("Then play goes on in the same room", not c.holds() and not c.picture.visible and arena.screen.id == "ICE4" and not c.finding)
	check("Dani has Flame Arrows ready", hero().spell_i == 0 and arena.spell_open("dani", 0) and arena.spell_open("dani", 1))
	await until(func(): return arena.jingle_t <= 0.0, 6.0)
	check("The dungeon's song comes back", arena.player.playing and arena.song == 6)
	h = hero()
	for spot in [Vector2(2, 1.6), Vector2(2, 7.5), Vector2(17, 7.4)]:
		for face in [Vector2.RIGHT, Vector2.UP]:
			arena.level.brazier_lit = false
			h.mp = 6.0
			h.position = here(spot.x, spot.y)
			arena._rejoin()
			h.facing = face
			await tap("spell")
			await until(func(): return arena.level.brazier_lit, 4.0)
			check("An arrow from %s lights the brazier" % spot, arena.level.brazier_lit)
	check("The east door opens", not arena.level.solid(arena.level.links["m"][0]))
	await walk(here(18.3, 4.5))
	await walk(here(19.4, 4.5))
	await until(func(): return arena.screen.id == "ICE5", 2.0)
	check("It leads to the Cold Cistern", arena.screen.id == "ICE5")


# --- Ways around ---

const NO_WAY := [
	# To the last floor from the first, and from the ice below it.
	["ICE2", 25.0, 12.0, 20.6, 5.6], ["ICE2", 20.6, 12.2, 20.6, 5.6], ["ICE2", 17.5, 12.2, 17.5, 5.6], ["ICE2", 15.6, 12.2, 17.2, 5.6],
	# To the upper ice from the lower, past the small ledge.
	["ICE2", 15.4, 12.2, 13.6, 5.6], ["ICE2", 11.6, 12.2, 11.6, 5.6], ["ICE2", 5.5, 12.2, 5.5, 5.6], ["ICE2", 3, 12.2, 3, 5.6],
	# Cold Cistern: from the low lane to the high one, and over its halfway island.
	["ICE5", 32.5, 9.3, 32.5, 3.6], ["ICE5", 21, 9.3, 21, 3.6], ["ICE5", 15.5, 9.3, 20.4, 3.6], ["ICE5", 9.5, 9.3, 9.5, 3.6],
	["ICE5", 21.6, 2.5, 31.5, 2.5], ["ICE5", 11.6, 2.5, 20.4, 2.5],
	# Over a whole floor.
	["ICE2", 25.0, 12.5, 11.6, 12.5], ["ICE2", 4.5, 8.5, 17.4, 5.5],
]


func _shortcuts() -> void:
	for s in NO_WAY:
		var made := 0
		for late in range(0, 16):
			var h := await on(s[0], s[1], s[2])
			calm_crows()
			var to := here(s[3], s[4])
			h.run_t = 2.0
			h.vel = (to - h.position).normalized() * 138.0
			steer_to(to, 2.0)
			for i in 80:
				if i == late:
					Input.action_press("jump")
				if i > late + 4 and h.z <= 0.0 or h.fall_t > 0.0:
					break
				await frames(1)
				steer_to(to, 2.0)
			let_go()
			await frames(8)
			made += int(h.fall_t <= 0.0 and total_falls() == 0 and h.position.distance_to(to) < 40.0)
		check("No jump from %s to %s" % [Vector2(s[1], s[2]), Vector2(s[3], s[4])], made == 0, made)


# --- Cold Cistern ---

func _cistern() -> void:
	for react in [0.0, 0.1]:
		var h := await on("ICE5", 1.5, 11.5, Vector2.RIGHT)
		calm_crows()
		var hp: int = h.hp
		await dash_and_brake([5.0, 10.0], 15.0, 11.5, react)
		await glide(15.4, 11.5)
		check("The low lane's ice can be crossed, reacting in %.2f s" % react, arena.level.at(h.position) == "=" and h.position.x > here(13, 0).x and h.hp == hp, h.position / 24.0 - Vector2(arena.screen.cells.position))
		var wrong := await play([["board", 1], ["ride", 1], ["jump", 31.5, 11.5]], react)
		check("  and the floe goes to the far bank", wrong == "" and h.hp == hp, [wrong, h.hp])
	var h := hero()
	await walk(here(35.5, 11.5))
	await walk(here(36.4, 11.5))
	await until(func(): return arena.screen.id == "ICE6", 3.0)
	check("East leads to the Ice Rink", arena.screen.id == "ICE6")
	h = await on("ICE5", 18, 9.5)
	var hp: int = h.hp
	arena.safe_spot = here(31, 11)
	await frames(150)
	check("The water around the floe is cold", h.hp == hp - 3, h.hp)
	h.position = arena.level.movers.filter(func(m): return arena.level.screen_at(m.home) == arena.screen)[1].at
	hp = h.hp
	await frames(150)
	check("On the floe it isn't, and the floe carries them", h.hp == hp and h.deck != null, h.hp)


func _amulet_lane() -> void:
	var h: Node2D
	for react in [0.0, 0.08]:
		h = await on("ICE5", 1.5, 2.5, Vector2.RIGHT)
		calm_crows()
		await dash_and_brake([5.0], 10.0, 2.5, react)
		await glide(11.4, 2.5)
		var wrong := await play([["board", 0], ["ride", 0], ["jump", 20.8, 2.5]], react)
		check("The high lane's floe can be reached and ridden, reacting in %.2f s" % react, wrong == "" and h.fall_t <= 0.0, wrong)
		await dash([Vector2(22, 2.5), Vector2(28, 2.5)], here(31.6, 2.5), react)
		check("  and the narrow ice crossed", arena.level.at(h.position) == "." and h.position.x > here(30.8, 0).x and total_falls() == 0, h.position / 24.0 - Vector2(arena.screen.cells.position))
	check("No bridge yet", arena.level.is_pit(here(32.5, 6.5)))
	var mp: int = arena.heroes[1].max_mp
	var was: int = arena.heroes[0].max_mp
	await walk(here(32.5, 2.5))
	await frames(2)
	check("The game asks who takes the Magic Amulet", arena.gift == "magic", arena.gift)
	var spot := h.position
	Input.action_press("move_left")
	await frames(40)
	Input.action_release("move_left")
	check("  and waits for the answer", arena.gift == "magic" and h.position == spot)
	await tap("spell")
	await frames(3)
	check("Angela gets one more slot of magic", arena.gift == "" and arena.heroes[1].max_mp == mp + 1 and arena.heroes[0].max_mp == was and hero().who == "angela")
	check("  with the jingle", arena.jingle.playing)
	await until(func(): return hero().found_t <= 0.0, 2.0)
	await frames(3)
	check("  and no spell or jump by accident", hero().z <= 0.0 and hero().action == "")
	await walk(here(32.5, 3.5))
	await walk(here(32.5, 10))
	check("A bridge leads to the east bank", hero().position.distance_to(here(32.5, 10)) < 8.0 and total_falls() == 0)


## Real players miss sometimes: a fall on the high lane comes back to its halfway island.
func _cistern_gaps() -> void:
	var h := await on("ICE5", 21, 2.5, Vector2.RIGHT)
	calm_crows()
	await frames(3)
	var hp: int = h.hp
	await walk(here(23.5, 2.5))
	await until(func(): return h.fall_t <= 0.0, 3.0)
	await frames(3)
	check("A fall comes back to the small island", h.hp == hp - 1 and absf(h.position.x - here(21, 0).x) < 26.0, h.position / 24.0 - Vector2(arena.screen.cells.position))


# --- Ice Rink ---

func rink_door() -> Vector2:
	return arena.level.links["g"].filter(func(p): return arena.level.screen_at(p).id == "ICE6")[0]


func _rink() -> void:
	var h := await on("ICE6", 10.5, 4.5)
	check("Two Frost Shells first", arena.slimes.size() == 2 and arena.slimes.all(func(s): return s.HP == 10))
	check("The south door is shut", arena.level.solid(rink_door()))
	for s in arena.slimes.duplicate():
		arena.slime_beaten(s)
	await frames(10)
	check("The door stays shut for now", not arena.level.rink_done)
	await until(func(): return not arena.slimes.is_empty(), 3.0)
	check("Then a Rime Hopper", arena.slimes.size() == 1 and arena.slimes[0].HP == 6)
	h.safe_t = 5.0
	arena.slime_beaten(arena.slimes[0])
	await frames(5)
	check("The south door opens", arena.level.rink_done and not arena.level.solid(rink_door()))
	await glide(10.5, 7.4)
	await walk(here(10.5, 8.5))
	await until(func(): return arena.screen.id == "ICE10", 3.0)
	await frames(40)
	check("It leads down to the Thaw Hall", arena.screen.id == "ICE10")
	calm_crows()
	await walk(here(2.5, 0.4))
	await until(func(): return arena.screen.id == "ICE6", 3.0)
	await frames(40)
	check("Coming back, the rink is quiet", arena.screen.id == "ICE6" and arena.slimes.is_empty())


# --- The later puzzles ---

## Walks around the blocks to the far side of one and pushes it.
func shove_block(cell: Vector2i, way: Vector2i, lands: Vector2i) -> bool:
	var corner: Vector2i = arena.screen.cells.position
	if arena.level.block_at(corner + cell) == null:
		return false
	for c in path_to(arena.level.cell_of(hero().position), corner + cell - way):
		await glide(c.x - corner.x + 0.5, c.y - corner.y + 0.5)
	var from := Vector2(cell - way) + Vector2(0.5, 0.5) + Vector2(way) * 0.15
	await push(from, {Vector2i.LEFT: "move_left", Vector2i.RIGHT: "move_right", Vector2i.UP: "move_up", Vector2i.DOWN: "move_down"}[way], 0.45)
	return arena.level.block_at(corner + lands) != null


## The turning points of the shortest walk.
func path_to(from: Vector2i, to: Vector2i) -> Array:
	var came := {from: from}
	var queue := [from]
	while not queue.is_empty() and not came.has(to):
		var c: Vector2i = queue.pop_front()
		for side in RoadsLevel.SIDES:
			var n: Vector2i = c + side
			if not came.has(n) and "=.".contains(arena.level.tile_at(n)) and arena.screen.cells.has_point(n):
				came[n] = c
				queue.append(n)
	if not came.has(to):
		return []
	var out := [to]
	while out[0] != from:
		out.push_front(came[out[0]])
	var turns := []
	for i in range(1, out.size()):
		if i == out.size() - 1 or out[i + 1] - out[i] != out[i] - out[i - 1]:
			turns.append(out[i])
	return turns


func solve_room(steps: Array) -> String:
	for i in steps.size():
		var s: Array = steps[i]
		if arena.level.solved.has(arena.screen.id):
			return "solved early, before push %d" % i
		if not await shove_block(s[0], s[1], s[2]):
			return "push %d %s: %s, from %s" % [i, s, spots(), hero().position / 24.0 - Vector2(arena.screen.cells.position)]
	return ""


const L := Vector2i.LEFT
const R := Vector2i.RIGHT
const U := Vector2i.UP
const D := Vector2i.DOWN
const FIRE_STEPS := [
	[Vector2i(5, 5), R, Vector2i(13, 5)], [Vector2i(13, 5), D, Vector2i(13, 6)], [Vector2i(13, 6), L, Vector2i(4, 6)],
	[Vector2i(7, 4), L, Vector2i(4, 4)], [Vector2i(4, 4), D, Vector2i(4, 5)], [Vector2i(4, 5), R, Vector2i(13, 5)], [Vector2i(13, 5), D, Vector2i(13, 6)], [Vector2i(13, 6), R, Vector2i(15, 6)],
]
const CACHE_STEPS := [
	[Vector2i(10, 4), L, Vector2i(9, 4)], [Vector2i(9, 4), D, Vector2i(9, 5)], [Vector2i(9, 5), L, Vector2i(7, 5)],
	[Vector2i(9, 6), L, Vector2i(4, 6)], [Vector2i(4, 6), U, Vector2i(4, 2)],
	[Vector2i(7, 5), D, Vector2i(7, 8)], [Vector2i(7, 8), R, Vector2i(11, 8)], [Vector2i(11, 8), U, Vector2i(11, 6)], [Vector2i(11, 6), L, Vector2i(4, 6)], [Vector2i(4, 6), U, Vector2i(4, 3)],
]


func _fires() -> void:
	var h := await on("ICE7", 10.5, 1.5, Vector2.DOWN)
	var l: Node2D = arena.level
	arena.level.arrows_taken = true
	hero().spell_i = 0
	hero().mp = 6.0
	check("Frozen braziers don't draw arrows", arena.arrow_targets().is_empty())
	var wrong := await solve_room(FIRE_STEPS)
	check("The two block puzzle can be solved in 8 pushes", wrong == "" and l.solved.has("ICE7"), wrong)
	check("The frost is gone, the doors still shut", l.thawed() and l.solid(l.boss_door) and arena.arrow_targets().size() == 4)
	l.light(0)
	l.light(1)
	await frames(60 * 10 + 5)
	check("They go out after ten seconds", l.burning.max() == 0.0 and not l.fires_done and say().begins_with("The braziers went out"), l.burning)
	h = hero()
	arena.lead_with("dani")
	h = hero()
	h.spell_i = 0
	h.mp = 6.0
	h.position = here(10.5, 3.5)
	arena._rejoin()
	var shot := 0
	while not l.fires_done and shot < 6:
		await tap("spell")
		shot += 1
		await frames(70)
	check("Dani lights all four in time", l.fires_done, [shot, l.burning])
	check("The great door and the west door open", not l.solid(l.boss_door) and not l.links["s"].any(l.solid))
	h.hp = 1
	h.mp = 0.0
	for c in path_to(l.cell_of(h.position), arena.screen.cells.position + Vector2i(18, 5)):
		await glide(c.x - arena.screen.cells.position.x + 0.5, c.y - arena.screen.cells.position.y + 0.5)
	await frames(5)
	check("The fountain fills health and magic", h.hp == h.max_hp and h.mp == h.max_mp, [h.hp, h.mp])
	for c in path_to(l.cell_of(h.position), arena.screen.cells.position + Vector2i(1, 5)):
		await glide(c.x - arena.screen.cells.position.x + 0.5, c.y - arena.screen.cells.position.y + 0.5)
	await walk(here(0.5, 5.5))
	await until(func(): return arena.screen.id == "ICE", 3.0)
	await frames(40)
	check("West is the way back to the Frozen Gate", arena.screen.id == "ICE")


func _cache() -> void:
	await on("ICE9", 10.5, 9.4, Vector2.UP)
	var l: Node2D = arena.level
	check("The gate is shut", l.solid(here(9.5, 1.5)))
	var wrong := await solve_room(CACHE_STEPS)
	check("The rock puzzle can be solved in 10 pushes", wrong == "" and l.solved.has("ICE9"), wrong)
	check("The gate opens", not l.solid(here(9.5, 1.5)))
	var corner: Vector2i = arena.screen.cells.position
	for c in path_to(l.cell_of(hero().position), corner + Vector2i(9, 2)):
		await glide(c.x - corner.x + 0.5, c.y - corner.y + 0.5)
	var hp: int = arena.heroes[0].max_hp
	await walk(here(9.5, 0.9))
	await frames(30)
	check("The Heart Amulet is there", arena.gift == "heart", hero().position / 24.0 - Vector2(corner))
	await tap("jump")
	await frames(3)
	check("Dani gets one more slot of health", arena.heroes[0].max_hp == hp + 1 and arena.gift == "")


func _later_doors() -> void:
	await on("ICE4", 10.5, 4.5, Vector2.UP)
	var l: Node2D = arena.level
	check("The crack stays shut without the slider", l.solid(l.crack))
	F.put("crack_open", 1)
	await frames(3)
	check("The slider opens it", not l.solid(l.crack))
	await walk(here(10.5, 0.4))
	await until(func(): return arena.screen.id == "ICE9", 3.0)
	await frames(40)
	check("  to the Icicle Cache", arena.screen.id == "ICE9" and l.is_safe(hero().position))
	# Moving a block and leaving puts it back, there and in room 7.
	for id in ["ICE7", "ICE9"]:
		await on(id, 10.5, 1.5 if id == "ICE7" else 9.4)
		var home := spots()
		l.shove(l.blocks.filter(func(b): return arena.screen.cells.has_point(b.home))[0], Vector2i.LEFT)
		await frames(60)
		check("A block moved in %s" % id, spots() != home)
		await walk(here(10.5, 0.4 if id == "ICE7" else 10.6))
		await until(func(): return arena.screen.id != id, 3.0)
		await frames(40)
		var to := here(10.5, 0.4)
		l.win_shadows()
		hero().position = to
		await until(func(): return arena.screen.id == id, 3.0)
		await frames(40)
		check("  and went back", spots() == home, spots())
	# From the boss start to the court.
	F.reset_all()
	F.put("start_at", 13)
	arena.reset()
	await frames(5)
	check("The great door is open when starting at the boss", not l.solid(l.boss_door))
	hero().position = here(10.5, 0.8)
	await walk(here(10.5, 0.3))
	await until(func(): return arena.screen.id == "ICE8", 3.0)
	await frames(40)
	check("  and the way out is shut during the fight", l.solid(here(13.5, 14.5)))
	check("It leads to Nunes", arena.screen.id == "ICE8" and arena.nunes != null and arena.slimes.size() == 1)


# --- Nunes ---

func court() -> Node2D:
	var h := await on("ICE8", 14, 12.5, Vector2.UP)
	arena.level.arrows_taken = true
	return h


func _nunes() -> void:
	var h := await court()
	var n: Node2D = arena.nunes
	check("Nunes has 40 health", n.hp == 40 and arena.slimes.size() == 1)
	n.take_hit(5, Vector2.ZERO)
	check("Nothing hurts Nunes while appearing", n.hp == 40)
	await until(func(): return n.state == "ring", 5.0)
	check("Two copies join", n.copies.size() == 2 and arena.slimes.size() == 3)
	check("Arrows only fly at the real one", arena.arrow_targets() == [n])
	var c: Node2D = n.copies[0]
	c.take_hit(1, Vector2.ZERO)
	check("A hit copy vanishes and leaves no spikes", n.copies.size() == 1 and arena.icicles.is_empty() and n.hp == 40)
	F.put("nunes_shards", 1)
	n.copies[0].take_hit(1, Vector2.ZERO)
	check("In hard mode it bursts into six", n.copies.is_empty() and arena.icicles.size() == 6 and n.hp == 40)
	F.put("nunes_shards", 0)
	h.safe_t = 5.0
	n.take_hit(1, Vector2.ZERO)
	check("A hit on Nunes ends the trick", n.state == "dizzy" and n.copies.is_empty() and n.hp == 39)
	n.take_hit(4, Vector2.ZERO)
	check("Dizzy, every hit counts", n.hp == 35)
	await until(func(): return n.state == "ring", 8.0)
	check("Then Nunes splits again", n.copies.size() == 2)
	n.take_hit(16, Vector2.ZERO)
	await until(func(): return n.state == "ring", 8.0)
	check("Four copies from half health", n.hp == 19 and n.copies.size() == 4, [n.hp, n.copies.size()])
	n._burst(n.copies[0])
	n.dasher = n.copies[0]
	n._enter("dash", 1.0)
	n._burst(n.copies[0])
	await frames(30)
	check("Bursting the one that slides is fine", n.state != "dash")
	# A real cast, with a copy in between.
	n.take_hit(1, Vector2.ZERO)
	await until(func(): return n.state == "ring", 8.0)
	arena.lead_with("dani")
	h = hero()
	h.mp = 6.0
	h.spell_i = 0
	var hp: int = n.hp
	h.hurt_t = 0.0
	await tap("spell")
	await until(func(): return n.hp < hp, 4.0)
	check("A Flame Arrow finds the real one", n.hp < hp and n.state == "dizzy", [n.hp, n.state])


func _nunes_attacks() -> void:
	var h := await court()
	var n: Node2D = arena.nunes
	h.max_hp = 12
	var seen := {}
	var lost := {}
	var out := 0
	var worst := 0
	for i in 3600:
		h.hp = 12
		h.safe_t = minf(h.safe_t, 0.3)
		var before: String = n.state
		await frames(1)
		seen[n.state] = true
		worst = maxi(worst, 12 - h.hp)
		if h.hp < 12:
			lost[before] = true
		for x in arena.slimes:
			out += int(arena.level.solid(x.position) or arena.level.screen_at(x.position) != arena.screen)
	check("They split, circle, throw and slide", seen.has_all(["split", "ring", "tell_throw", "tell_dash", "dash"]), seen)
	check("Standing still gets hurt, two slots at a time", not lost.is_empty() and worst == 2, [lost, worst])
	check("Nobody gets into a wall or out of the court", out == 0, out)
	check("Icicles don't pile up", arena.icicles.size() < 12, arena.icicles.size())
	# A jump goes over an icicle.
	h = await court()
	arena.nunes.ai_off = true
	h.hp = h.max_hp
	arena.throw_icicle(h.position + Vector2(60, 0), Vector2.LEFT)
	await frames(12)
	await tap("jump")
	await frames(45)
	check("A jump goes over an icicle", h.hp == h.max_hp and arena.icicles.size() <= 1, h.hp)


func _nunes_lose() -> void:
	F.reset_all()
	F.put("start_at", 13)
	arena.reset()
	await frames(3)
	hero().position = here(10.5, 0.4)
	await until(func(): return arena.screen.id == "ICE8", 3.0)
	await frames(40)
	arena.nunes.hp = 12
	for h in arena.heroes:
		h.hp = 1
	hero().safe_t = 0.0
	hero().hurt(2, Vector2.ZERO)
	await frames(3)
	if hero().hp <= 0 or arena.defeat_t <= 0.0:
		hero().safe_t = 0.0
		hero().hp = 1
		hero().hurt(2, Vector2.ZERO)
	await until(func(): return arena.defeat_t > 0.0, 3.0)
	await until(func(): return arena.defeat_t <= 0.0, 4.0)
	await frames(10)
	check("Losing goes back outside the great door", arena.screen.id == "ICE" and arena.level.is_safe(hero().position) and hero().hp == hero().max_hp and arena.nunes == null and arena.slimes.is_empty(), [arena.screen.id, hero().hp, hero().position])
	check("  with the door open", not arena.level.solid(arena.level.boss_door))
	await walk(here(10.5, 0.3))
	await until(func(): return arena.screen.id == "ICE8", 3.0)
	check("  and Nunes at full health again", arena.nunes != null and arena.nunes.hp == 40)


## Plays the fight with the sword and jumps, looking for the shadow as a player would.
func _nunes_win() -> void:
	var h := await court()
	var n: Node2D = arena.nunes
	var time := 0
	var taken := 0
	for i in 60 * 240:
		if arena.level.boss_beaten:
			break
		h = hero()
		time += 1
		for x in arena.heroes:
			if x.hp <= 2:
				x.hp = x.max_hp
				taken += 1
		if is_instance_valid(n) and n.state != "appear":
			steer_to(n.position + Vector2(0, 6), 9.0)
			if h.position.distance_to(n.position) < 26.0:
				h.facing = (n.position - h.position).normalized()
				if i % 14 == 0:
					Input.action_press("attack")
				elif i % 14 == 2:
					Input.action_release("attack")
		await frames(1)
	let_go()
	check("The sword alone can win", arena.level.boss_beaten and arena.nunes == null, "%d seconds, %d refills" % [time / 60, taken])
	check("No copies are left", arena.slimes.is_empty())
	await until(func(): return arena.dialogue.active, 2.0)
	check("The words say Nunes got away", arena.dialogue.full_text().contains("Nunes"))
	await read_on()
	await frames(5)
	if not arena.level.crystal_taken:
		hero().position = arena.level.court + Vector2(0, 60)
		hero().vel = Vector2.ZERO
	await walk(arena.level.court)
	await until(func(): return arena.dialogue.active, 2.0)
	check("The Ice crystal is theirs", arena.level.crystal_taken and arena.dialogue.full_text().contains("Ice crystal"), [arena.level.crystal_taken, arena.jingle.playing, arena.dialogue.active, hero().position / 24.0 - Vector2(arena.screen.cells.position)])
	await read_on()
	await frames(5)
	check("The test ends there", arena.end_words[0] == "You got the Ice crystal!" and arena.end_t > 0.0)


# --- The bottom floor ---

## Out over an edge at walking pace, and whether they are still up a moment later.
func _edges() -> void:
	F.reset_all()
	var l: Node2D = arena.level
	var h := await on("ICE12", 4.5, 7.5)
	arena.great.ai_off = true
	h.position = here(5, 6.5) + Vector2(6, 0)
	await frames(200)
	check("A toe in the cold water costs nothing", h.hp == h.max_hp and l.at(h.position) == l.COLD)
	h.position = here(6, 6.5)
	await frames(80)
	check("  but standing in it does", h.hp < h.max_hp)
	# Pits: from the ledge at the start of the Cistern's high lane.
	h = await on("ICE5", 2.5, 2.5)
	calm_crows()
	var edge := h.position
	while not l.is_pit(edge):
		edge.x += 1.0
	h.position = edge + Vector2(-3, 0)
	await frames(3)
	h.position = edge + Vector2(7, 0)
	await frames(60)
	check("Seven pixels over an edge they stay up", h.fall_t <= 0.0 and h.hp == h.max_hp)
	await tap("jump")
	await until(func(): return h.z <= 0.0, 2.0)
	await frames(3)
	check("Landing out there after a jump is still a fall", h.fall_t > 0.0)
	h = await on("ICE5", 2.5, 2.5)
	calm_crows()
	h.position = edge + Vector2(11, 0)
	await frames(8)
	check("Eleven pixels over is a fall", h.fall_t > 0.0)
	h = await on("ICE5", 2.5, 2.5)
	calm_crows()
	h.position = edge + Vector2(5, 0)
	await frames(10)
	h.hurt(1, Vector2(20, 0))
	await until(func(): return h.fall_t > 0.0, 1.0)
	check("A hit out there knocks them off", h.fall_t > 0.0)
	# The longest jump must not grow, with the leeway or without it.
	var far := []
	for room in [0.0, F.n("edge_room")]:
		var best := 0.0
		for late in range(0, 12):
			F.put("edge_room", room)
			h = await on("ICE5", 2.5, 2.5)
			calm_crows()
			h.position = edge - Vector2(20, 0)
			h.vel = Vector2(138, 0)
			h.run_t = 2.0
			Input.action_press("move_right")
			await until(func(): return h.position.x >= edge.x, 1.0)
			await frames(late)
			Input.action_press("jump")
			await frames(2)
			Input.action_release("jump")
			await until(func(): return h.z <= 0.0, 1.0)
			best = maxf(best, h.position.x - edge.x)
			let_go()
		far.append(best)
	check("The longest jump is as long as before", absf(far[0] - far[1]) < 1.0, far)
	F.reset_all()



func archer() -> Node2D:
	arena.level.arrows_taken = true
	arena.challenges.learned["pyra"] = true
	arena.lead_with("dani")
	arena.learn("dani")
	var h := hero()
	h.spell_i = 0
	h.mp = float(h.max_mp)
	return h


func shoot_thaw() -> bool:
	hero().facing = Vector2.RIGHT
	await tap("spell")
	return await until(func(): return arena.level.thaw.has(arena.screen.id), 6.0)


func cold_again() -> void:
	await until(func(): return not arena.level.thaw.has(arena.screen.id), 14.0)
	await frames(4)


func _thaw_hall() -> void:
	F.reset_all()
	var l: Node2D = arena.level
	var h := await on("ICE10", 2.5, 1.6)
	calm_crows()
	h = archer()
	check("An ice wall is in the way, the bridge is frozen", l.solid(here(6.5, 4.5)) and l.at(here(16.5, 4.5)) == "=")
	check("An arrow lights the brazier", await shoot_thaw())
	await frames(3)
	check("The walls melt, and so does the bridge", not l.solid(here(6.5, 4.5)) and not l.solid(here(27.5, 4.5)) and l.at(here(16.5, 4.5)) == l.COLD)
	await walk(here(4.5, 4.5))
	await walk(here(8.8, 5.6))
	await cold_again()
	check("Then it all freezes", l.solid(here(6.5, 4.5)) and l.at(here(16.5, 4.5)) == "=")
	await walk(here(9.5, 4.5))
	await walk(here(24.5, 4.5))
	check("They cross the bridge without a scratch", h.hp == h.max_hp and h.position.x > here(23, 0).x, h.hp)
	check("The second wall needs another arrow", l.solid(here(27.5, 4.5)) and await shoot_thaw())
	await walk(here(30.5, 4.5))
	check("Two arrows and no harm get them through", h.hp == h.max_hp and h.mp == h.max_mp - 2.0, [h.hp, h.mp])
	await walk(here(33.4, 4.5))
	await until(func(): return arena.screen.id == "ICE11", 3.0)
	await frames(40)
	check("It leads to the Frost Lock", arena.screen.id == "ICE11" and l.thaw.is_empty())
	# Freezing on top of someone waits.
	h = await on("ICE10", 4.5, 4.5)
	calm_crows()
	h = archer()
	await shoot_thaw()
	await walk(here(6.5, 4.5))
	await cold_again()
	check("The wall doesn't freeze on top of someone", not l.solid(h.position) and l.solid(here(6.5, 1.5)))
	await walk(here(8.5, 4.5))
	await frames(5)
	check("  but closes behind them", l.solid(here(6.5, 4.5)))


## Without the bridge the water takes half of everything.
func _thaw_wade() -> void:
	F.reset_all()
	var h := await on("ICE10", 10.5, 6.5)
	calm_crows()
	await walk(here(23.5, 6.5))
	check("Wading beside the bridge costs half their health", h.max_hp - h.hp >= 3 or h.down_t > 0.0, h.hp)
	h = await on("ICE10", 16.5, 4.5)
	calm_crows()
	h = archer()
	arena.level.light_thaw("ICE10")
	await frames(20)
	check("On the bridge as it melts, they stand in cold water", arena.level.at(h.position) == arena.level.COLD and h.fall_t <= 0.0)
	await walk(here(24, 4.5))
	check("  and can wade out", h.position.x > here(23, 0).x and h.hp >= h.max_hp - 4 and h.down_t <= 0.0, h.hp)


## Walks to the side of the block at this cell and pushes it that way.
func shove_from(cell: Vector2i, way: Vector2i) -> Vector2i:
	var l: Node2D = arena.level
	var at: Vector2i = arena.screen.cells.position + cell
	var b: RefCounted = l.block_at(at)
	if b == null:
		return Vector2i(-1, -1)
	hero().position = l.middle(at - way)
	hero().vel = Vector2.ZERO
	arena._rejoin()
	await frames(2)
	var keys := {Vector2i.RIGHT: "move_right", Vector2i.LEFT: "move_left", Vector2i.UP: "move_up", Vector2i.DOWN: "move_down"}
	Input.action_press(keys[way])
	await until(func(): return b.moving, 2.0)
	let_go()
	await until(func(): return not b.moving, 5.0)
	return b.cell - arena.screen.cells.position


func _frost_lock() -> void:
	F.reset_all()
	var l: Node2D = arena.level
	var h := await on("ICE11", 1.5, 5.5)
	h = archer()
	check("The east door is shut", l.solid(here(19.5, 5.5)))
	await shoot_thaw()
	var stops := []
	stops.append(await shove_from(Vector2i(6, 5), Vector2i.RIGHT))
	stops.append(await shove_from(Vector2i(2, 5), Vector2i.RIGHT))
	check("Both blocks slide past the melted pillar in one fire", l.thaw.has("ICE11"), l.thaw)
	await cold_again()
	check("The pillar is back", l.solid(here(11.5, 5.5)))
	stops.append(await shove_from(stops[0], Vector2i.DOWN))
	stops.append(await shove_from(stops[1], Vector2i.LEFT))
	stops.append(await shove_from(stops[3], Vector2i.UP))
	check("Five pushes set both plates down", l.solved.has("ICE11"), stops)
	check("  and open the east door", not l.solid(here(19.5, 5.5)))
	h.position = here(18.5, 5.5)
	await walk(here(19.4, 5.5))
	await until(func(): return arena.screen.id == "ICE12", 3.0)
	await frames(40)
	check("It leads to the Drift Ice", arena.screen.id == "ICE12" and l.is_safe(hero().position))


func _magic_pots() -> void:
	F.reset_all()
	var h := await on("ICE10", 2.5, 4.5)
	calm_crows()
	h = archer()
	h.mp = 0.0
	arena.break_pot(arena.pots[0])
	check("Without magic a pot here holds a gem", arena.drops.any(func(d): return d.kind == "magic"))
	for d in arena.drops:
		d.dead = true
	arena.drops.clear()
	await frames(130)
	check("  and comes back as long as Dani has none", not arena.pots[0].broken)
	h.mp = 3.0
	arena.break_pot(arena.pots[0])
	await frames(130)
	check("With magic it stays broken", arena.pots[0].broken)


## Over the water on the two floes.
func floe_route() -> String:
	var l: Node2D = arena.level
	var rafts: Array = l.movers.filter(func(m): return l.screen_at(m.home) == arena.screen)
	rafts.sort_custom(func(a, b): return a.home.x < b.home.x)
	await walk(here(4.4, 7.5))
	await until(func(): return rafts[0].at.x < here(6.3, 0).x, 30.0)
	if not await leap(func(): return rafts[0].at):
		return "floe 1"
	await until(func(): return rafts[1].at.x - rafts[0].at.x < 100.0, 30.0)
	if not await leap(func(): return rafts[1].at):
		return "floe 2"
	await until(func(): return rafts[1].at.x > here(21.7, 0).x, 30.0)
	if not await leap(func(): return here(24, 7.5)):
		return "the ice"
	return "" if hero().hp == hero().max_hp else "hurt"


func _drift() -> void:
	F.reset_all()
	for i in 3:
		await on("ICE12", 2, 7.5)
		arena.great.ai_off = true
		await frames(i * 50)
		var wrong := await floe_route()
		check("The floes lead to the ice, start %d" % i, wrong == "", [wrong, hero().position / 24.0 - Vector2(arena.screen.cells.position)])
	check("The way north is water", arena.level.at(here(31, 2.5)) == arena.level.COLD and arena.level.solid(here(30.5, 0.5)))


## On the ice, with the Great Frost Shell here.
func pond(x: float, y: float, sx: float, sy: float) -> Node2D:
	F.reset_all()
	await on("ICE12", x, y)
	var g: Node2D = arena.great
	g.position = here(sx, sy)
	return g


func _great() -> void:
	var l: Node2D = arena.level
	var g := await pond(3, 7.5, 31.5, 7.5)
	await frames(120)
	check("It sleeps while they are away", not g.awake())
	# Off the ice.
	g = await pond(26.5, 7.5, 31.5, 7.5)
	var h := hero()
	await until(func(): return g.state == "tell", 4.0)
	g.take_hit(4, Vector2.ZERO)
	check("Spikes up, nothing hurts it", g.hp == 20)
	await until(func(): return h.hp < h.max_hp, 5.0)
	check("The charge costs one slot", h.hp == h.max_hp - 1, h.hp)
	await until(func(): return l.at(h.position) == l.COLD, 3.0)
	check("  and shoves them off the ice, into the water", l.at(h.position) == l.COLD, h.position / 24.0 - Vector2(arena.screen.cells.position))
	await until(func(): return g.state == "dig", 4.0)
	check("With no rock in the way it stops at the edge", g.state == "dig" and l.at(g.position) == "=")
	await walk(here(25, 6.5))
	check("They can wade back out", l.at(h.position) == "=" and h.down_t <= 0.0, h.hp)
	# A jump clears nothing this big, but a step aside does. Then the rock flips it.
	for rock in [[27.0, 3.6, 27.0, 8.5], [36.0, 3.6, 36.0, 8.5], [29.0, 11.4, 29.0, 6.0], [37.0, 11.4, 37.0, 6.0], [23.6, 5.0, 29.0, 5.0], [38.4, 10.0, 32.0, 10.0]]:
		g = await pond(rock[0], rock[1], rock[2], rock[3])
		h = hero()
		h.safe_t = 0.0
		await until(func(): return g.state == "tell", 4.0)
		await frames(20)
		var way: Vector2 = g.dir
		var aside: Vector2 = way.orthogonal() * 62.0
		if l.at(h.position + aside) != "=":
			aside = -aside
		await walk(h.position + aside)
		await until(func(): return g.state in ["flipped", "dig"], 4.0)
		check("The rock at %s flips it, with time to step aside" % Vector2(rock[0], rock[1]), g.state == "flipped" and h.hp == h.max_hp, [g.state, h.hp, way])
	g.take_hit(3, Vector2.ZERO)
	check("On its back the belly can be hit", g.hp == 17)
	await until(func(): return g.state == "roll", 5.0)
	g.take_hit(3, Vector2.ZERO)
	check("Once it rolls over, no more", g.hp == 17)
	# From right beside a rock it can't be flipped over and over.
	g = await pond(27, 3.6, 27, 5.0)
	hero().safe_t = 9.0
	await until(func(): return g.state in ["flipped", "dig"], 6.0)
	check("It needs a run-up to flip", g.state == "dig", g.state)
	var bad := 0
	seed(2)
	g = await pond(30, 9, 31.5, 5)
	for i in 60 * 40:
		hero().safe_t = 1.0
		if i % 90 == 0:
			hero().position = here(randf_range(24, 38), randf_range(4, 11))
		await frames(1)
		bad += int(l.at(g.position) != "=")
	check("It never leaves the ice", bad == 0, bad)


func _great_lose() -> void:
	await pond(26.5, 7.5, 31.5, 7.5)
	arena.great.hp = 5
	for i in 2:
		await until(func(): return hero().down_t <= 0.0 and arena.defeat_t <= 0.0, 2.0)
		hero().safe_t = 0.0
		hero().hp = 1
		hero().hurt(2, Vector2.ZERO)
		await frames(30)
	await until(func(): return arena.defeat_t <= 0.0 and hero().down_t <= 0.0, 6.0)
	await frames(10)
	check("Losing goes back to the ledge before the floes", arena.screen.id == "ICE12" and hero().position.x < here(5, 0).x and hero().hp == hero().max_hp, [arena.screen.id, hero().position / 24.0 - Vector2(arena.screen.cells.position)])
	check("  with one shell, asleep, at full health", arena.slimes.size() == 1 and arena.great != null and arena.great.hp == 20 and not arena.great.awake(), arena.slimes.size())


## Baits it into the closest rock each time and strikes the belly.
func _great_win() -> void:
	seed(5)
	var g := await pond(26.5, 7.5, 31.5, 7.5)
	arena.lead_with("dani")
	var l: Node2D = arena.level
	# Where to wait, and the way a charge has to come for the rock behind them.
	var rocks := [[Vector2(27, 4.0), Vector2.UP], [Vector2(36, 4.0), Vector2.UP], [Vector2(29, 10.8), Vector2.DOWN],
		[Vector2(37, 10.8), Vector2.DOWN], [Vector2(24.2, 5), Vector2.LEFT], [Vector2(37.8, 10), Vector2.RIGHT]]
	var time := 0
	var refills := 0
	var flips := 0
	var last := ""
	for i in 60 * 240:
		if l.shell_beaten:
			break
		var h := hero()
		time += 1
		for x in arena.heroes:
			if x.hp <= 1:
				x.hp = x.max_hp
				refills += 1
		if g.state != last:
			flips += int(g.state == "flipped")
			last = g.state
		match g.state:
			"flipped":
				steer_to(g.position + Vector2(0, 8), 10.0)
				if h.position.distance_to(g.position) < 38.0:
					stop()
					h.facing = h.position.direction_to(g.position)
					if i % 14 == 0:
						Input.action_press("attack")
					elif i % 14 == 2:
						Input.action_release("attack")
			"tell", "charge":
				Input.action_release("attack")
				if g.state == "charge" or g.state_t < 0.7:
					var side: Vector2 = g.dir.orthogonal()
					if l.at(h.position + side * 50.0) != "=":
						side = -side
					steer_to(h.position + side * 40.0, 4.0) if absf((h.position - g.position).cross(g.dir)) < 48.0 else stop()
				else:
					stop()
			_:
				Input.action_release("attack")
				var good := rocks.filter(func(k):
					var to: Vector2 = here(k[0].x, k[0].y) - g.position
					var along := to.dot(k[1])
					return along > 80.0 and along > absf(to.cross(k[1])) * 1.3)
				good.sort_custom(func(a, b): return here(a[0].x, a[0].y).distance_to(h.position) < here(b[0].x, b[0].y).distance_to(h.position))
				var to := here(30.5, 7) if good.is_empty() else here(good[0][0].x, good[0][0].y)
				var want := ((to - h.position) * 2.2).limit_length(110.0)
				steer_to(h.position + (want - h.vel) * 0.5, 3.0)
		await frames(1)
	let_go()
	Input.action_release("attack")
	check("Rocks and the sword beat it", l.shell_beaten and arena.great == null, [time / 60, refills, flips])
	await frames(40)
	check("The way north freezes over", l.at(here(31, 2.5)) == "." and not l.solid(here(30.5, 0.5)))
	hero().position = here(31, 4.5)
	hero().vel = Vector2.ZERO
	await walk(here(30.5, 1.5))
	await walk(here(30.5, 0.4))
	await until(func(): return arena.screen.id == "ICE13", 3.0)
	await frames(40)
	check("It leads to the Shadow Hall", arena.screen.id == "ICE13")
	await walk(here(0.4, 6.5))
	await until(func(): return arena.screen.id == "ICE12", 3.0)
	await frames(40)
	check("Coming back, the ice is quiet", arena.screen.id == "ICE12" and arena.slimes.is_empty())


func _shadows() -> void:
	F.reset_all()
	seed(1)
	var l: Node2D = arena.level
	var h := await on("ICE13", 8, 6.5)
	check("A Frost Shell and a Rime Hopper first", arena.slimes.size() == 2 and l.solid(here(10.5, 0.5)))
	for f in arena.slimes.duplicate():
		arena.slime_beaten(f)
	await until(func(): return arena.shade != null, 3.0)
	var z: Node2D = arena.shade
	await until(func(): return z.state == "ring", 4.0)
	check("Then four figures", arena.slimes.size() == 4 and z.hp == 3)
	arena.slimes.filter(func(s): return s != z)[0].take_hit(1, Vector2.ZERO)
	check("Hitting a copy only makes it vanish", arena.slimes.size() == 3 and z.hp == 3)
	await until(func(): return not arena.icicles.is_empty(), 6.0)
	check("They throw icicles", arena.icicles.size() == 3)
	for left in [2, 1]:
		z.take_hit(4, Vector2.ZERO)
		check("The one with the shadow counts, %d left" % left, z.hp == left)
		await until(func(): return z.state == "ring", 5.0)
		check("  and it splits again", arena.slimes.size() == 4)
	z.take_hit(1, Vector2.ZERO)
	await frames(3)
	check("The third hit clears the room", l.shadows_done and arena.slimes.is_empty() and not l.solid(here(10.5, 0.5)))
	await walk(here(10.5, 1.5))
	await walk(here(10.5, 0.4))
	await until(func(): return arena.screen.id == "ICE7", 3.0)
	await frames(40)
	check("The stairs lead up to the braziers", arena.screen.id == "ICE7")


# --- Pictures ---

func _take_shots() -> void:
	DirAccess.make_dir_recursive_absolute("user://shots")
	RenderingServer.render_loop_enabled = false
	if OS.get_cmdline_user_args().has("--bottom"):
		await _bottom_shots()
		return
	if not OS.get_cmdline_user_args().has("--early"):
		await _later_shots()
		return
	F.reset_all()
	arena.reset()
	await frames(60)
	await snap("50_outside")
	await on("ICE", 10.5, 5.5)
	arena.end_t = 0.0
	await frames(60)
	await snap("51_frozen_gate")
	await on("ICE2", 29.5, 12.5)
	await frames(50)
	await snap("52_slip_hall")
	calm_crows()
	hero().position = here(4, 6)
	await on("ICE2", 3, 8.5)
	await frames(40)
	await snap("53_slip_hall_west")
	await on("ICE3", 10.5, 6.5, Vector2.UP)
	await until(func(): return foe().state == "tell", 4.0)
	await frames(20)
	await snap("54_block_floor")
	await until(func(): return foe().state == "rest", 6.0)
	await frames(20)
	await snap("55_shell_open")
	for side in [Vector2(0, 26), Vector2(-28, 4), Vector2(28, 20)]:
		await on("C8", 41, 7.8)
		hero().position = thing("mallow", "C8").position + side
		hero().facing = -side.normalized()
		arena._rejoin()
		await frames(50)
		await snap("70_mallow_%d" % side.x)
	await press_x()
	await frames(90)
	await snap("71_mallow_talks")
	await on("ICE4", 9.5, 6.6, Vector2.UP)
	await frames(60)
	await snap("56_arrow_shrine")
	Input.action_press("move_up")
	await until(func(): return arena.dialogue.active, 6.0)
	Input.action_release("move_up")
	await frames(200)
	await snap("57_picture")
	await read_on()
	await until(func(): return not arena.challenges.holds(), 4.0)
	hero().facing = Vector2.RIGHT
	await tap("spell")
	await frames(25)
	await snap("58_arrow")
	await until(func(): return arena.level.brazier_lit, 4.0)
	await frames(50)
	await snap("59_lit")
	await walk(here(18.3, 4.5))
	await walk(here(19.3, 4.5))
	await frames(20)
	await snap("60_end")
	arena.panel.page = 9
	arena.panel.open()
	await snap("61_tuning")


func _later_shots() -> void:
	await on("ICE5", 2.5, 2.5, Vector2.RIGHT)
	await frames(60)
	await snap("80_cistern_high")
	await on("ICE5", 15, 11.5, Vector2.RIGHT)
	await frames(60)
	await snap("81_cistern_low")
	await on("ICE5", 32.5, 2.5)
	await frames(20)
	await snap("82_who_takes_it")
	await tap("spell")
	await frames(90)
	await snap("83_bridge")
	await on("ICE6", 10.5, 4.5)
	await frames(60)
	await snap("84_rink")
	await on("ICE7", 10.5, 1.5, Vector2.DOWN)
	await frames(50)
	await snap("85_braziers")
	arena.level.solved["ICE7"] = true
	arena.level.redraw()
	arena.level.light(0)
	arena.level.light(2)
	await frames(60)
	await snap("86_two_lit")
	await on("ICE9", 10.5, 9.4, Vector2.UP)
	await frames(50)
	await snap("87_cache")
	var h := await on("ICE8", 14, 8.5, Vector2.UP)
	var n: Node2D = arena.nunes
	arena.level.arrows_taken = true
	h.safe_t = 90.0
	await until(func(): return n.state == "ring", 5.0)
	await frames(50)
	await snap("88_ring")
	await until(func(): return n.state == "tell_throw", 5.0)
	await frames(30)
	await snap("89_throw")
	await until(func(): return n.state == "tell_dash", 9.0)
	await frames(30)
	await snap("90_slide")
	n.take_hit(20, Vector2.ZERO)
	await frames(30)
	await snap("91_dizzy")
	await until(func(): return n.state == "ring", 9.0)
	await frames(50)
	await snap("92_four_copies")
	n.take_hit(40, Vector2.ZERO)
	await frames(5)
	await read_on()
	await frames(40)
	await snap("93_crystal")
	F.put("start_at", 13)
	arena.reset()
	await frames(60)
	await snap("94_great_door")
	arena.panel.page = 10
	arena.panel.open()
	await snap("95_tuning")


func _bottom_shots() -> void:
	F.reset_all()
	await on("ICE10", 3.5, 4.5, Vector2.RIGHT)
	archer()
	await frames(60)
	await snap("100_thaw_hall")
	await on("ICE10", 9.5, 4.5, Vector2.RIGHT)
	await frames(60)
	await snap("101_bridge")
	arena.light_thaw("ICE10")
	await frames(12)
	await snap("102_melting")
	await frames(48)
	await snap("102_melted")
	await on("ICE11", 1.5, 5.5, Vector2.RIGHT)
	await frames(60)
	await snap("103_frost_lock")
	arena.level.light_thaw("ICE11")
	await frames(60)
	await snap("104_lock_melted")
	await on("ICE12", 3, 7.5, Vector2.RIGHT)
	await frames(90)
	await snap("105_floes")
	var h := await on("ICE12", 27, 4.0)
	var g: Node2D = arena.great
	await frames(30)
	await snap("106_great_shell")
	g.position = here(27, 9)
	await until(func(): return g.state == "tell", 5.0)
	await frames(25)
	await snap("107_warning")
	h.position = here(30, 5)
	await until(func(): return g.state == "charge", 5.0)
	await frames(6)
	await snap("108_charge")
	await until(func(): return g.state == "flipped", 5.0)
	await frames(50)
	await snap("109_belly")
	arena.level.win_shell()
	arena.slime_beaten(g)
	await frames(30)
	await snap("110_shell_beaten")
	h.position = here(30.5, 5)
	await frames(60)
	await snap("110_way_out")
	h = await on("ICE13", 8, 6.5)
	await frames(50)
	await snap("111_shadow_hall")
	for f in arena.slimes.duplicate():
		arena.slime_beaten(f)
	await until(func(): return arena.shade != null and arena.shade.state == "ring", 7.0)
	await frames(30)
	await snap("112_shadows")
	arena.panel.page = 15
	arena.panel.open()
	await snap("113_tuning")
