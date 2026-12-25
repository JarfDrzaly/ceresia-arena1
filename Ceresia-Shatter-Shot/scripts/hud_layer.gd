extends Control
## Everything flat on top of the boards. The words and numbers come from shatter_shot.gd.

const F = preload("res://scripts/tilt_tuning.gd")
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
	if game.mode == "title":
		_title()
	else:
		_play()
	if game.paused:
		_pause()
	_label(Vector2(350, 266), game.BUILD, 8, HORIZONTAL_ALIGNMENT_RIGHT, 124)


func _title() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.05, 0.12, 0.86))
	_label(Vector2(0, 52), "Shatter Shot", 28, CENTER, 480)
	_label(Vector2(0, 70), "Tilt the board. Roll every orb into a hole.", 10, CENTER, 480)
	var rows := [["Race the searcher", "Win two rounds to learn Shatter Shot" if F.n("race_wins") == 2.0 else "Win to learn Shatter Shot", game.save["learned"]],
		["Beat the clock", "%d seconds, two harder boards, a crown piece" % int(F.n("clock")) if game.clock_open() else "Win the race first", game.save["crown"]]]
	for i in rows.size():
		var r := Rect2(110, 92 + i * 50, 260, 42)
		_panel(r, GOLD if game.pick == i else Color("5c607a"))
		var dim: bool = i == 1 and not game.clock_open()
		_label(r.position + Vector2(14, 18), rows[i][0], 13, HORIZONTAL_ALIGNMENT_LEFT, -1.0, Color("8d92a8") if dim else Color.WHITE)
		_label(r.position + Vector2(14, 33), rows[i][1], 9, HORIZONTAL_ALIGNMENT_LEFT, -1.0, Color("cfd6e4"))
		if rows[i][2]:
			if i == 0:
				Art.spell_icon(self, "shatter", r.end - Vector2(24, 21))
			else:
				crown(r.end - Vector2(24, 20), 0.8)
	_label(Vector2(0, 212), "Left stick / WASD: choose and tilt        A / Space: start", 9, CENTER, 480)
	_label(Vector2(0, 226), "View / F1: sliders        Menu / Enter: pause while playing", 9, CENTER, 480)
	var test := "Y / L: open the second try for testing        Backspace: forget progress"
	_label(Vector2(0, 240), test, 9, CENTER, 480, Color("cfd6e4"))


func _play() -> void:
	var race: bool = game.kind == "race"
	_name_plate(Rect2(12, 6, 34, 34) if race else Rect2(140, 6, 34, 34), "Angela", game.face(), game.mine, Color("e8c766"))
	if race:
		_name_plate(Rect2(268, 6, 34, 34), "Searcher", "S1", game.theirs, Color("5fb8b0"))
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
	elif game.mode == "card":
		_card()


func _card() -> void:
	var r := Rect2(100, 68, 280, 140)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.05, 0.12, 0.6))
	_panel(r, GOLD)
	var bob := sin(game.clock_t * 3.0) * 2.0
	var won: bool = game.won
	if won and game.kind == "race":
		var tip := Vector2(240, 100 + bob)
		draw_line(tip + Vector2(-46, 0), tip + Vector2(40, 0), Color(0.45, 0.85, 1, 0.7), 9.0)
		draw_line(tip + Vector2(-46, 0), tip + Vector2(46, 0), Color.WHITE, 3.0)
		for i in 4:
			Art.gem(self, tip + Vector2(30 - i * 20, sin(game.clock_t * 8.0 + i * 2.0) * 8.0), 1.2, Color("c9f2ff"))
		_label(Vector2(100, 142), "Angela learned Shatter Shot!" if game.first_time else "You won again!", 15, CENTER, 280)
	elif won:
		crown(Vector2(240, 100 + bob), 1.8)
		_label(Vector2(100, 142), "You got a crown piece!" if game.first_time else "Beat the clock again!", 15, CENTER, 280)
	else:
		_label(Vector2(100, 114), "Not this time", 20, CENTER, 280)
		_label(Vector2(100, 142), "Rounds: %d to %d" % [game.wins, game.rival_wins] if game.kind == "race" and F.n("race_wins") > 1.0 else "Board %d: %d of %d orbs in" % [game.clock_board + 1, game.mine.count(), game.mine.holes.size()], 12, CENTER, 280)
	if won:
		var line := "Your time: %.1f seconds" % game.spent()
		if game.kind == "race" and F.n("race_wins") > 1.0:
			line = "Rounds: %d to %d" % [game.wins, game.rival_wins]
		_label(Vector2(100, 160), line, 10, CENTER, 280)
	_label(Vector2(100, 184), "A / Space: %s" % ("play again" if won else "try again"), 10, CENTER, 280)
	_label(Vector2(100, 198), "B / K: back to the menu", 10, CENTER, 280)


## One star for each round won, and dark ones for the rounds still needed.
func _round_stars(at: Vector2, got: int, tint: Color) -> void:
	for i in int(F.n("race_wins")):
		var c := at + Vector2(i * 17, 0)
		Art.star(self, c, 8.5, -PI / 2.0, DARK)
		Art.star(self, c, 6.5, -PI / 2.0, tint if i < got else Color("46415c"))


## One gold piece of a broken crown.
func crown(at: Vector2, s: float) -> void:
	var pts := PackedVector2Array()
	for p in [[-13, 10], [-13, -6], [-6, 1], [0, -13], [5, 0], [9, -4], [6, 3], [10, 10]]:
		pts.append(at + Vector2(p[0], p[1]) * s)
	draw_colored_polygon(pts, GOLD)
	pts.append(pts[0])
	draw_polyline(pts, DARK, 1.5)
	draw_circle(at + Vector2(-1, 3) * s, 3.0 * s, Color("e0406a"))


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
	var rows := ["Left stick / WASD: tilt the board", "Orbs that roll too fast skip over the holes", "Menu / Enter: keep playing", "View / F1: sliders", "B / K: back to the menu"]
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
