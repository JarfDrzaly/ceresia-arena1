extends "res://scripts/fallen.gd"
## The last pictures of an enemy of the Water Dungeon, see fallen_look in water_foe.gd.

const Pictures = preload("res://scripts/pictures.gd")


func _draw() -> void:
	var frames: Array = look[1]
	var clear := clampf((STEP * 2.0 + LIES + FADES - t) / FADES, 0.0, 1.0)
	Pictures.draw(self, look[0], look[3], frames[mini(int(t / STEP), frames.size() - 1)], Color(1, 1, 1, clear), look[4], Vector2(look[2], 1))
