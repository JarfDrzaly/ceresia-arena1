extends Node2D
## One of a Cinder Newt's embers. It flies straight and goes out on walls or after a while.
## A jump goes over it.

const T = preload("res://scripts/tuning.gd")
const F = preload("res://scripts/foundry_tuning.gd")
const DARK := Color("1d1a2b")
const TOUCH := 10.0
const LONGEST := 1.6

var arena: Node2D
var dir := Vector2.RIGHT
var damage := 2
var t := 0.0
var dead := false


func tick(dt: float) -> void:
	queue_redraw()
	t += dt
	position += dir * F.n("ember_speed") * dt
	if t > LONGEST or arena.level.solid(position):
		dead = true
		arena.add_fx("spark", position + Vector2(0, -8))
		return
	var h: Node2D = arena.lead()
	if h.z < T.DODGE_HEIGHT and h.fall_t <= 0.0 and h.position.distance_to(position) < TOUCH and h.safe_t <= 0.0 and h.down_t <= 0.0:
		# A small push, so a hit on a ledge doesn't also mean a fall.
		h.hurt(damage, dir * 70.0)
		dead = true


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 5.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2(0, -8), dir.angle())
	draw_colored_polygon(PackedVector2Array([Vector2(-14, 0), Vector2(0, -6.5), Vector2(0, 6.5)]), DARK)
	draw_circle(Vector2.ZERO, 6.5, DARK)
	draw_colored_polygon(PackedVector2Array([Vector2(-11 - sin(t * 40.0) * 2.0, 0), Vector2(0, -5), Vector2(0, 5)]), Color("ff5a2c"))
	draw_circle(Vector2.ZERO, 5.0, Color("ff9a2c"))
	draw_circle(Vector2(1, 0), 2.6, Color("fff0b0"))
