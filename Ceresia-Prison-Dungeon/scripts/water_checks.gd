extends "res://scripts/hideout_checks.gd"
## Plays the Water Dungeon through the real input actions and checks the results.
## Run with:  godot --headless --fixed-fps 60 --path . -- --water-selftest
## Add --part=route to run one part. With --water-shots instead (and without --headless), it
## saves pictures to user://shots. The others keep their own: --hideout-, --earth-, --fire-,
## --ice- and --roads-selftest.

const Eel = preload("res://scripts/eel.gd")
const Skater = preload("res://scripts/skater.gd")
const Sentinel = preload("res://scripts/sentinel.gd")

var foes_stay := false
var unhurt := false              # nothing hurts them, for checking the way alone


func _ready() -> void:
	F.other_defaults = {"start_at": 52.0}   # as before the Light Dungeon was here
	await frames(5)
	if shots:
		await _take_shots()
		get_tree().quit()
		return
	var parts := {"map": _water_map, "starts": _water_starts, "route": _route, "routefoes": _route_with_foes, "eel": _eel, "gapeel": _gap_eel, "flooreel": _floor_eel, "skater": _skater, "sentinel": _sentinel,
		"guardian": _guardian, "guardlose": _guard_lose, "fish": _fish, "fishangela": _fish_angela, "fishlose": _fish_lose, "dips": _dips, "small": _small, "waves": _waves, "ring": _ring, "enters": _enters, "shield": _shield, "kelsira": _kelsira, "kelsiraangela": _kelsira_angela, "kelsiralose": _kelsira_lose, "view": _view}
	var wanted := parts.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			wanted = Array(a.trim_prefix("--part=").split(","))
	for key in wanted:
		unhurt = false
		await parts[key].call()
		let_go()
	print("Water Dungeon checks: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


func frames(n: int) -> void:
	for i in n:
		if unhurt:
			hero().safe_t = 9.1   # between two blinks
		await super.frames(1)


func where() -> Vector2:
	return (hero().position / 24.0 - Vector2(arena.screen.cells.position)).snapped(Vector2(0.1, 0.1))


## Holds the direction and taps for strokes, or walks where there is floor.
func swim(x: float, y: float, seconds := 12.0) -> bool:
	var goal := here(x, y)
	var id: String = arena.screen.id
	for i in int(seconds * 60.0):
		var h := hero()
		if arena.fade_t > 0.0 or arena.screen.id != id or h.fall_t > 0.0:
			break
		if h.position.distance_to(goal) < 9.0:
			stop()
			Input.action_release("jump")
			await until(func(): return hero().z <= 0.0, 1.0)
			return true
		# A swimmer glides on, so they aim ahead and stroke less near the goal.
		var ahead: Vector2 = (h.vel + arena.level.flow_at(h.position)) * 0.7 if h.swimming else Vector2.ZERO
		steer_to(goal - ahead, 6.0 if h.swimming else 4.0)
		if h.swimming and i % 12 == 0 and (goal - ahead).distance_to(h.position) > 10.0:
			Input.action_press("jump")
		elif i % 12 == 3:
			Input.action_release("jump")
		await frames(1)
	stop()
	Input.action_release("jump")
	await until(func(): return hero().z <= 0.0, 1.0)
	return arena.fade_t > 0.0 or arena.screen.id != id


## Along these spots, then says where it went wrong.
func path(spots: Array) -> bool:
	for s in spots:
		if not await swim(s[0], s[1]):
			print("   stopped on the way to ", s, " at ", where(), " ", arena.level.at(hero().position), " falling ", hero().fall_t)
			return false
	return true


func door(x: float, y: float, id: String) -> bool:
	await swim(x, y, 4.0)
	await until(func(): return arena.screen.id == id and arena.fade_t <= 0.0, 3.0)
	await frames(8)
	check("  a way to %s" % id, arena.screen.id == id, [arena.screen.id, where()])
	return arena.screen.id == id


## Faces this way, throws the Latchline, and waits until it is over.
func throw_line(dir: Vector2) -> Vector2:
	hero().facing = dir
	await tap("use_tool")
	await until(func(): return not arena.tool_display.hooking(), 6.0)
	await frames(3)
	return where()


## From here to there with the Latchline.
func cross(x: float, y: float, dir: Vector2, to_x: float, to_y: float) -> bool:
	if not await path([[x, y]]):
		check("  could stand at %s, %s" % [x, y], false, where())
		return false
	var got := await throw_line(dir)
	check("  the line goes to %s, %s" % [to_x, to_y], got.distance_to(Vector2(to_x, to_y)) < 0.7, [got, say(), hero().facing, arena.tool_display.selected])
	return got.distance_to(Vector2(to_x, to_y)) < 0.7


func cast_at(dir: Vector2) -> void:
	arena.lead_with("dani")
	hero().mp = hero().max_mp
	hero().facing = dir
	await tap("spell")
	await frames(50)


func clear_foes() -> void:
	if foes_stay and arena.guardian == null:
		return
	for s in arena.slimes.duplicate():
		arena.slimes.erase(s)
		s.queue_free()
	arena.guardian = null


func _water_map() -> void:
	F.reset_all()
	arena.reset()
	var l: Node2D = arena.level
	check("The rooms load with no problems", l.problems.is_empty(), l.problems)
	check("Three wheels, two amulets, one fountain", l.wheels.size() == 3 and l.water_amulets.size() == 2 and l.springs.has("WATER2"))
	l.skip_to_water(4, true)
	for way in "㊳㊴㊵㊶㊷㊸㊹㊺㊻㊼㊽㊾㊿":
		check("Way %s leads somewhere" % way, l.links.has(way))
		for from in l.links.get(way, []):
			if l.way_shut(way, l.screen_at(from).id):
				continue
			var spot: Array = l.arrival(way, from)
			check("  and arrives where they can be in room %s" % l.screen_at(spot[0]).id, not l.solid(spot[0]) and not l.is_pit(spot[0]) and l.screen_at(spot[0]) != l.screen_at(from), l.at(spot[0]))
	for page in [20, 21, 22, 23]:
		arena.panel.page = page
		check("Tuning page %d fits" % page, arena.panel.rows().size() <= 12, arena.panel.rows().size())
	arena.reset()


func _water_starts() -> void:
	F.reset_all()
	arena.reset()
	await frames(3)
	check("The game starts at the Tide Gate", arena.screen.id == "WATER1")
	var rooms := [1, 2, 6, 5, 3, 4, 7, 11, 10, 12, 5, 8, 9]
	for i in rooms.size():
		await in_room(52 + i)
		check("Start at %d is room %d" % [52 + i, rooms[i]], arena.screen.id == "WATER%d" % rooms[i] and arena.level.is_safe(hero().position), [arena.screen.id, where()])
		check("  with its song, the Latchline, Inferno and Rose's Thorn", arena.song == 10 and arena.tool_display.selected.x == 1 and arena.spell_open("dani", 1) and arena.spell_open("angela", 0) and arena.heroes[0].spell_i == 1)


## The whole way, with nothing in it that hurts. The fights have their own parts.
func _route_with_foes() -> void:
	foes_stay = true
	await _route()
	foes_stay = false


func _route() -> void:
	await in_room(52)
	unhurt = true
	var l: Node2D = arena.level
	check("The ice bars the way", l.solid(here(9.5, 7.5)))
	await cast_at(Vector2.UP)
	check("Inferno melts it", not l.solid(here(9.5, 7.5)))
	await path([[9.5, 5.6], [2, 5.5]])
	if not await door(0.3, 5.5, "WATER2"):
		return
	await path([[10.5, 7.5], [10.5, 2]])
	if not await door(10.5, 0.3, "WATER6"):
		return
	clear_foes()
	await path([[4, 7.5], [13.5, 7.5]])
	await cross(15.5, 7.5, Vector2.RIGHT, 22.5, 7.5)
	if not await door(27.7, 6.5, "WATER5"):
		return
	clear_foes()
	check("The way down is shut", l.way_shut("㊷", "WATER5"))
	await path([[13.5, 11], [14.5, 11.6]])
	await press_x()
	await frames(120)
	check("The first wheel drains the top floor", l.water == 1 and l.at(here(5, 12.5)) == "_" and l.at(here(8, 5)) == "~", l.water)
	clear_foes()
	await cross(16.5, 10.5, Vector2.RIGHT, 22.5, 10.5)
	if not await door(24.5, 10.5, "WATER3"):
		return
	clear_foes()
	await path([[6, 4.6], [6.5, 5.8], [24.5, 5.8], [25.5, 9], [25.5, 11.5]])
	if not await door(27.7, 11.5, "WATER4"):
		return
	clear_foes()
	await path([[5, 6.5], [6.6, 5.2], [7.4, 3.2], [9.4, 1.9], [13, 1.8], [15.8, 3.6], [18, 6], [20.5, 6.5]])
	if not await door(23.7, 6.5, "WATER7"):
		return
	clear_foes()
	l.guardian_beaten = true
	await path([[6.5, 10.5], [6.5, 3.6]])
	await press_x()
	await frames(120)
	check("The second wheel drains the middle floor", l.water == 2 and l.is_low("WATER4"), l.water)
	await path([[12.5, 2.6]])
	await cast_at(Vector2.UP)
	if await door(12.5, 0.3, "WATER9"):
		check("  to the grotto with the Heart Amulet", l.water_amulets.has("WATER9"))
		await door(10.5, 5.7, "WATER7")
	await cross(17.5, 3.5, Vector2.DOWN, 17.5, 10.5)
	await path([[2, 11.5]])
	if not await door(0.3, 11.5, "WATER4"):
		return
	clear_foes()
	await cross(20.5, 7.5, Vector2.LEFT, 13.5, 7.5)
	if not await door(12.5, 6.5, "WATER11"):
		return
	clear_foes()
	await path([[9.6, 12.4], [9.6, 8], [12.5, 2.6]])
	await press_x()
	await frames(120)
	check("The third wheel drains the bottom floor", l.water == 3 and l.is_low("WATER11"), l.water)
	clear_foes()
	await path([[22.5, 1.6], [22.5, 4], [20.5, 4.5]])
	await path([[20.5, 2.6]])
	check("No walking up from the sunken floor but by the steps", where().y > 3.0, where())
	await path([[20.5, 8.5], [24, 9.5]])
	if not await door(25.7, 9.5, "WATER10"):
		return
	check("The gate is shut", l.solid(l.key_gate))
	for s in arena.slimes.duplicate():
		s.hp = 0
		arena.slime_beaten(s)
	await path([[3, 5], [10.5, 5.5]])
	await path([[10.5, 4.5]])
	await frames(10)
	check("The key opens the gate", l.has_faucet_key and not l.solid(l.key_gate))
	await path([[15, 5.5], [20, 5.5]])
	if not await door(21.7, 5.5, "WATER12"):
		return
	for step in [[3.5, 21.6, Vector2.UP, 3.5, 15.5], [5.5, 14.5, Vector2.RIGHT, 11.5, 14.5], [13.5, 13.6, Vector2.UP, 13.5, 7.5], [11.5, 4.5, Vector2.LEFT, 5.5, 4.5]]:
		for tries in 4:
			await path([[step[0], step[1]]])
			await throw_line(step[2])
			if where().distance_to(Vector2(step[3], step[4])) < 0.8:
				break
			await frames(50)
		check("  the line goes to %s, %s" % [step[3], step[4]], where().distance_to(Vector2(step[3], step[4])) < 0.8, where())
	if not await door(3.5, 1.4, "WATER3"):
		return
	clear_foes()
	await cross(20.5, 3.5, Vector2.LEFT, 14.5, 3.5)
	await cross(12.5, 3.5, Vector2.LEFT, 6.5, 3.5)
	if not await door(3.5, 3.5, "WATER5"):
		return
	clear_foes()
	await cross(22.5, 10.5, Vector2.LEFT, 16.5, 10.5)
	await cross(13.5, 9.5, Vector2.UP, 13.5, 3.5)
	await path([[4.5, 3.6]])
	await cast_at(Vector2.UP)
	await path([[4.5, 2.7]])
	await press_x()
	await frames(120)
	check("The faucet fills the top floor", l.water == 4 and l.at(here(20, 2)) == "w", l.water)
	clear_foes()
	await path([[6, 3.5], [14.5, 2.5], [21.5, 1.6]])
	if not await door(21.5, 0.3, "WATER8"):
		return
	check("The fish is there and the door is shut", arena.fish != null and l.solid(l.door_at("㊸", "WATER8")))


# --- Enemies ---

func lone(kind: String, x: float, y: float) -> Node2D:
	clear_foes()
	return arena._add_water_foe(kind, Vector2(x, y))


## Strikes whenever something is close enough.
func hit_it(s: Node2D) -> void:
	hero().facing = Vector2.from_angle(snappedf(hero().position.direction_to(s.position).angle(), PI / 4.0))
	await tap("attack")


func _eel() -> void:
	var h := await in_room(54, 8.5, 6.5)
	var e := lone("eel", 7.0, 3.0)
	var near := INF
	check("The eel puts its head up", await until(func(): return e.state == "surface", 10.0), e.state)
	check("  and warns before it lunges", e.state_t > 0.6, e.state_t)
	check("  then hurts whoever stays", await until(func(): return h.hp < h.max_hp, 2.0) and h.hp == h.max_hp - 2, h.hp)
	var hits := 0
	for i in 5:
		h = await in_room(54, 8.5, 6.5)
		e = lone("eel", 7.0, 3.0)
		await until(func(): return e.state == "surface", 10.0)
		var across: Vector2 = (h.position - e.position).orthogonal()
		var goal: Vector2 = h.position + across.normalized() * 70.0
		await until(func(): return e.state_t < 0.35, 1.0)
		await swim(goal.x / 24.0 - arena.screen.cells.position.x, goal.y / 24.0 - arena.screen.cells.position.y, 1.2)
		hits += int(h.hp < h.max_hp)
	check("Swimming aside gets away most of the time", hits <= 2, hits)
	h = await in_room(54, 8.5, 6.5)
	unhurt = true
	e = lone("eel", 7.0, 3.0)
	var t := 0
	while is_instance_valid(e) and e.hp > 0 and t < 3000:
		t += 1
		if e.position.distance_to(h.position) < 36.0:
			await hit_it(e)
		await frames(1)
	unhurt = false
	check("Plain strikes in the water beat it", not is_instance_valid(e) or e.hp <= 0, t / 60.0)
	h = await in_room(54, 3.5, 6.5)
	e = lone("eel", 8.0, 6.0)
	await frames(600)
	check("On a bank nobody is bothered", h.hp == h.max_hp)


func _gap_eel() -> void:
	var hurt_times := 0
	var landed := 0
	for i in 6:
		var h := await in_room(62, 22.6, 10.5)
		var e := lone("gap eel", 14, 6)
		e.home = here(19, 10)
		check("The eel ripples where the line would go", await until(func(): return e.state == "ripple", 6.0) and e.under() and e.no_hook)
		await frames(10 + i * 9)
		var got := await throw_line(Vector2.LEFT)
		landed += int(got.distance_to(Vector2(16.5, 10.5)) < 0.6)
		hurt_times += int(h.hp < h.max_hp)
	check("The line always holds", landed == 6, landed)
	check("  and waiting for the right moment pays", hurt_times > 0 and hurt_times < 6, hurt_times)


func _floor_eel() -> void:
	var h := await in_room(60)
	h = await in_room(59)
	arena.level.set_water(3)
	h.position = here(20.0, 8.0)
	await frames(3)
	check("The heroes stand on the sunken floor", arena.lower)
	var e := lone("floor eel", 20, 5)
	check("A stranded eel coils up", await until(func(): return e.state == "coil", 8.0))
	check("  and snaps", await until(func(): return h.hp == h.max_hp - 2, 2.0) or e.state == "rest", h.hp)
	unhurt = true
	var t := 0
	while is_instance_valid(e) and e.hp > 0 and t < 2400:
		t += 1
		if e.position.distance_to(h.position) < 34.0:
			await hit_it(e)
		else:
			steer_to(e.position, 4.0)
		if OS.has_environment("TRACE") and t % 60 == 0:
			print("E ", t, " ", e.state, " hp ", e.hp, " e ", ((e.position - here(0, 0)) / 24.0).snapped(Vector2(.1, .1)), " me ", where(), " ", h.hurt_t, h.action)
		await frames(1)
	stop()
	check("  and can be beaten", not is_instance_valid(e) or e.hp <= 0, t)


func _skater() -> void:
	var h := await in_room(56, 14.5, 6.5)
	var s := lone("skater", 12, 6)
	check("The wake shows first", await until(func(): return s.state == "wake", 6.0) and s.state_t > 0.5)
	await until(func(): return h.hp < h.max_hp or s.state == "rest", 3.0)
	check("A dart costs one slot", h.hp >= h.max_hp - 1, h.hp)
	s = lone("red skater", 15, 6)
	h.hp = h.max_hp
	unhurt = true
	var t := 0
	while is_instance_valid(s) and s.hp > 0 and t < 2400:
		t += 1
		if s.position.distance_to(h.position) < 34.0:
			await hit_it(s)
		await frames(1)
	check("Red ones take a few more strikes", not is_instance_valid(s) or s.hp <= 0, t)


func _sentinel() -> void:
	var h := await in_room(60, 6.5, 6.0)
	var s := lone("sentinel", 9, 6)
	s.dir = Vector2.LEFT
	s.state_t = 9.0
	await walk(here(7.8, 6.0))
	var before: int = s.hp
	await hit_it(s)
	await frames(20)
	check("Its shell turns blows from the front", s.hp == before and say().contains("shell"), say())
	s.state_t = 0.0
	check("It draws back", await until(func(): return s.state == "draw", 2.0))
	h.safe_t = 5.0
	check("  lunges and then stands open", await until(func(): return s.state == "open", 3.0))
	await walk(s.position + s.dir * 24.0)
	await hit_it(s)
	await frames(15)
	check("  and can be hit", s.hp < before, s.hp)
	h = await in_room(60, 6.5, 6.0)
	var left := 0
	for x in arena.slimes.duplicate():
		x.hp = 0
		arena.slime_beaten(x)
		left += 1
	check("Two of them hold the key", left == 2 and arena.level.lock_done and say().contains("boss key"), say())


# --- The Tide Guardian ---

func fight_guardian(who: String, limit: float) -> Array:
	var h := await in_room(58, 12.0, 11.0, who)
	var g: Node2D = arena.guardian
	var start := Time.get_ticks_msec()
	var t := 0
	var lost := 0
	var last: int = h.hp
	while arena.guardian and t < limit * 60.0:
		t += 1
		h = hero()
		if h.hp < last:
			lost += last - h.hp
		last = h.hp
		if h.hp <= 2:
			h.hp = h.max_hp   # counted in what was lost
			last = h.hp
		var far: float = h.position.distance_to(g.position)
		var goal := here(g.position.x / 24.0 - arena.screen.cells.position.x, 10.6)
		var safe: bool = not h.swimming and where().y > 10.0
		if g.shelled:
			arena.lead_with("dani")
			h = hero()
			if safe and absf(h.position.x - g.position.x) < 12.0 and h.position.y < here(0, 10.8).y and g.position.y > here(0, 8.1).y:
				h.mp = h.max_mp
				h.facing = Vector2.UP
				await tap("spell")
				await frames(45)
				t += 45
				continue
		elif not h.swimming and h.z <= 0.0 and g.waves.any(func(w): return absf(w.at.x - h.position.x) < 52.0 and absf(w.at.y - h.position.y) < 26.0):
			stop()
			await tap("jump")
			t += 4
			continue
		elif g.shots.any(func(s): return absf((h.position - s.at).cross(s.dir)) < 24.0 and (h.position - s.at).dot(s.dir) > 0.0):
			goal = h.position + Vector2(60.0 if h.position.x < here(12, 0).x else -60.0, 0)
		elif g.state == "calm" and g.state_t > 0.9:
			arena.lead_with(who)
			h = hero()
			goal = g.position + Vector2(0, 26)
			if far < 44.0:
				stop()
				Input.action_release("jump")
				if h.action == "":
					await hit_it(g)
					t += 3
				await frames(1)
				continue
		if OS.has_environment("TRACE") and t % 30 == 0:
			print("G ", t, " ", g.state, " ", snappedf(g.state_t, 0.1), " hp ", g.hp, " shell ", g.shelled, " g ", ((g.position - here(0, 0)) / 24.0).snapped(Vector2(.1, .1)), " me ", where(), " swim ", h.swimming, " hp ", h.hp, " mp ", h.mp)
		if h.swimming and goal.y > here(0, 10.5).y:
			goal.y = here(0, 12.0).y   # straight for the bank
		var ahead: Vector2 = h.vel * 0.5 if h.swimming else Vector2.ZERO
		steer_to(goal - ahead, 5.0)
		if h.swimming and t % 12 == 0:
			Input.action_press("jump")
		elif t % 12 == 3:
			Input.action_release("jump")
		await frames(1)
	let_go()
	return [arena.guardian == null, t / 60.0, lost]


func _guardian() -> void:
	var h := await in_room(58, 6.5, 2.0)
	h.position = here(6.5, 3.6)
	h.facing = Vector2.UP
	await frames(3)
	await press_x()
	check("The wheel is stuck while it lives", arena.level.water == 1 and say().contains("budge"), say())
	h = await in_room(58, 12, 11.0)
	var g: Node2D = arena.guardian
	for i in 40:
		g.take_hit(4, Vector2.ZERO)
	check("It always freezes at half health", g.shelled and g.hp == 15, g.hp)
	for who in ["dani", "angela"]:
		var out := await fight_guardian(who, 150.0)
		check("%s beats the Tide Guardian" % who.capitalize(), out[0], "%.0f s, %d slots lost" % [out[1], out[2]])
		check("  and the wheel turns", arena.level.guardian_beaten)


func _guard_lose() -> void:
	var h := await in_room(58, 12, 8.0)
	for x in arena.heroes:
		x.hp = 1
	arena.heroes[1].hp = 0
	arena.heroes[1].down_t = 99.0
	h.hurt(3, Vector2.ZERO)
	await until(func(): return arena.screen.id == "WATER4", 5.0)
	check("Losing to it puts them outside its door", arena.screen.id == "WATER4" and hero().hp == hero().max_hp and not arena.level.is_deep(hero().position), where())


# --- The fish ---

func fight_fish(who: String, limit: float) -> Array:
	var h := await in_room(63, -1, -1, who)
	var f: Node2D = arena.fish
	var l: Node2D = arena.level
	var t := 0
	var lost := 0
	var last: int = h.hp
	while f and f.hp > 0 and t < limit * 60.0:
		t += 1
		h = hero()
		if h.hp < last:
			lost += last - h.hp
		if h.hp <= 3:
			h.hp = h.max_hp
		last = h.hp
		var i: int = l.platform_at(l.cell_of(h.position))
		if h.z > 0.0 or arena.tool_display.hooking() or h.hurt_t > 0.0:
			await frames(1)
			continue
		if h.swimming or i < 0:
			var best := -1
			for k in 9:
				if not l.dipped.has(k) and not l.warned.has(k) and (best < 0 or l.platform_mid(k).distance_to(h.position) < l.platform_mid(best).distance_to(h.position)):
					best = k
			steer_to(l.platform_mid(best) - h.vel * 0.4, 6.0)
			if h.swimming and t % 12 == 0:
				Input.action_press("jump")
			elif t % 12 == 3:
				Input.action_release("jump")
			await frames(1)
			continue
		Input.action_release("jump")
		if f.dip_state == "warn" and f.dip_list.has(i):
			# To a neighbor that stays up, by the Latchline.
			await walk(l.platform_mid(i))
			for way in [[Vector2.LEFT, -1, i % 3 > 0], [Vector2.RIGHT, 1, i % 3 < 2], [Vector2.UP, -3, i > 2], [Vector2.DOWN, 3, i < 6]]:
				if way[2] and not f.dip_list.has(i + way[1]):
					await throw_line(way[0])
					break
			continue
		if f.state == "tongue" and f.tongue:
			if f.tongue.position.distance_to(h.position) > 24.0:
				steer_to(f.tongue.position, 4.0)
			else:
				stop()
				if h.action == "":
					await hit_it(f.tongue)
			await frames(1)
			continue
		if f.state == "look" and f.state_t < F.n("fish_look") - 0.35:
			stop()
			await throw_line(Vector2(-f.side, 0))
			continue
		if f.state in ["gape", "snap"] and f.in_band(h.position):
			steer_to(Vector2(h.position.x, l.platform_mid(i).y + (24.0 if f.position.y < l.platform_mid(i).y else -24.0)), 3.0)
		else:
			stop()
		await frames(1)
	let_go()
	return [f == null or not is_instance_valid(f) or f.hp <= 0, t / 60.0, lost]


func _fish() -> void:
	var h := await in_room(63)
	var f: Node2D = arena.fish
	await until(func(): return f.state == "gape", 12.0)
	check("It comes up beside them and gapes", f.state == "gape" and f.in_band(h.position), f.state)
	await until(func(): return h.hp < h.max_hp or f.state == "sink", 3.0)
	check("  and whoever stays is snapped at", h.hp == h.max_hp - 3, h.hp)
	h = await in_room(63)
	f = arena.fish
	await until(func(): return f.state == "gape", 12.0)
	await frames(15)
	Input.action_press("move_up" if f.position.y > arena.level.platform_mid(7).y else "move_down")
	await frames(32)
	let_go()
	await until(func(): return f.state == "sink", 3.0)
	check("A step aside is enough", h.hp == h.max_hp, h.hp)
	h = await in_room(63)
	f = arena.fish
	h.position = here(8.5, 10)
	check("It hunts swimmers", await until(func(): return f.state == "hunt", 6.0))
	check("  and bites", await until(func(): return h.hp == h.max_hp - 3, 8.0), h.hp)
	await _beat_fish("dani")
	check("The fish has the Tide Guardian's health", F.n("fish_health") == F.n("guardian_hp"))
	check("The crystal waits: Kelsira comes", arena.fish == null and arena.level.fish_shut and arena.kelsira != null and not arena.level.water_crystal_taken)


func _beat_fish(who: String) -> void:
	var out := await fight_fish(who, 240.0)
	check("%s beats the Shard-Changed Fish" % who.capitalize(), out[0], "%.0f s, %d slots lost" % [out[1], out[2]])
	await frames(130)


func _fish_angela() -> void:
	await _beat_fish("angela")


func _dips() -> void:
	var h := await in_room(63)
	var f: Node2D = arena.fish
	f.hp = 15
	f.round_ups = 2
	f._enter("deep", 0.0)
	check("At half health platforms tremble", await until(func(): return f.dip_state == "warn", 4.0) and arena.level.warned.size() == 3, arena.level.warned)
	check("  then go under", await until(func(): return arena.level.dipped.size() == 3, 3.0) and h.swimming or await until(func(): return h.swimming, 1.0))
	check("  and come back up", await until(func(): return arena.level.dipped.is_empty(), 5.0))
	h = await in_room(63)
	F.put("fish_dip", 0.0)
	f = arena.fish
	f.hp = 15
	f.round_ups = 2
	var dipped := await until(func(): return f.dip_state != "", 25.0)
	check("The slider turns that off", not dipped)


func _fish_lose() -> void:
	var h := await in_room(63)
	arena.heroes[1].hp = 0
	arena.heroes[1].down_t = 99.0
	h.hp = 1
	arena.fish._start_dip(h)
	h.hurt(3, Vector2.ZERO)
	await until(func(): return arena.screen.id == "WATER5", 5.0)
	check("Losing puts them outside the great door", arena.screen.id == "WATER5" and hero().hp == hero().max_hp and arena.fish == null and arena.level.dipped.is_empty(), where())
	await frames(60)
	if await door(21.5, 0.3, "WATER8"):
		check("  and it starts over", arena.fish.hp == arena.fish.full)


# --- Everything else ---

func _small() -> void:
	var h := await in_room(53, 10.5, 5.5)
	await frames(5)
	check("The Calm Pool is for swimming", h.swimming)
	var mp: float = h.mp
	await tap("spell")
	await tap("use_tool")
	await frames(10)
	check("  without magic or tools", h.mp == mp and not arena.tool_display.hooking(), say())
	h.position = here(9.7, 10.5)
	await frames(3)
	var got := await throw_line(Vector2.LEFT)
	check("The Latchline reaches the Magic Amulet", got.distance_to(Vector2(3.5, 10.5)) < 0.7, got)
	await walk(here(1.6, 10.5))
	await frames(4)
	check("  and asks who takes it", arena.gift == "magic", arena.gift)
	arena.give_amulet("dani")
	check("  one more slot", arena.heroes[0].max_mp == 7 and arena.level.amulets_taken.has("WATER2"))
	h = await in_room(53, 2.5, 1.6)
	h.hp = 2
	await frames(4)
	check("The fountain fills them up", h.hp == h.max_hp)
	h = await in_room(54, 11.5, 7.5)
	h = await in_room(55, 13.5, 11.2)
	h.facing = Vector2.UP
	await frames(2)
	var bank: Vector2 = where()
	h.position = here(16.5, 10.5)
	h.facing = Vector2.RIGHT
	h.position = here(4.0, 10.5)
	await throw_line(Vector2.RIGHT)
	check("A ring under water says so", say().contains("under the water") or where().x < 6.0, [say(), bank])
	h = await in_room(62, 4.5, 3.6)
	clear_foes()
	h = hero()
	h.position = here(2.5, 3.0)
	await frames(2)
	await cast_at(Vector2.RIGHT)
	h.position = here(4.5, 3.5)
	h.mp = h.max_mp
	await cast_at(Vector2.UP)
	await path([[4.5, 2.7]])
	await press_x()
	await frames(20)
	check("The faucet with the key fills the floor", arena.level.water == 4, say())
	await press_x()
	await frames(20)
	check("  and drains it again", arena.level.water == 3, say())
	h = await in_room(57, 5.0, 11.0)
	check("A whirlpool costs a slot", await until(func(): return h.hp == h.max_hp - 1, 4.0), h.hp)
	h = await in_room(52, 9.5, 8.6)
	h.mp = 0
	for p in arena.pots:
		arena.break_pot(p)
	check("Pots hold magic when Dani needs it", arena.drops.any(func(d): return d.kind == "magic"))
	arena.collect_drop("magic", 2)
	for d in arena.drops:
		d.dead = true
	h.mp = 0
	check("  and come back while the ice still stands", await until(func(): return not arena.pots[0].broken, 20.0))


# --- Version 2: waves and blasts, Angela's ring, Kelsira ---

func _waves() -> void:
	var h := await in_room(58, 12.0, 11.0)
	var g: Node2D = arena.guardian
	g._enter("calm", 0.0)
	check("The water swells first", await until(func(): return g.state == "rear", 1.0))
	check("  then rough waves hit who stands there", await until(func(): return h.hp == h.max_hp - 1, 5.0), h.hp)
	h = await in_room(58, 12.0, 11.0)
	g = arena.guardian
	g._enter("calm", 0.0)
	var most := 0
	for i in 420:
		most = maxi(most, g.waves.size())
		if h.z <= 0.0 and g.waves.any(func(w): return absf(w.at.y - h.position.y) < 24.0 and w.at.y < h.position.y):
			await tap("jump")
		await frames(1)
	check("A jump clears all three", most >= 2 and g.waves.is_empty() and h.hp == h.max_hp, [most, h.hp])
	h = await in_room(58, 12.0, 8.6)
	g = arena.guardian
	g._enter("calm", 0.0)
	check("Swimmers are hit too", await until(func(): return h.hp == h.max_hp - 1, 5.0), h.hp)
	h = await in_room(58, 12.0, 11.0)
	g = arena.guardian
	g.turns = 1
	g._enter("calm", 0.0)
	await until(func(): return g.state == "aim", 1.0)
	check("Then it aims a water blast", await until(func(): return g.shots.size() == 1, 2.0))
	check("  that hurts", await until(func(): return h.hp == h.max_hp - 2, 2.0), h.hp)
	h = await in_room(58, 12.0, 11.0)
	g = arena.guardian
	g.turns = 1
	g._enter("calm", 0.0)
	await until(func(): return g.state == "aim" and g.state_t < 0.3, 2.0)
	await walk(here(14.0, 11.0))
	await frames(60)
	check("  and a few steps aside are enough", h.hp == h.max_hp and g.shots.is_empty(), h.hp)


## Every picture of a strike or a hit in the water is there, and her ring lies on the water in all of them.
func _ring() -> void:
	var Sprites = preload("res://scripts/hero_sprites.gd")
	var h := await in_room(53, 10.5, 5.5, "angela")
	await frames(5)
	await tap("attack")
	var seen := {}
	for i in 60:
		var look: Array = Sprites.pose(h)
		if h.swimming and look[0] == "strike":
			seen[look[2]] = true
		await frames(1)
	check("A strike in the water shows four pictures", seen.size() == 4, seen)
	for who in ["dani", "angela"]:
		var sheet: Image = Sprites.WET[who].get_image()
		var lows := []
		for row in 16:
			for col in 4:
				var box := sheet.get_region(Rect2i(col * 96, row * 96, 96, 96)).get_used_rect()
				lows.append(box.end.y if box.has_area() else 0)
		check("  and %s stays level with the water in all 64" % who, sheet.get_size() == Vector2i(384, 1536) and lows.min() >= 74 and lows.max() <= 80, [lows.min(), lows.max()])


## Taps A until nobody talks.
func hear_out() -> void:
	for n in 20:
		if not arena.dialogue.active:
			return
		await tap("advance")
		await frames(4)


func _enters() -> void:
	var h := await in_room(63)
	h.position = arena.level.platform_mid(4)
	arena.fish.struck(99)
	check("She bashes in", await until(func(): return arena.kelsira != null, 4.0) and arena.level.wall_t >= 0.0)
	await until(func(): return arena.dialogue.active, 2.0)
	check("  onto another platform than theirs", arena.level.platform_at(arena.level.cell_of(arena.kelsira.position)) == 1)
	check("  and speaks", arena.dialogue.active and arena.dialogue.speaker() == "Kelsira" and arena.dialogue.full_text().contains("The two who"), arena.dialogue.full_text())
	var was: Vector2 = arena.kelsira.position
	await frames(90)
	check("  while the fight waits", arena.kelsira.position == was and arena.kelsira.state == "guard")
	await hear_out()
	check("Then it begins", not arena.dialogue.active and await until(func(): return arena.kelsira.state in ["leap", "aim"], 5.0))
	arena.kelsira._enter("stun", 2.0)
	arena.kelsira.take_hit(99, Vector2.ZERO)
	check("Beaten, she leaves and the way opens", await until(func(): return arena.kelsira == null, 5.0) and arena.level.kelsira_beaten and not arena.level.fish_shut)


func _view() -> void:
	await in_room(65)
	await frames(5)
	var far: Vector2 = arena.screen_rect().get_center() - arena.level.screen_box(arena.screen).get_center()
	check("The arena is in the middle of the screen", far.length() < 3.0, far)
	var l: Node2D = arena.level
	var by_edge := []
	for id in l.rings_here:
		for p in l.rings_here[id]:
			if l.tile_at(l.cell_of(p[1])) in ["#", "/"] or p[0] == l.HIGH_RING and l.tile_at(l.cell_of(p[1])) != ".":
				by_edge.append([id, p])
	check("Every pole stands on floor", by_edge.is_empty(), by_edge)


func _shield() -> void:
	var h := await in_room(65)
	var l: Node2D = arena.level
	var k: Node2D = arena.kelsira
	check("Start at 65 is Kelsira", k != null and k.hp == 50 and l.fish_beaten and l.fish_shut)
	k.ai_off = true
	k._enter("guard", 99.0)
	h.position = l.platform_mid(3)
	k.position = l.platform_mid(4) - Vector2(24, 0)
	k.dir = Vector2.LEFT
	await frames(3)
	await throw_line(Vector2.RIGHT)
	check("From the front her shield turns the chain", k.state == "guard" and say().contains("shield"), say())
	k.take_hit(4, Vector2.RIGHT * 90.0)
	check("  and every blow", k.hp == 50)
	k.dir = Vector2.RIGHT
	await throw_line(Vector2.RIGHT)
	check("From behind it catches her", k.state == "reeled", [k.state, say()])
	k.ai_off = false
	await until(func(): return k.state == "stun", 2.0)
	check("  and drags her to their platform, dazed", k.state == "stun" and l.platform_at(l.cell_of(k.position)) == 3, k.state)
	await hit_it(k)
	await frames(20)
	check("  where every blow counts", k.hp < 50, k.hp)
	check("Then she leaps away", await until(func(): return k.state == "leap", 4.0))
	h = await in_room(65)
	k = arena.kelsira
	check("Whoever stays in her way is hit", await until(func(): return h.hp == h.max_hp - 2, 8.0), h.hp)
	h = await in_room(65)
	k = arena.kelsira
	await until(func(): return k.state == "charge" and k.position.distance_to(h.position) < 60.0, 8.0)
	await tap("jump")
	await until(func(): return k.state == "open", 3.0)
	check("A jump clears her", h.hp == h.max_hp, h.hp)
	check("  and she comes to a stop with her back to them", k.state == "open" and k.back_turned(h.position.direction_to(k.position)), [k.state, k.dir])
	await throw_line(h.position.direction_to(k.position).snapped(Vector2.ONE))
	check("  in reach of the Latchline", k.state in ["reeled", "stun"], [k.state, say()])
	k.ai_off = true
	for s in ["aim", "charge", "swerve", "stun"]:
		h.position = l.platform_mid(3)
		k.position = l.platform_mid(4) - Vector2(24, 0)
		k.way = Vector2.RIGHT
		k.dir = Vector2.RIGHT
		k._enter(s, 99.0)
		await frames(40)
		await throw_line(Vector2.RIGHT)
		check("From behind it does not pull her out of: " + s, k.state == s, [k.state, say()])
	k.ai_off = false
	k.hp = 25
	k._leap_to_line(h)
	var most := 0
	for i in 480:
		most = maxi(most, k.charges)
		await frames(1)
	check("From half health she charges twice", most == 2, most)
	var bad := 0
	unhurt = true
	for p in 9:
		h.position = l.platform_mid(p)
		for i in 400:
			await frames(1)
			var at: Vector2 = (k.position - here(0, 0)) / 24.0
			if at.x < 1.0 or at.y < 1.0 or at.x > 24.0 or at.y > 14.0:
				bad += 1
	unhurt = false
	check("She never leaves the room", bad == 0, bad)


func fight_kelsira(who: String, limit: float) -> Array:
	var h := await in_room(65, -1, -1, who)
	var k: Node2D = arena.kelsira
	var l: Node2D = arena.level
	var t := 0
	var lost := 0
	var thrown := 0
	var got := 0
	var last: int = h.hp
	var was := ""
	while arena.kelsira and k.hp > 0 and t < limit * 60.0:
		t += 1
		h = hero()
		if h.hp < last:
			lost += last - h.hp
		if h.hp <= 3:
			h.hp = h.max_hp
		last = h.hp
		if k.state != was:
			was = k.state
			if was == "stun":
				got += 1
		if OS.has_environment("TRACE") and t % 20 == 0:
			print("K ", t, " ", k.state, " ", k.hp, " her ", ((k.position - here(0, 0)) / 24.0).snapped(Vector2(.1, .1)), " me ", where(), " ", say())
		if h.z > 0.0 or arena.tool_display.hooking() or h.hurt_t > 0.0:
			await frames(1)
			continue
		var i: int = l.platform_at(l.cell_of(h.position))
		if h.swimming or i < 0:
			var best := 0
			for n in 9:
				if l.platform_mid(n).distance_to(h.position) < l.platform_mid(best).distance_to(h.position):
					best = n
			steer_to(l.platform_mid(best) - h.vel * 0.4, 6.0)
			if t % 12 == 0:
				Input.action_press("jump")
			elif t % 12 == 3:
				Input.action_release("jump")
			await frames(1)
			continue
		Input.action_release("jump")
		var far: float = k.position.distance_to(h.position)
		if k.state == "stun":
			if far > 26.0:
				steer_to(k.position, 4.0)
			else:
				stop()
				if h.action == "":
					await hit_it(k)
			await frames(1)
			continue
		stop()
		if k.state == "charge" and far < 62.0 and (h.position - k.position).dot(k.way) > 0.0:
			await tap("jump")
			continue
		if k.state == "open" and k.state_t < F.n("kelsira_open") - 0.35 and h.action == "":
			thrown += 1
			await throw_line(Vector2.from_angle(snappedf(h.position.direction_to(k.position).angle(), PI / 4.0)))
			continue
		if h.position.distance_to(l.platform_mid(i)) > 14.0 and k.state in ["guard", "leap"]:
			steer_to(l.platform_mid(i), 4.0)
		await frames(1)
	let_go()
	print("   threw ", thrown, ", caught her ", got)
	return [k == null or not is_instance_valid(k) or k.hp <= 0, t / 60.0, lost]


func _beat_kelsira(who: String) -> void:
	var out := await fight_kelsira(who, 150.0)
	check("%s beats Kelsira" % who.capitalize(), out[0], "%.0f s, %d slots lost" % [out[1], out[2]])


func _kelsira() -> void:
	await _beat_kelsira("dani")
	await until(func(): return arena.kelsira == null, 5.0)
	check("The Water crystal lies in the middle", arena.level.kelsira_beaten and not arena.level.fish_shut)
	var h := hero()
	h.position = arena.level.platform_mid(4) + Vector2(20, 24)
	await walk(arena.level.platform_mid(4) + Vector2(0, 8))
	await frames(5)
	check("  and taking it ends the dungeon", arena.level.water_crystal_taken and arena.end_words[0].contains("Water crystal"), arena.end_words)


func _kelsira_angela() -> void:
	await _beat_kelsira("angela")


func _kelsira_lose() -> void:
	var h := await in_room(65)
	arena.heroes[1].hp = 0
	arena.heroes[1].down_t = 99.0
	arena.level.kelsira_met = true
	arena.kelsira.hp = 9
	h.hp = 1
	h.hurt(3, Vector2.ZERO)
	await until(func(): return arena.screen.id == "WATER1", 5.0)
	check("Losing to Kelsira puts them at the way into the dungeon", arena.screen.id == "WATER1" and hero().hp == hero().max_hp and arena.kelsira == null, where())
	await frames(60)
	unhurt = true
	await path([[9.5, 5.6], [2, 5.5]])
	await door(0.3, 5.5, "WATER2")
	await path([[10.5, 7.5], [10.5, 2]])
	await door(10.5, 0.3, "WATER6")
	clear_foes()
	await path([[4, 7.5], [13.5, 7.5]])
	await cross(15.5, 7.5, Vector2.RIGHT, 22.5, 7.5)
	await door(27.7, 6.5, "WATER5")
	clear_foes()
	await path([[4, 9.5], [10, 6], [21.5, 2.0]])
	unhurt = false
	if await door(21.5, 0.3, "WATER8"):
		check("  and she waits inside, not the fish", arena.fish == null and arena.kelsira != null and arena.kelsira.hp == 50 and not arena.dialogue.active)


func _take_shots() -> void:
	DirAccess.make_dir_recursive_absolute("user://shots")
	RenderingServer.render_loop_enabled = false
	var h := await in_room(52)
	await frames(150)
	await snap("01_tide_gate")
	h = await in_room(53, 10.5, 4.6)
	await frames(150)
	await snap("02_calm_pool")
	h = await in_room(53, 10.5, 5.5, "angela")
	await frames(20)
	for i in 4:
		h.facing = [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT][i]
		await tap("attack")
		await frames(9 + i * 3)
		await snap("02%s_angela_floaty" % "bcde"[i])
		await frames(50)
	h = await in_room(54, 8.5, 6.5)
	unhurt = true
	await frames(100)
	var e: Node2D = arena.slimes[0]
	await until(func(): return e.state == "surface" and e.state_t < 0.35, 8.0)
	await snap("03_weir_eel")
	h = await in_room(54, 15.5, 7.5)
	await frames(150)
	h.facing = Vector2.RIGHT
	await tap("use_tool")
	await until(func(): return arena.tool_display.hook_phase == "reel" and h.position.x > here(18, 0).x, 4.0)
	await snap("04_weir_latchline")
	h = await in_room(55, 14.5, 11.6)
	await frames(150)
	await snap("05_sluice_high")
	await press_x()
	await frames(110)
	await snap("06_sluice_drained")
	h = await in_room(62, 22.6, 10.5)
	await frames(100)
	e = arena.slimes.filter(func(s): return s is Eel)[0]
	e.home = here(19, 10)
	await until(func(): return e.state == "ripple" and e.state_t < 0.3, 6.0)
	await throw_line_start(Vector2.LEFT)
	await until(func(): return e.state == "leap" and e.state_t < 0.4, 3.0)
	await snap("07_eel_over_the_line")
	h = await in_room(56, 14.5, 6.4)
	await frames(150)
	await snap("08_current_canal")
	h = await in_room(57, 7.6, 6.5)
	await frames(100)
	h.position = here(7.6, 4.5)
	await frames(50)
	await snap("09_whirl_well")
	h = await in_room(58, 8, 8.0)
	await frames(150)
	h.position = here(8, 11.0)
	arena.guardian.turns = 0
	arena.guardian._enter("calm", 0.0)
	await until(func(): return arena.guardian.state == "waves" and arena.guardian.sent == 3, 5.0)
	await frames(8)
	await snap("10_tide_guardian_waves")
	arena.guardian.turns = 1
	arena.guardian._enter("calm", 0.0)
	await until(func(): return arena.guardian.state == "aim" and arena.guardian.state_t < 0.35, 5.0)
	await snap("10b_tide_guardian_aims")
	await until(func(): return arena.guardian.shots.size() > 0, 5.0)
	await frames(12)
	await snap("10c_tide_guardian_blast")
	arena.guardian.take_hit(30, Vector2.ZERO)
	h.position = here(arena.guardian.position.x / 24.0 - arena.screen.cells.position.x, 10.4)
	await until(func(): return arena.guardian.position.y > here(0, 8.2).y, 4.0)
	h.facing = Vector2.UP
	await snap("11_guardian_shell")
	h = await in_room(59, 12.5, 2.7)
	await frames(100)
	await press_x()
	await frames(30)
	h.position = here(20.0, 8.0)
	await until(func(): return arena.slimes.any(func(s): return s.state == "coil" and s.state_t < 0.4), 6.0)
	await snap("12_drowned_hall")
	h = await in_room(60, 7.0, 5.0)
	await until(func(): return arena.slimes.any(func(s): return s.state == "draw" and s.state_t < 0.4), 10.0)
	await snap("13_lock_house")
	await until(func(): return arena.slimes.any(func(s): return s.state == "open" and s.state_t < 1.2), 6.0)
	await snap("13b_sentinel_open")
	h = await in_room(61, 3.5, 15.5)
	await frames(150)
	await snap("14_chain_stair")
	h = await in_room(62, 4.5, 3.6)
	await frames(150)
	await snap("15_faucet")
	h = await in_room(63)
	var f: Node2D = arena.fish
	await until(func(): return f.state == "look", 12.0)
	await frames(20)
	await snap("16_fish_up")
	await until(func(): return f.state == "gape" and f.state_t < 0.3, 4.0)
	await snap("17_fish_gapes")
	h.position = arena.level.platform_mid(7)
	await until(func(): return f.state == "look", 12.0)
	await frames(12)
	await throw_line_start(Vector2(-f.side, 0))
	await until(func(): return f.state == "tongue" and f.state_t < 1.8, 3.0)
	await snap("18_fish_tongue")
	f.hp = 15
	f._drop_tongue()
	f._sink()
	await until(func(): return f.dip_state == "warn" and f.dip_t < 0.8, 12.0)
	await snap("19_platforms_tremble")
	await until(func(): return f.dip_state == "down" and f.dip_t < 2.0, 4.0)
	await snap("20_platforms_under")
	h.position = here(16.5, 8.0)
	await until(func(): return f.state == "hgape", 12.0)
	await snap("20b_fish_hunts")
	h = await in_room(63)
	f = arena.fish
	f.struck(99)
	await until(func(): return arena.kelsira and arena.kelsira.state_t < 0.3, 4.0)
	await snap("23_kelsira_bashes_in")
	await until(func(): return arena.dialogue.active, 3.0)
	await frames(100)
	await snap("24_kelsira_speaks")
	await hear_out()
	var k: Node2D = arena.kelsira
	await until(func(): return k.state == "aim" and k.state_t < 0.4, 8.0)
	await snap("25_kelsira_aims")
	await until(func(): return k.state == "charge" and k.position.distance_to(h.position) < 60.0, 3.0)
	await snap("26_kelsira_charges")
	await until(func(): return k.state == "open" and k.state_t < 1.6, 3.0)
	await snap("27_kelsira_back_turned")
	await throw_line_start(Vector2.from_angle(snappedf(h.position.direction_to(k.position).angle(), PI / 4.0)))
	await until(func(): return k.state == "stun" and k.state_t < 2.0, 3.0)
	await snap("28_kelsira_dazed")
	for down in [1.0, -1.0]:
		h.safe_t = 9.0
		h.position = arena.level.platform_mid(4)
		k.position = arena.level.platform_mid(4 - 3 * int(down))
		k.charges = 1
		k._aim(h, 0.6)
		await frames(15)
		await snap("29_kelsira_aims_%s" % ("down" if down > 0.0 else "up"))
		await until(func(): return k.state == "open" and k.state_t < 1.2, 4.0)
		await snap("30_kelsira_looks_%s" % ("down" if down > 0.0 else "up"))
	k.take_hit(99, Vector2.ZERO)
	await frames(30)
	await snap("31_kelsira_beaten")
	await until(func(): return arena.kelsira == null, 5.0)
	h.position = arena.level.platform_mid(4) + Vector2(0, 34)
	await frames(30)
	await snap("21_crystal")
	await walk(arena.level.platform_mid(4) + Vector2(0, 10))
	await frames(60)
	await snap("21b_crystal_taken")
	h = await in_room(64)
	await frames(150)
	await snap("22_grotto")


func throw_line_start(dir: Vector2) -> void:
	hero().facing = dir
	await tap("use_tool")
