extends "res://scripts/arena.gd"
## Tilly's workshop: a small test room around her shop menu.
## The four tools, the amulets, the supply crate and the practice target are here for testing only.

const Shop = preload("res://scripts/tilly_shop.gd")
const AmuletBox = preload("res://scripts/amulet_box.gd")
const Floor = preload("res://scripts/tilly_floor.gd")
const Tools = preload("res://scripts/tilly_tools.gd")
const RoomPickup = preload("res://scripts/tilly_pickup.gd")
const Dummy = preload("res://scripts/training_dummy.gd")
const Checks = preload("res://scripts/tilly_checks.gd")

const ROOM := Vector2(560, 340)
const BACK_WALL := 62.0          # feet stay below this, in front of the workbench
const TILLY_AT := Vector2(280, 84)
const TOOL_SPOTS := [Vector2(110, 150), Vector2(180, 150), Vector2(380, 150), Vector2(450, 150)]
const AMULET_SPOTS := {"heart": Vector2(70, 215), "magic": Vector2(490, 215)}
const CRATE_AT := Vector2(150, 260)
const DUMMY_AT := Vector2(410, 260)

const CONTROL_ROWS := [
	["Left stick", "WASD", "Move, and choose in Tilly's menu"],
	["X", "X / J", "Strike. Talk to Tilly when an X shows"],
	["A", "Space", "Jump. Buy in the menu"],
	["B", "K / Esc", "Cast. Leave the menu"],
	["Y", "L", "Change character"],
	["LT", "F", "Next tool you have found"],
	["RT", "R", "Use the tool"],
	["View", "Bksp", "Start over"],
]

var shop: Control
var giver: Control               # asks who receives an amulet
var waiting := ""                # an amulet just found, to be given after the pose
var tilly: Node2D
var dummy: Node2D

# What the shop changes. Gold is in arena.gd and tool upgrades are in tilly_tools.gd.
var bought := {"heart": 0, "magic": 0}    # amulets bought so far, which raises their price
var tiers := {"dani": 0, "angela": 0}


func _init() -> void:
	build = "Tilly's Workshop 3"
	area = ROOM
	rocks = []
	hero_home = Vector2(280, 170)
	has_people = false
	auto_slimes = false
	pickup_kinds = []


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	shop = Shop.new()
	shop.arena = self
	layer.add_child(shop)
	giver = AmuletBox.new()
	giver.arena = self
	layer.add_child(giver)
	super._ready()
	add_child(layer)
	tilly = Npc.new()
	tilly.arena = self
	tilly.setup({"id": "tilly", "name": "Tilly", "at": [TILLY_AT.x, TILLY_AT.y], "color": "#efe0c8", "hair": "#7a3b25", "talk": "tilly_hello"})
	world.add_child(tilly)
	npcs.append(tilly)
	for i in TOOL_SPOTS.size():
		_add_pickup("tool%d" % i, TOOL_SPOTS[i])
	for kind in AMULET_SPOTS:
		_add_pickup(kind, AMULET_SPOTS[kind])
	_add_pickup("supplies", CRATE_AT)
	dummy = Dummy.new()
	dummy.arena = self
	dummy.position = DUMMY_AT
	world.add_child(dummy)
	slimes.append(dummy)
	var args := OS.get_cmdline_user_args()
	if args.has("--tilly-selftest") or args.has("--tilly-shots"):
		var t := Checks.new()
		t.arena = self
		t.shots = args.has("--tilly-shots")
		add_child(t)


func _add_pickup(kind: String, at: Vector2) -> void:
	var p: Node2D = RoomPickup.new()
	p.arena = self
	p.kind = kind
	p.position = at
	world.add_child(p)
	pickups.append(p)


func _make_ground() -> Node2D:
	return Floor.new()


func _make_tools() -> Node2D:
	return Tools.new()


func reset() -> void:
	# The practice target stays when the room starts over.
	slimes.erase(dummy)
	super.reset()
	if dummy:
		slimes.append(dummy)
	waiting = ""
	giver.close()
	bought = {"heart": 0, "magic": 0}
	tiers = {"dani": 0, "angela": 0}
	shop.close()
	shop.focus = 0


