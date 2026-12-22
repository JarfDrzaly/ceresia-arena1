extends Node

var arena: Node2D
var checks := 0
var failed := 0

func _ready() -> void:
	await get_tree().physics_frame
	await run()
	print("Live tool and contextual input checks: ", checks-failed, "/", checks)
	get_tree().quit(1 if failed else 0)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func check(label: String, ok: bool) -> void:
	checks += 1
	if not ok:
		failed += 1
	print("PASS " if ok else "FAIL ",label)

func key_state(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)

func key(code: Key) -> void:
	var press := InputEventKey.new()
	press.physical_keycode = code
	press.pressed = true
	Input.parse_input_event(press)
	await frames(3)
	var release := InputEventKey.new()
	release.physical_keycode = code
	Input.parse_input_event(release)
	await frames(2)

func joy(button: JoyButton) -> void:
	var press := InputEventJoypadButton.new()
	press.device = 0
	press.button_index = button
	press.pressed = true
	Input.parse_input_event(press)
	await frames(3)
	var release := InputEventJoypadButton.new()
	release.device = 0
	release.button_index = button
	Input.parse_input_event(release)
	await frames(2)

func axis(which: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = 0
	event.axis = which
	event.axis_value = value
	Input.parse_input_event(event)

func rt() -> void:
	var event := InputEventJoypadMotion.new()
	event.device = 0
	event.axis = JOY_AXIS_TRIGGER_RIGHT
	event.axis_value = 1.0
	Input.parse_input_event(event)
	await frames(3)
	var release := InputEventJoypadMotion.new()
	release.device = 0
	release.axis = JOY_AXIS_TRIGGER_RIGHT
	release.axis_value = 0.0
	Input.parse_input_event(release)
	await frames(2)

func stand_at(i: int, plus: bool) -> void:
	arena.lead().position = arena.tool_display.stand(i,plus)
	await frames(3)

func run() -> void:
	var display: Node2D = arena.tool_display
	# ACTUAL native input events: touch without selecting from a menu, then R.
	var hero: Node2D = arena.lead()
	hero.position = display.stand(0,false) + Vector2(0,22)
	var move := InputEventKey.new()
	move.physical_keycode = KEY_W
	move.pressed = true
	Input.parse_input_event(move)
	await frames(15)
	var stop := InputEventKey.new()
	stop.physical_keycode = KEY_W
	Input.parse_input_event(stop)
	await frames(3)
	check("Walking into a stand equips the base bomb pouch", display.selected == Vector2i(0,0) and display.bombs == 3)
	hero.position = Vector2(216,105)
	hero.facing = Vector2.DOWN
	await frames(3)
	await key(KEY_R)
	check("Base R places a lit bomb without exploding immediately", display.bomb_left > 1.5 and not display.wall_open and display.bombs == 2)
	await frames(18)
	await key(KEY_R)
	check("Base bomb cannot be picked up", not display.bomb_carry and display.bombs == 2)
	await frames(145)
	check("Placed bomb detonates late and breaks the cracked wall", display.wall_open and display.bomb_left == 0.0)
	check("R never restarts Arena2", hero.position.distance_to(Vector2(216,105)) < 10 and arena.npcs.size() == 3)
	await stand_at(0,true)
	check("Touching the upgraded bomb stand adds storage", display.selected == Vector2i(0,1) and display.bombs == 5)
	hero.position = Vector2(244,103)
	hero.facing = Vector2.RIGHT
	await key(KEY_R)
	await frames(18)
	await key(KEY_R)
	check("Upgraded R lifts a live bomb", display.bomb_carry and display.bomb_left > 0 and display.bombs == 4)
	await frames(18)
	var fuse: float = display.bomb_left
	var toss_start: Vector2 = display.bomb_pos
	await key(KEY_R)
	check("R throws the carried bomb without resetting the fuse", not display.bomb_carry and display.throw_left > 0 and display.bomb_left < fuse)
	await frames(24)
	check("Thrown bomb travels and lands before it detonates", display.throw_left == 0.0 and display.bomb_pos.x > toss_start.x + 25 and display.bomb_left > 0.0)
	await stand_at(1,false)
	await frames(18)
	hero.position = Vector2(281,132)
	hero.facing = Vector2.RIGHT
	await key(KEY_R)
	check("The hook head moves out before the hero moves", display.hook_tip.x > 281 and display.hook_tip.x < 318 and hero.position == Vector2(281,132))
	await frames(9)
	check("Stone ring reels the hero along the visible chain", display.hook_phase == "reel" and hero.position.x > 281 and hero.position.x < 318)
	await frames(25)
	check("Base Latchline finishes the crossing at the marked ring", hero.position.distance_to(Vector2(318,132)) < 2 and not display.hooking())
	hero.position = Vector2(330,132)
	hero.facing = Vector2.RIGHT
	await key(KEY_R)
	await frames(6)
	check("Base Latchline stuns the dummy without pulling it", display.stun > 1.2 and display.dummy == Vector2(354,132))
	await frames(15)
	await stand_at(1,true)
	hero.position = Vector2(328,132)
	hero.facing = Vector2.RIGHT
	await key(KEY_R)
	await frames(4)
	check("Upgraded Latchline starts a roughly three-second stun", display.stun > 2.8 and display.hook_phase == "pull")
	await frames(16)
	check("Upgraded hook reels the dummy closer over time", display.dummy.distance_to(hero.position) < 19 and display.stun > 2.45)
	await frames(18)
	hero.position = Vector2(228,204)
	hero.facing = Vector2.RIGHT
	var slime: Node2D = arena.slimes[0]
	slime.position = Vector2(278,204)
	slime.ai_off = true
	await key(KEY_R)
	await frames(32)
	check("Upgraded Latchline reels in a real slime as well", slime.frozen_t > 2.4 and slime.position.distance_to(hero.position) < 25)
	await stand_at(1,false)
	hero.position = Vector2(228,204)
	hero.facing = Vector2.RIGHT
	slime.position = Vector2(275,204)
	slime.frozen_t = 0.0
	await key(KEY_R)
	await frames(20)
	check("Base hook stuns a live slime without moving it", slime.frozen_t > 1.0 and slime.position == Vector2(275,204))
	await frames(22)
	slime.position = Vector2(420,210)
	hero.position = Vector2(255,207)
	hero.facing = Vector2.UP
	await key(KEY_R)
	await frames(65)
	check("A missed hook retracts without moving the player", not display.hooking() and hero.position == Vector2(255,207))
	# Reach: one target just past the old range and one past the new range, for each version.
	for plus in [false,true]:
		var label := "Plus" if plus else "Base"
		var near := 330.0 if plus else 160.0
		var far := 360.0 if plus else 185.0
		await stand_at(1,plus)
		await frames(15)
		hero.position = Vector2(180,204)
		hero.facing = Vector2.RIGHT
		slime.position = Vector2(180+near,204)
		slime.frozen_t = 0.0
		await key(KEY_R)
		await frames(110 if plus else 35)
		check(label + " Latchline reaches " + ("rock to rock" if plus else "from the left rocks to the middle"), slime.frozen_t > 0.5 and (slime.position.distance_to(hero.position) < 25 if plus else slime.position == Vector2(340,204)))
		await frames(45)
		slime.position = Vector2(180+far,204)
		slime.frozen_t = 0.0
		hero.position = Vector2(180,204)
		hero.facing = Vector2.RIGHT
		await key(KEY_R)
		await frames(10)
		var out: bool = display.hooking() and display.hook_tip.x > 180
		await frames(95)
		check(label + " Latchline still misses and retracts beyond its range", out and not display.hooking() and slime.frozen_t == 0.0 and slime.position == Vector2(180+far,204) and hero.position == Vector2(180,204))
	for plus in [false,true]:
		await stand_at(1,plus)
		await frames(15)
		hero.position = Vector2(172,132)
		hero.facing = Vector2.RIGHT
		await key(KEY_R)
		await frames(4)
		var waited: bool = display.hook_phase == "fire" and hero.position.x == 172
		await frames(75)
		check(("Plus" if plus else "Base") + " Latchline crosses the gap from beside the left rock", waited and hero.position.distance_to(Vector2(318,132)) < 2)
	# Plus, with a rock between the target and the hero: the chain stops at the rock.
	await stand_at(1,true)
	await frames(15)
	hero.position = Vector2(120,290)
	hero.facing = Vector2.RIGHT
	slime.position = Vector2(220,290)
	slime.frozen_t = 0.0
	await key(KEY_R)
	await frames(40)
	check("Rocks stop the chain", not display.hooking() and slime.frozen_t == 0.0)
	# A rock beside the hero holds the pulled slime back; the hook must still let go.
	hero.position = Vector2(172,276)
	hero.facing = Vector2.RIGHT
	slime.position = Vector2(400,276)
	await key(KEY_R)
	await frames(120)
	check("A pull always ends and frees the hero", not display.hooking() and slime.position.x < 260)
	slime.position = Vector2(420,210)
	await stand_at(2,false)
	hero.position = Vector2(415,146)
	hero.facing = Vector2.UP
	key_state(KEY_R,true)
	await frames(12)
	check("Springheels wind up in place first", display.running() and display.run_wind > 0 and hero.position == Vector2(415,146))
	await frames(11)
	check("Springheels start moving frame by frame instead of jumping ahead", hero.position.y < 146 and hero.position.y > 133 and hero.z == 0)
	await frames(21)
	check("Held R with no direction runs straight past the fragile floor", hero.position.x == 415 and hero.position.y < 103 and display.running() and hero.z == 0)
	await frames(10)
	key_state(KEY_R,false)
	await frames(4)
	check("Releasing R stops the run", not display.running() and hero.vel == Vector2.ZERO)
	# Base dashes in a straight line, whatever the stick does, and can jump.
	await stand_at(2,false)
	await frames(15)
	hero.position = Vector2(220,200)
	hero.facing = Vector2.RIGHT
	key_state(KEY_R,true)
	await frames(38)
	key_state(KEY_S,true)
	await frames(15)
	key_state(KEY_S,false)
	check("Base dash ignores the stick and stays straight", display.running() and hero.position.y == 200 and hero.vel.normalized().is_equal_approx(Vector2.RIGHT))
	key_state(KEY_SPACE,true)
	await frames(4)
	key_state(KEY_SPACE,false)
	var base_vz: float = hero.vz
	check("Base jumps mid-dash at full speed", display.running() and hero.z > 0 and hero.vel.length() > 190)
	key_state(KEY_R,false)
	await frames(45)
	check("Base dash stops on landing after release", not display.running() and hero.z == 0 and hero.vel == Vector2.ZERO)
	await stand_at(2,true)
	await frames(15)
	hero.position = Vector2(220,200)
	hero.facing = Vector2.RIGHT
	key_state(KEY_R,true)
	await frames(38)
	var speed: float = hero.vel.length()
	key_state(KEY_S,true)
	await frames(6)
	var mid: Vector2 = hero.vel.normalized()
	check("Plus run starts curving right away", mid.y > 0.3 and mid.x > 0.3)
	await frames(14)
	check("Plus run finishes the turn at full speed", display.running() and hero.vel.normalized().is_equal_approx(Vector2.DOWN) and hero.vel.length() >= speed and speed > 190)
	key_state(KEY_S,false)
	var x: float = hero.position.x
	var y: float = hero.position.y
	await frames(10)
	check("Plus run keeps its new heading with the stick neutral", display.running() and hero.position.x == x and hero.position.y > y + 25)
	key_state(KEY_W,true)
	await frames(34)
	key_state(KEY_W,false)
	check("Plus run can reverse without releasing", display.running() and hero.vel.normalized().is_equal_approx(Vector2.UP))
	key_state(KEY_SPACE,true)
	await frames(4)
	key_state(KEY_SPACE,false)
	check("Plus jumps mid-run at full speed, higher than base", display.running() and hero.z > 0 and hero.vel.length() > 190 and hero.vz > base_vz + 30)
	key_state(KEY_R,false)
	y = hero.position.y
	await frames(8)
	check("Releasing R in mid-air carries the jump through", hero.z > 0 and hero.position.y < y - 20)
	await frames(45)
	check("The carried jump stops on landing", hero.z == 0 and not display.running() and hero.vel == Vector2.ZERO)
	# The same steering on a controller: left stick and right trigger held together.
	await stand_at(2,true)
	await frames(15)
	hero.position = Vector2(220,200)
	hero.facing = Vector2.RIGHT
	axis(JOY_AXIS_TRIGGER_RIGHT,1.0)
	axis(JOY_AXIS_LEFT_X,1.0)
	await frames(33)
	axis(JOY_AXIS_LEFT_X,0.0)
	axis(JOY_AXIS_LEFT_Y,1.0)
	await frames(20)
	check("Left stick steers the run while RT is held", display.running() and hero.vel.normalized().is_equal_approx(Vector2.DOWN))
	axis(JOY_AXIS_LEFT_Y,0.0)
	axis(JOY_AXIS_TRIGGER_RIGHT,0.0)
	await frames(4)
	check("Letting go of RT stops the steered run", not display.running())
	await stand_at(2,true)
	await frames(15)
	hero.position = Vector2(220,200)
	hero.facing = Vector2.RIGHT
	key_state(KEY_R,true)
	await frames(4)
	key_state(KEY_A,true)
	await frames(4)
	key_state(KEY_A,false)
	check("The stick aims the dash during the wind-up", display.run_wind > 0 and hero.facing.is_equal_approx(Vector2.LEFT))
	await frames(80)
	check("Dashing into the wall bounces back and ends the run", not display.running() and hero.position.x > 26 and hero.position.x < 60)
	key_state(KEY_R,false)
	await frames(20)
	hero.position = Vector2(255,139)
	hero.facing = Vector2.RIGHT
	key_state(KEY_R,true)
	await frames(22)
	key_state(KEY_SPACE,true)
	await frames(4)
	key_state(KEY_SPACE,false)
	await frames(50)
	key_state(KEY_R,false)
	await frames(4)
	check("The running jump does not clear the Latchline gap", hero.position.x < 290 and hero.z == 0 and not display.running())
	await stand_at(2,false)
	var origin := Vector2(450,165)
	hero.position = origin
	hero.facing = Vector2.UP
	key_state(KEY_R,true)
	await frames(36)
	key_state(KEY_R,false)
	await frames(4)
	var base_run: Vector2 = hero.position
	await stand_at(2,true)
	hero.position = origin
	hero.facing = Vector2.UP
	key_state(KEY_R,true)
	await frames(36)
	key_state(KEY_R,false)
	await frames(4)
	check("Upgraded Springheels run exactly like base, even on the hill", hero.position.distance_to(base_run) < 0.1 and hero.z == 0)
	hero.position = Vector2(468,184)
	await joy(JOY_BUTTON_A)
	check("The plus version boosts a separate A-button jump", hero.z > 0 and hero.vz > 145 and not display.running())
	await frames(80)
	await stand_at(3,true)
	await rt()
	check("Controller right trigger starts the upgraded shared lantern", display.lantern and display.radius() == 70)
	await frames(18)
	await key(KEY_R)
	check("R toggles the lantern off", not display.lantern)
	await stand_at(3,false)
	await key(KEY_R)
	check("Base lantern can be selected and used", display.lantern and display.radius() == 40)
	await joy(JOY_BUTTON_LEFT_STICK)
	check("Clicking left stick does not activate a tool or open the workshop", display.lantern and arena.visible)
	hero.position = arena.npcs[1].position + Vector2(20,0)
	await frames(3)
	await key(KEY_X)
	check("Keyboard X opens RNPC’s no-portrait line instead of striking", arena.dialogue.active and arena.dialogue.portrait_id() == "" and hero.action == "")
	await key(KEY_X)
	check("Keyboard X also finishes typing so dialogue can advance", not arena.dialogue.typing())
	arena.dialogue.close()
	hero.position = arena.npcs[2].position + Vector2(-20,0)
	await frames(3)
	await joy(JOY_BUTTON_X)
	check("Controller X opens Tilly’s original line", arena.dialogue.active and arena.dialogue.portrait_id() == "T")
	arena.dialogue.close()
	hero.position = Vector2(240,210)
	await frames(3)
	await joy(JOY_BUTTON_X)
	check("Controller X strikes outside NPC range", not arena.dialogue.active and hero.action == "swing")
	await frames(45)
	await key(KEY_BACKSPACE)
	check("Backspace resets tools; it is no longer R", display.selected == Vector2i(-1,0) and not display.wall_open)
