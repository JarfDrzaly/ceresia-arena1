extends Control
## Health, magic and spells as pictures, with no numbers. Also the pause screen.

const T = preload("res://scripts/tuning.gd")
const Art = preload("res://scripts/art.gd")

const CONTROLS := [
	["Left stick", "WASD", "Move (keep holding to run)"],
	["X", "X / J", "Strike; talk to someone nearby"],
	["B", "K", "Cast. Hold Flame Arrows for three arrows"],
	["A", "Space", "Jump"],
	["X", "X / J", "Talk when an X shows, next line"],
	["Y", "L", "Change character"],
	["LB / RB", "Q / E", "Choose a spell"],
	["Right stick", "-", "Nudge the camera (click: reset)"],
	["View", "Bksp", "Start the test over"],
	["RT", "R", "Use the item you are holding"],
	["LT", "F", "Switch items"],
]

var arena: Node2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	size = get_viewport_rect().size
	if arena.star_t > 0.0:
		_draw_star()
	var h: Node2D = arena.lead()
	var mate: Node2D = arena.partner()

	_panel(Rect2(6, 6, 34, 34), Color("f3c64a"))
	Art.face(self, h.who, Vector2(23, 23), 1.4, h.hurt_t > 0.0 or h.hp <= 2)
	_label(Vector2(45, 14), "Dani" if h.who == "dani" else "Angela", 10)
	for i in h.max_hp:
		var at := Vector2(49 + i * 10, 22)
		Art.heart(self, at, 1.3, Color("1d1a2b"))
		Art.heart(self, at, 0.95, Color("ff4d6d") if i < h.hp else Color("5a4a5c"))
	for i in h.max_mp:
		var at := Vector2(49 + i * 10, 34)
		Art.gem(self, at, 1.35, Color("1d1a2b"))
		Art.gem(self, at, 1.0, Color("4d8dff") if i < int(h.mp) else Color("474a66"))

	_panel(Rect2(6, 44, 22, 22), Color("8d92a8"))
	Art.face(self, mate.who, Vector2(17, 55), 0.85, mate.down_t > 0.0)
	if mate.down_t > 0.0:
		draw_rect(Rect2(7, 45, 20, 20), Color(0, 0, 0, 0.55))
	_bar(Rect2(32, 49, 36, 4), float(mate.hp) / mate.max_hp, Color("ff4d6d"))
	_bar(Rect2(32, 57, 36, 4), mate.mp / mate.max_mp, Color("4d8dff"))

	var spells: Array = T.SPELLS[h.who]
	for i in 3:
		var box := Rect2(388 + i * 28, 8, 24, 24)
		var open: bool = i < arena.rank
		_panel(box, Color("f3c64a") if i == h.spell_i else Color("5c607a"))
		if open:
			Art.spell_icon(self, spells[i]["id"], box.get_center())
			if h.mp < spells[i]["cost"]:
				draw_rect(box, Color(0, 0, 0, 0.5))
		else:
			draw_arc(box.get_center() + Vector2(0, -2), 3.5, PI, TAU, 10, Color("8d92a8"), 1.5)
			draw_rect(Rect2(box.get_center() + Vector2(-5, -2), Vector2(10, 7)), Color("8d92a8"))
	_label(Vector2(372, 44), spells[h.spell_i]["name"], 10, HORIZONTAL_ALIGNMENT_RIGHT, 100)

	arena.hud_extra(self)
	if arena.defeat_t > 0.0:
		_label(Vector2(0, 130), "Try again!", 24, HORIZONTAL_ALIGNMENT_CENTER, 480)
	if arena.paused:
		_draw_pause()
	elif not arena.dialogue.active:
		_label(Vector2(8, 264), "Menu / Esc: controls", 8)
		_label(Vector2(372, 249), arena.build, 8, HORIZONTAL_ALIGNMENT_RIGHT, 100)
		if not arena.dialogue.active:
			_label(Vector2(112, 264), arena.tool_display.status(), 8)


func _panel(r: Rect2, edge: Color) -> void:
	draw_rect(r.grow(1.5), Color("1d1a2b"))
	draw_rect(r, edge)
	draw_rect(r.grow(-1.5), Color("2d3050"))


func _bar(r: Rect2, amount: float, tint: Color) -> void:
	draw_rect(r.grow(1.0), Color("1d1a2b"))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(amount, 0.0, 1.0), r.size.y)), tint)


func _label(at: Vector2, text: String, size: int, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, at, text, align, width, size, 3, Color("1d1a2b"))
	draw_string(font, at, text, align, width, size, Color.WHITE)


func _draw_star() -> void:
	var p: float = 1.0 - arena.star_t / 1.1
	var strength := sin(p * PI)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.9, 0.08, 0.05, 0.5 * strength))
	Art.star(self, size / 2.0, 30.0 + 90.0 * p, p * 9.0, Color(1, 0.55, 0.15, 0.85 * strength))
	Art.star(self, size / 2.0, 16.0 + 55.0 * p, -p * 9.0, Color(1, 0.9, 0.45, 0.95 * strength))


func _draw_pause() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.05, 0.12, 0.6))
	_panel(Rect2(50, 34, 380, 208), Color("f3c64a"))
	_label(Vector2(50, 54), "Paused", 16, HORIZONTAL_ALIGNMENT_CENTER, 380)
	_label(Vector2(64, 72), "Xbox", 9)
	_label(Vector2(128, 72), "Keyboard", 9)
	for i in CONTROLS.size():
		var y := 86.0 + i * 12.0
		_label(Vector2(64, y), CONTROLS[i][0], 10)
		_label(Vector2(128, y), CONTROLS[i][1], 10)
		_label(Vector2(184, y), CONTROLS[i][2], 10)
	if arena.can_add_slimes:
		_label(Vector2(50, 222), "While paused:  X / J adds a slime", 10, HORIZONTAL_ALIGNMENT_CENTER, 380)
	_label(Vector2(50, 236), "Y / L turns damage numbers " + ("off" if arena.show_damage else "on"), 10, HORIZONTAL_ALIGNMENT_CENTER, 380)
