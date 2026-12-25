extends Control
## Carriage health, the clock, the bandit count on the second go, and the menus.

const T = preload("res://scripts/tuning.gd")
const Art = preload("res://scripts/art.gd")
const RideArt = preload("res://scripts/ride_art.gd")

const GOLD := Color("f3c64a")
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
const CONTROLS := [
	["Left stick", "WASD", "Aim"],
	["B or X", "K / J", "Shoot a Flame Arrow"],
	["Hold, let go", "Hold, let go", "Shoot three at once"],
	["Menu", "Esc", "Pause"],
	["View", "Bksp", "Back to the title"],
]

var ride: Node2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	size = get_viewport_rect().size
	if ride.phase == "title":
		_title()
		return
	_aim()
	_status()
	match ride.phase:
		"count":
			_text(108, str(ceili(ride.count_t)), 40)
			_text(238, "Stop %d bandits before time runs out!" % T.BANDIT_GOAL if ride.second else "Protect the carriage until Trident Harbor!", 13)
		"won", "lost":
			_ending()
	if ride.paused:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.05, 0.12, 0.6))
		RideArt.panel(self, Rect2(80, 60, 320, 140), GOLD)
		_text(84, "Paused", 16)
		_controls(106)


func _text(y: float, text: String, font_size: int, tint := Color.WHITE) -> void:
	RideArt.label(self, Vector2(0, y), text, font_size, CENTER, 480, tint)


func _controls(y: float) -> void:
	for i in CONTROLS.size():
		for k in 3:
			RideArt.label(self, Vector2([96, 180, 262][k], y + i * 16), CONTROLS[i][k], 10)


func _title() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.05, 0.12, 0.35))
	_text(34, "The Road to Trident Harbor", 22, GOLD)
	var rows := [["First ride", "Keep the carriage safe for 90 seconds"],
		["Second ride", "Stop %d bandits in 90 seconds, or %d for a crown piece" % [T.BANDIT_GOAL, int(T.RIDE_TIME - T.CROWN_LEFT)] if ride.unlocked else "Win the first ride to open this"]]
	for i in 2:
		var r := Rect2(100, 48 + i * 36, 280, 30)
		RideArt.panel(self, r, GOLD if i == ride.choice else Color("5c607a"))
		var tint := Color.WHITE if i == 0 or ride.unlocked else Color("8d92a8")
		RideArt.label(self, r.position + Vector2(10, 13), rows[i][0], 11, HORIZONTAL_ALIGNMENT_LEFT, -1, tint)
		RideArt.label(self, r.position + Vector2(10, 25), rows[i][1], 9, HORIZONTAL_ALIGNMENT_LEFT, -1, tint)
	if ride.crown:
		RideArt.crown_piece(self, Vector2(364, 98), 0.7)
	RideArt.panel(self, Rect2(80, 174, 320, 82), Color("5c607a"))
	_controls(188)
	RideArt.label(self, Vector2(6, 266), "A / Space: start", 8)
	RideArt.label(self, Vector2(372, 266), ride.BUILD, 8, HORIZONTAL_ALIGNMENT_RIGHT, 102)


func _aim() -> void:
	if ride.phase != "ride" and ride.phase != "count":
		return
	var from: Vector2 = ride.hand()
	for i in range(2, 7):
		var at: Vector2 = from + ride.aim * i * 13.0
		draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color(0.11, 0.1, 0.17, 0.6))
		draw_rect(Rect2(at - Vector2(1, 1), Vector2(2, 2)), Color(1, 0.95, 0.6))
	if ride.charging and ride.charge_t > 0.12:
		var p := clampf(ride.charge_t / T.ARROW_CHARGE, 0.0, 1.0)
		if p >= 1.0:
			draw_arc(from, 19.0 + sin(Time.get_ticks_msec() * 0.02) * 2.0, 0, TAU, 28, Color(1, 0.9, 0.4), 2.5)
		else:
			draw_arc(from, 19.0, -PI / 2.0, -PI / 2.0 + TAU * p, 28, Color(1, 0.6, 0.25), 2.0)


