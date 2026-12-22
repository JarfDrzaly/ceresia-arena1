extends Control
## Tilly's shop menu, laid out like the mockup in PR 5: Tilly on the left, two columns of
## slots on the right, and one wide box along the bottom.
## The room stops while it is open and calls step(). Prices and text are in data/shop.json.

const T = preload("res://scripts/tuning.gd")
const Art = preload("res://scripts/art.gd")
const Look = preload("res://scripts/tilly_art.gd")
const Pickup = preload("res://scripts/pickup.gd")
const Dialogue = preload("res://scripts/dialogue.gd")
const Alive = preload("res://scripts/tilly_alive.gdshader")
const DATA_PATH := "res://data/shop.json"

# These cover the filler in the backdrop picture. See tilly_art.gd before moving them.
const GRID := Vector2(201, 28)
const SLOT := Vector2(130, 36)
const STEP := Vector2(136, 40)
const BOX := Rect2(26, 194, 428, 72)

# The animation after a purchase, in seconds from its start.
const TAPS := [0.25, 0.6]
const HOLD_AT := 1.0             # the dust clears and Tilly holds up the item
const SHOW_END := 2.0

const REPEAT_FIRST := 0.35       # holding the stick moves again after this long
const REPEAT_NEXT := 0.14

var arena: Node2D
var data := {}
var slots: Array = []
var active := false
var focus := 0
var clock := 0.0
var show_t := -1.0               # time into the animation, or below 0 when none plays
var made := {}                   # what the animation shows: {"slot", "text"}
var refusal := ""                # why the last press bought nothing
var held := Vector2i.ZERO
var repeat_t := 0.0
var talk_t := 0.0                # her mouth moves while above 0
var cheer_t := 0.0               # she hops while above 0
var shake_t := 0.0               # she shakes her head while above 0
var scene := Control.new()       # the painted picture, behind the slots
var doodles := Control.new()     # Dani and Angela, over their slots


func _init() -> void:
	# Painted pictures are drawn smooth. The pixel art icons on this node stay sharp.
	for layer in [scene, doodles]:
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(layer)
	scene.show_behind_parent = true
	scene.material = ShaderMaterial.new()
	scene.material.shader = Alive
	scene.draw.connect(func(): Look.backdrop(scene, show_t, TAPS))
	doodles.draw.connect(_draw_doodles)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if parsed is Dictionary:
		data = parsed
		slots = data["slots"]
	else:
		push_error("Could not read " + DATA_PATH)


func open() -> void:
	active = true
	visible = true
	refusal = ""
	show_t = -1.0
	held = Vector2i(9, 9)        # a stick already held must come back to the middle first
	if not revealed(focus):
		for i in slots.size():
			if revealed(i):
				focus = i
				break
	arena.sfx.play("tick")
	cheer_t = 0.0
	shake_t = 0.0
	_say(slots[focus]["line"])
	animate(0.0)


func close() -> void:
	active = false
	visible = false
	show_t = -1.0


# --- What can be bought ---

## Upgrades for tools the party has not found stay blank.
func revealed(i: int) -> bool:
	return slots[i]["kind"] != "tool" or arena.tool_display.owned[int(slots[i]["tool"])]


func finished(s: Dictionary) -> bool:
	match s["kind"]:
		"tool": return arena.tool_display.plus[int(s["tool"])] == 1
		"weapon": return arena.tiers[s["who"]] >= s["tiers"].size()
	return arena.upgrade_maxed(s["amulet"])


func gold_cost(s: Dictionary) -> int:
	match s["kind"]:
		"weapon": return 0 if finished(s) else int(s["tiers"][arena.tiers[s["who"]]]["gold"])
		"amulet": return int(s["gold"]) + int(s["gold_step"]) * arena.bought[s["amulet"]]
	return int(s["gold"])

func effect(s: Dictionary) -> String:
	if s["kind"] == "weapon":
		var base: int = T.WEAPONS[s["who"]]["swing"]["damage"]
		var tier: int = arena.tiers[s["who"]]
		if data.get("charged_strikes_too", false):
			var heavy: int = T.WEAPONS[s["who"]]["heavy"]["damage"]
			return "Base +%d. Strikes go from %d to %d damage, charged from %d to %d." % [tier + 1, base + tier, base + tier + 1, heavy + tier, heavy + tier + 1]
		return "Base +%d. Regular strikes go from %d to %d damage." % [tier + 1, base + tier, base + tier + 1]
	return s["effect"]


## Sells the chosen upgrade. An amulet first asks who receives it, and is paid for after that.
func buy() -> bool:
	var s: Dictionary = slots[focus]
	refusal = ""
	if not revealed(focus):
		return false
	if finished(s):
		refusal = "That one's already as good as I can make it!" if s["kind"] != "amulet" else "You two can't wear any more of those!"
	elif arena.gold < gold_cost(s):
		refusal = "You're a little short on gold for that one."
	if refusal != "":
		arena.sfx.play("deny")
		shake_t = 0.6
		_say(refusal)
		return false
	if s["kind"] == "amulet":
		arena.giver.open(s["amulet"], "One %s, coming up!" % s["name"], true, _hand_over.bind(s))
	else:
		_hand_over("", s)
	return true


