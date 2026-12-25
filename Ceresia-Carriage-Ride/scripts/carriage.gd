extends Node2D
## The carriage with Dani on the roof and Angela holding the reins.

const T = preload("res://scripts/tuning.gd")
const Art = preload("res://scripts/art.gd")
const RideArt = preload("res://scripts/ride_art.gd")

const ROOF := Vector2(-6, -46)      # where Dani stands
const HAND := Vector2(-6, -58)      # where the arrows leave from

var ride: Node2D
var flash_t := 0.0


func _draw() -> void:
	var gone: float = ride.traveled
	var bob := sin(gone * 0.09) * 1.0
	RideArt.shadow(self, Vector2(-4, 0), 42)
	RideArt.shadow(self, Vector2(82, 0), 20)

	# Two horses, the far one a little higher up the screen.
	RideArt.blocks(self, RideArt.horse(gone * 0.11 + 1.4, Color("cdb79a"), Vector2(80, -7)))
	RideArt.blocks(self, RideArt.horse(gone * 0.11, Color("e9e2d4"), Vector2(86, 1)))
	draw_line(Vector2(44, -12), Vector2(74, -12), RideArt.WOOD_D, 3.0)

	draw_set_transform(Vector2(37, -24 + bob))
	Art.hero(self, "angela", Vector2.RIGHT, 0.0, flash_t > 0.0)
	draw_set_transform(Vector2(0, bob))
	draw_line(Vector2(42, -37), Vector2(94, -24 - bob), RideArt.DARK, 1.0)
	RideArt.carriage(self, 1.0 - float(ride.hp) / T.CARRIAGE_HP, 0.6 if flash_t > 0.0 else 0.0)
	draw_set_transform(Vector2.ZERO)
	RideArt.wheel(self, Vector2(-24, -8), 10.0, gone * 0.1)
	RideArt.wheel(self, Vector2(20, -8), 10.0, gone * 0.1 + 0.4)

	var aim: Vector2 = ride.aim
	var flip := -1.0 if aim.x < -0.1 and absf(aim.x) >= absf(aim.y) - 0.01 else 1.0
	draw_set_transform(ROOF + Vector2(0, bob), 0.0, Vector2(flip, 1))
	Art.hero(self, "dani", aim, 0.0, flash_t > 0.0)
	draw_set_transform(Vector2.ZERO)
