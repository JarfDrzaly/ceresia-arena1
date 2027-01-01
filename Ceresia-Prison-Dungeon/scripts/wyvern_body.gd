extends Node2D
## Art-only upper-body rig: each wing rotates around its own shoulder, the fixed chest stays over
## the broken edge, and every textured quad is clipped to the edge during rising and sinking.

const Parts = preload("res://scripts/wyvern_parts.gd")
const CHEST = preload("res://art/enemies/labyrinth/wyvern-rig/chest.png")
const WING_L = preload("res://art/enemies/labyrinth/wyvern-rig/wing-l.png")
const WING_R = preload("res://art/enemies/labyrinth/wyvern-rig/wing-r.png")
# Exact source-pixel pivots, filled from the rig metadata.
const CHEST_NECK := Vector2(145, 70)
const LEFT_ROOT := Vector2(400, 229)
const RIGHT_ROOT := Vector2(24, 197)

# Preserve the original fight's neck base in world space.
const BODY_HEIGHT := 324.0
const NECK := Vector2(512, 282)

var boss: Node2D


func _size() -> float:
	return boss.SIZE_W


func _left() -> float:
	return boss.box().get_center().x - NECK.x * _size() + sin(boss.life_t * 0.7) * 5.0


func _down() -> float:
	return (1.0 - boss.rise) * BODY_HEIGHT + 5.0 + sin(boss.life_t * 1.6) * 4.0


func neck_base() -> Vector2:
	return Vector2(_left() + NECK.x * _size(), boss.edge() - (BODY_HEIGHT - NECK.y - _down()) * _size())


func _draw() -> void:
	var s := _size()
	var base := neck_base()
	var edge_y: float = boss.edge()
	var tint := Color(0.86, 0.86, 0.95)
	var beat := sin(boss.life_t * 1.6) * 0.055
	# Independent shoulder anchors. The wings are under the chest; their roots overlap it.
	Parts.clipped_piece(self, WING_L, base + Vector2(-126, -36) * s, LEFT_ROOT, s, beat, edge_y, tint)
	Parts.clipped_piece(self, WING_R, base + Vector2(110, -36) * s, RIGHT_ROOT, s, -beat, edge_y, tint)
	Parts.clipped_piece(self, CHEST, base, CHEST_NECK, s, 0.0, edge_y, tint)
