extends Node2D
## What stands in the Windom Dungeon: the Ice Prowler's stand, the frost post, the rod's
## socket, the shock coils, the five fans, the beaten ram, the amulets and the crystal.

const Pictures = preload("res://scripts/pictures.gd")

var arena: Node2D
var kind := "coil"
var room := ""
var number := 0                  # which coil, or the fan's wall: north 0, east 1, south 2, west 3
var clock := 0.0


func tick(dt: float) -> void:
	visible = arena.screen != null and arena.screen.id == room
	clock += dt
	if kind == "ram":
		position = arena.level.ram_lies
	elif kind == "kneels":
		position = arena.level.kneels_at
	elif kind == "fan":
		z_index = 0 if number == 0 else 2   # the ram stands in front of the north one
	if visible:
		queue_redraw()


func _draw() -> void:
	var l: Node2D = arena.level
	match kind:
		"prowler":
			_shade(13.0)
			if not l.prowler_taken:
				draw_circle(Vector2(0, -22), 22.0 + sin(clock * 3.0) * 1.5, Color(0.7, 0.93, 1, 0.3))
			Pictures.draw(self, "ice-prowler-stand", Vector2.ZERO, 0 if l.prowler_taken else 1)
		"post":
			_shade(10.0)
			Pictures.draw(self, "frost-post", Vector2.ZERO, 3 if l.gate_w_open else int(clock * 9.0) % 3)
		"socket":
			_shade(12.0)
			Pictures.draw(self, "lightning-rod-socket", Vector2.ZERO, 1 if l.rod_done else 0)
			if l.rod_done:
				draw_circle(Vector2(0, -36), 13.0 + sin(clock * 9.0) * 2.0, Color(1, 0.9, 0.5, 0.25))
			elif arena.carried and arena.lead().position.distance_to(l.socket_w) < arena.SOCKET_REACH:
				_prompt(Vector2(0, -64))
		"coil":
			var now: String = l.coil_state(number)
			_shade(11.0)
			if now == "warn":
				draw_arc(Vector2(0, -10), arena.COIL_REACH, 0, TAU, 36, Color(1, 0.4, 0.5, 0.35 + 0.35 * sin(clock * 22.0)), 2.0)
			elif now == "shock":
				draw_circle(Vector2(0, -10), arena.COIL_REACH, Color(0.85, 0.7, 1, 0.3))
				for i in 7:
					var a := i * TAU / 7.0 + clock * 9.0
					var out: Vector2 = Vector2.from_angle(a) * arena.COIL_REACH
					draw_polyline(PackedVector2Array([Vector2(0, -10), Vector2(0, -10) + out * 0.5 + out.orthogonal() * 0.18 * sin(clock * 50.0 + i), Vector2(0, -10) + out]), Color(1, 0.95, 0.7, 0.9), 1.5)
			Pictures.draw(self, "shock-coil", Vector2.ZERO, 2 + int(clock * 16.0) % 3 if now == "shock" else int(clock * (12.0 if now == "warn" else 4.0)) % 2)
		"fan":
			var speed: float = l.fans[number]
			var f := 0
			if speed > 0.0:
				f = (4 if speed >= 1.0 else 1) + int(l.fan_turn[number] * 16.0) % 3
			Pictures.draw(self, "giant-fan", Vector2.ZERO, f + [0, 7, 14, 7][number], Color.WHITE, 0.0, Vector2(-0.68 if number == 3 else 0.68, 0.68))
		"ram":
			if l.ram_beaten:
				_shade(30.0)
				Pictures.draw(self, "thunder-ram-e", Vector2(0, 8), 44 + int(clock * 1.2) % 2)
		"kneels":
			if l.duel_won:
				_shade(18.0)
				Pictures.draw(self, "kelsira-s", Vector2.ZERO, 37)
		"heart", "magic":
			if not l.amulets_taken.has(room):
				_shade(6.0)
				Pictures.draw(self, kind + "-amulet", Vector2(0, -16 + sin(clock * 3.0) * 2.0))
		"crystal":
			if l.duel_won and not l.windom_crystal_taken:
				_shade(13.0)
				Pictures.draw(self, "windom-crystal", Vector2(0, -6 + sin(clock * 2.5) * 2.0), int(clock * 6.0) % 4, Color.WHITE, 0.0, Vector2.ONE * 2.0)


func _prompt(up: Vector2) -> void:
	draw_circle(up, 7.0, Color("1d1a2b"))
	draw_circle(up, 5.8, Color("3f6fd0"))
	var font := ThemeDB.fallback_font
	var w := font.get_string_size("X", HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	draw_string(font, up + Vector2(-w / 2.0, 3.5), "X", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)


func _shade(size: float) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, size, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
