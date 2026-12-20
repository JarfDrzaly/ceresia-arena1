extends Control
## Sliders for every number in foundry_tuning.gd. The level waits while this is open.

const F = preload("res://scripts/foundry_tuning.gd")
const ROW_H := 15.0
const TOP := 62.0
const BAR := Rect2(244, 0, 130, 5)   # y is filled in for each row

var arena: Node2D
var active := false
var page := 0
var row := 0
var hold_t := 0.0
var old_tile := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func open() -> void:
	active = true
	visible = true
	row = 0
	hold_t = 0.0
	old_tile = F.n("tile")
	arena.sfx.play("tick")
	queue_redraw()


func close(start_over := false) -> void:
	active = false
	visible = false
	F.save()
	if F.n("tile") != old_tile:
		arena.rebuild()
	elif start_over:
		arena.reset()
	# The button that closed this must not also act in the level.
	arena.lead().attack_buffer = 0.0
	arena.lead().spell_buffer = 0.0
	arena.hud.queue_redraw()


func rows() -> Array:
	return F.SPEC.filter(func(s): return s[0] == page)


func step(dt: float) -> void:
	if Input.is_action_just_pressed("tuning") or Input.is_action_just_pressed("spell") or Input.is_key_pressed(KEY_ESCAPE):
		close()
		return
	if Input.is_action_just_pressed("pause"):
		close(true)
		return
	if Input.is_action_just_pressed("spell_next") or Input.is_action_just_pressed("spell_prev"):
		page = posmod(page + (1 if Input.is_action_just_pressed("spell_next") else -1), F.PAGES.size())
		row = 0
	var list := rows()
	if Input.is_action_just_pressed("move_down"):
		row = posmod(row + 1, list.size())
	elif Input.is_action_just_pressed("move_up"):
		row = posmod(row - 1, list.size())
	var spec: Array = list[row]

	var side := Input.get_axis("move_left", "move_right")
	if absf(side) < 0.5:
		hold_t = 0.0
	else:
		var before := hold_t
		hold_t += dt
		# One step on the press, then a steady run while it is held.
		if before == 0.0 or (hold_t > 0.35 and int(hold_t / 0.05) != int(before / 0.05)):
			F.put(spec[1], F.n(spec[1]) + signf(side) * spec[6])
	if Input.is_action_just_pressed("attack"):
		F.put(spec[1], spec[3])
	if Input.is_action_just_pressed("swap"):
		F.reset_all()
		arena.sfx.play("swap")
	_mouse(list)
	queue_redraw()


func _mouse(list: Array) -> void:
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	var at := get_local_mouse_position()
	var i := int(floor((at.y - TOP + 11.0) / ROW_H))
	if i < 0 or i >= list.size() or at.x < BAR.position.x - 6.0 or at.x > BAR.end.x + 6.0:
		return
	row = i
	F.put(list[i][1], lerpf(list[i][4], list[i][5], clampf((at.x - BAR.position.x) / BAR.size.x, 0.0, 1.0)))


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0.05, 0.05, 0.12, 0.55))
	draw_rect(Rect2(28, 14, 424, 242), Color("f3c64a"))
	draw_rect(Rect2(29.5, 15.5, 421, 239), Color("2d3050"))
	_text(font, Vector2(40, 33), "Tuning: " + F.PAGES[page], 13, Color("ffe9a8"))
	_text(font, Vector2(340, 33), "LB / RB  page %d of %d" % [page + 1, F.PAGES.size()], 8, Color.WHITE)
	var list := rows()
	for i in list.size():
		var s: Array = list[i]
		var y := TOP + i * ROW_H
		var value := F.n(s[1])
		if i == row:
			draw_rect(Rect2(34, y - 10.5, 412, ROW_H - 1), Color("4a5080"))
		_text(font, Vector2(40, y), s[2], 9, Color.WHITE)
		var bar := Rect2(BAR.position.x, y - 6.0, BAR.size.x, BAR.size.y)
		draw_rect(bar, Color("1d1a2b"))
		var part: float = (value - s[4]) / (s[5] - s[4])
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * part, bar.size.y)), Color("8edade"))
		var mark: float = bar.position.x + bar.size.x * (s[3] - s[4]) / (s[5] - s[4])
		draw_line(Vector2(mark, bar.position.y - 2), Vector2(mark, bar.end.y + 2), Color("f3c64a"), 1.0)
		draw_circle(Vector2(bar.position.x + bar.size.x * part, bar.get_center().y), 4.0, Color.WHITE)
		var changed := not is_equal_approx(value, s[3])
		_text(font, Vector2(386, y), String.num(value, 2) + (" *" if changed else ""), 9, Color("ffe97a") if changed else Color.WHITE)
	_text(font, Vector2(40, 238), "Left / right: change    X / J: this one back to default    Y / L: all back to default", 8, Color("cfd6e4"))
	_text(font, Vector2(40, 249), "View / F1 / B: close and keep playing    Menu / Enter: close and start the level over", 8, Color("cfd6e4"))


func _text(font: Font, at: Vector2, line: String, size_px: int, tint: Color) -> void:
	draw_string(font, at, line, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, tint)
