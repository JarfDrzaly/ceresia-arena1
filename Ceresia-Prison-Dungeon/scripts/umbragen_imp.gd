extends "res://scripts/dark_foe.gd"
## Umbragen Imp: small, winged and never still. It keeps its distance, marks a strip, swoops, and
## then hangs there out of breath. The cobalt one also throws a slow orb that can be jumped.
## There is only one picture of it so far, so it bobs and leans instead of flapping.

const FAR := 82.0
const SWOOP := 300.0
const WARN := 0.65
const REST := 1.2
const PAUSE := 1.7               # between two attacks, however many there are

var way := Vector2.RIGHT
var goal := Vector2.ZERO
var bit := false
var circle := 1.0
var throws := false


func _init() -> void:
	ground = ""


func _ready() -> void:
	full = 9 if red else 5
	hp = full
	circle = [-1.0, 1.0].pick_random()
	_enter("hover", 0.9)


func busy() -> bool:
	return state in ["warn", "swoop", "aim"]


func _act(hero: Node2D, dt: float) -> void:
	var to: Vector2 = hero.position - position
	match state:
		"hover":
			turn_to(hero)
			if not able(hero) or to.length() > 11.0 * arena.level.tile:
				return
			var out := position.direction_to(hero.position)
			_go((out * clampf((to.length() - FAR) / 20.0, -1.0, 1.0) * 70.0 + out.orthogonal() * circle * 34.0) * dt)
			make_room(dt)
			if state_t <= 0.0 and to.length() < FAR + 40.0 and arena.imp_t <= 0.0 and arena.may_attack(self):
				arena.imp_t = PAUSE
				throws = red and not throws
				_enter("aim" if throws else "warn", WARN)
				_aim(hero)
				arena.sfx.play("ready")
		"warn":
			if state_t > 0.2:
				_aim(hero)
			if state_t <= 0.0:
				bit = false
				_enter("swoop", 0.6)
				arena.sfx.play("gust")
		"swoop":
			_go(position.direction_to(goal) * minf(SWOOP * dt, position.distance_to(goal)))
			if not bit and bite(hero, position, 15.0, 3 if red else 2, way * 150.0):
				bit = true
			if position.distance_to(goal) < 3.0 or state_t <= 0.0:
				_enter("rest", REST)
		"aim":
			_aim(hero)
			if state_t <= 0.0:
				arena.add_hazard("shot", {"at": position, "way": way, "speed": 105.0, "damage": 2})
				_enter("rest", REST * 0.7)
		"rest":
			if state_t <= 0.0:
				circle = -circle
				_enter("hover", randf_range(0.6, 1.3))


func _aim(hero: Node2D) -> void:
	var to: Vector2 = hero.position - position
	way = to.normalized() if to.length() > 1.0 else way
	side = signf(way.x) if absf(way.x) > 0.05 else side
	goal = position + way * (to.length() + 34.0)


func _tint() -> Color:
	return Color(0.6, 0.85, 1.6) if red else Color.WHITE


func _draw() -> void:
	if state == "warn":
		lane(Vector2.ZERO, goal - position, 9.0, 1.0 - state_t / WARN)
	elif state == "aim":
		draw_circle(Vector2(side * 12.0, -22), 4.0 + 5.0 * (1.0 - state_t / WARN), Color(0.7, 0.8, 1, 0.8))
	_shadow(9.0)
	var up := 9.0 + sin(life_t * 6.0) * 3.0
	var lean := 0.0
	match state:
		"swoop":
			up = 3.0
			lean = side * 0.35
		"rest":
			up = 2.0
	show_art("umbragen-imp", 0, Vector2(0, -up), side, (_warned() if state in ["warn", "aim"] else Color.WHITE) * _tint(), lean, Vector2(1.0 + 0.05 * sin(life_t * 12.0), 1.0) * 1.15)
	if state == "rest":
		for n in 3:
			var a := life_t * 5.0 + n * TAU / 3.0
			draw_circle(Vector2(cos(a) * 9.0, -38.0 + sin(a) * 3.0), 1.8, Color("ffe27a"))


func fallen_look() -> Array:
	return ["umbragen-imp", [0, 0, 0], side, Vector2.ZERO, side * 1.2]
