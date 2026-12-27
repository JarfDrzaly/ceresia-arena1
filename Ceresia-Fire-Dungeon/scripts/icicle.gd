extends Node2D
## One of Nunes's icicles, or a shard of a copy that burst. It flies straight and breaks on
## walls. A jump goes over it. A shard hangs in the air for a moment before it flies.

const T = preload("res://scripts/tuning.gd")
const F = preload("res://scripts/foundry_tuning.gd")
const DARK := Color("1d1a2b")
const DAMAGE := 2
const TOUCH := 10.0
const LONGEST := 3.0

var arena: Node2D
var dir := Vector2.RIGHT
var wait := 0.0
var t := 0.0
var dead := false


func tick(dt: float) -> void:
	queue_redraw()
	if wait > 0.0:
		wait -= dt
		return
	t += dt
	position += dir * F.n("icicle_speed") * dt
	if t > LONGEST or arena.level.solid(position):
		dead = true
		arena.add_fx("spark", position + Vector2(0, -8))
		return
	var h: Node2D = arena.lead()
	if h.z < T.DODGE_HEIGHT and h.position.distance_to(position) < TOUCH and h.safe_t <= 0.0 and h.down_t <= 0.0:
		h.hurt(DAMAGE, dir * 120.0)
		dead = true


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 5.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2(0, -8), dir.angle())
	draw_colored_polygon(PackedVector2Array([Vector2(12, 0), Vector2(-7, -5.5), Vector2(-7, 5.5)]), DARK)
	draw_colored_polygon(PackedVector2Array([Vector2(9.5, 0), Vector2(-5.5, -3.8), Vector2(-5.5, 3.8)]), Color.WHITE if wait > 0.0 else Color("8fe9f7"))
