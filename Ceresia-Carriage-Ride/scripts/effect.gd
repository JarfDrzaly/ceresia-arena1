extends Node2D
## Flame Arrows and the short effects around them.

const T = preload("res://scripts/tuning.gd")
const RideArt = preload("res://scripts/ride_art.gd")

const LIFE := {"arrow": 3.0, "spark": 0.2, "boom": 0.35, "fallen": 1.3, "chips": 0.5}

var ride: Node2D
var kind := "spark"
var dir := Vector2.RIGHT
var big := false
var coat := Color.WHITE
var t := 0.0
var dead := false


func tick(dt: float) -> void:
	t += dt
	queue_redraw()
	if kind == "arrow":
		_fly(dt)
	elif kind == "boom" or kind == "spark":
		position.x -= T.SCROLL * 0.4 * dt
	if t >= LIFE[kind]:
		dead = true


func _fly(dt: float) -> void:
	var target: Node2D = ride.best_target(position, dir, T.HELP_ANGLE)
	if target:
		dir = Vector2.from_angle(rotate_toward(dir.angle(), (target.body() - position).angle(), T.HELP_TURN * dt))
	position += dir * T.ARROW_SPEED * dt
	for b in ride.bandits.duplicate():
		if b.body().distance_to(position) < T.ARROW_HIT:
			dead = true
			ride.add_effect("spark", position)
			ride.sfx.play("hit")
			b.take_hit(T.ARROW_DAMAGE, dir)
			return
	if not Rect2(-20, -20, 520, 310).has_point(position):
		dead = true


func _draw() -> void:
	var p := clampf(t / LIFE[kind], 0.0, 1.0)
	var fade := 1.0 - p
	match kind:
		"arrow":
			draw_line(-dir * 14.0, Vector2.ZERO, Color("ff5a2c"), 5.0)
			draw_line(-dir * 8.0, dir * 4.0, Color("ffe27a"), 2.5)
			draw_rect(Rect2(dir * 4.0 - Vector2(2.5, 2.5), Vector2(5, 5)), Color("ffd23e"))
			for i in 3:
				var back := -dir * (14.0 + i * 7.0) + dir.orthogonal() * sin(t * 40.0 + i * 2.0) * 3.0
				draw_rect(Rect2(back - Vector2(1.5, 1.5), Vector2(3, 3)), Color(1, 0.5, 0.15, 0.7 - i * 0.2))
		"spark":
			for i in 6:
				var d := Vector2.from_angle(i * TAU / 6.0 + 0.3)
				draw_line(d * 5.0, d * (8.0 + 14.0 * p), Color(1, 1, 0.8, fade), 2.0)
		"boom":
			for i in 8:
				var d := Vector2.from_angle(i * TAU / 8.0) * (6.0 + 20.0 * p)
				var s := 7.0 * fade + 1.0
				draw_rect(Rect2(d - Vector2(s, s) / 2.0, Vector2(s, s)), Color(1, 0.55 + 0.3 * (i % 2), 0.2, fade))
		"chips":
			for i in 7:
				var d := Vector2.from_angle(-PI * i / 6.0) * 26.0 * p + Vector2(0, 30.0 * p * p)
				draw_rect(Rect2(d, Vector2(4, 3)), Color(RideArt.WOOD, fade))
		"fallen":
			# The rider tumbles off and is left behind while the horse bolts.
			var blink := t > 0.9 and fmod(t, 0.12) < 0.06
			if blink:
				return
			draw_set_transform(Vector2(150.0 * t * t, -30.0 * t if dir.y < 0.0 else 30.0 * t))
			RideArt.blocks(self, RideArt.horse(t * 24.0, coat))
			var hop := sin(minf(t / 0.6, 1.0) * PI) * 26.0
			draw_set_transform(Vector2(-T.SCROLL * t * 1.1, -14 - hop), -t * 9.0)
			var parts: Array = RideArt.brute(0.0, Vector2(0, 28)) if big else RideArt.raider(0.0, Vector2(0, 26))
			RideArt.blocks(self, parts)
			draw_set_transform(Vector2.ZERO)
