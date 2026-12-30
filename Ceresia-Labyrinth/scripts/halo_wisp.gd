extends "res://scripts/light_foe.gd"
## Halo Wisp: a small light that floats in a ring, over floor and sky alike. It flares up,
## then darts along a straight line. The red one is faster and hits harder.

const HP := 5
const HP_RED := 7
const DART := 0.42
const RING := 32.0

var bit := false


func set_up(is_red: bool) -> void:
	red = is_red
	hp = HP_RED if red else HP
	full = hp
	state = "ring"
	state_t = 1.2


func damage() -> int:
	return 2 if red else 1


func busy() -> bool:
	return state in ["flare", "dart"]


func _act(hero: Node2D, dt: float) -> void:
	match state:
		"ring", "rest":
			var spot := home + Vector2.from_angle(life_t * 1.5) * RING
			position = arena.keep_foe(position.move_toward(spot, 70.0 * dt), ground)
			if state == "rest" and state_t <= 0.0:
				_enter("ring", 0.6)
			elif state == "ring" and state_t <= 0.0 and able(hero) and hero.z <= 0.0 and position.distance_to(hero.position) < F.n("wisp_sight") * arena.level.tile and arena.may_attack(self):
				_enter("flare", F.n("wisp_warn") * (0.85 if red else 1.0))
				arena.sfx.play("tick")
		"flare":
			if state_t > 0.18:
				dir = position.direction_to(hero.position)
			if state_t <= 0.0:
				bit = false
				_enter("dart", DART)
				arena.sfx.play("swing")
		"dart":
			_go(dir * F.n("wisp_speed") * (1.15 if red else 1.0) * dt)
			if not bit and strike(hero, position, 15.0, damage(), dir * 110.0):
				bit = true
			if state_t <= 0.0:
				_enter("rest", F.n("wisp_rest"))


func _draw() -> void:
	var tint := Color("f0653f") if red else Color("ffe27a")
	if state == "flare":
		lane(Vector2.ZERO, dir * F.n("wisp_speed") * DART, 5.0, 1.0 - state_t / F.n("wisp_warn"))
	_shadow(7.0)
	var up := Vector2(0, -11.0 + sin(life_t * 4.0) * 2.0)
	var big := 1.0 + (0.35 * absf(sin(life_t * 22.0)) if state == "flare" else 0.0)
	draw_circle(up, 15.0 * big, Color(tint, 0.25))
	if state == "dart":
		for i in 4:
			draw_circle(up - dir * (7.0 + i * 7.0), 6.0 - i, Color(tint, 0.5 - i * 0.1))
	draw_circle(up, 7.8, DARK)
	draw_circle(up, 6.4, paint(tint))
	draw_circle(up + Vector2(-1.5, -2), 2.4, Color.WHITE)
	var look := Vector2(signf(dir.x) * 1.5, 0)
	for s in [-2.4, 2.4]:
		draw_circle(up + look + Vector2(s, 0.5), 1.3, DARK)
	# The halo that gives it its name.
	draw_set_transform(up + Vector2(0, -10), 0.0, Vector2(1, 0.42))
	draw_arc(Vector2.ZERO, 8.0 * big, 0, TAU, 24, DARK, 4.5)
	draw_arc(Vector2.ZERO, 8.0 * big, 0, TAU, 24, paint(Color("fff3b0") if not red else Color("ffb08a")), 2.4)
	draw_set_transform(Vector2.ZERO)
	_frost()
