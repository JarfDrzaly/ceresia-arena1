extends "res://scripts/windom_foe.gd"
## Volt Hare: runs in zigzags, crouches while a strip shows where it will go, and darts.
## Then it has to recharge, and that is the time to strike. The red one darts twice.

const REACH := 104.0
const DART := 132.0
const SPEED := 330.0
const LOCK := 0.18

var way := Vector2.RIGHT
var goal := Vector2.ZERO
var darts := 0
var bit := false
var bend := 1.0


func _ready() -> void:
	full = 8 if red else 6
	hp = full
	_enter("run", 0.8)


func busy() -> bool:
	return state in ["crouch", "dart"]


func _act(hero: Node2D, dt: float) -> void:
	var to: Vector2 = hero.position - position
	match state:
		"run":
			side = signf(to.x) if absf(to.x) > CLOSE else side
			if not able(hero):
				return
			# Toward them in short slants, or around them when it is close already.
			bend = 1.0 if fmod(life_t, 0.9) < 0.45 else -1.0
			var dir_to := to.normalized() if to.length() > REACH * 0.7 else -to.normalized() * 0.3
			_slide((dir_to + to.normalized().orthogonal() * bend * 0.9).normalized() * F.n("hare_speed") * dt)
			make_room(dt)
			if state_t <= 0.0 and to.length() < REACH and arena.may_attack(self) and clear_line(hero.position):
				darts = 0
				_crouch(hero)
		"crouch":
			if state_t > LOCK:
				_track(hero)
			if state_t <= 0.0:
				bit = false
				_enter("dart", 0.7)
				arena.sfx.play("jump")
		"dart":
			var before := position
			_go(position.direction_to(goal) * minf(SPEED * dt, position.distance_to(goal)))
			if not bit and strike(hero, position, 17.0, 3 if red else 2, way * 180.0):
				bit = true
			if position.distance_to(goal) < 3.0 or position.distance_to(before) < SPEED * dt * 0.3 or state_t <= 0.0:
				darts += 1
				if red and darts < 2 and able(hero):
					_crouch(hero)
				else:
					_enter("recharge", F.n("hare_rest"))
		"recharge":
			if state_t <= 0.0:
				_enter("run", 0.7)


func _crouch(hero: Node2D) -> void:
	_enter("crouch", F.n("hare_warn") * (1.0 if darts == 0 else 0.8))
	_track(hero)
	arena.sfx.play("ready")


func _track(hero: Node2D) -> void:
	var to: Vector2 = hero.position - position
	way = to.normalized() if to.length() > 1.0 else way
	side = signf(way.x) if absf(way.x) > 0.05 else side
	goal = position + way * DART


func shocked() -> void:
	_enter("recharge", 1.6)


func fallen_look() -> Array:
	return ["red-volt-hare" if red else "volt-hare", [20, 21, 22], side, Vector2.ZERO, 0.0]


func _draw() -> void:
	if state == "crouch":
		lane(Vector2.ZERO, goal - position, 11.0, clampf(1.0 - state_t / F.n("hare_warn"), 0.0, 1.0))
	_shadow(10.0)
	var f := int(life_t * 2.0) % 2
	match state:
		"run": f = 4 + int(life_t * 11.0) % 4
		"crouch": f = 8 + int(life_t * 9.0) % 2
		"dart": f = 12 + int(life_t * 14.0) % 2
		"recharge": f = 16 + int(life_t * 3.0) % 2
	if not able(arena.lead()) and state == "run":
		f = int(life_t * 2.0) % 2
	show_art("red-volt-hare" if red else "volt-hare", f, Vector2.ZERO, side, _warned() if state == "crouch" else Color.WHITE)