## Pays, gives the upgrade once, then starts the animation. Skipping it changes nothing.
func _hand_over(who: String, s: Dictionary) -> void:
	arena.gold -= gold_cost(s)
	var text := ""
	match s["kind"]:
		"tool":
			arena.tool_display.upgrade(int(s["tool"]))
			text = s["name"] + " + is ready!"
		"weapon":
			arena.tiers[s["who"]] += 1
			text = "%s is now +%d!" % [s["name"], arena.tiers[s["who"]]]
		"amulet":
			arena.bought[s["amulet"]] += 1
			arena.give_amulet(who, s["amulet"])
			text = "One %s for %s!" % [s["name"], who.capitalize()]
	made = {"slot": s, "text": text}
	show_t = 0.0

# --- Input ---

## Keeps the picture moving. Also called while the amulet box is open over the menu.
func animate(dt: float) -> void:
	clock += dt
	talk_t = maxf(0.0, talk_t - dt)
	cheer_t = maxf(0.0, cheer_t - dt)
	shake_t = maxf(0.0, shake_t - dt)
	var m: ShaderMaterial = scene.material
	m.set_shader_parameter("clock", clock)
	m.set_shader_parameter("talk", minf(1.0, talk_t * 5.0))
	m.set_shader_parameter("cheer", minf(1.0, cheer_t * 3.0))
	m.set_shader_parameter("shake", minf(1.0, shake_t * 3.0))
	queue_redraw()
	scene.queue_redraw()
	doodles.queue_redraw()


## Longer lines keep her talking longer.
func _say(text: String) -> void:
	talk_t = clampf(text.length() / T.TEXT_SPEED, 0.5, 1.6)


func step(dt: float) -> void:
	animate(dt)
	if show_t >= 0.0:
		_step_show(dt)
		return
	var stick := Input.get_vector("move_left", "move_right", "move_up", "move_down", 0.3)
	var way := Vector2i.ZERO
	if stick.length() > 0.5:
		way = Vector2i(int(signf(stick.x)), 0) if absf(stick.x) > absf(stick.y) else Vector2i(0, int(signf(stick.y)))
	repeat_t -= dt
	if way == Vector2i.ZERO:
		held = way
	elif held == Vector2i(9, 9):
		pass
	elif way != held:
		held = way
		repeat_t = REPEAT_FIRST
		_move(way)
	elif repeat_t <= 0.0:
		repeat_t = REPEAT_NEXT
		_move(way)
	if Input.is_action_just_pressed("shop_back"):
		arena.sfx.play("tick")
		close()
	elif Input.is_action_just_pressed("shop_ok"):
		buy()


## Up and down skip blank slots and wrap around. Left and right stay on the row.
func _move(way: Vector2i) -> void:
	var to := focus
	if way.x != 0:
		to = focus - focus % 2 + (1 if way.x > 0 else 0)
		if not revealed(to):
			return
	else:
		for i in slots.size() / 2:
			to = posmod(to + way.y * 2, slots.size())
			if revealed(to):
				break
	if to == focus:
		return
	focus = to
	refusal = ""
	_say(slots[focus]["line"])
	arena.sfx.play("tick")


func _step_show(dt: float) -> void:
	if Input.is_action_just_pressed("shop_ok") or Input.is_action_just_pressed("shop_back"):
		show_t = -1.0
		cheer_t = 0.0
		return
	var before := show_t
	show_t += dt
	for tap in TAPS:
		if before < tap and show_t >= tap:
			arena.sfx.play("hit")
	if before < HOLD_AT and show_t >= HOLD_AT:
		arena.sfx.play("upgrade")
		cheer_t = SHOW_END - HOLD_AT
		_say(made["text"])
	if show_t >= SHOW_END:
		show_t = -1.0


# --- Drawing ---

func slot_rect(i: int) -> Rect2:
	return Rect2(GRID + Vector2(i % 2, i / 2) * STEP, SLOT)


func _draw() -> void:
	if not active:
		return
	size = get_viewport_rect().size
	Look.work(self, clock, show_t, TAPS, HOLD_AT)
	if show_t >= HOLD_AT:
		_icon(made["slot"], Look.HELD_ITEM, 1.5)
	Look.frame(self, Rect2(246, 4, 176, 19), false)
	_text(Vector2(246, 18), "Tilly's Workshop", 14, HORIZONTAL_ALIGNMENT_CENTER, 176)
	for i in slots.size():
		_slot(i)
	_box()


