extends "res://scripts/foundry_checks.gd"
## Plays the door rooms through the real input actions and checks the results.
## Run with:  godot --headless --fixed-fps 60 --path . -- --door-selftest
## With --door-shots instead (and without --headless), it saves pictures to user://shots.


const Carry = preload("res://scripts/carry_sprites.gd")

var heard := 0
static var running := false   # so coming back from the workshop doesn't start them again


func _ready() -> void:
	running = true
	await frames(5)
	if shots:
		await _take_shots()
		get_tree().quit()
		return
	var parts := {"map": _map, "fight": _fight, "defeat": _defeat, "hands": _hands, "plate": _hidden_plate,
		"weigh": _weigh, "heavy": _heavy, "drops": _drops, "look": _look, "route": _route, "workshop": _workshop}
	var wanted := parts.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			wanted = Array(a.trim_prefix("--part=").split(","))
	for key in wanted:
		await parts[key].call()
		let_go()
	print("Door room checks: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


func let_go() -> void:
	for a in ALL:
		if InputMap.has_action(a):
			Input.action_release(a)


func gate(i: int) -> bool:
	return arena.level.gates[i].open


func spot(x: float, y: float) -> Vector2:
	return Vector2(x, y) * arena.level.tile


func prop(kind: String, near := Vector2.INF) -> Node2D:
	var best: Node2D = null
	for p in arena.props:
		if p.kind == kind and p.state != "gone" and (best == null or (near != Vector2.INF and p.position.distance_to(near) < best.position.distance_to(near))):
			best = p
	return best


## Puts the lead just west of something, facing it.
func beside(p: Node2D) -> Node2D:
	var h := hero()
	h.position = p.position - Vector2(18, 0)
	h.facing = Vector2.RIGHT
	arena.safe_spot = h.position
	await frames(3)
	return h


func beat_all() -> void:
	for s in arena.slimes.duplicate():
		s.take_hit(99, Vector2.ZERO)
	await frames(20)


## How many jingles since the last time this was asked.
func jingles() -> int:
	var all: int = arena.sfx.played.get("solved", 0)
	var fresh := all - heard
	heard = all
	return fresh


## The stone in room 4.
func last_stone() -> Node2D:
	return prop("stone", spot(19.5, 17.5))


func _map() -> void:
	var l: Node2D = arena.level
	check("Map loads at 41 by 20 tiles with no problems", l.grid == Vector2i(41, 20) and l.problems.is_empty(), [l.grid, l.problems])
	check("Four rooms and five doors", l.rooms.size() == 4 and l.gates.size() == 5)
	check("The first door starts open and the four others shut", gate(0) and not gate(1) and not gate(2) and not gate(3) and not gate(4))
	check("Five slime spots, two plates to weigh and one hidden", l.foe_spots.size() == 5 and l.plates.map(func(p): return p.kind).count("weigh") == 2 and l.plates.map(func(p): return p.kind).count("step") == 1)
	check("Things to lift", l.props.map(func(p): return p[0]).count("pot") == 6 and l.props.map(func(p): return p[0]).count("stone") == 2, l.props.size())


func _fight() -> void:
	var h := await at_tile(4, 4)
	Input.action_press("move_right")
	await until(func(): return h.position.x > col(6.5), 3.0)
	check("Nothing to beat while still in the doorway", arena.slimes.is_empty() and gate(0))
	await until(func(): return not arena.slimes.is_empty(), 2.0)
	let_go()
	await frames(2)
	check("Going in brings two slimes and shuts both doors", arena.slimes.size() == 2 and not gate(0) and not gate(1), h.position / arena.level.tile)
	check("The partner is inside too", arena.partner().position.x > col(7), arena.partner().position / arena.level.tile)
	for s in arena.slimes:
		s.ai_off = true
	Input.action_press("move_left")
	await frames(60)
	let_go()
	check("A shut door is solid", h.position.x > col(7), h.position / arena.level.tile)
	arena.slimes[0].take_hit(99, Vector2.ZERO)
	await frames(20)
	check("One left keeps the doors shut, with no jingle", not gate(0) and not gate(1) and jingles() == 0)
	arena.slimes[0].take_hit(99, Vector2.ZERO)
	check("The jingle plays when the last one is beaten", await until(func(): return gate(1), 1.0) and jingles() == 1)
	await frames(20)
	check("Beating them all opens both doors", gate(0) and gate(1))
	h.position = spot(4, 5)
	await frames(5)
	h.position = spot(12, 5)
	await frames(20)
	check("A beaten room stays beaten", arena.slimes.is_empty() and gate(1))


func _defeat() -> void:
	var h := await at_tile(12, 4)
	await frames(5)
	check("The fight is on", arena.slimes.size() == 2 and not gate(0))
	for s in arena.slimes:
		s.ai_off = true
	arena.partner().hp = 0
	arena.partner().down_t = 60.0
	h.hp = 1
	h.safe_t = 0.0
	h.hurt(1, Vector2.ZERO)
	await until(func(): return arena.defeat_t <= 0.0, 5.0)
	await frames(5)
	check("Both fainting resets the room", arena.slimes.is_empty() and gate(0) and not gate(1))
	check("They get up outside its door with full health", arena.level.cell_of(hero().position).x < 6 and hero().hp == hero().max_hp, hero().position / arena.level.tile)
	hero().position = spot(12, 5)
	await frames(5)
	check("Going back in starts it again", arena.slimes.size() == 2 and not gate(0))


func _hands() -> void:
	for who in ["dani", "angela"]:
		await at_tile(30, 5)
		if who == "angela":
			arena.swap_hero()
		var pot := prop("pot", spot(28.5, 2.5))
		var h := await beside(pot)
		check("%s: the X bubble shows by a pot" % who, arena.lift_target == pot)
		Input.action_press("attack")
		await frames(2)
		check("%s: X lifts it instead of striking" % who, arena.carried == pot and h.action == "" and not h.charging)
		await frames(70)
		Input.action_release("attack")
		await frames(3)
		check("%s: holding X while lifting never charges a strike" % who, h.action == "" and arena.carried == pot)
		Input.action_press("jump")
		await frames(2)
		check("%s: jump is instant while carrying" % who, h.z > 0.0 and arena.carried == pot)
		Input.action_release("jump")
		await until(func(): return h.z <= 0.0, 2.0)
		var mp: float = h.mp
		await tap("spell")
		check("%s: no magic with full hands" % who, h.mp == mp and h.action == "")
		await tap("use_tool")
		check("%s: no tools with full hands" % who, not arena.tool_display.running())
		await tap("attack")
		await frames(20)
		check("%s: standing still sets it down in front" % who, arena.carried == null and pot.state == "rest" and pot.position.distance_to(h.position) < 20.0 and h.action == "", pot.position.distance_to(h.position))
		await tap("attack")
		check("%s: and it can be lifted again" % who, arena.carried == pot)
		var from: Vector2 = h.position
		Input.action_press("move_right")
		await frames(4)
		await tap("attack")
		let_go()
		check("%s: moving throws it" % who, arena.carried == null and pot.state == "air" and h.action == "")
		await frames(30)
		check("%s: a thrown pot breaks" % who, pot.state == "gone", pot.position.x - from.x)
		h.position = spot(32, 5)
		await frames(3)
		await tap("attack")
		check("%s: X strikes when nothing is near" % who, h.action == "swing")
		await frames(60)
		Input.action_press("attack")
		await frames(60)
		Input.action_release("attack")
		await frames(3)
		check("%s: and holding it still charges" % who, h.action == "heavy")
		await frames(60)

	await at_tile(30, 5)
	var pot := prop("pot", spot(28.5, 2.5))
	var h := await beside(pot)
	var s: Node2D = arena.spawn_slime(h.position + Vector2(0, 24))
	s.ai_off = true
	await frames(2)
	check("No lifting with an enemy in striking reach", arena.lift_target == null)
	await tap("attack")
	check("X strikes the enemy instead", h.action == "swing" and arena.carried == null)


## The carrying pictures: which one shows, that hands and object meet, and that nothing waits for them.
func _look() -> void:
	for who in ["dani", "angela"]:
		await at_tile(30, 5)
		if who == "angela":
			arena.swap_hero()
		var pot := prop("pot", spot(28.5, 2.5))
		var h := await beside(pot)
		await tap("attack")
		check("%s: lifting shows the lift" % who, Sprites.pose(h)[0] == "lift", Sprites.pose(h))
		await frames(30)
		check("%s: then stands holding it" % who, Sprites.pose(h)[0] == "carry_idle", Sprites.pose(h))
		var worst := 0.0
		for i in 8:
			h.facing = Vector2.from_angle(i * PI / 4.0)
			await frames(12)
			var hands: Vector2 = Carry.grip(who, Sprites.pose(h))
			var bottom := Vector2(pot.position.x - h.position.x, pot.position.y - pot.high - h.position.y)
			worst = maxf(worst, hands.distance_to(bottom))
		check("%s: it rests in the hands in all eight directions" % who, worst < 0.6, worst)
		h.facing = Vector2.RIGHT
		h.position = spot(26, 5)
		var seen := {}
		var sway := []
		Input.action_press("move_right")
		await frames(10)
		for i in 50:
			var p: Array = Sprites.pose(h)
			seen[p[0]] = true
			sway.append(pot.position.x - h.position.x)
			await frames(1)
		check("%s: walking shows the carry walk, and the pot stays steady" % who, seen.keys() == ["carry_walk"] and sway.max() - sway.min() < 1.5, [seen.keys(), sway.max() - sway.min()])
		Input.action_press("jump")
		await frames(2)
		check("%s: a jump starts at once and shows the carry jump" % who, h.z > 0.0 and Sprites.pose(h)[0] == "carry_jump")
		Input.action_release("jump")
		await until(func(): return h.z <= 0.0, 2.0)
		await tap("attack")
		check("%s: throwing shows the throw" % who, Sprites.pose(h)[0] == "throw" and pot.state == "air", Sprites.pose(h))
		let_go()
		await frames(30)
		check("%s: and then it is over" % who, h.carry == "" and Sprites.pose(h)[0] in ["idle", "walk"])

		pot = prop("pot", spot(33.5, 2.5))
		h = await beside(pot)
		await tap("attack")
		Input.action_press("jump")
		await frames(2)
		check("%s: a jump cuts the lift short" % who, h.z > 0.0 and Sprites.pose(h)[0] == "carry_jump")
		let_go()
		await until(func(): return h.z <= 0.0, 2.0)
		await frames(5)
		await tap("attack")
		check("%s: setting down shows it" % who, Sprites.pose(h)[0] == "set_down", Sprites.pose(h))
		Input.action_press("jump")
		await frames(2)
		check("%s: a jump cuts that short too" % who, h.z > 0.0 and Sprites.pose(h)[0] == "jump")
		let_go()
		await until(func(): return h.z <= 0.0, 2.0)
		await frames(10)
		check("%s: and the pot is still set down" % who, pot.state == "rest" and pot.high == 0.0)


func _hidden_plate() -> void:
	var h := await at_tile(35, 3)
	var l: Node2D = arena.level
	var plate: RefCounted = l.plates.filter(func(p): return p.kind == "step")[0]
	check("The plate is hidden under its pot", plate.hidden and not gate(2))
	var pot := prop("pot", plate.at)
	h = await beside(pot)
	await frames(10)
	check("The pot does not press it", not plate.down)
	await tap("attack")
	await frames(3)
	check("Lifting the pot shows the plate", not plate.hidden and not gate(2))
	await _walk_to(plate.at, 2.0)
	check("Stepping on it opens the door, with the jingle", gate(2) and jingles() == 1)
	await _walk_to(plate.at - Vector2(48, 0), 2.0)
	check("The door stays open afterwards", gate(2))


func _weigh() -> void:
	var h := await at_tile(30, 13)
	var l: Node2D = arena.level
	var plate: RefCounted = l.plates.filter(func(p): return p.at.x > col(24) and p.kind == "weigh")[0]
	await _walk_to(plate.at, 3.0)
	check("Standing on the plate opens the door, with the jingle", gate(3) and jingles() == 1)
	await _walk_to(plate.at + Vector2(0, 48), 3.0)
	await frames(30)
	check("Stepping off shuts it, and the partner does not count", not gate(3))
	await _walk_to(plate.at, 3.0)
	check("Opening it again has no second jingle", gate(3) and jingles() == 0)

	for who in ["dani", "angela"]:
		await at_tile(38, 13)
		if who == "angela":
			arena.swap_hero()
		h = hero()
		arena.tool_display.hold_item(0)
		var stone := prop("stone")
		await _walk_to(stone.position + Vector2(0, -19), 3.0)
		h.facing = Vector2.DOWN
		await frames(2)
		await tap("attack")
		var got: bool = arena.carried == stone
		await _walk_to(spot(38.5, 13.5), 3.0)
		var hp: int = h.hp
		var over := await _jump_at(37.0, Vector2(33.5, 13.5))
		check("%s jumps the pit carrying the stone" % who, got and over and h.hp == hp and arena.carried == stone, h.position / l.tile)
		await _walk_to(plate.at + Vector2(19, 0), 4.0)
		h.facing = Vector2.LEFT
		await tap("attack")
		await frames(20)
		check("%s: the stone settles on the plate and the door opens" % who, stone.position == plate.at and gate(3), [stone.position, plate.at])
		await _walk_to(spot(26, 15), 3.0)
		await frames(20)
		check("%s: it stays open without the hero" % who, gate(3))

	h = await at_tile(38, 13)
	var stone := prop("stone")
	await _walk_to(stone.position + Vector2(0, -19), 3.0)
	h.facing = Vector2.DOWN
	await frames(2)
	await tap("attack")
	var had: bool = arena.carried == stone
	Input.action_press("move_left")
	await until(func(): return h.fall_t > 0.0, 3.0)
	let_go()
	await frames(3)
	check("Falling sends the stone home", had and arena.carried == null and stone.state == "rest" and stone.position == stone.home, stone.position)
	await until(func(): return h.fall_t <= 0.0, 2.0)
	stone.position = spot(34, 13.5)
	h = await beside(stone)
	await tap("attack")
	Input.action_press("move_right")
	await frames(3)
	await tap("attack")
	let_go()
	await frames(40)
	check("A stone thrown at the pit lands past it or comes home", stone.state == "rest" and not l.is_pit(stone.position), stone.position / l.tile)

	for from in [33.5, 38.5]:
		h = await at_tile(30, 15)
		stone = prop("stone")
		var dir := 1.0 if from < 35.0 else -1.0
		h.position = spot(from, 13.5)
		h.facing = Vector2(dir, 0)
		stone.position = h.position + h.facing * 18.0
		await frames(3)
		await tap("attack")
		await frames(25)
		_aim(h.facing)
		await frames(2)
		await tap("attack")
		let_go()
		await frames(40)
		var across: bool = stone.position.x > col(37) if dir > 0.0 else stone.position.x < col(35)
		check("From the middle of the tile by the pit, a throw clears it (%s)" % ("east" if dir > 0.0 else "west"), across and stone.position != stone.home and h.fall_t <= 0.0 and not l.is_pit(h.position), [stone.position / l.tile, h.position / l.tile])


func _heavy() -> void:
	print("      Jingles from the section 3 checks: %d" % jingles())
	var plate: RefCounted = arena.level.plates.filter(func(p): return p.at.x < col(23) and p.kind == "weigh")[0]
	for who in ["dani", "angela"]:
		for first in ["stone", "slimes"]:
			await at_tile(12, 14)
			if who == "angela":
				arena.swap_hero()
			await frames(5)
			check("Room 4 brings three slimes", arena.slimes.size() == 3, arena.slimes.size())
			for s in arena.slimes:
				s.ai_off = true
			if first == "slimes":
				await beat_all()
				check("Beating them is not enough, and there is no jingle", not gate(4) and jingles() == 0)
			var h := await beside(last_stone())
			var stone := last_stone()
			await tap("attack")
			check("%s can lift the stone, %s first" % [who, first], h.who == who and arena.carried == stone)
			h.position = plate.at + Vector2(18, 0)
			h.facing = Vector2.LEFT
			await frames(2)
			await tap("attack")
			await frames(20)
			check("It settles on the plate", stone.position == plate.at)
			if first == "stone":
				check("The plate is not enough while slimes are left, and there is no jingle", arena.slimes.size() == 3 and not gate(4) and jingles() == 0)
				await beat_all()
			check("%s: %s first opens the way to the workshop, with the jingle" % [who, first], gate(4) and jingles() == 1)

	# No room uses a heavy stone now, but maps still can.
	await at_tile(12, 14)
	await beat_all()
	var big := last_stone()
	big.kind = "heavy"
	var h := await beside(big)
	check("A heavy stone is too heavy for Dani", arena.lift_target == big and not arena.can_lift(big))
	await tap("attack")
	check("Dani can't lift it, and doesn't strike it", arena.carried == null and h.action == "")
	await tap("swap")
	h = await beside(big)
	await tap("attack")
	check("Angela can", h.who == "angela" and arena.carried == big)

func _drops() -> void:
	var h := await at_tile(27, 15)
	var stone := prop("stone")
	stone.position = spot(30, 15.5)
	h = await beside(stone)
	await tap("attack")
	await tap("swap")
	await frames(20)
	check("Changing character puts it down", arena.carried == null and stone.state == "rest" and hero().who == "angela", stone.position / arena.level.tile)
	h = await beside(stone)
	await tap("attack")
	var had: bool = arena.carried == stone
	h.safe_t = 0.0
	h.hurt(1, Vector2(-100, 0))
	await frames(30)
	check("Being hit knocks it loose", had and arena.carried == null and stone.state == "rest")
	h = await beside(stone)
	await tap("attack")
	for p in arena.level.plates:
		if p.kind == "step":
			p.down = true
			arena.level.room_at(p.at).stepped = true
	await frames(2)
	h.position = arena.level.middle(Vector2i(31, 10))
	await frames(4)
	check("It can't leave its room", arena.carried == null and stone.position == stone.home, stone.position / arena.level.tile)

	h = await at_tile(27, 15)
	stone = prop("stone")
	stone.position = spot(28, 17)
	h = await beside(stone)
	await tap("attack")
	var s: Node2D = arena.spawn_slime(h.position + Vector2(60, 0))
	s.ai_off = true
	var hp: int = s.hp
	Input.action_press("move_right")
	await frames(2)
	await tap("attack")
	let_go()
	await frames(40)
	check("A thrown stone hurts a slime for 2 and does not break", s.hp == hp - 2 and stone.state == "rest", [hp, s.hp])


## From the start to the workshop door on foot. Slimes are removed by the check, not fought.
func _route() -> void:
	for lead in ["dani", "angela"]:
		await at_tile(3, 4)
		if lead == "angela":
			arena.swap_hero()
		arena.tool_display.hold_item(0)
		var l: Node2D = arena.level
		var ok := await _walk_to(spot(4, 5), 3.0) and await _walk_to(spot(10, 5), 4.0)
		await beat_all()
		ok = ok and await _walk_to(spot(26, 5), 6.0)
		var pot := prop("pot", spot(37.5, 2.5))
		ok = ok and await _walk_to(spot(33, 4), 4.0) and await _walk_to(pot.position + Vector2(0, 19), 4.0)
		hero().facing = Vector2.UP
		await frames(2)
		await tap("attack")
		ok = ok and await _walk_to(pot.home, 2.0)
		hero().facing = Vector2.LEFT
		await tap("attack")
		await frames(15)
		ok = ok and await _walk_to(spot(35, 4), 4.0) and await _walk_to(spot(32, 7), 4.0) and await _walk_to(spot(32, 12.5), 4.0)
		check("%s walks through rooms 1 and 2" % lead, ok, hero().position / l.tile)
		ok = await _walk_to(spot(34, 13.5), 3.0) and await _jump_at(35.0, Vector2(38, 13.5))
		var stone := prop("stone")
		ok = ok and await _walk_to(stone.position + Vector2(0, -19), 3.0)
		hero().facing = Vector2.DOWN
		await frames(2)
		await tap("attack")
		ok = ok and await _walk_to(spot(38.5, 13.5), 3.0) and await _jump_at(37.0, Vector2(33.5, 13.5)) and await _walk_to(spot(28.5, 13.5) + Vector2(19, 0), 4.0)
		hero().facing = Vector2.LEFT
		await tap("attack")
		await frames(20)
		ok = ok and await _walk_to(spot(29.5, 15), 3.0) and await _walk_to(spot(20, 15), 5.0)
		check("%s gets through room 3" % lead, ok and arena.slimes.size() == 3, hero().position / l.tile)
		await beat_all()
		var big := last_stone()
		ok = await _walk_to(big.position + Vector2(0, -20), 4.0)
		hero().facing = Vector2.DOWN
		await frames(2)
		await tap("attack")
		ok = ok and arena.carried == big and await _walk_to(spot(18, 15), 4.0) and await _walk_to(spot(13, 15), 4.0) and await _walk_to(spot(11.5, 12.5) + Vector2(0, 19), 4.0)
		hero().facing = Vector2.UP
		await tap("attack")
		await frames(20)
		check("%s: the stone is on the plate" % lead, gate(4), [ok, big.state, big.position / l.tile, hero().position / l.tile, arena.slimes.size()])
		ok = ok and await _walk_to(spot(8, 15), 4.0) and await _walk_to(spot(3.5, 15), 4.0) and await _walk_to(spot(3.5, 11.6), 4.0)
		check("%s reaches the workshop door" % lead, ok and hero().hp == hero().max_hp, hero().position / l.tile)
		let_go()


## Into the workshop, buy something, and back out.
func _workshop() -> void:
	await at_tile(14, 14)
	await beat_all()
	var big := last_stone()
	big.position = arena.level.plates.filter(func(p): return p.at.x < col(23) and p.kind == "weigh")[0].at
	await frames(3)
	var broken := prop("pot")
	broken.state = "gone"
	arena.gold = 77
	hero().hp = 4
	hero().position = spot(3.5, 12)
	reparent(get_tree().root)
	Input.action_press("move_up")
	await until(func(): return _scene_is("DoorWorkshop"), 3.0)
	let_go()
	await frames(5)
	arena = get_tree().current_scene
	check("The last door leads to Tilly", arena.name == "DoorWorkshop" and arena.tilly != null)
	check("Gold and health come along", arena.gold == 77 and hero().hp == 4, [arena.gold, hero().hp])
	hero().position = arena.TILLY_AT + Vector2(0, 24)
	await frames(3)
	await tap("talk")
	check("X talks to Tilly and opens her shop", arena.shop.active)
	arena.shop.focus = 6
	await tap("shop_ok")
	check("She sells Dani's sword upgrade", arena.tiers["dani"] == 1 and arena.gold < 77, arena.gold)
	var left: int = arena.gold
	await frames(150)
	if shots:
		await snap("d12_shop")
	await tap("shop_back")
	hero().position = Vector2(280, 290)
	if shots:
		await frames(40)
		await snap("d11_workshop")
	Input.action_press("move_down")
	await until(func(): return _scene_is("DoorRooms"), 3.0)
	let_go()
	await frames(5)
	arena = get_tree().current_scene
	check("Her door leads back to the hall", arena.name == "DoorRooms" and arena.level.cell_of(hero().position).x < 6 and arena.level.cell_of(hero().position).y > 10, hero().position / arena.level.tile)
	check("The rooms are as they were left", gate(4) and arena.slimes.is_empty() and arena.props.map(func(p): return p.state).count("gone") == 1)
	check("What was bought is kept", arena.gold == left and arena.weapon_bonus("dani", "swing") == 1 and hero().hp == 4)
	Input.action_press("move_down")
	await frames(20)
	let_go()
	check("Controls work after the trip", hero().position.y > spot(0, 12).y)
	arena.reset()
	await frames(3)
	check("Starting over forgets the upgrades", arena.gold == 0 and arena.weapon_bonus("dani", "swing") == 0 and not gate(4))


func _scene_is(label: String) -> bool:
	var now := get_tree().current_scene
	return now != null and now.name == label


## A picture around the lead, cut from the screen.
func _cut() -> Image:
	await RenderingServer.frame_post_draw
	var all := get_viewport().get_texture().get_image()
	var k := all.get_width() / 480.0
	var at: Vector2 = (arena.get_viewport().get_canvas_transform() * hero().position) + Vector2(0, -22)
	return all.get_region(Rect2i(Vector2i((at - Vector2(30, 35)) * k), Vector2i(Vector2(60, 70) * k)))


## One sheet for each hero: a row for each thing they do, a column for each facing.
func _carry_sheets() -> void:
	for who in ["dani", "angela"]:
		var rows: Array = []
		for what in ["lift1", "lift2", "stand", "step1", "step2", "jump", "down", "throw"]:
			var line: Array = []
			for i in 8:
				await at_tile(30, 15)
				if who == "angela":
					arena.swap_hero()
				var h := hero()
				var thing := prop("stone")
				h.position = spot(30, 15.5)
				h.facing = Vector2.from_angle(PI / 2.0 - i * PI / 4.0)
				thing.position = h.position + h.facing * 18.0
				arena.partner().modulate.a = 0.0
				await frames(3)
				arena._lift(h, thing)
				if what == "lift1":
					await frames(7)
				elif what == "lift2":
					await frames(12)
				else:
					await frames(30)
				if what.begins_with("step"):
					_aim(h.facing)
					await until(func(): return Sprites.pose(h)[0] == "carry_walk" and Sprites.pose(h)[2] == (0 if what == "step1" else 2) and h.position.distance_to(spot(30, 15.5)) > 12.0, 2.0)
				elif what == "jump":
					Input.action_press("jump")
					await frames(12)
				elif what == "down":
					await tap("attack")
					await frames(6)
				elif what == "throw":
					_aim(h.facing)
					await frames(3)
					await tap("attack")
				arena.partner().visible = false
				line.append(await _cut())
				arena.partner().visible = true
				let_go()
			rows.append(line)
		var cell: Vector2i = rows[0][0].get_size()
		var sheet := Image.create(cell.x * 8, cell.y * rows.size(), false, rows[0][0].get_format())
		for y in rows.size():
			for x in 8:
				sheet.blit_rect(rows[y][x], Rect2i(Vector2i.ZERO, cell), Vector2i(x * cell.x, y * cell.y))
		sheet.save_png("user://shots/carry_%s.png" % who)


func _take_shots() -> void:
	DirAccess.make_dir_recursive_absolute("user://shots")
	await _carry_sheets()
	await at_tile(4, 4)
	await frames(40)
	await snap("d1_start")
	var h := await at_tile(12, 4)
	for s in arena.slimes:
		s.ai_off = true
	await frames(30)
	await snap("d2_fight")
	await at_tile(33, 4)
	h = await beside(prop("pot", spot(37.5, 2.5)))
	await frames(40)
	await snap("d3_pots")
	await tap("attack")
	await frames(20)
	await snap("d4_carry_and_plate")
	await at_tile(30, 15)
	await frames(40)
	await snap("d5_weigh")
	var stone := prop("stone")
	stone.position = spot(28.5, 13.5)
	await frames(30)
	await snap("d6_weighed")
	h = await at_tile(14, 14)
	await beat_all()
	h = await beside(last_stone())
	await frames(60)
	await snap("d7_last_stone")
	await tap("attack")
	Input.action_press("move_left")
	await frames(20)
	await snap("d8_carries")
	let_go()
	await at_tile(3, 13)
	await frames(60)
	await snap("d9_hall")
	await tap("pause")
	await snap("d10_pause")
	await tap("pause")
	await _workshop()
