extends Node2D
## Braziers, the Flame Arrows on their stand, the amulets and the crystal. Arrows fly at braziers as they do at enemies, from anywhere in the room.

const Pickup = preload("res://scripts/pickup.gd")
const Pictures = preload("res://scripts/pictures.gd")
const DARK := Color("1d1a2b")
const ARROW_SIGHT := 520.0
const RACK := Rect2(0, 49, 64, 15)   # of the stand, below the arrows

var arena: Node2D
var kind := "brazier"        # brazier (room 4), fire (one of four), arrows, magic, heart or crystal
var number := -1             # which of the four
var room := ""               # of a brazier that thaws its own room
var clock := 0.0


func tick(dt: float) -> void:
	clock += dt
	queue_redraw()


## Only Flame Arrows are sent here.
func take_hit(_damage: int, _push: Vector2, _freeze := 0.0) -> void:
	if kind == "thaw":
		arena.light_thaw(room)
	elif kind == "fire":
		arena.light_fire(number)
	else:
		arena.light_brazier()


func lit() -> bool:
	if kind == "thaw":
		return arena.level.thaw.has(room)
	return arena.level.brazier_lit if kind == "brazier" else arena.level.is_burning(number)


func _draw() -> void:
	if kind == "crystal":
		_draw_crystal()
		return
	if kind in ["magic", "heart"]:
		_draw_amulet()
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2(0, 14), 10.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	if kind in ["brazier", "fire", "thaw"]:
		if lit():
			draw_circle(Vector2(0, -6), 26.0 + sin(clock * 7.0) * 2.0, Color(1, 0.6, 0.2, 0.16))
		Pictures.draw(self, "low-brazier", Vector2(0, 12), 1 + int(clock * 9.0) % 4 if lit() else 0)
		if kind == "fire":
			_draw_clock()
		elif kind == "thaw" and lit():
			_draw_left(arena.level.thaw[room] / arena.F.n("thaw_time"))
		return
	if arena.level.arrows_taken:
		# The rack is all that is left.
		Pictures.piece(self, "flame-arrow-stand", RACK, Rect2((RACK.position - Vector2(32, 60)) * Pictures.SCALE + Vector2(0, 12), RACK.size * Pictures.SCALE))
		return
	draw_circle(Vector2(0, -5), 15.0, Color(1, 0.7, 0.3, 0.22 + 0.08 * sin(clock * 5.0)))
	Pictures.draw(self, "flame-arrow-stand", Vector2(0, 12))


## Frost until the plates are down, then a bar with how long the fire will last.
func _draw_clock() -> void:
	if not arena.level.thawed():
		draw_rect(Rect2(-14, -22, 28, 31), Color(0.8, 0.97, 1, 0.55))
		draw_rect(Rect2(-14, -22, 28, 31), Color(1, 1, 1, 0.9), false, 1.5)
		draw_line(Vector2(-9, 3), Vector2(6, -17), Color(1, 1, 1, 0.8), 1.5)
	elif lit() and not arena.level.fires_done:
		_draw_left(arena.level.burning[number] / arena.F.n("fire_time"))


func _draw_left(left: float) -> void:
	draw_rect(Rect2(-13, 10, 26, 5), DARK)
	draw_rect(Rect2(-12, 11, 24.0 * left, 3), Color("ffa13c") if left > 0.3 else Color("ff5a5a"))


func _draw_amulet() -> void:
	if arena.level.amulets_taken.has("ICE5" if kind == "magic" else "ICE9"):
		return
	var lift := Vector2(0, -12 + sin(clock * 3.0) * 2.0)
	draw_circle(lift, 15.0 + sin(clock * 4.0), Color(1, 1, 0.8, 0.3))
	Pickup.draw_prize(self, kind, lift, clock)


func _draw_crystal() -> void:
	if not arena.level.boss_beaten or arena.level.crystal_taken:
		return
	var y := -20.0 + sin(clock * 2.5) * 3.0
	draw_circle(Vector2(0, y), 18.0 + sin(clock * 4.0) * 1.5, Color(0.17, 0.91, 0.96, 0.22))
	Pictures.draw(self, "ice-crystal", Vector2(0, y + 11.0), int(clock * 6.0) % 4, Color.WHITE, 0.0, Vector2.ONE * 1.5)
