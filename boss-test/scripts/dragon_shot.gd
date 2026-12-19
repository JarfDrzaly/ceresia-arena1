extends Node2D
## The dragon's fireball. Rocks stop it, and it passes under a jumping hero.

const T = preload("res://scripts/tuning.gd")
const SPEED := 125.0

var arena: Node2D
var dir := Vector2.LEFT
var lift := 60.0               # starts at the mouth and drops to chest height
var t := 0.0
var dead := false
var is_shot := true


func tick(dt: float) -> void:
	t += dt
	lift = move_toward(lift, 8.0, 150.0 * dt)
	position += dir * SPEED * dt
	queue_redraw()
	var hero: Node2D = arena.lead()
	if lift < 20.0 and hero.z < T.DODGE_HEIGHT and position.distance_to(hero.position) < 13.0:
		hero.hurt(1, dir * 150.0)
		_burst()
		return
	for rock in arena.rocks:
		if position.distance_to(Vector2(rock.x, rock.y)) < rock.z + 4.0:
			_burst()
			return
	if not Rect2(Vector2.ZERO, arena.area).grow(-16.0).has_point(position):
		_burst()


func _burst() -> void:
	dead = true
	arena.add_fx("puff", position + Vector2(0, -lift), {"tint": Color(1, 0.6, 0.25)})


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 9.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO)
	var c := Vector2(0, -lift)
	for i in range(4, 0, -1):
		var wob := dir.orthogonal() * sin(t * 30.0 + i) * 2.0
		draw_circle(c - dir * i * 6.0 + wob, 8.0 - i * 1.4, Color(1, 0.35, 0.12, 0.7))
	draw_circle(c, 9.0, Color("ff5a2c"))
	draw_circle(c, 6.0, Color("ffb03e"))
	draw_circle(c, 3.0, Color("fff3b0"))
