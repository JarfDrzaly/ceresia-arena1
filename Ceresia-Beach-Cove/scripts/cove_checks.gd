extends Node
## Plays the cove through the real input actions and checks the results.
##   godot --headless --fixed-fps 60 --path . -- --cove-selftest
## With --cove-shots instead (and without --headless), it saves pictures to user://shots.

const F = preload("res://scripts/foundry_tuning.gd")
const T = preload("res://scripts/tuning.gd")
const MOVES := ["move_left", "move_right", "move_up", "move_down"]
const ALL := ["move_left", "move_right", "move_up", "move_down", "attack", "spell", "jump", "swap", "use_tool"]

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
	await _map()
	await _palms()
	await _walls()
	await _water()
	await _shade()
	await _leaves()
	await _walkthrough()
	print("Beach Cove checks: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


func check(label: String, ok: bool, info: Variant = "") -> void:
	passed += 1 if ok else 0
	failed += 0 if ok else 1
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", label, info])


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func let_go() -> void:
	for a in ALL:
		Input.action_release(a)


func hero() -> Node2D:
	return arena.lead()


func put(p: Vector2, face := Vector2.DOWN) -> Node2D:
	let_go()
	F.reset_all()
	arena.reset()
	var h := hero()
	h.position = p
	h.facing = face
	arena._rejoin()
	arena.cam.position = p
	arena.cam.reset_smoothing()
	await frames(2)
	return h


func hold(action: String, n: int) -> void:
	Input.action_press(action)
	await frames(n)
	Input.action_release(action)


## Walks toward a spot with the stick, the way a player would. True if it got there.
func walk_to(spot: Vector2, seconds := 6.0) -> bool:
	for i in int(seconds * 60.0):
		var to := spot - hero().position
		let_go_moves()
		if to.length() < 4.0:
			return true
		if absf(to.x) > 2.0:
			Input.action_press("move_right" if to.x > 0.0 else "move_left")
		if absf(to.y) > 2.0:
			Input.action_press("move_down" if to.y > 0.0 else "move_up")
		await frames(1)
	let_go_moves()
	return false


func let_go_moves() -> void:
	for a in MOVES:
		Input.action_release(a)


func palms() -> Array:
	return arena.props.filter(func(p): return p.kind == "palm")


func surf_palm() -> Node2D:
	var best: Node2D = null
	for p in palms():
		if best == null or arena.level.map.read(arena.level.map.sea, p.position) < arena.level.map.read(arena.level.map.sea, best.position):
			best = p
	return best


# --- Checks ---

func _map() -> void:
	var l: Node2D = arena.level
	check("The map has no problems", l.problems.is_empty(), l.problems)
	check("The hero begins on dry sand", l.at(hero().position) == ".", hero().position)
	check("The picture is exactly the size of the map", Vector2(l.ROOM.get_size()) / 1.5 == l.size(), [l.ROOM.get_size(), l.size()])
	# The painted waterline against the one the game uses.
	var worst := 0.0
	var painted: Image = l.SHAPE.get_image()
	for y in range(0, painted.get_height(), 9):
		for x in range(0, painted.get_width(), 9):
			var c := painted.get_pixel(x, y)
			var real: float = l.map.read(l.map.sea, Vector2(x + 0.5, y + 0.5) / 1.5)
			if absf(real) < 100.0:
				worst = maxf(worst, absf((c.r - 0.5) * 256.0 - real))
	check("Painted waterline matches the game's within a pixel", worst < 1.5, worst)
	check("Every prop stands clear of the cliffs", l.map.props.all(func(p): return l.map.read(l.map.solid, p["at"]) > p["r"]))


func _palms() -> void:
	for p in palms():
		check("Palm at %s sorts with the heroes" % p.position, p.get_parent() == hero().get_parent() and p.get_parent().y_sort_enabled)
		var h := await put(p.position + Vector2(0, -16))
		check("  behind it: above the trunk's foot", h.position.y < p.position.y, h.position.y - p.position.y)
		await hold("move_down", 40)
		check("  the trunk stops a hero walking straight into it", h.position.distance_to(p.position) >= p.arena.level.map.PALM_RADIUS + h.RADIUS - 0.2, h.position.distance_to(p.position))
		var around := await walk_to(p.position + Vector2(16, -8)) and await walk_to(p.position + Vector2(16, 14)) and await walk_to(p.position + Vector2(0, 16))
		check("  round it and out in front", around and h.position.y > p.position.y, h.position.y - p.position.y)
	let_go()


func _walls() -> void:
	var l: Node2D = arena.level
	var worst := 99.0
	for i in 24:
		var h := await put(l.start)
		var way := Vector2.from_angle(i * TAU / 24.0)
		for k in 260:
			h.position = l.push_out(h.position + way * 2.3, h.RADIUS)
			worst = minf(worst, l.map.read(l.map.solid, h.position))
	check("No direction leaves the cove", worst > 3.5, worst)
	arena.spawn_slime(l.start + Vector2(40, 0))
	var s: Node2D = arena.slimes[0]
	s.ai_off = true
	for k in 200:
		s.position = arena.collide_enemy(s.position + Vector2(0, 2), T.SLIME_RADIUS)
	check("Slimes stay out of deep water", not l.is_deep(s.position), l.at(s.position))


func _water() -> void:
	var l: Node2D = arena.level
	var h := await put(Vector2(480, 262))
	var seen := []
	var deepest := 0.0
	for i in 260:
		Input.action_press("move_down")
		await frames(1)
		var now: String = "swim" if h.swimming else l.at(h.position)
		if not h.swimming:
			deepest = maxf(deepest, arena.wade(h))
		if seen.is_empty() or seen[-1] != now:
			seen.append(now)
	let_go()
	check("Sand, then shallows, then swimming, in that order", seen == [".", ",", "swim"], seen)
	check("Legs sink deeper on the way out", deepest >= 8.0, deepest)
	var wet := 0
	h = await put(Vector2(480, 262))
	while l.map.read(l.map.sea, h.position) > 7.0:
		h.position.y += 1.0
	for i in 330:
		await frames(1)
		wet += 1 if arena.wade(h) > 0.0 else 0
	check("The wash comes and goes over someone standing still", wet > 60 and wet < 270, wet)


func _shade() -> void:
	var p := surf_palm()
	var l: Node2D = arena.level
	var spot: Vector2 = p.position + l.map.SUN * l.map.PALM_TALL + Vector2(l.map.bend_of(p.position), 0)
	var h := await put(spot)
	await frames(40)
	check("A hero under the crown is darker", h.modulate.r < 0.85, h.modulate)
	h = await put(l.start)
	await frames(40)
	check("And bright again in the sun", h.modulate.r > 0.98, h.modulate)


func _leaves() -> void:
	var p := surf_palm()
	var h := await put(p.position + Vector2(-10, -72))
	var i: int = arena.heroes.find(h)
	await frames(30)
	check("The leaves open around a hero behind them", p.spots[i].z > 0.99, p.spots[i])
	arena.spawn_slime(p.position + Vector2(-20, -90))
	arena.slimes[0].ai_off = true
	await frames(30)
	check("And around an enemy", p.spots[2].z > 0.99, p.spots[2])
	h = await put(p.position + Vector2(3, 14))
	await frames(30)
	check("They stay solid with the hero in front", p.spots[i].z < 0.01, p.spots[i])


## The test Jared asked for, in one walk: sand, behind the palm, in front of it, into the surf.
func _walkthrough() -> void:
	for who in 2:
		var p := surf_palm()
		var h := await put(arena.level.start)
		if who == 1:
			arena.swap_hero()
			await frames(2)
			h = hero()
		var ok := await walk_to(p.position + Vector2(-34, -20)) and await walk_to(p.position + Vector2(20, -20))
		var behind: bool = h.position.y < p.position.y
		ok = ok and await walk_to(p.position + Vector2(24, 16)) and await walk_to(p.position + Vector2(-4, 18))
		var before: bool = h.position.y > p.position.y
		Input.action_press("move_down")
		for i in 300:
			await frames(1)
			if h.swimming:
				break
		let_go()
		check("%s: behind the palm, in front of it, into the surf" % h.who.capitalize(), ok and behind and before and h.swimming, [ok, behind, before, h.swimming])


# --- Pictures ---

func snap(file: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://shots")
	get_viewport().get_texture().get_image().save_png("user://shots/" + file + ".png")


func _take_shots() -> void:
	var p := surf_palm()
	await put(arena.level.start)
	await frames(30)
	await snap("1-start")
	for s in [["2-behind", Vector2(3, -13)], ["3-front", Vector2(3, 13)], ["4-under-crown", Vector2(-10, -72)], ["5-shade", Vector2(34, 10)], ["6-surf", Vector2(30, 62)], ["7-deep", Vector2(20, 130)]]:
		var h := await put(p.position + s[1])
		h.facing = Vector2.DOWN
		await frames(50)
		await snap(s[0])
	for style in 2:
		await put(p.position + Vector2(-10, -66))
		F.put("leaf_dither", style)
		await frames(50)
		await snap("10-leaves-" + ("dither" if style else "opacity"))
	await put(Vector2(120, 262))
	await frames(40)
	await snap("8-headland")
	await put(Vector2(400, 230))
	arena.level.toggle_shapes()
	await frames(20)
	await snap("9-collision")
	arena.level.toggle_shapes()
	# The whole room at once, with the display hidden.
	arena.hud.visible = false
	arena.cam.zoom = Vector2.ONE * (270.0 / 504.0)
	arena.cam.limit_left = -10000
	arena.cam.limit_right = 10000
	await put(p.position + Vector2(3, -13))
	arena.set_physics_process(false)
	arena.cam.position = arena.level.size() / 2.0
	arena.cam.reset_smoothing()
	await frames(5)
	await snap("0-room")
	print("Saved pictures to ", ProjectSettings.globalize_path("user://shots"))
