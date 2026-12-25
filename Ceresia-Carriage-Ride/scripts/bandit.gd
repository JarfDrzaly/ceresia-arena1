extends Node2D
## Rides in, keeps pace beside the carriage, closes in, then hits it until knocked off.

const T = preload("res://scripts/tuning.gd")
const RideArt = preload("res://scripts/ride_art.gd")
const COATS := [Color("7a5238"), Color("4d4a5c"), Color("a8703f")]

var ride: Node2D
var slot := 0
var pace := 1.0
var big := false
var hp := 1
var state := "ride_in"     # ride_in, flank, charge or grab
var state_t := 0.0
var knock := Vector2.ZERO
var flash_t := 0.0
var swing_t := 0.0
var life_t := 0.0
var coat := Color.WHITE


func setup(at_slot: int, is_big: bool, from_left: bool) -> void:
	slot = at_slot
	big = is_big
	hp = T.BRUTE_HP if big else T.RAIDER_HP
	coat = COATS[randi() % COATS.size()]
	life_t = randf() * 6.0
	position = Vector2(-34.0 if from_left else 514.0, _flank().y + randf_range(-8, 8))


## The middle of the rider, which is what arrows aim for.
func body() -> Vector2:
	return position + Vector2(0, -22)


func _home() -> Vector2:
	return ride.CARRIAGE + ride.SLOTS[slot]


func _flank() -> Vector2:
	var off: Vector2 = ride.SLOTS[slot]
	return ride.CARRIAGE + Vector2(off.x * 1.5, -72.0 if off.y < 0.0 else 78.0)


func tick(dt: float) -> void:
	life_t += dt
	flash_t = maxf(0.0, flash_t - dt)
	swing_t = maxf(0.0, swing_t - dt)
	position += knock * dt
	knock = knock.move_toward(Vector2.ZERO, 420.0 * dt)
	queue_redraw()
	if knock.length() > 40.0:
		return
	match state:
		"ride_in":
			if _go(_flank(), T.RIDE_IN_SPEED * pace, dt):
				state = "flank"
				state_t = randf_range(T.FLANK_TIME[0], T.FLANK_TIME[1])
		"flank":
			position.x += sin(life_t * 2.5) * 12.0 * dt
			state_t -= dt
			if state_t <= 0.0:
				state = "charge"
		"charge":
			if _go(_home(), T.CHARGE_SPEED * pace, dt):
				state = "grab"
				state_t = T.FIRST_HIT / pace
		"grab":
			state_t -= dt
			if state_t <= 0.0:
				state_t = T.HIT_EVERY / pace
				swing_t = 0.18
				ride.hurt_carriage(T.BRUTE_DAMAGE if big else T.BANDIT_DAMAGE, position)


func _go(to: Vector2, speed: float, dt: float) -> bool:
	position = position.move_toward(to, speed * dt)
	return position.distance_to(to) < 0.5


func take_hit(damage: int, push: Vector2) -> void:
	if hp <= 0:
		return
	hp -= damage
	flash_t = 0.12
	if hp <= 0:
		ride.bandit_beaten(self)
		return
	knock = push * 130.0
	state = "charge"


func _draw() -> void:
	RideArt.shadow(self, Vector2.ZERO, 16)
	var mix := 1.0 if flash_t > 0.0 else 0.0
	var tint := Color.WHITE
	var swing := 0.0
	if state == "grab":
		# Lifts the club and flashes red just before each hit.
		swing = clampf(1.0 - state_t / 0.6, 0.0, 1.0)
		if state_t < 0.6 and mix == 0.0:
			tint = Color("ff6b5e")
			mix = 0.3 + 0.3 * sin(life_t * 28.0)
		if swing_t > 0.0:
			swing = -1.2
	var up := Vector2(0, -absf(sin(life_t * 13.0)) * 1.5)
	RideArt.blocks(self, RideArt.horse(life_t * 14.0, coat), tint, mix)
	RideArt.blocks(self, RideArt.brute(swing, up) if big else RideArt.raider(swing, up), tint, mix)
	if big and hp < T.BRUTE_HP:
		for i in T.BRUTE_HP:
			draw_rect(Rect2(-9 + i * 7, -53, 5, 3), Color("ff4d6d") if i < hp else RideArt.DARK)
