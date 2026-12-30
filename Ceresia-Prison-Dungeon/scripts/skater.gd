extends "res://scripts/water_foe.gd"
## Current Skater: stands on the water and drifts with the current. A wake shows behind it
## before it darts.

const HP := 5
const HP_RED := 7
const DART := 0.42

var bit := false


func set_up(is_red: bool) -> void:
	red = is_red
	hp = HP_RED if red else HP
	full = hp
	state = "drift"
	state_t = 1.0


func damage() -> int:
	return 2 if red else 1


func busy() -> bool:
	return state in ["wake", "dart"]


func _act(hero: Node2D, dt: float) -> void:
	match state:
		"drift", "rest":
			var push: Vector2 = arena.level.current_at(position)
			if push == Vector2.ZERO:
				push = (home + Vector2.from_angle(life_t * 0.8) * 40.0 - position).limit_length(24.0)
			_go(push * dt)
			if state == "rest" and state_t <= 0.0:
				_enter("drift", 0.8)
			elif state == "drift" and state_t <= 0.0 and hero.swimming and able(hero) and position.distance_to(hero.position) < 105.0 and arena.may_attack(self):
				_enter("wake", F.n("skater_warn") * (0.85 if red else 1.0))
				arena.sfx.play("tick")
		"wake":
			if state_t > 0.15:
				dir = position.direction_to(hero.position)
			if state_t <= 0.0:
				bit = false
				_enter("dart", DART)
				arena.sfx.play("swing")
		"dart":
			_go(dir * F.n("skater_speed") * dt)
			if not bit and strike(hero, position, 15.0, damage(), dir * 120.0):
				bit = true
			if state_t <= 0.0:
				_enter("rest", F.n("skater_rest"))


func _sheet() -> String:
	return "current-skater-red" if red else "current-skater"


func fallen_look() -> Array:
	return [_sheet(), [10, 11, 12], side, Vector2(0, -4), 0.0]


func _draw() -> void:
	if absf(dir.x) > 0.2:
		side = signf(dir.x)
	var tint := Color.WHITE
	var i := int(life_t * 5.0) % 4
	match state:
		"wake":
			var k := 1.0 - state_t / F.n("skater_warn")
			for s in [-1.0, 1.0]:
				for n in 3:
					draw_line(-dir * (4.0 + n * 7.0), (-dir * (12.0 + n * 8.0)).rotated(0.45 * s) , Color(1, 1, 1, 0.4 + 0.5 * k), 2.0)
			draw_dashed_line(dir * 12.0, dir * F.n("skater_speed") * DART, Color(1, 0.35, 0.3, 0.8), 3.0, 7.0)
			tint = _warned()
			i = 4 + int(life_t * 8.0) % 2
		"dart": i = 6 + int(state_t < DART * 0.6)
		"rest": i = 8 + int(life_t * 3.0) % 2
	if busy() and absf(dir.y) > absf(dir.x) * 1.6:
		i = 13 if dir.y > 0.0 else 14
	for s in [-12.0, 12.0]:
		draw_arc(Vector2(s, 5), 3.5 + sin(life_t * 5.0 + s), 0, TAU, 12, Color(1, 1, 1, 0.45), 1.0)
	show_art(_sheet(), i, Vector2(0, -4.0 - absf(sin(life_t * 4.0))), side, tint)
