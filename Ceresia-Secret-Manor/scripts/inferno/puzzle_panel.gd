extends Control
## Sliders for every number in puzzle_tuning.gd. Opens from the menu.

const F = preload("res://scripts/inferno/puzzle_tuning.gd")
const ROW_H := 12.0
const TOP := 52.0

var active := false
var row := 0
var hold_t := 0.0
var sfx: Node


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func open() -> void:
	active = true
	visible = true
	hold_t = 0.0
	sfx.play("tick")
	queue_redraw()


func close() -> void:
	active = false
	visible = false
	F.save()


func step(dt: float) -> void:
	if Input.is_action_just_pressed("tuning") or Input.is_action_just_pressed("back") or Input.is_action_just_pressed("pause"):
		close()
		return
	if Input.is_action_just_pressed("down"):
		row = posmod(row + 1, F.SPEC.size())
	elif Input.is_action_just_pressed("up"):
		row = posmod(row - 1, F.SPEC.size())
	var s: Array = F.SPEC[row]
	var side := Input.get_axis("left", "right")
	if absf(side) < 0.5:
		hold_t = 0.0
	else:
		var before := hold_t
		hold_t += dt
		if before == 0.0 or (hold_t > 0.35 and int(hold_t / 0.05) != int(before / 0.05)):
			F.put(s[0], F.n(s[0]) + signf(side) * s[5])
	if Input.is_action_just_pressed("flip"):
		F.put(s[0], s[2])
	if Input.is_action_just_pressed("drop"):
		F.values.clear()
		sfx.play("swap")
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0.05, 0.05, 0.12, 0.7))
	draw_rect(Rect2(28, 14, 424, 242), Color("f3c64a"))
	draw_rect(Rect2(29.5, 15.5, 421, 239), Color("2d3050"))
	_text(Vector2(40, 33), "Tuning: Inferno puzzle", 13, Color("ffe9a8"))
	for i in F.SPEC.size():
		var s: Array = F.SPEC[i]
		var y := TOP + i * ROW_H
		var value := F.n(s[0])
		if i == row:
			draw_rect(Rect2(34, y - 9.5, 412, ROW_H - 1), Color("4a5080"))
		_text(Vector2(40, y), s[1], 9, Color.WHITE)
		var bar := Rect2(256, y - 5.5, 120, 5)
		draw_rect(bar, Color("1d1a2b"))
		var part: float = (value - s[3]) / (s[4] - s[3])
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * part, bar.size.y)), Color("8edade"))
		var mark: float = bar.position.x + bar.size.x * (s[2] - s[3]) / (s[4] - s[3])
		draw_line(Vector2(mark, bar.position.y - 1.5), Vector2(mark, bar.end.y + 1.5), Color("f3c64a"), 1.0)
		draw_circle(Vector2(bar.position.x + bar.size.x * part, bar.get_center().y), 3.5, Color.WHITE)
		var changed := not is_equal_approx(value, s[2])
		_text(Vector2(390, y), (str(int(value)) if value == floorf(value) else String.num(value, 2)) + (" *" if changed else ""), 9, Color("ffe97a") if changed else Color.WHITE)
	_text(Vector2(40, 248), "Left / right: change    X / J: this one back to default    Y / L: all back to default    View / F1 / B: close", 8, Color("cfd6e4"))


func _text(at: Vector2, line: String, size_px: int, tint: Color) -> void:
	draw_string(ThemeDB.fallback_font, at, line, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, tint)
