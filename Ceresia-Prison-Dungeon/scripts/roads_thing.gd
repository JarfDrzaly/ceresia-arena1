extends "res://scripts/npc.gd"
## Signs, the bridge posts, the lever and the cat-eared people of Fayrock. All but Mallow, Pyra and Rime are placeholder drawings.

var kind := "sign"
const Sprites = preload("res://scripts/hero_sprites.gd")
const Pictures = preload("res://scripts/pictures.gd")
const MALLOW := "res://art/characters/npcs/mallow-idle.png"   # S, SE, E, NE, then N, NW, W, SW
const IDLE := {"pyra": preload("res://art/characters/npcs/pyra-idle.png"), "rime": preload("res://art/characters/npcs/rime-idle.png")}
const ARGUE := {"pyra": preload("res://art/characters/npcs/pyra-argue.png"), "rime": preload("res://art/characters/npcs/rime-argue.png")}
const LOOKS_FROM := 110.0        # Mallow turns to someone this close, and faces south otherwise

var sheet: Texture2D = null
var sibling := ""                # "pyra" or "rime"


func _draw() -> void:
	if sibling != "":
		var talking: bool = arena.dialogue.active and arena.dialogue.speaker().to_lower() == sibling
		talking = talking and arena.dialogue.typing()
		_draw_sibling(talking)
		return
	if kind == "mallow":
		_draw_mallow()
		return
	if kind == "neighbor":
		for x in [-6.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([Vector2(x - 1.5, -25), Vector2(x + 2.5, -34), Vector2(x + 6.5, -25)]), DARK)
			draw_colored_polygon(PackedVector2Array([Vector2(x, -26), Vector2(x + 2.5, -31.5), Vector2(x + 5, -26)]), hair)
			draw_colored_polygon(PackedVector2Array([Vector2(x + 1, -26), Vector2(x + 2.5, -29.5), Vector2(x + 4, -26)]), Color("f0a8a0"))
		super._draw()
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 7.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	if kind == "lever":
		var tip := Vector2(9 if arena.level.gate_open else -9, -18)
		draw_line(Vector2(0, -4), tip, DARK, 5.0)
		draw_line(Vector2(0, -4), tip, Color("b9bfd1"), 3.0)
		draw_circle(tip, 4.5, DARK)
		draw_circle(tip, 3.3, Color("e33c44"))
		draw_rect(Rect2(-8, -6, 16, 7), DARK)
		draw_rect(Rect2(-7, -5, 14, 5), Color("8a6a4a"))
		if arena.talk_target == self and not arena.dialogue.active:
			_prompt(Vector2(0, -34 + sin(bob * 5.0) * 1.5))
		return
	draw_rect(Rect2(-3, -17, 6, 17), DARK)
	draw_rect(Rect2(-2, -16, 4, 15), Color("8a6a4a"))
	if kind == "sign" and arena.screen and arena.screen.id == "HIDE1":
		draw_rect(Rect2(-2, -16, 4, 15), Color("6b4a2c"))
		Pictures.draw(self, "wooden-sign", Vector2(0, -18))
	elif kind == "sign":
		draw_rect(Rect2(-11, -25, 22, 13), DARK)
		draw_rect(Rect2(-10, -24, 20, 11), Color("c79a62"))
		for y in [-21.0, -18.0]:
			draw_line(Vector2(-7, y), Vector2(7, y), Color("6b4a2c"), 1.0)
	elif not arena.level.bridges.any(func(b): return b.post == position and b.down):
		for y in [-13.0, -10.0, -7.0]:
			draw_line(Vector2(-4, y), Vector2(4, y + 1.0), Color("e6d2a0"), 2.0)
	if arena.talk_target == self and not arena.dialogue.active:
		_prompt(Vector2(0, -34 + sin(bob * 5.0) * 1.5))


## Whoever is talking waves their hands about. Otherwise they look at whoever is close,
## and at each other while one of them talks.
func _draw_sibling(talking: bool) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 8.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	var cell := Vector2(Sprites.WALK_CELL, Sprites.WALK_CELL)
	var to := Rect2(-Sprites.WALK_PIVOT * T.HERO_SCALE, cell * T.HERO_SCALE)
	if talking:
		var beat := fmod(bob, 0.61)
		var frame := 0 if beat < 0.135 else 1 if beat < 0.265 else 2 if beat < 0.475 else 3
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1))
		draw_texture_rect_region(ARGUE[sibling], to, Rect2(Vector2(frame, 0) * cell, cell))
		draw_set_transform(Vector2.ZERO)
	else:
		var away: Vector2 = arena.lead().position - position
		var side := 0
		if arena.dialogue.active:
			side = 1 if facing > 0.0 else 7
		elif away.length() < LOOKS_FROM:
			side = Sprites.facing_row(away)
		draw_texture_rect_region(IDLE[sibling], to, Rect2(Vector2(side % 4, side / 4) * cell, cell))
	if arena.talk_target == self and not arena.dialogue.active:
		_prompt(Vector2(0, -46 + sin(bob * 5.0) * 1.5))


func _draw_mallow() -> void:
	if sheet == null:
		sheet = arena.picture_file(MALLOW)
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 8.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	var to: Vector2 = arena.lead().position - position
	var side := Sprites.facing_row(to) if to.length() < LOOKS_FROM else 0
	var cell := Vector2(Sprites.WALK_CELL, Sprites.WALK_CELL)
	draw_texture_rect_region(sheet, Rect2(-Sprites.WALK_PIVOT * T.HERO_SCALE, cell * T.HERO_SCALE), Rect2(Vector2(side % 4, side / 4) * cell, cell))
	if arena.talk_target == self and not arena.dialogue.active:
		_prompt(Vector2(0, -46 + sin(bob * 5.0) * 1.5))
	elif not arena.has_task:
		_prompt_mark(Vector2(0, -48 + sin(bob * 4.0) * 2.0))


## An exclamation mark until he has given the task.
func _prompt_mark(at: Vector2) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, at + Vector2(-3, 6), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, DARK)
	draw_string(font, at + Vector2(-3, 6), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ffe97a"))