func collide(p: Vector2, r: float) -> Vector2:
	p = super.collide(p, r)
	return Vector2(p.x, maxf(p.y, BACK_WALL + r))


func slime_spot() -> Vector2:
	return DUMMY_AT + Vector2(randf_range(-40, 40), -50)


func start_talk(n: Node2D) -> void:
	if n != tilly:
		super.start_talk(n)
		return
	var h := lead()
	h.cancel()
	partner().cancel()
	h.facing = Vector2.from_angle(snappedf((n.position - h.position).angle(), PI / 4.0))
	shop.open()


func _physics_process(dt: float) -> void:
	if giver.active:
		giver.step(dt)
		if shop.active:
			shop.animate(dt)
		hud.queue_redraw()
		return
	if waiting != "" and lead().found_t <= 0.0:
		giver.open(waiting, "You found a %s Amulet!" % waiting.capitalize(), false, give_amulet.bind(waiting))
		waiting = ""
		return
	if shop.active:
		shop.step(dt)
		return
	if not paused and defeat_t <= 0.0 and Input.is_action_just_pressed("swap_item"):
		tool_display.cycle()
	super._physics_process(dt)
	ability_t = maxf(0.0, ability_t - dt)


# --- What pickups and upgrades do ---

func take_upgrade(kind: String) -> bool:
	if kind == "supplies":
		var s: Dictionary = shop.data["test_supplies"]
		gold += int(s["gold"])
		add_fx("popup", lead().position + Vector2(0, -26), {"text": "+%d gold" % s["gold"]})
		sfx.play("coin")
		return true
	if kind.begins_with("tool"):
		var i := int(kind.trim_prefix("tool"))
		if tool_display.owned[i] or tool_display.running() or tool_display.hooking():
			return false
		tool_display.find_tool(i)
		add_fx("upgrade", lead().position)
		lead().found_t = T.FOUND_TIME
		lead().found_kind = kind
		sfx.play("upgrade")
		return true
	if AMULET_SPOTS.has(kind):
		if upgrade_maxed(kind):
			return false
		waiting = kind
		add_fx("upgrade", lead().position)
		lead().found_t = T.FOUND_TIME
		lead().found_kind = kind
		sfx.play("upgrade")
		return true
	return super.take_upgrade(kind)


## One more slot for this hero, with that bar refilled.
func give_amulet(who: String, kind: String) -> void:
	var h: Node2D = heroes[0] if heroes[0].who == who else heroes[1]
	if kind == "heart":
		h.max_hp = mini(T.MAX_HP, h.max_hp + T.JEWEL_BONUS)
		h.hp = h.max_hp
	else:
		h.max_mp = mini(T.MAX_MP, h.max_mp + T.JEWEL_BONUS)
		h.mp = float(h.max_mp)
	add_fx("popup", h.position + Vector2(0, -26), {"text": "+1"})
	sfx.play("heal")


func upgrade_maxed(kind: String) -> bool:
	if kind == "supplies":
		return false
	if kind.begins_with("tool"):
		return tool_display.owned[int(kind.trim_prefix("tool"))]
	return super.upgrade_maxed(kind)


func weapon_bonus(who: String, kind: String) -> int:
	if kind == "swing" or shop.data.get("charged_strikes_too", false):
		return tiers[who]
	return 0


# --- Display ---

func control_list(_rows: Array) -> Array:
	return CONTROL_ROWS


func hud_extra(h: Control) -> void:
	tool_display.draw_slot(h, Vector2(77, 55))


func _setup_input() -> void:
	super._setup_input()
	_bind("swap_item", [KEY_F], [], JOY_AXIS_TRIGGER_LEFT, 1.0)
	_bind("shop_ok", [KEY_X, KEY_J, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE], [JOY_BUTTON_A, JOY_BUTTON_X])
	_bind("shop_back", [KEY_K, KEY_ESCAPE], [JOY_BUTTON_B, JOY_BUTTON_START])
