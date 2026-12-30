extends "res://scripts/dark_foe.gd"
## Gutter Rat: runs from the light. In the dark it creeps up, crouches while a strip shows
## where it will go, leaps and has to catch its breath. The cobalt one is faster and leaps twice.

const REACH := 74.0
const LEAP := 92.0
const SPEED := 260.0
const FLEE := 150.0
const SIZE := 1.5                # its picture is small and as dark as the floor
const PALE := Color(1.5, 1.45, 1.55)

var goal := Vector2.ZERO
var way := Vector2.RIGHT
var leaps := 0
var bit := false
var scared := false


func _ready() -> void:
	full = 7 if red else 3
	hp = full
	_enter("run", 0.7)


func busy() -> bool:
	return state in ["crouch", "leap"]


func _act(hero: Node2D, dt: float) -> void:
	var to: Vector2 = hero.position - position
	var fear: Vector2 = arena.rat_fears(position)
	scared = fear != Vector2.INF and state != "leap"
	if scared:
		var away: Vector2 = position - fear
		away = away.normalized() if away.length() > 1.0 else Vector2.RIGHT
		side = signf(away.x) if absf(away.x) > 0.2 else side
		var before := position
		_go(away * FLEE * dt)
		if position.distance_to(before) < FLEE * dt * 0.4:
			_go(away.orthogonal() * (1.0 if fmod(life_t, 3.0) < 1.5 else -1.0) * FLEE * dt)
		if state == "crouch":
			_enter("run", 0.5)
		return
	match state:
		"run":
			turn_to(hero)
			if not able(hero):
				return
			if to.length() > 40.0:
				walk_to(hero.position, F.n("rat_speed") * (1.2 if red else 1.0), dt)
			make_room(dt)
			if state_t <= 0.0 and to.length() < REACH and arena.may_attack(self) and clear_line(hero.position):
				leaps = 0
				_crouch(hero)
		"crouch":
			if state_t > 0.15:
				_aim(hero)
			if state_t <= 0.0:
				bit = false
				_enter("leap", 0.6)
				arena.sfx.play("jump")
		"leap":
			var before := position
			_go(position.direction_to(goal) * minf(SPEED * dt, position.distance_to(goal)))
			if not bit and bite(hero, position, 16.0, 3 if red else 1, way * 150.0):
				bit = true
			if position.distance_to(goal) < 3.0 or position.distance_to(before) < SPEED * dt * 0.3 or state_t <= 0.0:
				leaps += 1
				if red and leaps < 2 and able(hero) and arena.rat_fears(position) == Vector2.INF:
					_crouch(hero)
				else:
					_enter("rest", F.n("rat_rest"))
		"rest":
			if state_t <= 0.0:
				_enter("run", 0.5)


func _crouch(hero: Node2D) -> void:
	_enter("crouch", F.n("rat_warn"))
	_aim(hero)
	arena.sfx.play("ready")


func _aim(hero: Node2D) -> void:
	var to: Vector2 = hero.position - position
	way = to.normalized() if to.length() > 1.0 else way
	side = signf(way.x) if absf(way.x) > 0.05 else side
	goal = position + way * LEAP


## Where it looks: at the hero, or away from the light.
func _look() -> Vector2:
	if state in ["crouch", "leap"]:
		return way
	if scared:
		var fear: Vector2 = arena.rat_fears(position)
		return position - fear if fear != Vector2.INF else Vector2(side, 0)
	var hero: Node2D = arena.lead()
	return hero.position - position if hero else Vector2(side, 0)


func _draw() -> void:
	if state == "crouch":
		lane(Vector2.ZERO, goal - position, 9.0, clampf(1.0 - state_t / F.n("rat_warn"), 0.0, 1.0))
	_shadow(9.0)
	var f := int(life_t * 10.0) % 4
	match state:
		"crouch": f = 4 + int(life_t * 9.0) % 2
		"leap": f = 9 if position.distance_to(goal) < LEAP * 0.7 else 8
		"rest": f = 4
	if scared:
		f = 12 + int(life_t * 14.0) % 4
	var v := view("cobalt-gutter-rat" if red else "gutter-rat", _look())
	show_art(v[0], f, Vector2(0, 1), v[1], _warned() if state == "crouch" else PALE, 0.0, Vector2.ONE * SIZE)
	if state == "rest":
		for i in 2:
			draw_circle(Vector2(v[1] * 10.0, -14.0 - i * 4.0 - fmod(life_t * 6.0, 4.0)), 1.5, Color(1, 1, 1, 0.5))


func fallen_look() -> Array:
	var v := view("cobalt-gutter-rat" if red else "gutter-rat", _look())
	return [v[0], [16, 17, 18], v[1], Vector2(0, 1), 0.0]
