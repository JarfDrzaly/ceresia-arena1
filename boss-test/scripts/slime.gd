extends Node2D
## Wanders, notices the hero, squashes down as a warning, then lunges in a line.

const T = preload("res://scripts/tuning.gd")

var arena: Node2D
var radius := T.SLIME_RADIUS
var heavy := false        # heavy enemies can be stunned but not pulled
var hp := T.SLIME_HP
var state := "wander"     # wander, tell, lunge or rest
var state_t := 0.8
var dir := Vector2.LEFT
var knock := Vector2.ZERO
var frozen_t := 0.0
var flash_t := 0.0
var life_t := 0.0
var z := 0.0
var ai_off := false       # used by the self-test


func tick(dt: float) -> void:
	flash_t = maxf(0.0, flash_t - dt)
	life_t += dt
	queue_redraw()
	position = arena.collide(position + knock * dt, T.SLIME_RADIUS)
	knock = knock.move_toward(Vector2.ZERO, 620.0 * dt)
	if frozen_t > 0.0:
		frozen_t -= dt
		return
	if ai_off:
		return

	var hero: Node2D = arena.lead()
	var to: Vector2 = hero.position - position
	state_t -= dt
	match state:
		"wander":
			# Hops along: moves for the first part of each hop, then settles.
			var phase := fmod(life_t, 0.7) / 0.7
			z = sin(minf(phase / 0.6, 1.0) * PI) * 5.0
			if phase < 0.6:
				_go(dir * T.SLIME_SPEED * dt)
			elif to.length() < T.SLIME_NOTICE:
				dir = to.normalized()
			elif state_t <= 0.0:
				dir = Vector2.from_angle(randf() * TAU)
				state_t = 1.5
			if to.length() < T.SLIME_ATTACK_RANGE and state_t <= 0.0 and phase >= 0.6:
				_enter("tell", T.SLIME_TELL)
		"tell":
			z = 0.0
			if state_t > T.SLIME_AIM_LOCK:
				dir = to.normalized()
			if state_t <= 0.0:
				_enter("lunge", T.SLIME_LUNGE_TIME)
				arena.sfx.play("jump")
		"lunge":
			z = sin(clampf(1.0 - state_t / T.SLIME_LUNGE_TIME, 0.0, 1.0) * PI) * 7.0
			_go(dir * T.SLIME_LUNGE_SPEED * dt)
			if state_t <= 0.0:
				_enter("rest", T.SLIME_REST)
		"rest":
			z = 0.0
			if state_t <= 0.0:
				_enter("wander", 0.5)

	if hero.z < T.DODGE_HEIGHT and position.distance_to(hero.position) < T.SLIME_RADIUS + 5.0:
		hero.hurt(T.SLIME_DAMAGE, to.normalized() * 170.0)


func _enter(next: String, time: float) -> void:
	state = next
	state_t = time


func _go(step: Vector2) -> void:
	position = arena.collide(position + step, T.SLIME_RADIUS)


func take_hit(damage: int, push: Vector2, freeze := 0.0) -> void:
	if hp <= 0:
		return
	hp -= damage
	arena.damage_log.append(damage)
	flash_t = 0.12
	knock = push
	frozen_t = maxf(frozen_t, freeze)
	arena.hitstop = 0.05 if damage < 4 else 0.1
	arena.shake = maxf(arena.shake, 1.0 + damage * 0.6)
	arena.sfx.play("hit")
	arena.add_fx("spark", position + Vector2(0, -8))
	if arena.show_damage:
		arena.add_fx("popup", position + Vector2(0, -22), {"text": str(damage)})
	# A light hit doesn't stop a lunge that is already coming. A strong one does.
	if damage >= 2 and (state == "tell" or state == "lunge"):
		_enter("rest", 0.5)
	if hp <= 0:
		arena.slime_beaten(self)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 10.0, Color(0, 0, 0, 0.3))

	var wide := 1.0 + sin(life_t * 5.0) * 0.04
	var tint := Color("4aa8e8")
	if state == "tell" and frozen_t <= 0.0:
		var p := 1.0 - state_t / T.SLIME_TELL
		wide = 1.0 + 0.4 * minf(p * 3.0, 1.0)
		tint = tint.lerp(Color("ff6b5e"), 0.5 + 0.5 * sin(life_t * 30.0))
	elif state == "lunge":
		wide = 0.85
	elif state == "wander":
		wide -= z * 0.03
	if frozen_t > 0.0:
		tint = Color("c9f2ff")
	if flash_t > 0.0:
		tint = Color.WHITE

	var shiver := sin(life_t * 60.0) * 0.8 if state == "tell" and frozen_t <= 0.0 else 0.0
	draw_set_transform(Vector2(shiver, -z), 0.0, Vector2(wide, 1.0 / wide))
	_blob(1.5, Color("173a63"))
	_blob(0.0, tint)
	draw_circle(Vector2(-4, -11), 2.0, Color(1, 1, 1, 0.75))
	var look := clampf((arena.lead().position.x - position.x) / 40.0, -1.5, 1.5)
	for x in [-3.5, 3.5]:
		draw_circle(Vector2(x + look, -6), 2.2, Color.WHITE)
		draw_circle(Vector2(x + look * 1.4, -5.7), 1.2, Color("1d1a2b"))
	draw_arc(Vector2(look, -3.5), 2.0, 0.2, PI - 0.2, 8, Color("1d1a2b"), 1.0)
	draw_set_transform(Vector2.ZERO)
	if frozen_t > 0.0:
		draw_rect(Rect2(-12, -18, 24, 20), Color(0.75, 0.95, 1, 0.35))
		draw_rect(Rect2(-12, -18, 24, 20), Color(1, 1, 1, 0.8), false, 1.0)


func _blob(grow: float, tint: Color) -> void:
	var pts := PackedVector2Array()
	for i in 21:
		var a := PI + i * PI / 20.0
		pts.append(Vector2(cos(a) * (10.0 + grow), sin(a) * (14.0 + grow) - 1.0))
	pts.append(Vector2(8.0 + grow, 2.0 + grow))
	pts.append(Vector2(-8.0 - grow, 2.0 + grow))
	draw_colored_polygon(pts, tint)
