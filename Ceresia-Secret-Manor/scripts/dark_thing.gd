extends Node2D
## What stands in the Dark Dungeon: the mothlamps, the lantern on its stand, the painted eyes,
## the two rats behind their fence, the gold, the amulets and the crystal.

const Pictures = preload("res://scripts/pictures.gd")
const DARK := Color("0d0e1e")

var arena: Node2D
var kind := "lamp"
var room := ""
var number := 0
var lamp: RefCounted = null
var clock := 0.0
var look := 1.0
var last_x := 0.0
var woke := 0.0                  # how long the lamp has burned


func tick(dt: float) -> void:
	visible = arena.screen != null and arena.screen.id == room
	clock += dt
	if kind == "rat":
		position = arena.rat_spot(number)
		if absf(position.x - last_x) > 0.05:
			look = signf(position.x - last_x)
		last_x = position.x
	elif kind == "crystal":
		position = arena.level.nave_middle()
	if visible:
		queue_redraw()


func _draw() -> void:
	var l: Node2D = arena.level
	match kind:
		"lamp": _lamp()
		"lantern":
			_shade(13.0)
			if not l.lantern_taken:
				draw_circle(Vector2(0, -20), 18.0 + sin(clock * 3.0), Color(1, 0.85, 0.5, 0.22))
			Pictures.draw(self, "mothlight-stand", Vector2(0, 2), 1 if l.lantern_taken else 0, Color.WHITE, 0.0, Vector2.ONE * 1.25)
		"eye":
			_eye(l.lit_at(position + Vector2(0, 14)), number == 3 and l.blink_t > 0.0)
		"rat":
			if not l.gate_d_open or arena.screen.id == room:
				_shade(8.0)
				Pictures.draw(self, "gutter-rat", Vector2(0, 1), 12 + int(clock * 14.0) % 4 if arena.rat_moves(number) else int(clock * 2.0) % 2, Color(1.7, 1.6, 1.7), 0.0, Vector2(look, 1) * 1.5)
		"gold":
			if not l.gold_taken.has(room):
				_shade(9.0)
				for p in [Vector2(-5, -3), Vector2(5, -3), Vector2(0, -7), Vector2(0, -2)]:
					draw_circle(p, 5.0, DARK)
					draw_circle(p, 4.0, Color("f3c64a"))
					draw_circle(p + Vector2(-1, -1), 1.4, Color("fff1b0"))
		"heart", "magic":
			if not l.amulets_taken.has(room):
				_shade(6.0)
				Pictures.draw(self, kind + "-amulet", Vector2(0, -16 + sin(clock * 3.0) * 2.0))
		"crystal":
			if l.moth_beaten and not l.dark_crystal_taken and arena.eater == null:
				_shade(13.0)
				Pictures.draw(self, "dark-crystal", Vector2(0, -6 + sin(clock * 2.5) * 2.0), int(clock * 6.0) % 4, Color.WHITE, 0.0, Vector2.ONE * 2.0)


## Asleep it is dull, burning it is bright, eaten it is cracked and black.
func _lamp() -> void:
	var up := Vector2(0, -33)
	_shade(9.0)
	woke = minf(woke + 1.0 / 60.0, 1.0) if lamp.lit() else 0.0
	var f := 0
	if lamp.dead > 0.0:
		f = 12
	elif lamp.flicker > 0.0:
		f = 8 + int(clock * 14.0) % 4
	elif lamp.lit():
		draw_circle(up, 16.0 + sin(clock * 6.0), Color(1, 0.85, 0.45, 0.25))
		f = 1 + int(woke * 10.0) if woke < 0.3 else 4 + int(clock * 6.0) % 4
		if lamp.left < 2.5 and not (arena.level.moth_beaten and room == arena.level.NAVE):
			f = 8 + int(clock * 9.0) % 4
	Pictures.draw(self, "mothlamp", Vector2(0, 4), f)
	if lamp.flicker > 0.0:
		draw_arc(up, 11.0 + 8.0 * fmod(clock * 2.0, 1.0), 0, TAU, 24, Color(1, 0.45, 0.35, 0.8), 1.5)


## Painted on the wall. Only one of them blinks, when light is on it.
func _eye(lit: bool, blinks: bool) -> void:
	if number == 3 and arena.level.eye_open:
		return
	Pictures.draw(self, "painted-eye", Vector2(0, 3), 1 + int(clock * 9.0) % 3 if blinks else 0, Color(1.6, 1.6, 1.5) if lit else Color(1.0, 1.0, 1.2))


func _shade(size: float) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, size, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO)
