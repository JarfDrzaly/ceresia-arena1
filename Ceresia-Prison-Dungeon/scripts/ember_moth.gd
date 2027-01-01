extends "res://scripts/ice_foe.gd"
## Ember Moth: drifts over floor and lava, glows as a warning, then shakes loose a puff of
## sparks over the spot where the hero stood. One hit beats it. It never pushes anyone.

const SHEET = preload("res://art/enemies/fire/ember-moth/ember-moth.png")
const HP := 1
const HIGH := 24.0
const SHAKES := 0.45             # how long the shaking pictures last
const SEES := 11.0                # tiles
const NEAR := 46.0               # it hovers about this far from the hero

var home := Vector2.ZERO
var spot := Vector2.ZERO
var angle := 0.0
var shook_t := 0.0


func _init() -> void:
	hp = HP
	state = "drift"
	state_t = 2.0
	angle = randf() * TAU


## It flies, so only the edge of the room stops it.
func tick(dt: float) -> void:
	flash_t = maxf(0.0, flash_t - dt)
	life_t += dt
	shook_t = maxf(0.0, shook_t - dt)
	queue_redraw()
	if frozen_t > 0.0:
		frozen_t -= dt
		return
	if ai_off:
		return
	state_t -= dt
	_act(arena.lead(), dt)
	var room := Rect2(Vector2(arena.screen.cells.position), Vector2(arena.screen.cells.size)).grow(-1.2)
	position = position.clamp(room.position * arena.level.tile, room.end * arena.level.tile)


func sees(hero: Node2D) -> bool:
	return hero.down_t <= 0.0 and hero.fall_t <= 0.0 and hero.position.distance_to(position) < SEES * arena.level.tile


func _act(hero: Node2D, dt: float) -> void:
	angle += dt * 0.8
	match state:
		"drift":
			var goal := hero.position + Vector2.from_angle(angle) * NEAR if sees(hero) else home + Vector2.from_angle(angle) * 20.0
			position = position.move_toward(goal, F.n("moth_speed") * dt)
			position.y += sin(life_t * 3.0) * 6.0 * dt
			if state_t <= 0.0 and sees(hero) and hero.safe_t <= 0.0 and position.distance_to(hero.position) < NEAR * 1.7:
				spot = hero.position
				_enter("tell", F.n("moth_warn"))
				arena.sfx.play("tick")
		"tell":
			# Slides over the spot while it glows. The ring on the ground shows where.
			position = position.move_toward(spot + Vector2(0, -2), 90.0 * dt)
			# Over a raft the spot rides along, or a raft would always carry them out of it.
			var under: RefCounted = arena.level.deck_at(spot)
			if under:
				spot += under.at - under.last_at
			if state_t <= 0.0:
				arena.drop_sparks(spot)
				shook_t = SHAKES
				_enter("drift", F.n("moth_rest"))


func _draw() -> void:
	var tell := state == "tell" and frozen_t <= 0.0
	if tell:
		var k := 1.0 - state_t / F.n("moth_warn")
		draw_set_transform(spot - position, 0.0, Vector2(1, 0.6))
		draw_circle(Vector2.ZERO, 15.0, Color(1, 0.35, 0.1, 0.18 + 0.25 * k))
		draw_arc(Vector2.ZERO, 15.0, 0.0, TAU, 24, Color("ffd257"), 2.0)
	_shadow(6.0)
	var frame := Vector2i(int(life_t * (16.0 if tell else 10.0)) % 4, 1 if tell else 0)
	var tint := Color.WHITE
	if tell:
		draw_circle(Vector2(0, -HIGH), 15.0, Color(1, 0.75, 0.25, 0.3))
		tint = tint.lerp(Color(1.7, 1.5, 1.0), 0.5 + 0.5 * sin(life_t * 28.0))
	elif state == "drift" and shook_t > 0.0:
		frame = Vector2i(clampi(int((SHAKES - shook_t) / SHAKES * 4.0), 0, 3), 2)
	_picture(SHEET, Vector2i(64, 64), frame, Vector2(32, 32), F.n("moth_size"), 1.0, HIGH + sin(life_t * 4.0) * 2.0, tint)
