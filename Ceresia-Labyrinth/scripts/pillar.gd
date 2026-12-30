extends Node2D
## The picture of one pillar while it stands or falls. The level keeps what it does, and
## draws it once it lies across the lava.

const F = preload("res://scripts/foundry_tuning.gd")
const Pictures = preload("res://scripts/pictures.gd")
const HIGH := 48.0
const STUMP := Rect2(0, 76, 48, 16)  # of the standing one, what is left when it breaks

var arena: Node2D
var it: RefCounted


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	if it.state == "broken":
		Pictures.piece(self, "pillar-standing", Rect2(STUMP.position + Vector2(48, 0), STUMP.size), Rect2((STUMP.position - Vector2(24, 90)) * Pictures.SCALE + Vector2(0, 10), STUMP.size * Pictures.SCALE))
		return
	if it.state == "lies":
		return
	var tip := Vector2(0, -HIGH)
	if it.state == "falls":
		var k: float = clampf(it.t / F.n("pillar_fall"), 0.0, 1.0)
		k = k * k
		tip = tip * cos(k * PI / 2.0) + Vector2(it.way) * arena.level.tile * (arena.level.REACH + 0.5) * sin(k * PI / 2.0)
	draw_set_transform(Vector2(0, 5), 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 13.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	if it.state == "stands":
		Pictures.draw(self, "pillar-standing", Vector2(0, 10), 1)
		return
	# It leans over, and grows as long as the one that will lie there.
	var base := Vector2(0, 10).lerp(Vector2.ZERO, (Vector2(0, -HIGH) - tip).length() / 180.0)
	var turn := Vector2.UP.angle_to(tip) if it.way.y == 0 else 0.0
	Pictures.draw(self, "pillar-standing", base, 1, Color.WHITE, turn, Vector2(1, tip.length() / HIGH if it.way.y == 0 else -tip.y / HIGH))
