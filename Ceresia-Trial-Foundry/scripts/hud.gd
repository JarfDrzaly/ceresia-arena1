extends Control
## Health, magic and spells as pictures, with no numbers. Gold is the one count. Also the pause screen.

const T = preload("res://scripts/tuning.gd")
const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")
const Sprites = preload("res://scripts/hero_sprites.gd")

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
	["RT", "R", "Use the tool you touched"],
]

var arena: Node2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	size = get_viewport_rect().size
	if arena.star_t > 0.0:
		_draw_star()
	var h: Node2D = arena.lead()
	var mate: Node2D = arena.partner()

	# Health over magic beside the portrait, one slanted segment for each slot.
	var trim := Color("e8c766")
	var line := 12.0 + maxf(h.max_hp * 10.0, h.max_mp * 9.0)
	draw_rect(Rect2(40, 21, line + 1.0, 3), Color("1d1a2b"))
	draw_rect(Rect2(40, 22, line, 1), trim)
	_panel(Rect2(6, 6, 34, 34), trim)
	Sprites.face(self, h.who, "hurt" if h.hurt_t > 0.0 else "low" if h.hp <= 2 else "calm", Rect2(7.5, 7.5, 31, 31))
	Art.slant_bar(self, Vector2(45, 10), h.max_hp, h.hp, Vector2(10, 9), Color("f5281e"), Color("ffc233"))
	Art.slant_bar(self, Vector2(45, 27), h.max_mp, int(h.mp), Vector2(9, 7), Color("1f4df0"), Color("35c8ff"))

	_panel(Rect2(6, 44, 22, 22), Color("8d92a8"))
	Sprites.face(self, mate.who, "low" if mate.down_t > 0.0 else "calm", Rect2(7.5, 45.5, 19, 19))
	if mate.down_t > 0.0:
		draw_rect(Rect2(7, 45, 20, 20), Color(0, 0, 0, 0.55))

	var spells: Array = T.SPELLS[h.who]
	# Only the chosen ability shows, between the second hero and the held tool. LB / RB turns to the next.
	for i in [h.spell_i]:
		var box := Rect2(36, 44, 22, 22)
		var open: bool = i < arena.rank
		_panel(box, Color("f3c64a") if i == h.spell_i else Color("5c607a"))
		if open:
			Art.spell_icon(self, spells[i]["id"], box.get_center())
			if h.mp < spells[i]["cost"]:
				draw_rect(box, Color(0, 0, 0, 0.5))
		else:
			draw_arc(box.get_center() + Vector2(0, -2), 3.5, PI, TAU, 10, Color("8d92a8"), 1.5)
			draw_rect(Rect2(box.get_center() + Vector2(-5, -2), Vector2(10, 7)), Color("8d92a8"))
	if arena.ability_t > 0.0:
		_label(Vector2(36, 78), spells[h.spell_i]["name"], 9)

	# Gold is shared, so it sits apart from either hero's bars.
	var coins := str(arena.gold)
	_label(Vector2(412, 20), coins, 12, HORIZONTAL_ALIGNMENT_RIGHT, 60)
	var coins_w := ThemeDB.fallback_font.get_string_size(coins, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	Art.coin(self, Vector2(463.0 - coins_w, 16), 1.0)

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



func _label(at: Vector2, text: String, size: int, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, at, text, align, width, size, 3, Color("1d1a2b"))
	draw_string(font, at, text, align, width, size, Color.WHITE)


func _draw_star() -> void:
	var p: float = 1.0 - arena.star_t / 1.1
	var strength := sin(p * PI)
	# Everything starts at Dani and sweeps out past the edges of the screen.
	var at: Vector2 = arena.get_viewport().get_canvas_transform() * arena.star_at
	var reach: float = Fx.star_reach(1.1 - arena.star_t)
	var fade := clampf(arena.star_t / 0.3, 0.0, 1.0)
	draw_circle(at, reach, Color(0.9, 0.08, 0.05, 0.4 * fade))
	if reach > 4.0:
		draw_arc(at, reach, 0, TAU, 72, Color(1, 0.6, 0.2, 0.9 * fade), 10.0)
		draw_arc(at, reach, 0, TAU, 72, Color(1, 0.95, 0.6, 0.9 * fade), 4.0)
	Art.star(self, at, 22.0 + reach * 0.75, p * 4.0, Color(1, 0.55, 0.15, 0.6 * strength))
	Art.star(self, at, 14.0 + reach * 0.35, -p * 6.0, Color(1, 0.9, 0.45, 0.85 * strength))


func _draw_pause() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.05, 0.12, 0.6))
	_panel(Rect2(50, 34, 380, 208), Color("f3c64a"))
	_label(Vector2(50, 54), "Paused", 16, HORIZONTAL_ALIGNMENT_CENTER, 380)
	_label(Vector2(64, 72), "Xbox", 9)
	_label(Vector2(128, 72), "Keyboard", 9)
	var rows: Array = arena.control_list(CONTROLS)
	for i in rows.size():
		var y := 88.0 + i * 14.0
		_label(Vector2(64, y), rows[i][0], 10)
		_label(Vector2(128, y), rows[i][1], 10)
		_label(Vector2(184, y), rows[i][2], 10)
	_label(Vector2(50, 213), "While paused:  X / J adds a slime", 10, HORIZONTAL_ALIGNMENT_CENTER, 380)
	_label(Vector2(50, 229), "Y / L turns damage numbers " + ("off" if arena.show_damage else "on"), 10, HORIZONTAL_ALIGNMENT_CENTER, 380)
