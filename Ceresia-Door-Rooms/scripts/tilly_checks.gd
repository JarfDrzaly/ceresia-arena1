extends Node
## Plays Tilly's workshop through the real input actions and checks the results.
##   godot --headless --fixed-fps 60 --path . -- --tilly-selftest
## With --tilly-shots instead (and without --headless), it saves pictures to user://shots.

const T = preload("res://scripts/tuning.gd")
const Bestiary = preload("res://scripts/bestiary.gd")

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
	_enemy_data()
	await _opening()
	await _blank_slots()
	await _tools()
	await _amulets()
	await _weapons()
	await _animation()
	await _start_over()
	print("Tilly's workshop checks: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


func check(label: String, ok: bool, info: Variant = "") -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", label, info])


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func tap(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(2)


func press_pad(button: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		e.pressure = 1.0 if down else 0.0
		Input.parse_input_event(e)
		await frames(3)


## A fresh room with the lead beside Tilly.
func fresh() -> void:
	arena.reset()
	arena.lead().position = arena.TILLY_AT + Vector2(0, 20)
	await frames(3)


func open_shop() -> void:
	arena.lead().position = arena.TILLY_AT + Vector2(0, 20)
	await frames(3)
	await tap("talk")


func own_all() -> void:
	arena.tool_display.owned = [true, true, true, true]


func pick(id: String) -> void:
	for i in arena.shop.slots.size():
		if arena.shop.slots[i]["id"] == id:
			arena.shop.focus = i


func purchase(id: String) -> void:
	pick(id)
	await tap("shop_ok")
	if arena.shop.show_t >= 0.0:
		await tap("shop_ok")   # skip the animation


func _enemy_data() -> void:
	var all := Bestiary.all()
	check("All 33 enemies load", all.size() == 33, all.size())
	var ids := {}
	var bad := []
	var levels: Dictionary = Bestiary.rules()["hostility"]
	for e in all:
		ids[e["id"]] = true
		if e["hp"] <= 0 or e["damage"] <= 0 or e["movement"] == "" or e["placement"] == "" or e["color"] == e["difficulty"] or not levels.has(e["hostility"]):
			bad.append(e["name"])
	check("Every enemy has its own id", ids.size() == 33)
	check("Every enemy has complete data", bad.is_empty(), bad)
	var parts := ["field_and_dungeon", "possessed_guard_section", "boss_and_antagonist"].map(func(s): return Bestiary.in_section(s).size())
	check("20 field, 4 guard section and 9 boss entries", parts == [20, 4, 9], parts)
	var limits: Dictionary = Bestiary.rules()["regular_enemies"]
	var outside := all.filter(func(e): return e["section"] != "boss_and_antagonist" and (e["hp"] < limits["hp"][0] or e["hp"] > limits["hp"][1] or e["damage"] > limits["damage"][1]))
	check("Regular enemies stay in 3 to 12 HP and 1 to 4 damage", outside.is_empty(), outside.map(func(e): return e["name"]))
	var fish := Bestiary.find("shard_changed_fish")
	check("One enemy can be looked up", fish.get("hp") == 50 and fish.get("damage") == 3 and fish.get("hostility") == "H3", fish)
	check("Text with symbols reads correctly", Bestiary.find("kilnback")["placement"] == "Fire Dungeon · marked encounter")


func _opening() -> void:
	await fresh()
	check("Tilly can be talked to", arena.talk_target == arena.tilly)
	await tap("talk")
	check("Talking opens the shop", arena.shop.active)
	var was: Vector2 = arena.lead().position
	Input.action_press("move_down")
	await frames(20)
	Input.action_release("move_down")
	await frames(2)
	check("Heroes stand still while it is open", arena.lead().position == was)
	await tap("shop_back")
	await frames(3)
	check("Back closes it, without casting", not arena.shop.active and arena.lead().action == "" and arena.lead().mp == T.START_MP)
	await press_pad(JOY_BUTTON_X)
	check("Controller X opens it", arena.shop.active)
	arena.gold = 500
	pick("sword")
	await press_pad(JOY_BUTTON_A)
	check("Controller A buys", arena.tiers["dani"] == 1)
	await press_pad(JOY_BUTTON_A)
	await press_pad(JOY_BUTTON_B)
	await frames(3)
	check("Controller B leaves", not arena.shop.active)
	await open_shop()
	pick("sword")
	var e := InputEventJoypadMotion.new()
	e.axis = JOY_AXIS_LEFT_X
	e.axis_value = 0.9
	Input.parse_input_event(e)
	await frames(4)
	e = e.duplicate()
	e.axis_value = 0.0
	Input.parse_input_event(e)
	await frames(3)
	check("The left stick moves the choice one step", arena.shop.slots[arena.shop.focus]["id"] == "hammer")
	await tap("shop_back")


func _blank_slots() -> void:
	await fresh()
	await open_shop()
	var shop: Control = arena.shop
	check("No tools found: the four tool slots are blank", [0, 1, 2, 3].all(func(i): return not shop.revealed(i)))
	check("The choice starts on a filled slot", shop.focus == 4, shop.focus)
	await tap("move_up")
	check("Up skips the blank slots", shop.focus == 6, shop.focus)
	await tap("shop_back")
	arena.lead().position = arena.TOOL_SPOTS[1]
	await frames(80)
	check("Walking onto the Latchline finds it", arena.tool_display.owned == [false, true, false, false], arena.tool_display.owned)
	await open_shop()
	check("Only its slot appears", [0, 1, 2, 3].map(func(i): return shop.revealed(i)) == [false, true, false, false])
	pick("magic")
	await tap("move_up")
	check("It can be reached", shop.focus == 1, shop.focus)
	await tap("move_left")
	check("The blank one beside it can't", shop.focus == 1, shop.focus)
	await tap("shop_back")


func _tools() -> void:
	await fresh()
	own_all()
	await open_shop()
	await purchase("bomb")
	check("Without gold nothing is sold", arena.tool_display.plus == [0, 0, 0, 0] and arena.gold == 0 and arena.shop.refusal != "")
	arena.gold = 200
	var spent := 0
	for id in ["bomb", "latchline", "springheels", "lantern"]:
		pick(id)
		spent += arena.shop.gold_cost(arena.shop.slots[arena.shop.focus])
		await purchase(id)
	check("All four tools become plus", arena.tool_display.plus == [1, 1, 1, 1])
	check("Each price is paid once", arena.gold == 200 - spent, arena.gold)
	await purchase("bomb")
	check("A finished upgrade can't be bought again", arena.gold == 200 - spent)
	check("The pouch holds five", arena.tool_display.capacity() == 5)
	await tap("shop_back")
	await tap("swap_item")
	check("The held tool is the plus version", arena.tool_display.selected.y == 1, arena.tool_display.selected)


func _amulets() -> void:
	await fresh()
	var box: Control = arena.giver
	arena.lead().position = arena.AMULET_SPOTS["heart"]
	await frames(4)
	check("Touching an amulet holds it up first", arena.lead().found_t > 0.0 and not box.active)
	await frames(60)
	check("Then the box asks who receives it, starting on the lead", box.active and box.kind == "heart" and box.choice == 0)
	check("Nobody has it yet", arena.heroes[0].max_hp == T.START_HP and arena.heroes[1].max_hp == T.START_HP)
	await frames(20)
	await tap("shop_back")
	check("A found amulet can't be turned down", box.active)
	await tap("move_right")
	await tap("shop_ok")
	check("Angela can be chosen while Dani leads", not box.active and arena.heroes[1].max_hp == T.START_HP + 1 and arena.heroes[0].max_hp == T.START_HP)
	await frames(3)
	check("Choosing doesn't strike or jump", arena.lead().action == "" and arena.lead().z == 0.0)
	arena.heroes[0].max_mp = T.MAX_MP
	arena.lead().position = arena.AMULET_SPOTS["magic"]
	await frames(80)
	check("A full hero is skipped at the start", box.active and box.choice == 1)
	await tap("move_left")
	await tap("shop_ok")
	check("A full hero can't take it", box.active and arena.heroes[0].max_mp == T.MAX_MP)
	await press_pad(JOY_BUTTON_DPAD_RIGHT)
	await press_pad(JOY_BUTTON_A)
	check("The controller works in the box", not box.active and arena.heroes[1].max_mp == T.START_MP + 1)

	await fresh()
	await open_shop()
	check("No piece slots in the menu", arena.shop.slots.size() == 8)
	await purchase("heart")
	check("Without gold Tilly doesn't ask", not box.active and arena.shop.refusal != "")
	arena.gold = 200
	await purchase("heart")
	await frames(20)
	await tap("shop_back")
	check("Backing out of the box costs nothing", not box.active and arena.shop.active and arena.gold == 200 and arena.bought["heart"] == 0)
	var paid := []
	for i in 3:
		var before: int = arena.gold
		await purchase("heart")
		await frames(20)
		if i == 0:
			await tap("move_right")
		await tap("shop_ok")
		await tap("shop_ok")   # skip the animation
		paid.append(before - arena.gold)
	check("Each amulet costs more than the last", paid == [40, 60, 80], paid)
	check("They went to the chosen heroes", arena.heroes[1].max_hp == T.START_HP + 1 and arena.heroes[0].max_hp == T.START_HP + 2, [arena.heroes[0].max_hp, arena.heroes[1].max_hp])
	check("Magic amulets keep their own price", arena.shop.gold_cost(arena.shop.slots[5]) == 40)
	for h in arena.heroes:
		h.max_hp = T.MAX_HP
	arena.gold = 500
	await purchase("heart")
	check("She stops when both are full", not box.active and arena.gold == 500)
	await tap("shop_back")

## Hits the practice target and reports the damage.
func strike(heavy := false) -> int:
	var h: Node2D = arena.lead()
	h.cancel()
	h.position = arena.DUMMY_AT + Vector2(-22, 0)
	h.facing = Vector2.RIGHT
	arena.damage_log.clear()
	await frames(2)
	if heavy:
		Input.action_press("attack")
		await frames(60)
		Input.action_release("attack")
		await frames(60)
		return arena.damage_log[-1] if arena.damage_log.size() == 2 else -1
	await tap("attack")
	await frames(50)
	return arena.damage_log[0] if arena.damage_log.size() == 1 else -1


func _weapons() -> void:
	await fresh()
	for who in ["dani", "angela"]:
		if arena.lead().who != who:
			await tap("swap")
		var base: int = T.WEAPONS[who]["swing"]["damage"]
		var strong: int = T.WEAPONS[who]["heavy"]["damage"]
		var seen := [await strike()]
		var charged := [await strike(true)]
		for tier in 2:
			arena.gold = 100
			await open_shop()
			await purchase("sword" if who == "dani" else "hammer")
			await tap("shop_back")
			seen.append(await strike())
			charged.append(await strike(true))
		check("%s's strikes at base, +1 and +2" % who.capitalize(), seen == [base, base + 1, base + 2], seen)
		check("%s's charged strikes get the same bonus" % who.capitalize(), charged == [strong, strong + 1, strong + 2], charged)
		if who == "dani":
			check("Angela's hammer is still at base", arena.tiers["angela"] == 0)
	arena.gold = 500
	await open_shop()
	await purchase("sword")
	check("There is no third tier", arena.tiers["dani"] == 2 and arena.gold == 500)
	await tap("shop_back")


func _animation() -> void:
	await fresh()
	arena.gold = 200
	await open_shop()
	pick("hammer")
	await tap("shop_ok")
	check("Buying starts the animation, already paid and given", arena.shop.show_t >= 0.0 and arena.tiers["angela"] == 1)
	var gold: int = arena.gold
	await frames(int(arena.shop.SHOW_END * 60.0) + 5)
	check("It ends by itself on the same slot, with one reward", arena.shop.active and arena.shop.show_t < 0.0 and arena.tiers["angela"] == 1 and arena.gold == gold and arena.shop.slots[arena.shop.focus]["id"] == "hammer")
	pick("sword")
	await tap("shop_ok")
	await tap("shop_ok")
	check("Skipping it keeps the one reward and stays in the shop", arena.shop.active and arena.shop.show_t < 0.0 and arena.tiers["dani"] == 1)
	await tap("shop_back")


func _start_over() -> void:
	await fresh()
	arena.lead().position = arena.CRATE_AT
	await frames(4)
	check("The test crate gives gold", arena.gold == 100, arena.gold)
	arena.tiers["dani"] = 2
	own_all()
	await tap("restart")
	check("Starting over clears everything", arena.gold == 0 and arena.tiers["dani"] == 0 and arena.bought["heart"] == 0 and not arena.tool_display.owned.has(true))
	check("The practice target is still there", arena.slimes.has(arena.dummy))


# --- Pictures ---

func shot(file: String) -> void:
	await frames(2)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://shots")
	get_viewport().get_texture().get_image().save_png("user://shots/" + file + ".png")


func _take_shots() -> void:
	await fresh()
	await frames(20)
	await shot("room")
	arena.tool_display.owned = [true, false, false, true]
	arena.gold = 45
	await open_shop()
	await shot("menu_two_tools_found")
	own_all()
	arena.gold = 200
	pick("bomb")
	await shot("menu_all")
	pick("heart")
	await shot("menu_amulet")
	await tap("shop_ok")
	await frames(5)
	await shot("menu_who")
	await frames(20)
	await tap("shop_back")
	arena.shop._say("hello there, this is a test")
	for i in 6:
		await frames(5)
		await shot("alive_%d" % i)
	pick("sword")
	await shot("menu_sword")
	await tap("shop_ok")
	await frames(6)
	await shot("anim_1_hammer")
	await frames(36)
	await shot("anim_2_dust")
	await frames(45)
	await shot("anim_3_hold")
	await fresh()
	arena.lead().position = arena.AMULET_SPOTS["heart"]
	await frames(70)
	await shot("found_amulet")
	print("Saved to ", ProjectSettings.globalize_path("user://shots"))
