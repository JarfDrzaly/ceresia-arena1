extends "res://scripts/ember.gd"
## The Ember Moth's puff of sparks. It burns on one spot for a moment, also on a raft.

const DAMAGE := 1
const WIDE := 15.0
const LASTS := 0.45


func tick(dt: float) -> void:
	queue_redraw()
	t += dt
	var under: RefCounted = arena.level.deck_at(position)
	if under:
		position += under.at - under.last_at
	if t > LASTS:
		dead = true
		return
	var h: Node2D = arena.lead()
	# No push, so it never means a fall.
	if h.z < T.DODGE_HEIGHT and h.fall_t <= 0.0 and h.position.distance_to(position) < WIDE and h.safe_t <= 0.0 and h.down_t <= 0.0:
		h.hurt(DAMAGE, Vector2.ZERO)


func _draw() -> void:
	var k := t / LASTS
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.6))
	draw_circle(Vector2.ZERO, WIDE, Color(1, 0.4, 0.1, 0.45 * (1.0 - k)))
	draw_set_transform(Vector2.ZERO)
	Pictures.draw(self, "moth-spark-puff", Vector2(0, -5), mini(3, int(k * 4.0)))
