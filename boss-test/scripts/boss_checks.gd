extends Node
## Plays the boss test through simulated input.
## godot --headless --fixed-fps 60 --path . -- --boss-selftest
## With --boss-shots it saves pictures to user://boss_shots instead.

const T = preload("res://scripts/tuning.gd")

var arena: Node2D
var shots := false
var checks := 0
var failed := 0


func _ready() -> void:
	await frames(3)
	if shots:
		await take_shots()
	else:
		await run()
		print("Boss test checks: ", checks - failed, "/", checks)
	get_tree().quit(1 if failed else 0)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func check(label: String, ok: bool) -> void:
	checks += 1
	if not ok:
		failed += 1
	print("PASS " if ok else "FAIL ", label)


func tap(action: String, n := 3) -> void:
	Input.action_press(action)
	await frames(n)
	Input.action_release(action)
	await frames(2)


func axis(which: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = 0
	e.axis = which
	e.axis_value = value
	Input.parse_input_event(e)


func trigger(which: JoyAxis) -> void:
	axis(which, 1.0)
	await frames(3)
	axis(which, 0.0)
	await frames(2)


## Holds a direction for up to `limit` frames, stopping once a doorway takes over.
func walk(action: String, limit: int) -> void:
	Input.action_press(action)
	for i in limit:
		await frames(1)
		if arena.fade > 0.0:
			break
	Input.action_release(action)
	await frames(1)


func take(i: int, plus: bool) -> void:
	arena.lead().position = arena.tool_display.stand(i, plus)
	await frames(3)


func all_items() -> void:
	arena.reset()
	arena.enter("items", Vector2(240, 280), Vector2.UP)
	for i in 4:
		await take(i, true)


## Straight into the fight with every plus item and a dragon that waits.
func fight(gap := 150.0) -> Node2D:
	await all_items()
	arena.enter("dragon", Vector2(400 - gap, 220), Vector2.RIGHT)
	arena.dragon.ai_off = true
	arena.damage_log.clear()
	await frames(2)
	return arena.dragon


func hold_kind(i: int) -> void:
	for n in 4:
		if arena.tool_display.selected.x == i:
			return
		await tap("swap_item")


func run() -> void:
	var tools: Node2D = arena.tool_display
	check("Starts in the first room with no items", arena.room == "start" and tools.level == [-1, -1, -1, -1])
	await trigger(JOY_AXIS_TRIGGER_LEFT)
	check("LT with no items is harmless", tools.selected.x == -1)
	await walk("move_up", 200)
	check("Walking into the doorway starts a fade", arena.fade > 0.0 and arena.room == "start")
	await frames(50)
	check("The fade ends in the items room, inside its bottom door", arena.room == "items" and arena.fade == 0.0 and arena.curtain.color.a == 0.0 and arena.lead().position.distance_to(Vector2(240, 278)) < 12.0)
	await walk("move_down", 60)
	await frames(50)
	check("The same door leads back to the first room", arena.room == "start" and arena.lead().position.y < 80.0)
	await walk("move_up", 60)
	await frames(50)

	var near_door := Vector2(430, 215)
	arena.lead().position = near_door
	await walk("move_right", 40)
	check("The dragon's door is shut without the items", arena.room == "items" and arena.fade == 0.0 and arena.locked(arena.ROOMS["items"]["doors"][1]))
	await take(0, false)
	check("Touching an item takes it and holds it", tools.selected == Vector2i(0, 0) and tools.bombs == 3 and not tools.on_stand(0, 0))
	await take(0, true)
	check("Plus replaces the base item", tools.selected == Vector2i(0, 1) and tools.level[0] == 1 and tools.bombs == 5)
	await take(1, false)
	await take(2, false)
	check("Still shut with three items", not tools.has_all())
	await take(3, true)
	check("Opens with one of each", tools.has_all())
	await take(1, true)
	await take(2, true)
	check("Every upgrade can be taken", tools.level == [1, 1, 1, 1])
	var seen := []
	for i in 4:
		await trigger(JOY_AXIS_TRIGGER_LEFT)
		seen.append(tools.selected.x)
	check("LT goes through all four items in turn", seen == [3, 0, 1, 2])
	check("LT keeps the upgrades", tools.selected == Vector2i(2, 1))
	for i in 3:
		arena.lead().position = arena.pickups[i].position
		await frames(5)
	check("Heart, magic and spell upgrades work here", arena.heroes[0].max_hp == T.START_HP + 2 and arena.heroes[0].max_mp == T.START_MP + 2 and arena.rank == 2)
	arena.lead().position = near_door
	await walk("move_right", 60)
	await frames(50)
	check("The right door leads to the dragon", arena.room == "dragon" and is_instance_valid(arena.dragon) and arena.lead().position.x < 80.0)
	check("Items and upgrades come along", tools.level == [1, 1, 1, 1] and arena.heroes[0].max_hp == T.START_HP + 2)
	await walk("move_left", 40)
	check("The way back is shut during the fight", arena.room == "dragon" and arena.fade == 0.0)

	# The dragon's own routine, left to run. Step in close for its second move.
	var states := {}
	var tell := {"breath": 0, "coil": 0, "rise": 0}
	for i in 2400:
		await frames(1)
		var boss: Node2D = arena.dragon
		arena.lead().hp = arena.lead().max_hp
		if boss.moves % 3 == 1 and boss.state == "rest":
			arena.lead().position = boss.position + Vector2(-60, 0)
		states[boss.state] = true
		if tell.has(boss.state):
			tell[boss.state] += 1
		if states.size() == 7:
			break
	check("All three moves come up on their own", states.size() == 7)
	check("Each move warns for at least half a second", tell["breath"] >= 30 and tell["coil"] >= 30 and tell["rise"] >= 30)

	var d: Node2D = await fight()
	var hero: Node2D = arena.lead()
	d.ai_off = false
	d._go("breath", d.BREATH_TELL)
	await frames(57)
	var shot: Node2D = null
	for e in arena.effects:
		if e.get("is_shot"):
			shot = e
	check("The fireball leaves the dragon toward the hero", shot != null and shot.dir.x < -0.9)
	d.ai_off = true
	await frames(90)
	check("A fireball costs one heart", hero.hp == T.START_HP - 1)
	d = await fight()
	d.aim = Vector2.LEFT
	d._fire()
	await walk("move_down", 20)
	await frames(90)
	check("Sidestepping avoids the fireball", hero.hp == T.START_HP)
	d = await fight()
	d.aim = Vector2.LEFT
	d._fire()
	for i in 120:
		await frames(1)
		var close := false
		for e in arena.effects:
			close = close or (e.get("is_shot") and e.position.x - hero.position.x < 34.0)
		if close:
			break
	await tap("jump")
	await frames(50)
	check("Jumping avoids the fireball", hero.hp == T.START_HP)
	d = await fight()
	hero.position = Vector2(120, 130)
	d.position = Vector2(300, 130)
	d.aim = Vector2.LEFT
	d._fire()
	await frames(120)
	check("Rocks block the fireball", hero.hp == T.START_HP)

	d = await fight(50.0)
	d.ai_off = false
	d._go("spin", d.SPIN_TIME)
	await frames(24)
	d.ai_off = true
	check("The tail spin hits once up close", hero.hp == T.START_HP - 1)
	d = await fight(100.0)
	d.ai_off = false
	d._go("spin", d.SPIN_TIME)
	await frames(24)
	check("Backing off avoids the tail spin", hero.hp == T.START_HP)
	d = await fight(50.0)
	d.ai_off = false
	d._go("coil", 0.12)
	await tap("jump", 2)
	await frames(30)
	check("Jumping clears the tail spin", hero.hp == T.START_HP)

	d = await fight(240.0)
	var far: float = d.position.distance_to(hero.position)
	d.ai_off = false
	d.take_off(hero.position - d.position)
	await frames(70)
	check("It really leaves the ground", d.z > 25.0)
	arena.damage_log.clear()
	d.take_hit(1, Vector2.ZERO)
	check("It can't be hit in the air", arena.damage_log.is_empty())
	await frames(60)
	d.ai_off = true
	check("It flies toward a hero far away", d.z == 0.0 and d.position.distance_to(hero.position) < far - 100.0)
	d = await fight(60.0)
	d.ai_off = false
	d.take_off(hero.position - d.position)
	await frames(130)
	d.ai_off = true
	check("It flies away from a hero up close", d.z == 0.0 and d.position.distance_to(hero.position) > 150.0)
	d = await fight()
	d.position = hero.position + Vector2(10, 0)
	d.fly_to = d.position
	d.z = 30.0
	d.ai_off = false
	d._go("drop", 0.1)
	await frames(20)
	d.ai_off = true
	check("Landing on the hero hurts and pushes clear", hero.hp == T.START_HP - 1 and hero.position.distance_to(d.position) >= 29.0)

	d = await fight(45.0)
	await tap("attack")
	await frames(30)
	check("Dani's sword does 1", arena.damage_log == [1])
	d = await fight(90.0)
	await walk("move_right", 60)
	check("The dragon is solid", hero.position.distance_to(d.position) >= 29.0 and hero.position.x < 380.0)
	d = await fight(60.0)
	await hold_kind(1)
	await tap("use_tool")
	await frames(40)
	check("Latchline stuns the dragon without moving it", d.frozen_t > 1.0 and d.position == Vector2(400, 220) and not tools.hooking())
	d.frozen_t = 0.0
	await tap("use_tool")
	await frames(40)
	check("It can't be stunned over and over", d.frozen_t <= 0.0)
	d = await fight(40.0)
	await hold_kind(0)
	await tap("use_tool")
	hero.position = Vector2(250, 220)
	check("A bomb is used up", tools.bombs == 4)
	await frames(160)
	check("Bombs hurt the dragon", arena.damage_log == [2])
	await frames(190)
	check("Bombs refill on their own", tools.bombs == 5)
	d = await fight(140.0)
	await hold_kind(2)
	axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await frames(80)
	axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await frames(20)
	check("Dashing into the dragon bounces off safely", not tools.running() and hero.position.x > 300.0 and hero.position.distance_to(d.position) >= 29.0 and hero.hp == T.START_HP)
	d = await fight()
	hero.position = Vector2(320, 200)
	hero.facing = Vector2.UP
	await hold_kind(1)
	await tap("use_tool")
	await frames(90)
	check("Latchline rings pull the hero across the room", hero.position.distance_to(Vector2(320, 45)) < 3.0)
	await hold_kind(3)
	await tap("use_tool")
	check("The lantern lights", tools.lantern)

	d = await fight(60.0)
	for h in arena.heroes:
		h.safe_t = 0.0
		h.hp = 1
	arena.lead().hurt(1, Vector2.ZERO)
	arena.lead().safe_t = 0.0
	arena.lead().hurt(1, Vector2.ZERO)
	await frames(150)
	check("Both down restarts at the dragon's door with items kept", arena.room == "dragon" and arena.lead().position.x < 80.0 and tools.level == [1, 1, 1, 1] and arena.heroes[0].hp == arena.heroes[0].max_hp and arena.dragon.hp == arena.dragon.MAX_HP)
	arena.dragon.ai_off = true
	arena.dragon.hp = 1
	arena.lead().position = arena.dragon.position + Vector2(-45, 0)
	arena.lead().facing = Vector2.RIGHT
	await tap("attack")
	await frames(40)
	check("The dragon can be beaten, and the door opens", arena.beaten and arena.slimes.is_empty() and not arena.locked(arena.ROOMS["dragon"]["doors"][0]))
	arena.lead().position = Vector2(60, 215)
	await walk("move_left", 60)
	await frames(50)
	check("You can walk back out afterwards", arena.room == "items")
	await tap("restart")
	check("View starts the whole test over", arena.room == "start" and tools.level == [-1, -1, -1, -1] and arena.rank == 1 and not arena.beaten)


func snap(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://boss_shots/%s.png" % file)


func take_shots() -> void:
	DirAccess.make_dir_recursive_absolute("user://boss_shots")
	await frames(30)
	await snap("1_start")
	arena.enter("items", Vector2(240, 278), Vector2.UP)
	await frames(30)
	await snap("2_items")
	await take(0, true)
	await frames(50)
	await snap("3_took_bombs")
	var d: Node2D = await fight(130.0)
	d.ai_off = false
	d._go("breath", d.BREATH_TELL)
	await frames(50)
	await snap("4_breath")
	await frames(34)
	await snap("5_fireball")
	d = await fight(90.0)
	d.ai_off = false
	d._go("coil", d.SPIN_TELL)
	await frames(30)
	await snap("6_coil")
	await frames(30)
	await snap("7_spin")
	d = await fight(200.0)
	d.ai_off = false
	d.take_off(arena.lead().position - d.position)
	await frames(75)
	await snap("8_fly")
	arena.paused = true
	await frames(3)
	await snap("9_pause")
