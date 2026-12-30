extends Node2D
## A captain of the Chain Painting. It walks the ledge and looks down at a slant, the way it
## walks. What it sees is drawn on the floor. It isn't fought, only avoided.

const F = preload("res://scripts/foundry_tuning.gd")
const DARK := Color("1d1a2b")
const HALF := 24.0               # degrees to either side
const TURNS := 0.8               # seconds it stands before it walks back
const ALARM := 0.18              # seconds in sight before it calls out

var arena: Node2D
var from_x := 0.0
var to_x := 0.0
var side := 1.0
var wait := 0.0
var seen_t := 0.0
var caught := false
var clock := 0.0


func look() -> Vector2:
	return Vector2(side * 0.8, 1.0).normalized()


func far() -> float:
	return F.n("captain_sight") * arena.level.tile


func sees(p: Vector2) -> bool:
	var to := p - position
	return to.length() < far() and absf(look().angle_to(to)) < deg_to_rad(HALF) and not arena.level.behind_low_wall(p)


func tick(dt: float) -> void:
	clock += dt
	queue_redraw()
	if wait > 0.0:
		wait -= dt
		if wait <= 0.0:
			side = -side
	else:
		position.x += side * F.n("captain_walk") * dt
		if position.x > to_x and side > 0.0 or position.x < from_x and side < 0.0:
			wait = TURNS
	var h: Node2D = arena.lead()
	if h.fall_t <= 0.0 and h.down_t <= 0.0 and sees(h.position):
		seen_t += dt
		caught = seen_t >= ALARM
	else:
		seen_t = 0.0


func _draw() -> void:
	var tint := Color(1, 0.3, 0.25) if seen_t > 0.0 else Color(1, 0.85, 0.4)
	var pts := PackedVector2Array([Vector2.ZERO])
	for i in 13:
		pts.append(look().rotated(deg_to_rad(HALF) * (i / 6.0 - 1.0)) * far())
	draw_colored_polygon(pts, Color(tint, 0.2))
	pts.append(Vector2.ZERO)
	draw_polyline(pts, Color(tint, 0.6), 1.5)
	# A broad guard with a long coat, a lantern and a plume.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 13.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO)
	var step_now := sin(clock * 9.0) * 2.0 if wait <= 0.0 else 0.0
	draw_rect(Rect2(-7, -8 + step_now * 0.5, 6, 8 - step_now * 0.5), DARK)
	draw_rect(Rect2(1, -8 - step_now * 0.5, 6, 8 + step_now * 0.5), DARK)
	draw_colored_polygon(PackedVector2Array([Vector2(-12, -6), Vector2(12, -6), Vector2(9, -30), Vector2(-9, -30)]), DARK)
	draw_colored_polygon(PackedVector2Array([Vector2(-10.5, -7), Vector2(10.5, -7), Vector2(8, -29), Vector2(-8, -29)]), Color("4a63c8"))
	draw_rect(Rect2(-9, -17, 18, 3), Color("e8c46a"))
	draw_circle(Vector2(0, -35), 8.5, DARK)
	draw_circle(Vector2(0, -35), 7.2, Color("8d92b8"))
	draw_rect(Rect2(-5 + side * 2.0, -36, 10, 3), DARK)
	draw_circle(Vector2(side * 3.0, -34.5), 1.4, tint)
	draw_line(Vector2(0, -42), Vector2(-side * 8.0, -50 + step_now), Color("d8483f"), 4.0)
	var hand := Vector2(side * 14.0, -14)
	draw_line(Vector2(side * 8.0, -24), hand, DARK, 3.0)
	draw_circle(hand + Vector2(0, 4), 5.0, DARK)
	draw_circle(hand + Vector2(0, 4), 3.6, tint)
	if seen_t > 0.0:
		draw_rect(Rect2(-2, -66, 4, 9), Color("ff5a4a"))
		draw_rect(Rect2(-2, -55, 4, 4), Color("ff5a4a"))
