extends Node
## Plays the Trial Foundry through the real input actions and checks the results.
## Run with:  godot --headless --fixed-fps 60 --path . -- --foundry-selftest
## Add --part=pits to run one part (map, pits, jump, partner, platforms, ice, wind, swim, springheels, rest, star, route).
## With --foundry-shots instead (and without --headless), it saves pictures to user://shots.

const T = preload("res://scripts/tuning.gd")
const F = preload("res://scripts/foundry_tuning.gd")
const Level = preload("res://scripts/foundry_level.gd")
const Sprites = preload("res://scripts/hero_sprites.gd")
const MOVES := ["move_left", "move_right", "move_up", "move_down"]
const ALL := ["move_left", "move_right", "move_up", "move_down", "attack", "spell", "jump", "swap", "use_tool", "swap_item", "tuning", "pause", "spell_next", "spell_prev"]

var arena: Node2D
var shots := false
var passed := 0
var failed := 0


func _ready() -> void:
	await frames(5)
	if shots:
		await _take_shots()
		get_tree().quit()
		return
	# --part=pits (or several, with commas) runs only those.
	var parts := {"map": _map, "pits": _pits, "jump": _jumping, "partner": _partner, "platforms": _platforms, "ice": _ice_and_resin, "wind": _wind,
		"swim": _swimming, "springheels": _springheels, "rest": _rest, "star": _star, "route": _whole_route}
	var wanted := parts.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			wanted = Array(a.trim_prefix("--part=").split(","))
	for key in wanted:
		await parts[key].call()
	print("Trial Foundry checks: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


# --- Helpers ---

func check(label: String, ok: bool, info: Variant = "") -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", label, info])


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		if watching:
			_watch_partner()


var watching := false
var on_air := 0
var partner_faults := []

## The partner must always be in sight, and in the air or on a platform over any pit.
func _watch_partner() -> void:
	var p: Node2D = arena.partner()
	var bare: bool = p.z <= 0.0 and arena.level.is_pit(p.position) and not arena.level.deck_at(p.position) and arena.slip.length() < 1.0 and arena.trail[0]["z"] <= 0.0
	on_air = on_air + 1 if bare else 0
	if p.modulate.a < 1.0:
		partner_faults.append("faded at %s" % arena.level.cell_of(p.position))
	elif on_air > ceili(F.n("coyote") * 60.0):   # a late jump is copied too
		partner_faults.append("stood on air at %s" % arena.level.cell_of(p.position))


func let_go() -> void:
	for a in ALL:
		Input.action_release(a)


func tap(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(1)


func hero() -> Node2D:
	return arena.lead()


## Fresh level with default numbers and the lead in the middle of this tile.
func at_tile(x: int, y: int, face := Vector2.RIGHT) -> Node2D:
	let_go()
	F.reset_all()
	arena.reset()
	var h := hero()
	h.position = arena.level.middle(Vector2i(x, y))
	h.facing = face
	arena.safe_spot = h.position if arena.level.is_safe(h.position) else arena.safe_spot
	arena.cam.position = h.position
	arena.cam.reset_smoothing()
	await frames(2)
	return h


## Runs until `done` is true or the time is up.
func until(done: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if done.call():
			return true
		await frames(1)
	return done.call()


func col(x: float) -> float:
	return x * arena.level.tile


## Sets the clock so this lane is at the start of the given phase.
func set_wind(lane: int, phase: String) -> void:
	var t := 0.0
	if phase == "gust":
		t = F.n("wind_warn")
	elif phase == "calm":
		t = F.n("wind_warn") + F.n("wind_gust")
	arena.level.wind_clock = t + lane * F.n("wind_stagger") + 0.02


# --- 1. The map ---

func _map() -> void:
	var l: Node2D = arena.level
	check("Map loads at 47 by 21 tiles", l.grid == Vector2i(47, 21), l.grid)
	check("Map has no problems", l.problems.is_empty(), l.problems)
	check("S, H and M are each found once", l.found == {"S": 1, "H": 1, "M": 1}, l.found)
	check("Start, nook and chest are where the map puts them", l.cell_of(l.start) == Vector2i(1, 3) and l.cell_of(l.mothlight) == Vector2i(1, 1) and l.cell_of(l.chest) == Vector2i(43, 16), [l.cell_of(l.start), l.cell_of(l.mothlight), l.cell_of(l.chest)])
	check("The hero begins on S", hero().position.distance_to(l.start) < 1.0)
	var kinds: Array = l.decks.map(func(d): return d.kind())
	check("Platforms: a 3 by 3 block is one broad one, o is narrow", kinds == ["broad", "narrow", "narrow", "broad"] or kinds == ["narrow", "broad", "narrow", "broad"], kinds)
	check("Four wind lanes", l.lanes.size() == 4, l.lanes.size())
	var odd: Node2D = Level.new()
	odd.parse("ROW x\n#####\n#S.H#\n#M.?\n#####\n")
	check("A map with mistakes still loads and says what is wrong", odd.grid == Vector2i(5, 4) and odd.problems.size() == 2, odd.problems)
	odd.free()


# --- 2. Pits ---

func _pits() -> void:
	var h := await at_tile(6, 4)
	var hp: int = h.hp
	Input.action_press("move_right")
	var fell := await until(func(): return h.fall_t > 0.0, 2.0)
	check("Walking into a pit falls", fell and arena.level.is_pit(h.position))
	check("No swapping out of a fall", arena.lead_busy())
	let_go()
	await until(func(): return h.fall_t <= 0.0, 2.0)
	var back: Vector2 = h.position
	check("Falling brings the hero back to the last firm ground", arena.level.cell_of(back) == Vector2i(7, 4), arena.level.cell_of(back))
	check("Not to the start of the level", back.distance_to(arena.level.start) > 100.0)
	check("Falling costs one health slot", h.hp == hp - 1, [hp, h.hp])

	h = await at_tile(7, 4)
	await _run_up_jump("move_right", col(7.8), 5)
	var over := false
	var fell_mid := false
	for i in 60:
		over = over or (arena.level.is_pit(h.position) and h.z > 0.0)
		fell_mid = fell_mid or h.fall_t > 0.0
		if h.z <= 0.0 and h.position.x > col(10):
			break
		await frames(1)
	let_go()
	check("Nobody falls while in the air over a pit", over and not fell_mid and arena.level.at(h.position) == ".", arena.level.cell_of(h.position))

	h = await at_tile(7, 4)
	arena.partner().hp = 0
	arena.partner().down_t = 60.0
	h.hp = 1
	Input.action_press("move_right")
	await until(func(): return arena.defeat_t > 0.0, 4.0)
	let_go()
	await until(func(): return arena.defeat_t <= 0.0, 4.0)
	await frames(3)
	check("Even with both heroes down, play goes on from the last firm ground", hero().position.distance_to(arena.level.middle(Vector2i(7, 4))) < 3.0 and hero().hp == hero().max_hp, arena.level.cell_of(hero().position))

	h = await at_tile(7, 4)
	h.hp = 1
	Input.action_press("move_right")
	await until(func(): return hero() != h, 3.0)
	let_go()
	await frames(5)
	check("Fainting from a fall puts the partner on firm ground", hero() != h and hero().fall_t <= 0.0 and arena.level.is_safe(hero().position))


func _run_up_jump(move: String, from_x: float, _wait: int) -> void:
	Input.action_press(move)
	var east := move == "move_right"
	await until(func(): return hero().position.x >= from_x if east else hero().position.x <= from_x, 5.0)
	Input.action_press("jump")
	await frames(3)
	Input.action_release("jump")


# --- Jump comes first ---

func _jumping() -> void:
	var t: Node2D = arena.tool_display
	for who in ["dani", "angela"]:
		for wait in [2, 8, 16]:
			var h := await at_tile(13, 4)
			if who == "angela":
				arena.swap_hero()
				h = hero()
			await tap("attack")
			await frames(wait)
			var busy: bool = h.action == "swing"
			Input.action_press("jump")
			await frames(2)
			check("%s jumps at once %d frames into a strike" % [who, wait + 3], h.z > 0.0 and h.action == "", "was striking: %s" % busy)
			let_go()
	var h := await at_tile(13, 4)
	Input.action_press("attack")
	await frames(50)
	Input.action_release("attack")
	await frames(4)
	var heavy: bool = h.action == "heavy"
	Input.action_press("jump")
	await frames(2)
	check("A jump cuts off a charged strike", heavy and h.z > 0.0 and h.action == "")
	h = await at_tile(13, 4)
	h.spell_i = 1
	await tap("spell")
	var casting: bool = h.action == "cast"
	Input.action_press("jump")
	await frames(2)
	check("A jump cuts off casting", casting and h.z > 0.0)
	h = await at_tile(13, 4)
	t.hold_item(1)
	await tap("use_tool")
	var out: bool = t.hooking()
	Input.action_press("jump")
	await frames(2)
	check("A jump lets go of the Latchline", out and h.z > 0.0 and not t.hooking())
	h = await at_tile(13, 4)
	t.hold_item(2)
	Input.action_press("use_tool")
	await frames(6)
	var winding: bool = t.run_wind > 0.0
	Input.action_press("jump")
	await frames(2)
	check("A jump cuts the Springheels wind-up short", winding and h.z > 0.0 and not t.running())

	# Press early: just before landing.
	for early in [5, 12]:
		h = await at_tile(13, 4)
		t.hold_item(0)
		await tap("jump")
		var left: float = early / 60.0
		await until(func(): return h.vz < 0.0 and h.z + h.vz * left - T.GRAVITY * left * left / 2.0 <= 0.0, 2.0)
		Input.action_press("jump")
		await frames(2)
		Input.action_release("jump")
		var again := await until(func(): return h.vz > 0.0, 0.4)
		if early == 5:
			check("A press just before landing still jumps", again)
		else:
			check("A press long before landing does not", not again)

	# Press late: just past an edge.
	for late in [2, 8]:
		h = await at_tile(7, 4)
		t.hold_item(0)
		Input.action_press("move_right")
		await until(func(): return arena.level.is_pit(h.position), 2.0)
		await frames(late)
		Input.action_press("jump")
		await frames(3)
		if late == 2:
			check("A press just past the edge still jumps", h.z > 0.0 and h.fall_t <= 0.0)
			await until(func(): return h.z <= 0.0 or h.fall_t > 0.0, 1.5)
			check("And it clears the pit", h.fall_t <= 0.0 and arena.level.at(h.position) == ".", arena.level.cell_of(h.position))
		else:
			check("A press well past the edge falls", h.fall_t > 0.0)
		let_go()
	h = await at_tile(7, 4)
	h.position = arena.level.middle(Vector2i(20, 1))
	h.z = 6.0
	h.vz = -60.0
	Input.action_press("jump")
	await until(func(): return h.z <= 0.0, 1.0)
	await frames(2)
	check("Landing in a pit gives no extra jump", h.fall_t > 0.0)
	let_go()

	for spot in [["ice", Vector2i(38, 11)], ["resin", Vector2i(16, 11)], ["a calm wind lane", Vector2i(8, 17)], ["shallow water", Vector2i(33, 2)]]:
		h = await at_tile(spot[1].x, spot[1].y)
		set_wind(0, "calm")
		await frames(2)
		Input.action_press("jump")
		await frames(2)
		check("Jumps at once on %s" % spot[0], h.z > 0.0)
		let_go()
	for d in arena.level.decks:
		h = await at_tile(13, 4)
		var deck: RefCounted = arena.level.decks.filter(func(x): return x.home == d.home)[0]
		h.position = deck.at
		await frames(3)
		Input.action_press("jump")
		await frames(2)
		check("Jumps at once on a %s platform" % deck.kind(), h.z > 0.0)
		let_go()


func _partner() -> void:
	var h := await at_tile(13, 4)
	arena.tool_display.hold_item(0)
	await frames(30)
	var p: Node2D = arena.partner()
	await tap("jump")
	var top := 0.0
	for i in 60:
		top = maxf(top, p.z)
		await frames(1)
	check("The partner copies a jump on the spot", top > 15.0 and p.z == 0.0, top)
	for move in ["move_right", "move_left"]:
		h = await at_tile(6 if move == "move_right" else 11, 4)
		h.facing = Vector2.RIGHT if move == "move_right" else Vector2.LEFT
		await frames(30)
		partner_faults = []
		watching = true
		await _run_up_jump(move, col(7.7 if move == "move_right" else 10.3), 0)
		var flew := false
		for i in 45:
			flew = flew or (p.z > 5.0 and arena.level.is_pit(p.position))
			await frames(1)
		let_go()
		await frames(40)
		watching = false
		check("The partner jumps the pit after the lead (%s)" % move, flew and partner_faults.is_empty() and arena.level.is_safe(p.position) and p.position.distance_to(h.position) < 45.0, [arena.level.cell_of(p.position), partner_faults.slice(0, 3)])
	h = await at_tile(13, 4)
	var d: RefCounted = arena.level.decks[0]
	h.position = d.at
	await frames(60)
	watching = true
	partner_faults = []
	await frames(200)
	watching = false
	check("The partner rides a platform with the lead", partner_faults.is_empty() and arena.level.deck_at(p.position) != null, partner_faults.slice(0, 3))
	for i in 2:
		h = await at_tile(24, 4)
		h.facing = Vector2.RIGHT
		d = arena.level.decks.filter(func(x): return x.broad == (i == 0))[0]
		await frames(30)
		h.position = d.at
		await frames(5)
		# Both at one spot, as after a jump where the lead stops on landing.
		arena.trail = [arena._note(h)] as Array[Dictionary]
		var closest := 99.0
		await frames(25)
		for k in 120:
			await frames(1)
			closest = minf(closest, p.position.distance_to(h.position))
		check("On a %s platform the partner steps out from behind the lead" % d.kind(), closest > 8.0 and h.deck == d and arena.level.deck_at(p.position) == d, closest)
	var deck_spot: Vector2 = h.position
	await tap("swap")
	check("Swapping on a platform is safe", hero().who == "angela" and hero().position.distance_to(deck_spot) < 5.0 and hero().fall_t <= 0.0)
	h = await at_tile(7, 4)
	Input.action_press("move_right")
	await until(func(): return h.fall_t > 0.0, 2.0)
	let_go()
	await until(func(): return h.fall_t <= 0.0, 2.0)
	await frames(30)
	check("After a fall both are back together", arena.partner().modulate.a == 1.0 and arena.level.is_safe(arena.partner().position) and arena.partner().position.distance_to(h.position) < 30.0)


# --- 3. Platforms ---

func _platforms() -> void:
	for i in arena.level.decks.size():
		var h := await at_tile(13, 4)
		var d: RefCounted = arena.level.decks[i]
		h.position = d.at + Vector2(d.half() * 0.4, 0)
		await frames(2)
		var from: Vector2 = h.position
		var deck_from: Vector2 = d.at
		var apart: float = h.position.distance_to(d.at)
		var most := 0.0
		var stayed := true
		for k in int(F.n(d.kind() + "_period") * 60.0):
			await frames(1)
			most = maxf(most, h.position.distance_to(from))
			stayed = stayed and h.deck == d and h.fall_t <= 0.0
		check("Platform %d (%s) carries a standing hero all the way round" % [i, d.kind()], stayed and most > 20.0 and absf(h.position.distance_to(d.at) - apart) < 1.5, "moved %.0f px" % most)
		check("Platform %d orbits back to where it was" % i, d.at.distance_to(deck_from) < 3.0)
	var h := await at_tile(13, 4)
	var narrow: RefCounted = arena.level.decks.filter(func(d): return not d.broad)[0]
	var broad: RefCounted = arena.level.decks.filter(func(d): return d.broad)[0]
	h.position = narrow.at
	arena.safe_spot = arena.level.middle(Vector2i(24, 4))
	await frames(5)
	check("Standing on a platform does not move the respawn spot", arena.safe_spot == arena.level.middle(Vector2i(24, 4)))
	await tap("jump")
	await frames(50)
	check("Jumping straight up lands back on a narrow platform", h.deck == narrow and h.fall_t <= 0.0)
	var broad_speed := TAU * F.n("broad_orbit") / F.n("broad_period")
	var narrow_speed := TAU * F.n("narrow_orbit") / F.n("narrow_period")
	check("Broad is bigger and slower than narrow", broad.half() > narrow.half() and broad_speed < narrow_speed)
	h.position = narrow.at + Vector2(narrow.half() + 14.0, 0).rotated(narrow.turn)
	await frames(8)
	check("Stepping off a platform falls", h.fall_t > 0.0)


# --- 4. Ice and resin ---

func _ice_and_resin() -> void:
	F.reset_all()
	var h := await at_tile(39, 11)
	h.position = Vector2(col(39.8), arena.level.middle(Vector2i(0, 11)).y)
	h.vel = Vector2(-110, 0)
	await frames(12)
	check("Ice keeps speed with nothing held", h.surface == "=" and h.vel.x < -90.0, h.vel)
	Input.action_press("move_right")
	await frames(3)
	check("Turning round on ice is slow", h.vel.x < -60.0, h.vel)
	let_go()
	h = await at_tile(39, 11)
	h.vel = Vector2(-110, 0)
	await frames(3)
	await tap("jump")
	await frames(10)
	check("Jumping off ice keeps momentum with nothing held", h.z > 0.0 and h.vel.x < -95.0, h.vel)
	h = await at_tile(44, 11)
	var spot: Vector2 = arena.safe_spot
	h.position = arena.level.middle(Vector2i(38, 11))
	await frames(10)
	check("Ice is never the respawn spot", arena.safe_spot == spot)

	var lengths := {}
	var heights := {}
	for where in [["ground", Vector2i(40, 1)], ["resin", Vector2i(18, 11)]]:
		h = await at_tile(where[1].x, where[1].y)
		Input.action_press("move_left")
		await frames(4)
		var early: float = h.vel.length()
		await frames(18)
		var walk: float = h.vel.length()
		arena.tool_display.hold_item(0)
		Input.action_press("jump")
		await frames(1)
		await until(func(): return h.z > 0.0, 0.2)
		var from: float = h.position.x
		var top := 0.0
		while h.z > 0.0:
			top = maxf(top, h.z)
			await frames(1)
		lengths[where[0]] = from - h.position.x
		heights[where[0]] = top
		if where[0] == "resin":
			check("Resin slows walking to under half", absf(walk - T.WALK_SPEED * F.n("resin_speed")) < 3.0 and walk < T.WALK_SPEED * 0.5, walk)
			check("Resin is slow to get going", early < walk * 0.5, [early, walk])
	let_go()
	var far: float = lengths["resin"] / lengths["ground"]
	var high: float = heights["resin"] / heights["ground"]
	check("Resin shortens the jump to its setting", absf(far - F.n("resin_jump_distance")) < 0.08, "%.2f" % far)
	check("Resin lowers the jump to its setting", absf(high - F.n("resin_jump_height")) < 0.06, "%.2f" % high)
	# Crossing six tiles of resin on foot, then hopping the whole way.
	var times := []
	for hop in ["", "mash", "wait"]:
		h = await at_tile(19, 11)
		arena.tool_display.hold_item(0)
		h.position.x = col(19.8)
		Input.action_press("move_left")
		var ticks := 0
		while h.position.x > col(14.0) and ticks < 900:
			if Input.is_action_pressed("jump"):
				Input.action_release("jump")
			elif hop == "mash" and ticks % 4 == 0:
				Input.action_press("jump")
			elif hop == "wait" and h.z <= 0.0 and h.stuck_t <= 0.0 and not h.airborne:
				Input.action_press("jump")
			await frames(1)
			ticks += 1
		times.append(ticks / 60.0)
		let_go()
	check("Mashing jump across resin is slower than walking", times[1] > times[0], "walk %.2f s, mash %.2f s" % [times[0], times[1]])
	check("Well-timed hops are no faster than walking either", times[2] >= times[0] * 0.97, "walk %.2f s, hops %.2f s" % [times[0], times[2]])
	h = await at_tile(19, 11)
	h.position = arena.level.middle(Vector2i(28, 11))
	Input.action_press("move_right")
	await frames(10)
	check("Off the resin, walking is normal again", h.vel.length() > T.WALK_SPEED - 2.0, h.vel.length())
	let_go()


# --- 5. Wind ---

func _wind() -> void:
	for phase in ["warning", "calm", "gust"]:
		var h := await at_tile(8, 16)
		set_wind(0, phase)
		var from: Vector2 = h.position
		await frames(20)
		var moved: float = h.position.y - from.y
		if phase == "gust":
			check("A gust pushes south", moved > 20.0 and absf(h.position.x - from.x) < 0.1, moved)
		else:
			check("No push during %s" % phase, moved == 0.0, moved)
	var h := await at_tile(12, 16)
	set_wind(0, "gust")
	var from: Vector2 = h.position
	await frames(60)
	check("The pocket between lanes is calm in a gust", h.position == from)
	h = await at_tile(8, 18)
	set_wind(0, "gust")
	arena.safe_spot = arena.level.middle(Vector2i(6, 17))
	var fell := await until(func(): return h.fall_t > 0.0, 1.5)
	await until(func(): return h.fall_t <= 0.0, 1.5)
	check("A gust can blow the hero into the pit, and they come back beside the lane", fell and arena.level.cell_of(h.position) == Vector2i(6, 17), arena.level.cell_of(h.position))
	h = await at_tile(8, 17)
	set_wind(0, "gust")
	Input.action_press("move_up")
	from = h.position
	await frames(40)
	check("Walking into the wind holds against it", h.position.y <= from.y and h.fall_t <= 0.0)
	let_go()
	set_wind(0, "gust")
	check("Lanes are staggered", arena.level.wind(0)[0] == "gust" and arena.level.wind(1)[0] == "warning", [arena.level.wind(0), arena.level.wind(1)])


# --- 6. Swimming ---

func _swimming() -> void:
	var h := await at_tile(34, 3)
	check("Deep water swims", h.swimming and Sprites.pose(h)[0] == "swim")
	await tap("jump")
	await frames(5)
	check("A jump tap with no direction does nothing", h.vel == Vector2.ZERO and h.z == 0.0)
	Input.action_press("move_right")
	await frames(10)
	check("Holding a direction alone does not move", h.vel == Vector2.ZERO, h.vel)
	await tap("jump")
	var one: float = h.vel.x
	check("Holding a direction, a tap is one stroke", one > F.n("swim_stroke") * 0.85 and h.z == 0.0, one)
	await tap("jump")
	check("Strokes stack", h.vel.x > one * 1.6, h.vel.x)
	for i in 4:
		h.position = arena.level.middle(Vector2i(34, 3))
		await tap("jump")
	check("Strokes stop at the top speed", h.vel.length() <= F.n("swim_top") + 0.01 and h.vel.length() > F.n("swim_top") - 10.0, h.vel.length())
	let_go()
	h.position = arena.level.middle(Vector2i(33, 3))
	var fast: float = h.vel.x
	await frames(20)
	check("Then the hero glides and slows gently", h.vel.x < fast and h.vel.x > fast * 0.7, [fast, h.vel.x])

	for who in ["dani", "angela"]:
		h = await at_tile(34, 3)
		if who == "angela":
			arena.swap_hero()
			h = hero()
			await frames(2)
		check("%s swims" % who, h.who == who and h.swimming)
		arena.damage_log.clear()
		var s: Node2D = arena.spawn_slime(h.position + Vector2(22, 0))
		s.ai_off = true
		s.hp = 99
		h.facing = Vector2.RIGHT
		# Slimes are kept out of water, so this one is held in place to be hit.
		Input.action_press("attack")
		for i in 90:
			s.position = h.position + Vector2(22, 0)
			await frames(1)
		Input.action_release("attack")
		for i in 60:
			s.position = h.position + Vector2(22, 0)
			await frames(1)
		check("%s: holding X in the water gives one regular strike and no charged one" % who, arena.damage_log == [1 if who == "dani" else 2], arena.damage_log)
		for rank in 3:
			h.spell_i = rank
			var mp: float = h.mp
			arena.effects.clear()
			await tap("spell")
			await frames(40)
			check("%s: spell %d does nothing in the water" % [who, rank + 1], h.mp == mp and h.action == "" and not arena.effects.any(func(e): return e.damage > 0))
		for i in 4:
			arena.tool_display.hold_item(i)
			var t: Node2D = arena.tool_display
			var bombs: int = t.bombs
			await tap("use_tool")
			await frames(20)
			check("%s: %s does nothing in the water" % [who, t.NAMES[i]], t.bomb_left <= 0.0 and t.bombs == bombs and not t.hooking() and not t.running() and not t.lantern)
	var same := []
	for who in ["dani", "angela"]:
		h = await at_tile(33, 3)
		if who == "angela":
			arena.swap_hero()
			h = hero()
		Input.action_press("move_right")
		await frames(3)
		await tap("jump")
		await frames(30)
		same.append(h.position.x)
		let_go()
	check("The floaty is only visual: both swim the same distance", absf(same[0] - same[1]) < 0.01, same)

	h = await at_tile(38, 3)
	var from: Vector2 = h.position
	await frames(60)
	check("The current drifts a swimmer east", absf(h.position.x - from.x - F.n("current_speed")) < 2.0, h.position.x - from.x)
	h = await at_tile(34, 3)
	from = h.position
	await frames(60)
	check("Calm water does not drift", h.position == from)
	h = await at_tile(33, 2)
	check("Shallow water is for walking", not h.swimming)
	Input.action_press("move_right")
	await frames(10)
	check("Shallow water is a little slower", absf(h.vel.length() - T.WALK_SPEED * F.n("shallow_speed")) < 2.0, h.vel.length())
	let_go()


# --- 7. Springheels on water ---

func _springheels() -> void:
	var t: Node2D = arena.tool_display
	var h := await at_tile(31, 3)
	t.hold_item(2)
	Input.action_press("use_tool")
	await until(func(): return h.position.x > col(35), 3.0)
	check("Springheels run on top of deep water", t.running() and not h.swimming and arena.level.at(h.position) == "w" and Sprites.pose(h)[0] != "swim")
	await until(func(): return h.position.x > col(38.5), 1.0)
	var x: float = h.position.x
	await frames(6)
	var gained: float = (h.position.x - x) / 0.1 - t.RUN_SPEED
	var want: float = F.n("current_speed") * F.n("run_current")
	check("On the current, a runner feels only part of it", t.running() and absf(gained - want) < 1.5 and want < F.n("current_speed"), "%.1f px/s, full is %.0f" % [gained, F.n("current_speed")])
	Input.action_release("use_tool")
	await frames(3)
	check("Letting go over deep water drops in to swim", not t.running() and h.swimming)
	await frames(10)
	Input.action_press("use_tool")
	await frames(40)
	check("Springheels can't start while swimming", not t.running() and h.swimming)
	let_go()

	h = await at_tile(34, 3)
	h.position = arena.level.middle(Vector2i(31, 3))
	h.facing = Vector2.RIGHT
	t.hold_item(2)
	Input.action_press("use_tool")
	await until(func(): return h.position.x > col(35), 3.0)
	t.run_speed = 60.0
	await frames(2)
	check("Slowing below the threshold drops in too", not t.running() and h.swimming)
	let_go()

	h = await at_tile(31, 3)
	t.hold_item(2)
	Input.action_press("use_tool")
	await until(func(): return h.position.x > col(34), 3.0)
	Input.action_press("jump")
	await frames(3)
	Input.action_release("jump")
	var flew: bool = h.z > 0.0
	await until(func(): return h.z <= 0.0, 1.5)
	await frames(1)
	check("A running jump over water lands and keeps running", flew and t.running() and not h.swimming, arena.level.cell_of(h.position))
	let_go()


# --- Star Volcano ---

func _star() -> void:
	# In the open, and pressed into a corner of the level where Dani is far from mid-screen.
	for spot in [Vector2i(13, 4), Vector2i(1, 5), Vector2i(43, 17)]:
		var h := await at_tile(spot.x, spot.y)
		await frames(30)
		h.spell_i = 2
		var view: Rect2 = arena.screen_rect().grow(-6.0)
		var near: Node2D = null
		var far: Node2D = null
		var foes := []
		for p in [view.position, Vector2(view.end.x, view.position.y), view.end, Vector2(view.position.x, view.end.y), h.position + Vector2(24, 0), view.end + Vector2(100, 0)]:
			var s: Node2D = arena.spawn_slime(p)
			s.ai_off = true
			s.hp = 99
			s.set_meta("pin", p)
			foes.append(s)
		near = foes[4]
		far = foes[0]
		arena.damage_log.clear()
		Input.action_press("spell")
		var near_at := -1
		var far_at := -1
		for i in 90:
			for s in foes:
				s.position = s.get_meta("pin")   # keep them at the corners, walls or not
				s.knock = Vector2.ZERO
			await frames(1)
			if i == 2:
				Input.action_release("spell")
			if near.hp < 99 and near_at < 0: near_at = i
			if far.hp < 99 and far_at < 0: far_at = i
		check("Star Volcano from %s hits every corner of the screen once" % spot, foes.slice(0, 5).all(func(s): return s.hp == 94), foes.map(func(s): return 99 - s.hp))
		check("It bursts from Dani, so near enemies are hit first", near_at >= 0 and near_at < far_at and arena.star_at.distance_to(h.position) < 20.0, [near_at, far_at])
		check("Enemies off the screen are safe", foes[5].hp == 99)


# --- 8. The rest of the level ---

func _rest() -> void:
	var t: Node2D = arena.tool_display
	var h := await at_tile(1, 2)
	h = await at_tile(6, 4)
	h.position = arena.level.middle(Vector2i(2, 2))
	await frames(90)
	var nook: Vector2 = arena.level.mothlight - arena.screen_rect().position
	check("The nook is not hidden under the health bars", nook.x > 64.0 and nook.y > 106.0, nook)
	var near: float = arena.partner().position.distance_to(h.position)
	check("The partner stands beside the lead, not on top", near > 10.0, near)
	check("The lantern starts as the base version", t.plus[3] == 0)
	h.position = arena.level.mothlight
	await frames(3)
	check("The nook upgrades the lantern", t.plus[3] == 1 and t.selected == Vector2i(3, 1) and h.found_t > 0.0)
	await frames(70)
	await tap("use_tool")
	check("The upgraded lantern lights up", t.lantern and t.radius() == 70.0)
	var seen := []
	for i in 4:
		await tap("swap_item")
		seen.append(t.selected.x)
	check("LT steps through all four tools", seen == [0, 1, 2, 3], seen)

	h = await at_tile(13, 4)
	var order := []
	for i in 3:
		await tap("spell_next")
		order.append(h.spell_i)
	check("RB turns through the three abilities and names each one", order == [1, 2, 0] and arena.ability_t > 0.0, order)
	await frames(100)
	check("Then the name goes away", arena.ability_t <= 0.0)

	h = await at_tile(41, 17)
	var slots: int = h.max_hp
	h.position = arena.level.chest
	await frames(3)
	check("The chest gives a Heart Amulet: one more health slot", h.max_hp == slots + 1 and arena.finished, [slots, h.max_hp])

	h = await at_tile(13, 4)
	for p in [Vector2(col(0.6), 60), Vector2(col(3.5), col(1.5)), Vector2(col(46.9), col(5))]:
		var out: Vector2 = arena.collide(arena.collide(p, 6.0), 6.0)
		check("Walls push a hero out at %s" % p, not arena.level.solid(out), out)
	h.position = arena.level.middle(Vector2i(12, 2))
	Input.action_press("move_up")
	Input.action_press("move_right")
	await frames(40)
	check("Sliding along a wall does not catch", h.position.y < col(1.3) and h.position.x > col(14.2), h.position / arena.level.tile)
	let_go()

	h = await at_tile(13, 4)
	await tap("tuning")
	check("View / F1 opens the sliders", arena.panel.active)
	var before: Vector2 = arena.level.decks[0].at
	var damage: float = F.n("fall_damage")
	await tap("move_right")
	await frames(5)
	check("The level waits while tuning", arena.level.decks[0].at == before)
	check("Right raises the chosen number", F.n("fall_damage") == damage + 1.0, F.n("fall_damage"))
	await tap("attack")
	check("X puts it back to its default", F.n("fall_damage") == damage)
	arena.panel.page = F.PAGES.find("Jumping, Springheels and setup")
	arena.panel.row = 0
	await tap("move_up")
	await tap("move_right")
	await tap("tuning")
	await frames(3)
	check("Changing the tile size rebuilds the level", not arena.panel.active and arena.level.tile == 25.0 and arena.area == Vector2(47, 21) * 25.0 and hero().position.distance_to(arena.level.start) < 1.0, arena.level.tile)
	F.reset_all()
	arena.rebuild()
	await frames(2)

	h = await at_tile(13, 4)
	var s: Node2D = arena.spawn_slime(arena.level.middle(Vector2i(14, 4)))
	s.knock = Vector2(600, 0)
	s.ai_off = true
	await frames(60)
	check("Slimes stay out of pits", not arena.level.is_pit(s.position), arena.level.cell_of(s.position))


# --- 9. A bot plays the whole route, falling allowed to fail it ---

func _whole_route() -> void:
	for who in ["dani", "angela"]:
		let_go()
		F.reset_all()
		arena.reset()
		if who == "angela":
			arena.swap_hero()
		arena.tool_display.hold_item(0)   # the plain jump, without the Springheels bonus
		await frames(2)
		await frames(30)
		partner_faults = []
		watching = true
		var ok := await _play()
		watching = false
		check("%s leading: the partner makes every jump and never vanishes" % who, partner_faults.is_empty(), [partner_faults.size(), partner_faults.slice(0, 4)])
		check("%s can finish the whole level without falling" % who, ok and arena.finished and hero().who == who and hero().hp == hero().max_hp, "%s at %s" % [route_note, arena.level.cell_of(hero().position)])
		let_go()


var route_note := ""


func _play() -> bool:
	# Row 1, going east.
	if not await _steps([
		["walk", Vector2(6.5, 4.0)], ["jump", 8.0, Vector2(13.0, 4.5)],
		["board", 0, Vector2(15.8, 4.5)], ["leave", 0, Vector2(24.0, 4.5)],
		["board", 1, Vector2(25.8, 3.5)], ["leave", 1, Vector2(31.5, 3.5)],
		["walk", Vector2(31.5, 1.5)], ["walk", Vector2(44.5, 1.5)], ["walk", Vector2(44.5, 11.5)],
	]):
		return false
	# Row 2, going west: ice, broad platform, narrow platform, resin, ice.
	if not await _steps([
		["jump", 42.0, Vector2(38.0, 11.5)], ["halt", 0],
		["board", 3, Vector2(36.3, 11.5)], ["leave", 3, Vector2(29.0, 11.5)],
		["board", 2, Vector2(27.2, 11.5)], ["leave", 2, Vector2(18.0, 11.5)],
		["walk", Vector2(19.2, 11.5)], ["jump", 13.0, Vector2(9.0, 11.5)], ["halt", 0],
		["jump", 7.0, Vector2(3.0, 11.5)],
		["walk", Vector2(2.0, 11.5)], ["walk", Vector2(2.0, 17.5)],
	]):
		return false
	# Row 3, going east: wait in each pocket for the calm.
	for lane in 4:
		var left: float = arena.level.lanes[lane].position.x
		if not await _steps([["walk", Vector2(left - 0.6, 17.5)], ["calm", lane], ["walk", Vector2(left + 4.6, 17.5)]]):
			return false
	if not await _steps([["walk", Vector2(43.5, 17.0)], ["walk", Vector2(43.5, 16.6)]]):
		return false
	await frames(5)
	return true


func _steps(list: Array) -> bool:
	for s in list:
		route_note = str(s)
		var hp: int = hero().hp
		var ok := true
		match s[0]:
			"walk": ok = await _walk_to(s[1] * arena.level.tile, 14.0)
			"jump": ok = await _jump_at(s[1], s[2])
			"board": ok = await _board(arena.level.decks[_route_deck(s[1])], s[2])
			"leave": ok = await _leave(arena.level.decks[_route_deck(s[1])], s[2])
			"halt":
				for i in 90:
					_aim(-hero().vel if hero().vel.length() > 12.0 else Vector2.ZERO)
					await frames(1)
				_aim(Vector2.ZERO)
			"calm": ok = await until(func(): return arena.level.wind(s[1])[0] == "calm" and arena.level.wind(s[1])[1] < 0.1, 6.0)
		if not ok or hero().hp < hp:
			let_go()
			return false
	return true


## Platforms by the order they are met: row 1 broad, row 1 narrow, row 2 narrow, row 2 broad.
func _route_deck(i: int) -> int:
	var order: Array = range(4)
	var l: Node2D = arena.level
	order.sort_custom(func(a, b): return [l.cell_of(l.decks[a].home).y > 8, l.decks[a].home.x] < [l.cell_of(l.decks[b].home).y > 8, l.decks[b].home.x])
	return order[i]


func _aim(to: Vector2) -> void:
	for m in MOVES:
		Input.action_release(m)
	if to.length() < 0.01:
		return
	var d := to.normalized()
	if d.x > 0.38: Input.action_press("move_right")
	if d.x < -0.38: Input.action_press("move_left")
	if d.y > 0.38: Input.action_press("move_down")
	if d.y < -0.38: Input.action_press("move_up")


func _walk_to(p: Vector2, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		var to: Vector2 = p - hero().position
		if to.length() < 4.0:
			_aim(Vector2.ZERO)
			await frames(4)
			return true
		_aim(to)
		await frames(1)
	_aim(Vector2.ZERO)
	return false


## Walks west or east, jumps at this column, and lands past the pit.
func _jump_at(edge: float, to: Vector2) -> bool:
	var goal: Vector2 = to * arena.level.tile
	var dir := signf(goal.x - hero().position.x)
	_aim(Vector2(dir, 0))
	if not await until(func(): return (col(edge) - hero().position.x) * dir < 4.0, 6.0):
		return false
	return await _hop(goal, func(): return goal)


## Jumps and steers toward `goal` (asked for every frame) until landing.
func _hop(_first: Vector2, goal: Callable) -> bool:
	Input.action_press("jump")
	await until(func(): return hero().z > 0.0, 0.3)
	Input.action_release("jump")
	while hero().z > 0.0:
		var to: Vector2 = goal.call() - hero().position
		_aim(to if to.length() > 4.0 else Vector2.ZERO)
		await frames(1)
	_aim(Vector2.ZERO)
	await frames(2)
	return hero().fall_t <= 0.0


## Holds a spot on ice by pushing against the slide, as a player would. True once still.
func _balance(spot: Vector2) -> bool:
	var h := hero()
	var off: Vector2 = spot - h.position
	var change: Vector2 = (off * 2.0).limit_length(60.0) - h.vel
	_aim(change if change.length() > 8.0 else Vector2.ZERO)
	return off.length() < 4.0 and h.vel.length() < 12.0


## Waits at the edge for the platform to swing near, then jumps onto it.
func _board(d: RefCounted, edge: Vector2) -> bool:
	var spot: Vector2 = edge * arena.level.tile
	var icy: bool = arena.level.at(spot) == "="
	if icy:
		if not await until(func(): return _balance(spot), 8.0):
			return false
	elif not await _walk_to(spot, 6.0):
		return false
	var dir := signf(d.home.x - hero().position.x)
	var near := func() -> bool:
		if icy:
			_balance(spot)
		# Aim for where the platform will be when the jump lands.
		var then: float = d.orbit_angle + TAU / F.n(d.kind() + "_period") * 0.55
		return cos(then) * dir < -0.9
	if not await until(near, 10.0):
		return false
	return await _hop(d.at, func(): return d.at) and hero().deck == d


## Rides until the platform is nearest the far side, steps to its edge, and jumps.
func _leave(d: RefCounted, to: Vector2) -> bool:
	var goal: Vector2 = to * arena.level.tile
	var dir := signf(goal.x - d.home.x)
	var orbit := F.n(d.kind() + "_orbit")
	for i in 900:
		var lip: Vector2 = d.at + Vector2(dir * (d.half() - 4.0), 0)
		var off: Vector2 = lip - hero().position
		_aim(off if off.length() > 3.0 else Vector2.ZERO)
		if off.length() < 5.0 and (d.at.x - d.home.x) * dir > orbit * 0.85:
			return await _hop(goal, func(): return Vector2(goal.x, hero().position.y))
		await frames(1)
	return false


# --- Pictures ---

func snap(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/%s.png" % label)


func _take_shots() -> void:
	DirAccess.make_dir_recursive_absolute("user://shots")
	await at_tile(4, 4)
	await frames(30)
	await snap("01_start")
	await at_tile(2, 2)
	await frames(60)
	await snap("01b_nook")
	var h := await at_tile(13, 4)
	h.position = arena.level.decks[0].at
	await frames(30)
	await snap("02_broad")
	h = await at_tile(34, 3)
	arena.swap_hero()
	await frames(30)
	await snap("03_angela_swims")
	await tap("attack")
	await frames(12)
	await snap("04_water_strike")
	h = await at_tile(6, 4)
	await frames(30)
	await _run_up_jump("move_right", col(7.7), 0)
	await frames(16)
	await snap("04b_both_jump")
	let_go()
	await at_tile(18, 11)
	await frames(30)
	await snap("05_resin_ice")
	await at_tile(38, 11)
	await frames(30)
	await snap("06_ice")
	await at_tile(12, 17)
	set_wind(0, "warning")
	await frames(20)
	await snap("07_warning")
	set_wind(0, "gust")
	await frames(20)
	await snap("08_gust")
	h = await at_tile(7, 4)
	Input.action_press("move_right")
	await until(func(): return h.fall_t > 0.0, 2.0)
	let_go()
	await frames(15)
	await snap("09_fall")
	h = await at_tile(42, 17)
	h.position = arena.level.chest
	await frames(80)
	await snap("10_chest")
	await at_tile(13, 4)
	await tap("pause")
	await snap("11_pause")
	await tap("pause")
	await tap("tuning")
	await snap("12_tuning")
	await tap("tuning")
	h = await at_tile(6, 4)
	await frames(30)
	h.spell_i = 2
	await tap("spell")
	await frames(22)
	await snap("13_star_early")
	await frames(14)
	await snap("14_star_late")
