extends Control
## Everything flat on top of the boards. The words and numbers come from shatter_shot.gd.

const F = preload("res://scripts/shatter/tilt_tuning.gd")
const Art = preload("res://scripts/art.gd")
const Portraits = preload("res://scripts/portraits.gd")

const DARK := Color("1d1a2b")
const GOLD := Color("f3c64a")
const CENTER := HORIZONTAL_ALIGNMENT_CENTER

var game: Node2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	size = get_viewport_rect().size
	_play()
	if game.paused:
		_pause()


func _play() -> void:
	var race: bool = game.kind == "race"
	_name_plate(Rect2(12, 6, 34, 34) if race else Rect2(140, 6, 34, 34), "Angela", game.face(), game.mine, Color("e8c766"))
	if race:
		_name_plate(Rect2(268, 6, 34, 34), "Rime", game.rime_face(), game.theirs, Color("5fb8b0"))
	var t: float = game.mine.time if game.mine else 0.0
	if race:
		_label(Vector2(200, 24), "%.1f" % t, 13, CENTER, 64)
		if F.n("race_wins") > 1.0:
			_round_stars(Vector2(126, 18), game.wins, Color("ffd95a"))
			_round_stars(Vector2(394, 18), game.rival_wins, Color("8fe0d8"))
	else:
		var left := maxf(F.n("clock") - game.spent(), 0.0)
		var hot := left <= 10.0
		_label(Vector2(280, 32), "%.1f" % left, 24, CENTER, 80, Color("ff7a5c") if hot and fmod(left, 0.5) < 0.3 else Color.WHITE)
	if game.mode == "count":
		var n := ceili(game.wait_t)
		_label(Vector2(0, 150), str(n) if n > 0 else "Go!", 48, CENTER, 480)
		if race and F.n("race_wins") > 1.0:
			_label(Vector2(0, 100), "Round %d" % game.round_now(), 22, CENTER, 480)
		elif not race:
			_label(Vector2(0, 100), "Board %d of 2" % (game.clock_board + 1), 22, CENTER, 480)
	elif game.mode == "play" and game.mine.time < 0.7:
		_label(Vector2(0, 150), "Go!", 48, CENTER, 480)
	elif game.mode == "end":
		_label(Vector2(0, 150), game.banner, 32, CENTER, 480)


## One star for each round won, and dark ones for the rounds still needed.
func _round_stars(at: Vector2, got: int, tint: Color) -> void:
	for i in int(F.n("race_wins")):
		var c := at + Vector2(i * 17, 0)
		Art.star(self, c, 8.5, -PI / 2.0, DARK)
		Art.star(self, c, 6.5, -PI / 2.0, tint if i < got else Color("46415c"))


func _name_plate(r: Rect2, who: String, id: String, board: RefCounted, edge: Color) -> void:
	_panel(r, edge)
	var tex := Portraits.texture(id)
	if tex:
		draw_texture_rect(tex, r.grow(-1.5), false)
	else:
		draw_rect(r.grow(-1.5), Color("3f8f8a"))
		_label(r.position + Vector2(0, 26), "S", 24, CENTER, r.size.x)
	_label(Vector2(r.end.x + 7, 18), who, 11)
	for i in board.holes.size():
		var at := Vector2(r.end.x + 13 + i * 14, 30)
		draw_circle(at, 5.5, DARK)
		draw_circle(at, 4.2, edge.lightened(0.3) if i < board.count() else Color("46415c"))


func _pause() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.05, 0.12, 0.6))
	_panel(Rect2(110, 66, 260, 140), GOLD)
	_label(Vector2(110, 92), "Paused", 18, CENTER, 260)
	var rows := ["Left stick / WASD: tilt the board", "Orbs that roll too fast skip over the holes", "Menu / Enter: keep playing", "View / F1: sliders", "B / K: leave the game"]
	for i in rows.size():
		_label(Vector2(110, 116 + i * 17), rows[i], 10, CENTER, 260)


func _panel(r: Rect2, edge: Color) -> void:
	draw_rect(r.grow(1.5), DARK)
	draw_rect(r, edge)
	draw_rect(r.grow(-1.5), Color("2d3050"))


func _label(at: Vector2, text: String, font_size: int, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, tint := Color.WHITE) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, at, text, align, width, font_size, 4, DARK)
	draw_string(font, at, text, align, width, font_size, tint)
