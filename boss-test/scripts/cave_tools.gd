extends "res://scripts/tool_display.gd"
## The four items in the boss test. Every item picked up is kept, a plus version
## replaces its base, and LT / F switches between the ones you have.

const BOMB_REFILL := 3.0       # seconds for a used bomb to come back
const SHORT := ["Bombs", "Latchline", "Springheels", "Lantern"]

var level := [-1, -1, -1, -1]  # -1 not found, 0 base, 1 plus
var room := "start"
var refill := 0.0


func _init() -> void:
	has_fixtures = false
	anchors = []


func stand(i: int, plus: bool) -> Vector2:
	return Vector2(72 + i * 98 + (34 if plus else 0), 168)


func on_stand(i: int, v: int) -> bool:
	return level[i] < v


func closest(p: Vector2, reach: float = 19.0) -> Vector2i:
	var best := Vector2i(-1, 0)
	if room != "items":
		return best
	for i in NAMES.size():
		for v in 2:
			var d := p.distance_to(stand(i, v == 1))
			if d <= reach and on_stand(i, v):
				reach = d
				best = Vector2i(i, v)
	return best


func reset() -> void:
	super.reset()
	level = [-1, -1, -1, -1]
	refill = 0.0


func enter_room(to: String, rings: Array) -> void:
	room = to
	anchors = rings
	contacted = Vector2i(-1, 0)
	bomb_left = 0.0
	bomb_carry = false
	throw_left = 0.0
	run_active = false
	run_speed = 0.0
	run_wind = 0.0
	hook_phase = ""
	hook_hero = null
	hook_enemy = null
	fx_time = 0.0
	notice_t = 0.0
	queue_redraw()


func has_all() -> bool:
	return not level.has(-1)


func capacity() -> int:
	return 5 if level[0] == 1 else 3


## Called by the base code on touching a stand.
func equip(which: Vector2i) -> void:
	level[which.x] = maxi(level[which.x], which.y)
	if running():
		stop_run(arena.lead())
	if which.x == 0:
		bombs = capacity()
	hold_item(which.x)
	report("Got " + NAMES[which.x] + ("+!" if which.y == 1 else "!") + (" The dragon's door is open." if has_all() else " R / RT to use."))
	arena.add_fx("upgrade", arena.lead().position)
	arena.sfx.play("upgrade")


func hold_item(i: int) -> void:
	bomb_carry = false
	lantern = false
	cooldown = 0.0
	selected = Vector2i(i, level[i])


## LT / F: the next item you have.
func cycle() -> void:
	if running() or hooking():
		return
	for step in range(1, NAMES.size() + 1):
		var i := posmod(selected.x + step, NAMES.size())
		if level[i] >= 0:
			if i != selected.x:
				hold_item(i)
				report(NAMES[i] + ("+" if level[i] == 1 else ""))
				arena.sfx.play("tick")
			return
	arena.sfx.play("deny")


func tick(dt: float) -> void:
	super.tick(dt)
	if level[0] >= 0 and bombs < capacity() and bomb_left <= 0.0:
		refill += dt
		if refill >= BOMB_REFILL:
			refill = 0.0
			bombs += 1


func status() -> String:
	if notice_t <= 0.0 and selected.x < 0:
		return "Go up through the doorway." if room == "start" else "Walk onto an item to take it."
	return super.status()


## The held item, beside the health bars, with a dot for each item you have.
func draw_slot(h: Control, at: Vector2) -> void:
	h._panel(Rect2(at - Vector2(12, 12), Vector2(24, 24)), COLORS[selected.x] if selected.x >= 0 else Color("5c607a"))
	if selected.x < 0:
		return
	icon(h, selected.x, at, 1.0)
	if selected.y == 1:
		h._label(at + Vector2(5, -3), "+", 10)
	h._label(at + Vector2(16, -2), SHORT[selected.x], 8)
	if selected.x == 0:
		for i in capacity():
			h.draw_circle(at + Vector2(19 + i * 6, 5), 2.0, COLORS[0] if i < bombs else Color("474a66"))
	for i in NAMES.size():
		if level[i] >= 0:
			h.draw_circle(at + Vector2(-9 + i * 6, 17), 2.0, Color.WHITE if i == selected.x else Color("8d92a8"))


