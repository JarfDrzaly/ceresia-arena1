extends "res://scripts/windom_foe.gd"
## Spark Mote: a small ball of lightning that drifts toward whoever leads. Close by it
## flashes, then pops. Then it is dim for a moment. The storm doesn't hurt it.

const NEAR := 40.0
const POP := 32.0
const LEASH := 5.5               # tiles from home


func _ready() -> void:
	full = 5 if red else 3
	hp = full
	_enter("drift", 0.6)


func busy() -> bool:
	return state in ["flash", "pop"]


func _act(hero: Node2D, dt: float) -> void:
	var to := turn_to(hero)
	match state:
		"drift":
			var goal: Vector2 = hero.position if able(hero) and to.length() < SIGHT * arena.level.tile and hero.position.distance_to(home) < LEASH * arena.level.tile else home
			if position.distance_to(goal) > 4.0:
				_go(position.direction_to(goal) * F.n("mote_speed") * (1.35 if red else 1.0) * dt)
			make_room(dt)
			if state_t <= 0.0 and able(hero) and to.length() < NEAR and arena.may_attack(self):
				_enter("flash", F.n("mote_warn"))
				arena.sfx.play("ready")
		"flash":
			if state_t <= 0.0:
				_enter("pop", 0.24)
				arena.sfx.play("fire")
				strike(hero, position, POP, 2 if red else 1, to.normalized() * 170.0)
		"pop":
			if state_t <= 0.0:
				_enter("drift", F.n("mote_rest"))


func fallen_look() -> Array:
	return ["red-spark-mote" if red else "spark-mote", [12, 13, 14], 1.0, Vector2(0, -10), 0.0]


func _draw() -> void:
	_shadow(8.0)
	if state == "flash":
		ring(Vector2.ZERO, POP, 1.0 - state_t / F.n("mote_warn"))
	elif state == "pop":
		draw_circle(Vector2.ZERO, POP, Color(1, 0.6, 0.6, 0.35) if red else Color(0.8, 0.65, 1, 0.35))
	var f := int(life_t * 6.0) % 4
	if state == "flash":
		f = 4 + int(life_t * 14.0) % 2
	elif state == "pop":
		f = 8 + clampi(int((0.24 - state_t) / 0.08), 0, 2)
	show_art("red-spark-mote" if red else "spark-mote", f, Vector2(0, -12 + sin(life_t * 3.0) * 2.5), side, Color(1, 1, 1, 0.65) if state == "drift" and state_t > 0.0 else Color.WHITE)
