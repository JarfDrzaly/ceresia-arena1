extends "res://scripts/tool_display.gd"
## The four tools as things the party finds, and Tilly upgrades. LT / F turns between
## the ones that were found.

const BOMB_REFILL := 3.0       # seconds for a used bomb to come back, as in the boss test
const SHORT := ["Bombs", "Latchline", "Springheels", "Lantern"]

var owned := [false, false, false, false]
var plus := [0, 0, 0, 0]
var refill := 0.0


func _init() -> void:
	has_fixtures = false
	anchors = []


func closest(_p: Vector2, _radius: float = 19.0) -> Vector2i:
	return Vector2i(-1, 0)


func reset() -> void:
	super.reset()
	run_wind = 0.0
	refill = 0.0
	owned = [false, false, false, false]
	plus = [0, 0, 0, 0]


func capacity() -> int:
	return 5 if plus[0] == 1 else 3


func hold_item(i: int) -> void:
	bomb_carry = false
	lantern = false
	cooldown = 0.0
	selected = Vector2i(i, plus[i])


func find_tool(i: int) -> void:
	owned[i] = true
	hold_item(i)
	if i == 0:
		bombs = capacity()
	report("Found: " + NAMES[i] + "!")


func upgrade(i: int) -> void:
	plus[i] = 1
	if i == 0:
		bombs = capacity()
	if selected.x == i:
		selected.y = 1


func cycle() -> void:
	if running() or hooking() or not owned.has(true):
		return
	var i := selected.x
	for step in NAMES.size():
		i = posmod(i + 1, NAMES.size())
		if owned[i]:
			break
	hold_item(i)
	report(NAMES[i] + (" +" if selected.y == 1 else ""))
	arena.sfx.play("tick")


func tick(dt: float) -> void:
	super.tick(dt)
	if owned[0] and bombs < capacity() and bomb_left <= 0.0:
		refill += dt
		if refill >= BOMB_REFILL:
			refill = 0.0
			bombs += 1


func activate() -> void:
	if selected.x < 0:
		return
	super.activate()


func hook_clear(from: Vector2, dir: Vector2, reach: float) -> float:
	var d := 0.0
	while d < reach:
		var p := from + dir * (d + 2.0)
		if arena.collide(p, 3.0).distance_to(p) > 0.5:
			return d
		d += 2.0
	return reach


func status() -> String:
	if notice_t <= 0.0 and selected.x < 0:
		return "Talk to Tilly, or find the four tools."
	return super.status()


## The held tool, beside the health bars.
func draw_slot(h: Control, at: Vector2) -> void:
	if selected.x < 0:
		return
	h._panel(Rect2(at - Vector2(12, 12), Vector2(24, 24)), COLORS[selected.x])
	h.draw_texture_rect(ICONS[selected.x], Rect2(at - Vector2(32, 32) / 3.0, Vector2(64, 64) / 3.0), false)
	if selected.y == 1:
		h._label(at + Vector2(5, 10), "+", 11)
	h._label(at + Vector2(16, -2), SHORT[selected.x], 8)
	if selected.x == 0:
		for i in capacity():
			h.draw_circle(at + Vector2(19 + i * 6, 6), 2.0, COLORS[0] if i < bombs else Color("474a66"))
