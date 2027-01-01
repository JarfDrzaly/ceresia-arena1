extends Node2D
## A clay pot or a dry bush. One strike or a bomb breaks it, and something may be inside:
## a bomb, once the Popstone Bombs are found and the bag has room. See break_pot in fire.gd.

const Pictures = preload("res://scripts/pictures.gd")
const PICTURE := {"pot": "clay-pot", "bush": "dry-bush"}
const FOOT := Vector2(0, 2)
const RADIUS := 7.0

var arena: Node2D
var kind := "pot"                # or bush
var broken := false
var shake_t := 0.0


func smash() -> void:
	broken = true
	visible = false
	arena.add_fx("shards", position + FOOT, {"text": PICTURE[kind]})
	for i in 4:
		arena.add_fx("puff", position + Vector2.from_angle(i * TAU / 4.0 + 0.6) * 6.0 + Vector2(0, -7), {"tint": Color("d98a5a") if kind == "pot" else Color("b08a4a")})
	arena.sfx.play("crack" if kind == "pot" else "splat")


func mend() -> void:
	broken = false
	visible = true
	arena.add_fx("puff", position + Vector2(0, -6))


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 9.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	Pictures.draw(self, PICTURE[kind], FOOT)
