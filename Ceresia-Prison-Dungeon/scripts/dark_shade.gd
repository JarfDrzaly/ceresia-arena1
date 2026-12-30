extends "res://scripts/dark_foe.gd"
## Shade: only two eyes in the dark, and nothing touches it there. It attacks all the same: the
## eyes turn red, a strip shows, and it swoops. Light makes it solid, and only then can it be
## struck. After a swoop it hangs still for a moment. It drifts over drops, but never far from
## where it belongs.

const LEASH := 8.0               # tiles
const SWOOP := 150.0
const SPEED := 330.0

var solid_k := 0.0               # 0 not there, 1 solid. For the picture.
var way := Vector2.RIGHT
var goal := Vector2.ZERO
var bit := false
var lit := false


func _init() -> void:
	ground = ""


func _ready() -> void:
	full = 12 if red else 8
	hp = full
	_enter("drift", 0.8)


func busy() -> bool:
	return state in ["warn", "swoop"]


func tick(dt: float) -> void:
	lit = in_light()
	solid_k = move_toward(solid_k, 1.0 if lit else 0.0, dt * 6.0)
	no_hook = not lit
	super.tick(dt)


func _act(hero: Node2D, dt: float) -> void:
	var to: Vector2 = hero.position - position
	match state:
		"drift":
			turn_to(hero)
			if able(hero) and to.length() < SIGHT * 1.6 * arena.level.tile:
				if to.length() > 48.0:
					_go(to.normalized() * F.n("shade_drift") * dt)
			else:
				_go(position.direction_to(home) * minf(30.0 * dt, position.distance_to(home)))
			if position.distance_to(home) > LEASH * arena.level.tile:
				_go(position.direction_to(home) * F.n("shade_drift") * 1.5 * dt)
			if state_t <= 0.0 and able(hero) and to.length() < 120.0 and arena.may_attack(self):
				_enter("warn", F.n("shade_warn"))
				_aim(hero)
				arena.sfx.play("ready")
		"warn":
			if state_t > 0.2:
				_aim(hero)
			if state_t <= 0.0:
				bit = false
				_enter("swoop", 0.8)
				arena.sfx.play("gust")
		"swoop":
			_go(position.direction_to(goal) * minf(SPEED * dt, position.distance_to(goal)))
			if not bit and bite(hero, position, 18.0, 4 if red else 2, way * 150.0):
				bit = true
			if position.distance_to(goal) < 3.0 or state_t <= 0.0:
				_enter("rest", F.n("shade_rest"))
		"rest":
			if state_t <= 0.0:
				_enter("drift", 0.7)


func _aim(hero: Node2D) -> void:
	var to: Vector2 = hero.position - position
	way = to.normalized() if to.length() > 1.0 else way
	side = signf(way.x) if absf(way.x) > 0.05 else side
	goal = position + way * maxf(SWOOP * 0.6, minf(SWOOP, to.length() + 46.0))


func take_hit(amount: int, push: Vector2, freeze := 0.0) -> void:
	if not lit:
		arena.shade_struck()
		return
	super.take_hit(amount, push, freeze)


func _look() -> Vector2:
	return way if state in ["warn", "swoop", "rest"] else arena.lead().position - position


func _art() -> String:
	return "cobalt-shade" if red else "shade"


func _draw() -> void:
	if state == "warn":
		lane(Vector2.ZERO, goal - position, 12.0, clampf(1.0 - state_t / F.n("shade_warn"), 0.0, 1.0))
	var at := Vector2(0, 2 + sin(life_t * 3.0) * 2.0)
	if solid_k < 0.05:
		var angry := state in ["warn", "swoop"]
		draw_circle(at + Vector2(0, -38), 11.0 if angry else 9.0, Color(1, 0.3, 0.25, 0.35) if angry else Color(0.8, 0.84, 1, 0.14))
		show_art(_art(), int(life_t * 1.5) % 2, at + Vector2(0, 38), side, Color(2.2, 0.7, 0.6) if angry else Color(2, 2, 2), 0.0, Vector2.ONE * 2.0)
		return
	_shadow(10.0 * solid_k)
	var v := view(_art(), _look())
	var f := 4 + int(life_t * 6.0) % 4
	if solid_k < 1.0:
		f = 20 + part(solid_k, 3) if lit else 16 + part(1.0 - solid_k, 3)
	elif state == "warn":
		f = 8 + part(1.0 - state_t / F.n("shade_warn"), 2)
	elif state == "swoop":
		f = 12 + int(life_t * 10.0) % 2
	show_art(v[0], f, at, v[1], _warned() if state == "warn" else Color.WHITE)


func fallen_look() -> Array:
	var v := view(_art(), _look())
	return [v[0], [24, 25, 26], v[1], Vector2(0, 2), 0.0]