func _slot(i: int) -> void:
	var r := slot_rect(i)
	var s: Dictionary = slots[i]
	if not revealed(i):
		Look.frame(self, r, false, true)
		return
	var on := i == focus
	Look.frame(self, r, on)
	_icon(s, r.position + Vector2(18, SLOT.y / 2.0), 1.0)
	var weapon: bool = s["kind"] == "weapon"
	var rows := Dialogue.wrap_text(s["name"], 60.0 if weapon else 88.0, ThemeDB.fallback_font, 11)
	for k in rows.size():
		_text(r.position + Vector2(36, SLOT.y / 2.0 + 4.0 + (k - (rows.size() - 1) / 2.0) * 12.0), rows[k], 11)
	var badge := ""
	if s["kind"] == "tool" and finished(s):
		badge = "+"
	elif weapon and arena.tiers[s["who"]] > 0:
		badge = "+%d" % arena.tiers[s["who"]]
	if badge != "":
		_text(r.position + Vector2(20, SLOT.y - 4.0), badge, 11, HORIZONTAL_ALIGNMENT_LEFT, -1, Color("ffe97a"))
	if on:
		var x := r.position.x - 4.0 + sin(clock * 6.0) * 1.5
		var y := r.get_center().y
		draw_colored_polygon(PackedVector2Array([Vector2(x - 9, y - 7), Vector2(x + 2, y), Vector2(x - 9, y + 7)]), Look.DARK)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 7.5, y - 4.5), Vector2(x, y), Vector2(x - 7.5, y + 4.5)]), Color("ffd95a"))


func _draw_doodles() -> void:
	for i in slots.size():
		if slots[i]["kind"] == "weapon":
			var r := slot_rect(i)
			Look.doodle(doodles, slots[i]["who"], Vector2(r.end.x - 19, r.get_center().y), 17.0)


func _icon(s: Dictionary, at: Vector2, grow: float) -> void:
	match s["kind"]:
		"tool":
			var half := Vector2(16, 16) * grow
			draw_texture_rect(Pickup.TOOLS["tool%d" % int(s["tool"])], Rect2(at - half, half * 2.0), false)
		"amulet": Look.amulet(self, s["amulet"], at, grow)
		"weapon": Look.weapon(self, s["who"], at, grow)


## Tilly's line, what the upgrade does, then its cost beside what the party has.
func _box() -> void:
	Look.frame(self, BOX, false)
	var tag := Rect2(BOX.position + Vector2(12, -9), Vector2(48, 16))
	Look.frame(self, tag, false)
	_text(tag.position + Vector2(0, 12), "Tilly", 11, HORIZONTAL_ALIGNMENT_CENTER, tag.size.x)
	var at := BOX.position + Vector2(14, 24)
	if show_t >= 0.0:
		_text(at + Vector2(0, 9), made["text"] if show_t >= HOLD_AT else "Hold on, almost got it...", 13, HORIZONTAL_ALIGNMENT_CENTER, BOX.size.x - 28)
		return
	var s: Dictionary = slots[focus]
	var done := finished(s)
	_text(at, refusal if refusal != "" else s["line"] if not done else "All done! That's some of my best work.", 12)
	if done:
		_text(at + Vector2(0, 17), _done_text(s), 10, HORIZONTAL_ALIGNMENT_LEFT, -1, Color("d9cdf2"))
	else:
		_text(at + Vector2(0, 17), effect(s), 10, HORIZONTAL_ALIGNMENT_LEFT, -1, Color("d9cdf2"))
		_costs(s, at + Vector2(0, 35))
		if s["kind"] == "amulet":
			_text(at + Vector2(110, 35), "The next one costs %d" % (gold_cost(s) + int(s["gold_step"])), 10)
	# What the party has
	var right := BOX.end.x - 14.0
	var have := "You have " + str(arena.gold)
	_text(Vector2(right - 118, at.y + 35), have, 10, HORIZONTAL_ALIGNMENT_RIGHT, 100)
	Art.coin(self, Vector2(right - 8, at.y + 31), 0.9)


func _done_text(s: Dictionary) -> String:
	match s["kind"]:
		"weapon":
			if data.get("charged_strikes_too", false):
				var tier: int = arena.tiers[s["who"]]
				return "Base +%d. Strikes do %d damage, charged %d." % [tier, T.WEAPONS[s["who"]]["swing"]["damage"] + tier, T.WEAPONS[s["who"]]["heavy"]["damage"] + tier]
			return "Base +%d. Regular strikes do %d damage." % [arena.tiers[s["who"]], T.WEAPONS[s["who"]]["swing"]["damage"] + arena.tiers[s["who"]]]
		"amulet": return "Dani and Angela are both full."
	return s["effect"]


func _costs(s: Dictionary, at: Vector2) -> void:
	_text(at, "Cost", 10)
	Art.coin(self, at + Vector2(30, -4), 0.9)
	_text(at + Vector2(39, 0), str(gold_cost(s)), 10, HORIZONTAL_ALIGNMENT_LEFT, -1, Color.WHITE if arena.gold >= gold_cost(s) else Color("ff9a8a"))

func _text(at: Vector2, text: String, px: int, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, tint := Color("fff4e0")) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, at, text, align, width, px, 3, Look.DARK)
	draw_string(font, at, text, align, width, px, tint)
