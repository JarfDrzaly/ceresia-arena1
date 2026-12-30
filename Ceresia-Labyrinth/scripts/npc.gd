extends Node2D
## Someone to talk to, set up from the "npcs" list in data/dialogue.json.
## Placeholder look. Shows an "X" bubble when the lead is close enough to talk.

const T = preload("res://scripts/tuning.gd")
const DARK := Color("1d1a2b")
const SKIN := Color("f7cfae")
const RADIUS := 7.0

var arena: Node2D
var id := ""
var display_name := ""
var conversation := ""
var tint := Color.WHITE
var hair := Color("4a3426")
var facing := 1.0
var bob := 0.0
var lift := 0.0                  # how far up the picture is drawn, for a bounce


func setup(info: Dictionary) -> void:
	id = str(info.get("id", ""))
	display_name = str(info.get("name", id))
	conversation = str(info.get("talk", ""))
	tint = Color(str(info.get("color", "#8d92a8")))
	hair = Color(str(info.get("hair", "#4a3426")))
	var at: Array = info.get("at", [0, 0])
	position = Vector2(at[0], at[1])


func tick(dt: float) -> void:
	bob += dt
	var dx: float = arena.lead().position.x - position.x
	if absf(dx) > 4.0:
		facing = signf(dx)
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 8.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2(0, lift), 0.0, Vector2(facing, 1))
	var robe := tint.darkened(0.25)
	var parts := [
		[-6, -14, 12, 14, tint], [-6, -3, 12, 3, robe], [-8, -13, 3, 8, tint], [5, -13, 3, 8, tint],
		[-5, -25, 10, 10, SKIN], [-6, -27, 12, 5, hair], [-6, -24, 2, 6, hair], [4, -24, 2, 3, hair],
		[1, -21, 2, 3, DARK], [-3, -21, 2, 3, DARK],
	]
	for p in parts:
		draw_rect(Rect2(p[0], p[1], p[2], p[3]).grow(1.0), DARK)
	for p in parts:
		draw_rect(Rect2(p[0], p[1], p[2], p[3]), p[4])
	if id == "tilly":
		_tilly_details()
	draw_set_transform(Vector2.ZERO)
	if arena.talk_target == self and not arena.dialogue.active:
		_prompt(Vector2(0, -38 + sin(bob * 5.0) * 1.5))


## Her yellow bow and scarf, purple apron and round glasses.
func _tilly_details() -> void:
	for p in [
		[-9, -24, 4, 12, hair], [-10, -18, 3, 9, hair], [-5, -30, 4, 4, Color("f3c64a")], [0, -30, 4, 4, Color("f3c64a")],
		[-1, -29, 1, 2, DARK], [-5, -15, 10, 3, Color("f3c64a")], [-4, -11, 8, 10, Color("6b3fa0")],
	]:
		draw_rect(Rect2(p[0], p[1], p[2], p[3]), p[4])
	for x in [-2.0, 3.0]:
		draw_circle(Vector2(x, -19.5), 2.6, DARK)
		draw_circle(Vector2(x, -19.5), 1.8, Color("e9e4ff"))
		draw_circle(Vector2(x, -19.5), 0.7, Color("8a7bc8"))


## The Xbox X button, so it's clear what to press.
func _prompt(at: Vector2) -> void:
	draw_circle(at, 7.5, DARK)
	draw_circle(at, 6.0, Color("4c81dc"))
	var font := ThemeDB.fallback_font
	var w := font.get_string_size("X", HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	draw_string(font, at + Vector2(-w / 2.0, 3.5), "X", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)