func _status() -> void:
	RideArt.label(self, Vector2(8, 14), "Carriage", 10)
	for i in T.CARRIAGE_HP:
		var at := Vector2(13 + i * 11, 23)
		Art.heart(self, at, 1.35, RideArt.DARK)
		Art.heart(self, at, 1.0, Color("ff4d6d") if i < ride.hp else Color("5a4a5c"))

	var low: bool = ride.t_left <= 10.0 and ride.phase == "ride"
	_text(24, str(ceili(ride.t_left)), 22, Color("ff8a7a") if low else Color.WHITE)
	if ride.second:
		RideArt.label(self, Vector2(372, 24), "%d / %d" % [ride.beaten, T.BANDIT_GOAL], 18, HORIZONTAL_ALIGNMENT_RIGHT, 100, GOLD)
		RideArt.label(self, Vector2(372, 35), "bandits", 9, HORIZONTAL_ALIGNMENT_RIGHT, 100)
		# The seconds left to earn the crown piece, gone once it is out of reach.
		if ride.t_left >= T.CROWN_LEFT and ride.phase in ["count", "ride"]:
			RideArt.crown_piece(self, Vector2(282, 17), 0.6)
			RideArt.label(self, Vector2(292, 21), str(ceili(ride.t_left - T.CROWN_LEFT)), 11, HORIZONTAL_ALIGNMENT_LEFT, -1, GOLD)

	# How far along the road they are, from Mercitorita to the harbor.
	var p: float = 1.0 - ride.t_left / T.RIDE_TIME
	draw_rect(Rect2(139, 257, 202, 6), RideArt.DARK)
	draw_rect(Rect2(140, 258, 200, 4), Color("5c607a"))
	draw_rect(Rect2(140, 258, 200 * p, 4), GOLD)
	RideArt.blocks(self, [[137 + 200 * p, 255, 8, 7, Color("b0413e")]])
	RideArt.label(self, Vector2(60, 264), "Mercitorita", 8, HORIZONTAL_ALIGNMENT_RIGHT, 72)
	RideArt.label(self, Vector2(350, 264), "Trident Harbor", 8)


func _ending() -> void:
	var won: bool = ride.phase == "won"
	RideArt.panel(self, Rect2(90, 38, 300, 51), GOLD if won else Color("8d92a8"))
	if won and ride.second:
		if ride.crown_now:
			RideArt.crown_piece(self, Vector2(114, 62), 1.1)
			RideArt.crown_piece(self, Vector2(368, 62), 1.1)
			_text(56, "You got a crown piece!" if ride.new_crown else "Crown time again!", 18, GOLD)
			_text(71, "All %d bandits, %d seconds to spare" % [T.BANDIT_GOAL, int(ride.t_left)], 11)
		else:
			_text(56, "All %d bandits beaten!" % T.BANDIT_GOAL, 18, GOLD)
			_text(71, "%d seconds to spare" % int(ride.t_left) if ride.crown else "Beat them in %d seconds for a crown piece" % int(T.RIDE_TIME - T.CROWN_LEFT), 11)
	elif won:
		_text(56, "You made it to Trident Harbor!", 17, GOLD)
		_text(71, "The second ride is open" if ride.new_unlock else "The carriage is safe", 11)
	elif ride.hp <= 0:
		_text(56, "The carriage broke down!", 18)
		_text(71, "Give it another go", 11)
	else:
		_text(56, "Time's up!", 18)
		_text(71, "%d of %d bandits beaten" % [ride.beaten, T.BANDIT_GOAL], 11)
	if ride.end_t > 1.0:
		var next := "try again" if not won else ("ride again" if ride.second else "start the second ride")
		_text(84, "A / Space: %s      View / Bksp: title" % next, 9)
