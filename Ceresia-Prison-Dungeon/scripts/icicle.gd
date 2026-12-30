extends Node2D
## One of Nunes's icicles, or a shard of a copy that burst. It flies straight and breaks on
## walls. A jump goes over it. A shard hangs in the air for a moment before it flies.

const T = preload("res://scripts/tuning.gd")
const F = preload("res://scripts/foundry_tuning.gd")
const Pictures = preload("res://scripts/pictures.gd")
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
		_crumble()
		return
	var h: Node2D = arena.lead()
	if h.z < T.DODGE_HEIGHT and h.position.distance_to(position) < TOUCH and h.safe_t <= 0.0 and h.down_t <= 0.0:
		h.hurt(DAMAGE, dir * 120.0)
		_crumble()
		dead = true


func _crumble() -> void:
	arena.add_fx("crumble", position + Vector2(0, -8), {"dir": dir})


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 5.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	Pictures.draw(self, "icicle", Vector2(0, -8), 0, Color(1.5, 1.5, 1.5) if wait > 0.0 else Color.WHITE, dir.angle())