static func icon(c: CanvasItem, i: int, at: Vector2, s: float) -> void:
	match i:
		0:
			c.draw_circle(at + Vector2(-1, 2) * s, 6.0 * s, Color("25202d"))
			c.draw_circle(at + Vector2(-1, 2) * s, 4.8 * s, Color("68637d"))
			c.draw_line(at + Vector2(2, -3) * s, at + Vector2(5, -7) * s, Color("f6a874"), 1.5 * s)
			c.draw_circle(at + Vector2(5, -7) * s, 1.8 * s, Color("ffe097"))
		1:
			c.draw_line(at + Vector2(-7, 6) * s, at + Vector2(3, -4) * s, Color("839fa9"), 2.0 * s)
			c.draw_arc(at + Vector2(4, -4) * s, 4.0 * s, -PI * 0.9, PI * 0.5, 10, Color("eff0ce"), 2.0 * s)
		2:
			c.draw_rect(Rect2(at + Vector2(-5, -7) * s, Vector2(6, 9) * s), Color("b9703c"))
			c.draw_rect(Rect2(at + Vector2(-5, 0) * s, Vector2(11, 4) * s), Color("d98d4f"))
			for k in 3:
				c.draw_line(at + Vector2(-4 + k * 4, 4) * s, at + Vector2(-2 + k * 4, 7) * s, Color("f2cb6f"), 1.5 * s)
		3:
			c.draw_arc(at + Vector2(0, -5) * s, 3.0 * s, PI, TAU, 8, Color("cfd6e4"), 1.5 * s)
			c.draw_rect(Rect2(at + Vector2(-5, -4) * s, Vector2(10, 11) * s), Color("3c3f66"))
			c.draw_rect(Rect2(at + Vector2(-3, -2) * s, Vector2(6, 7) * s), Color("cfcfff"))
			c.draw_circle(at + Vector2(0, 1) * s, 2.0 * s, Color("fff6de"))


func draw_fixtures() -> void:
	for ring in anchors:
		draw_arc(ring, 6, 0, TAU, 16, Color("1d1a2b"), 4)
		draw_arc(ring, 6, 0, TAU, 16, Color("efc689"), 2)
	if room != "items":
		return
	var font := ThemeDB.fallback_font
	for i in NAMES.size():
		draw_string_outline(font, stand(i, false) + Vector2(-32, -24), NAMES[i], HORIZONTAL_ALIGNMENT_CENTER, 98, 8, 3, Color("1d1a2b"))
		draw_string(font, stand(i, false) + Vector2(-32, -24), NAMES[i], HORIZONTAL_ALIGNMENT_CENTER, 98, 8, COLORS[i])
		for v in 2:
			var p := stand(i, v == 1)
			draw_rect(Rect2(p + Vector2(-12, -3), Vector2(24, 13)), Color("1d1a2b"))
			draw_rect(Rect2(p + Vector2(-11, -2), Vector2(22, 7)), Color("b9bfd1"))
			draw_rect(Rect2(p + Vector2(-11, 5), Vector2(22, 4)), Color("7f86a0"))
			if on_stand(i, v):
				var at := p + Vector2(0, -9 + sin(age * 3.0 + i) * 1.5)
				draw_circle(at, 11.0, Color(1, 1, 0.8, 0.2))
				icon(self, i, at, 1.0)
				if v == 1:
					draw_string_outline(font, at + Vector2(6, 0), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color("1d1a2b"))
					draw_string(font, at + Vector2(6, 0), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("ffe97a"))
