extends Node2D
## A crow. It leaves its perch and circles the lead, calls while its shadow marks a line,
## then swoops along the line and bumps whoever is in the way. The bump does no damage. The fall does.
## It sits in the arena's enemy list, so every weapon and spell works on it.

const T = preload("res://scripts/tuning.gd")
const F = preload("res://scripts/foundry_tuning.gd")
const DARK := Color("1d1a2b")
const HP := 3
const PAST := 70.0               # how far it flies on past where the hero stood
const REACH := 14.0
const PERCH_HIGH := 10.0
const FLY_HIGH := 30.0

var arena: Node2D
var home := Vector2.ZERO
var hp := HP
var state := "perch"             # perch, circle, call, swoop or back
var state_t := 1.0
var line_end := Vector2.ZERO
var knock := Vector2.ZERO
var frozen_t := 0.0
var flash_t := 0.0
var life_t := 0.0
var high := PERCH_HIGH
var look := -1.0
var bumped := false
var angle := 0.0                 # around the lead, while circling
var turning := 1.0
var ai_off := false              # used by the self-test


func tick(dt: float) -> void:
	life_t += dt
	flash_t = maxf(0.0, flash_t - dt)
	queue_redraw()
	position += knock * dt
	knock = knock.move_toward(Vector2.ZERO, 620.0 * dt)
	if frozen_t > 0.0:
		frozen_t -= dt
		return
	if ai_off:
		return
	var hero: Node2D = arena.lead()
	state_t -= dt
	match state:
		"perch":
			high = move_toward(high, PERCH_HIGH, 60.0 * dt)
			position = position.move_toward(home, 60.0 * dt)
			look = signf(hero.position.x - position.x + 0.01)
			if state_t <= 0.0 and _sees(hero):
				angle = (position - hero.position).angle()
				turning = 1.0 if randf() < 0.5 else -1.0
				_enter("circle", F.n("crow_circle"))
				arena.sfx.play("caw")
		"circle":
			var ring: float = F.n("crow_ring") * arena.level.tile
			high = move_toward(high, FLY_HIGH, 60.0 * dt)
			var before := position
			# Flies in first. The circling time starts once it is on the ring.
			if position.distance_to(hero.position) > ring + 12.0:
				state_t += dt
				angle = (position - hero.position).angle()
				position = position.move_toward(hero.position, 150.0 * dt)
			else:
				angle += turning * TAU / F.n("crow_lap") * dt
				position = position.move_toward(hero.position + Vector2.from_angle(angle) * ring, 260.0 * dt)
			look = signf(position.x - before.x + 0.001)
			if not _can_attack(hero) or hero.position.distance_to(home) > (F.n("crow_range") + 4.0) * arena.level.tile:
				_enter("back", 0.0)
			elif state_t <= 0.0:
				_enter("call", F.n("crow_warn"))
				line_end = hero.position + (hero.position - position).normalized() * PAST
				arena.sfx.play("caw")
		"call":
			look = signf(line_end.x - position.x + 0.01)
			high = FLY_HIGH * 0.7 + absf(sin(life_t * 14.0)) * 3.0
			if state_t <= 0.0:
				_enter("swoop", 3.0)
				bumped = false
				arena.sfx.play("swing")
		"swoop":
			high = move_toward(high, 3.0, 120.0 * dt)
			position = position.move_toward(line_end, F.n("crow_speed") * dt)
			if not bumped and hero.z < T.DODGE_HEIGHT and hero.fall_t <= 0.0 and position.distance_to(hero.position) < REACH + hero.RADIUS:
				bumped = arena.bump(hero, line_end - position, F.n("crow_bump"))
			if position.distance_to(line_end) < 1.0 or state_t <= 0.0:
				_enter("back", 0.0)
		"back":
			high = move_toward(high, FLY_HIGH, 90.0 * dt)
			look = signf(home.x - position.x + 0.01)
			position = position.move_toward(home, 130.0 * dt)
			if position.distance_to(home) < 1.0:
				_enter("perch", F.n("crow_rest"))


