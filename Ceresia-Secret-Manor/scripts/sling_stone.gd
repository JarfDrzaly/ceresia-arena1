extends Node2D
## The Slinger's stone. It flies straight, breaks on whatever it hits, and a jump goes over it.
## Being hit by it hardly pushes anyone.

const T = preload("res://scripts/tuning.gd")
const F = preload("res://scripts/foundry_tuning.gd")
const Pictures = preload("res://scripts/pictures.gd")
const TOUCH := 10.0
const LONGEST := 3.0
const BREAK := 0.27

var arena: Node2D
var dir := Vector2.RIGHT
var t := 0.0
var broken := -1.0               # seconds since it broke
var dead := false


func tick(dt: float) -> void:
	queue_redraw()
	if broken >= 0.0:
		broken += dt
		dead = broken >= BREAK
		return
	t += dt
	position += dir * F.n("sling_speed") * dt
	var h: Node2D = arena.lead()
	if t > LONGEST or arena.level.solid(position) or arena.blocks_stone(position):
		_break()
	elif h.z < T.DODGE_HEIGHT and h.fall_t <= 0.0 and h.position.distance_to(position) < TOUCH and h.safe_t <= 0.0 and h.down_t <= 0.0:
		h.hurt(1, dir * 40.0)
		_break()


func _break() -> void:
	broken = 0.0
	arena.sfx.play("knock")


func _draw() -> void:
	if broken < 0.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
		draw_circle(Vector2.ZERO, 4.0, Color(0, 0, 0, 0.3))
		draw_set_transform(Vector2.ZERO)
	Pictures.draw(self, "sling-stone", Vector2(0, -8), int(t * 12.0) % 2 if broken < 0.0 else 2 + mini(2, int(broken / BREAK * 3.0)), Color.WHITE, t * 9.0 * signf(dir.x + 0.01) if broken < 0.0 else 0.0)
