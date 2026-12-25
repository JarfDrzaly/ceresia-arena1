extends Node2D
## The world going past: grass, road, trees and, near the end, the sea by Trident Harbor.

const T = preload("res://scripts/tuning.gd")
const RideArt = preload("res://scripts/ride_art.gd")

const ROAD_TOP := 112.0
const ROAD_BOTTOM := 200.0
const SEA_TIME := 14.0        # the sea comes into view with this many seconds left

var ride: Node2D
var scenery: Array = []       # [x, y, kind], x repeats every LOOP pixels
const LOOP := 720.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 12:
		scenery.append([i * 60.0 + rng.randf_range(0, 30), rng.randf_range(56, 82), "tree" if i % 3 else "rock"])
	for i in 8:
		scenery.append([i * 90.0 + rng.randf_range(0, 40), rng.randf_range(246, 262), "bush" if i % 2 else "rock"])
	for i in 60:
		scenery.append([rng.randf_range(0, LOOP), [rng.randf_range(50, 106), rng.randf_range(206, 266)][i % 2], "flower" if i % 6 == 0 else "grass"])
	scenery.sort_custom(func(a, b): return a[1] < b[1])


func _draw() -> void:
	var gone: float = ride.traveled
	draw_rect(Rect2(-10, -10, 500, 290), Color("86b765"))
	var shift := fmod(gone, 32.0)
	for ix in range(-1, 32):
		for iy in 17:
			if (ix + iy) % 2 == 0:
				draw_rect(Rect2(ix * 16 - shift, iy * 16, 16, 16), Color("80b160"))

	# Road, with ruts and pebbles so the speed reads clearly.
	draw_rect(Rect2(-10, ROAD_TOP - 5, 500, ROAD_BOTTOM - ROAD_TOP + 10), Color("c9b684"))
	draw_rect(Rect2(-10, ROAD_TOP, 500, ROAD_BOTTOM - ROAD_TOP), Color("d6c594"))
	for i in range(-1, 16):
		var x := i * 40.0 - fmod(gone, 40.0)
		draw_rect(Rect2(x, 146, 24, 2), Color("bfa972"))
		draw_rect(Rect2(x + 14, 166, 24, 2), Color("bfa972"))
		draw_rect(Rect2(x + 8, 122 + (posmod(i + int(gone / 40.0), 3)) * 5, 4, 3), Color("b3a075"))
		draw_rect(Rect2(x + 28, 184 + (posmod(i + int(gone / 40.0), 4)) * 3, 5, 3), Color("b3a075"))

	var shore := _shore()
	if shore < 490.0:
		for i in range(0, 40):
			var x := shore + i * 16.0
			if x > 490.0:
				break
			var deep := minf(18.0 + i * 5.0, 46.0)
			draw_rect(Rect2(x, -10, 16, deep + 18), Color("e8d9a4"))
			draw_rect(Rect2(x, -10, 16, deep + 11), Color("e6fbff"))
			draw_rect(Rect2(x, -10, 16, deep + 8), Color("4aa8e8"))
			if i % 3 == 0:
				draw_rect(Rect2(x + sin(gone * 0.03 + i) * 4.0, 20 + (i % 2) * 14, 9, 2), Color("9fd8ee"))

	for s in scenery:
		var x := fposmod(s[0] - gone, LOOP) - 60.0
		if s[1] < 84.0 and x > shore - 20.0:
			continue
		_thing(Vector2(x, s[1]), s[2])


func _shore() -> float:
	if ride.t_left > SEA_TIME or ride.phase == "title":
		return 1000.0
	return maxf(-60.0, 490.0 - (SEA_TIME - ride.t_left) * T.SCROLL)


func _thing(at: Vector2, kind: String) -> void:
	draw_set_transform(at)
	match kind:
		"tree":
			RideArt.shadow(self, Vector2.ZERO, 14)
			RideArt.blocks(self, [[-3, -10, 6, 10, Color("7a4a2c")], [-14, -26, 28, 17, Color("3f8a4a")], [-9, -34, 18, 10, Color("4c9c56")]])
			draw_rect(Rect2(-6, -31, 6, 3), Color("74bd6c"))
		"rock":
			RideArt.shadow(self, Vector2.ZERO, 9)
			RideArt.blocks(self, [[-8, -9, 16, 9, Color("8d92a8")]])
			draw_rect(Rect2(-6, -8, 6, 3), Color("b4b9cc"))
		"bush":
			RideArt.blocks(self, [[-10, -9, 20, 9, Color("3f8a4a")]])
			draw_rect(Rect2(-5, -7, 3, 3), Color("e0406a"))
			draw_rect(Rect2(4, -5, 3, 3), Color("e0406a"))
		"flower":
			draw_rect(Rect2(-1, -1, 3, 3), Color("fff3a8"))
		"grass":
			for k in [-3, 0, 3]:
				draw_rect(Rect2(k, -4, 1, 4), Color("6a9b4e"))
	draw_set_transform(Vector2.ZERO)