## Only one crow comes at a time, and never at someone who is already down or talking.
func _sees(hero: Node2D) -> bool:
	if not _can_attack(hero):
		return false
	if hero.position.distance_to(home) > F.n("crow_range") * arena.level.tile:
		return false
	return not arena.slimes.any(func(s): return s != self and s.state in ["circle", "call", "swoop"])


func _can_attack(hero: Node2D) -> bool:
	return hero.fall_t <= 0.0 and hero.down_t <= 0.0 and hero.safe_t <= 0.0


func _enter(next: String, time: float) -> void:
	state = next
	state_t = time


func take_hit(damage: int, push: Vector2, freeze := 0.0) -> void:
	if hp <= 0:
		return
	hp -= damage
	arena.damage_log.append(damage)
	flash_t = 0.12
	knock = push
	frozen_t = maxf(frozen_t, freeze)
	arena.hitstop = 0.05
	arena.shake = maxf(arena.shake, 1.5)
	arena.sfx.play("hit")
	arena.add_fx("spark", position + Vector2(0, -high))
	if arena.show_damage:
		arena.add_fx("popup", position + Vector2(0, -high - 14), {"text": str(damage)})
	# Any hit breaks off the attack.
	if state in ["circle", "call", "swoop"]:
		_enter("back", 0.0)
	if hp <= 0:
		arena.slime_beaten(self)


func _draw() -> void:
	if state == "call" and frozen_t <= 0.0:
		var to := line_end - position
		var beat := 0.5 + 0.5 * sin(life_t * 18.0)
		draw_line(Vector2.ZERO, to, Color(0.05, 0.03, 0.12, 0.35 + 0.2 * beat), 16.0)
		draw_dashed_line(Vector2.ZERO, to, Color(1, 0.85, 0.4, 0.5 + 0.4 * beat), 2.0, 7.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 9.0, Color(0, 0, 0, 0.35))
	var flying := state != "perch"
	if state == "swoop":
		look = signf(line_end.x - position.x + 0.01)
	draw_set_transform(Vector2(0, -high), 0.0, Vector2(look if look != 0.0 else 1.0, 1))
	var body := Color("3a3f5c")
	var wing := Color("252941")
	if flash_t > 0.0:
		body = Color.WHITE
		wing = Color.WHITE
	elif frozen_t > 0.0:
		body = Color("c9f2ff")
		wing = Color("9ddcf0")
	draw_colored_polygon(PackedVector2Array([Vector2(-8, -3), Vector2(-18, -6), Vector2(-17, 1), Vector2(-7, 2)]), wing)
	draw_circle(Vector2(0, 0), 8.5, DARK)
	draw_circle(Vector2(0, 0), 7.3, body)
	draw_circle(Vector2(7, -6), 6.5, DARK)
	draw_circle(Vector2(7, -6), 5.3, body)
	var open := 3.0 if state == "call" else 0.5
	draw_colored_polygon(PackedVector2Array([Vector2(11, -8 - open * 0.3), Vector2(19, -6 - open), Vector2(11, -5)]), Color("f0b040"))
	draw_colored_polygon(PackedVector2Array([Vector2(11, -6), Vector2(18, -4 + open), Vector2(11, -3)]), Color("d8922c"))
	draw_circle(Vector2(8.5, -7.5), 1.8, Color("ffe97a"))
	draw_circle(Vector2(9, -7.5), 0.9, DARK)
	if flying:
		var flap := sin(life_t * (8.0 if state == "swoop" else 22.0)) * 12.0
		for side in [-1.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([Vector2(-5, -2), Vector2(5, -2), Vector2(-3, side * 14.0 - flap * 0.4), Vector2(-9, side * 12.0 - flap * 0.4)]), wing)
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(-7, -4), Vector2(3, -3), Vector2(-2, 5), Vector2(-11, 3)]), wing)
	draw_set_transform(Vector2.ZERO)
