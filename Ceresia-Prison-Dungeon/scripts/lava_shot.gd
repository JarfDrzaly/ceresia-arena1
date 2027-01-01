extends "res://scripts/ember.gd"
## A ball of lava from a mouth in the wall. It flies straight until it meets a wall.
## A jump goes over it, also on a raft.

const DAMAGE := 1
const WIDE := 13.0


func tick(dt: float) -> void:
	queue_redraw()
	t += dt
	position += dir * F.n("shot_speed") * dt
	if arena.level.screen_at(position) != arena.screen or t > 0.4 and arena.level.solid(position):
		dead = true
		arena.add_fx("puff", position, {"tint": Color(1, 0.6, 0.25)})
		return
	var h: Node2D = arena.lead()
	if h.z < T.DODGE_HEIGHT and h.fall_t <= 0.0 and h.position.distance_to(position) < WIDE and h.safe_t <= 0.0 and h.down_t <= 0.0:
		# No push, so a hit on a raft doesn't also mean a fall.
		h.hurt(DAMAGE, Vector2.ZERO)
		dead = true


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 11.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO)
	Pictures.draw(self, "lava-ball", Vector2(0, -7), int(t * 10.0) % 2)
