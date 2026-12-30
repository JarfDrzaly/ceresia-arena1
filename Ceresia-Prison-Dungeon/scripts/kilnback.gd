extends "res://scripts/ice_foe.gd"
## Kilnback: plods toward the hero, heaves itself up for a long moment, then slams the ground
## all around it. Get out of the ring or jump. A bomb while it is heaved up stuns it.

const SHEET = preload("res://art/enemies/fire/kilnback.png")
const HP := 12
const PLOD := 42.0
const NEAR := 44.0               # how close before it winds up
const RING := 46.0               # how far the slam reaches
const REST := 1.3
const THINK := 0.3               # between two looks for the way
const BLAST := 52.0

var think_t := 0.0
var goal := Vector2.ZERO


func _init() -> void:
	hp = HP
	state = "plod"
	state_t = 0.6


func _act(hero: Node2D, dt: float) -> void:
	var to := hero.position - position
	match state:
		"plod":
			if hero.down_t > 0.0:
				return
			think_t -= dt
			if think_t <= 0.0 or position.distance_to(goal) < 3.0:
				think_t = THINK
				goal = arena.level.next_step(position, hero.position)
			dir = position.direction_to(goal)
			_go(dir * PLOD * dt)
			if to.length() < NEAR and state_t <= 0.0:
				arena.sfx.play("knock")
				_enter("windup", F.n("kiln_warn"))
		"windup":
			if state_t <= 0.0:
				_slam(hero)
				_enter("rest", REST)
		"rest", "stunned":
			if state_t <= 0.0:
				_enter("plod", 0.5)
	if state != "stunned":
		touch(hero, 1)


func _slam(hero: Node2D) -> void:
	arena.sfx.play("slam")
	arena.shake = maxf(arena.shake, 5.0)
	arena.add_fx("slam", position, {"size": RING})
	if hero.z < T.DODGE_HEIGHT and hero.fall_t <= 0.0 and position.distance_to(hero.position) < RING:
		# A small push, because the pools are close.
		hero.hurt(int(F.n("kiln_damage")), position.direction_to(hero.position) * 90.0)


func blasted(at: Vector2) -> void:
	if state == "windup" and position.distance_to(at) < BLAST:
		arena.sfx.play("crack")
		arena.tool_display.report("The blast stuns the Kilnback!")
		_enter("stunned", F.n("kiln_stun"))


## A pillar came down on it.
func crushed() -> void:
	arena.tool_display.report("The pillar lands on the Kilnback!")
	_enter("stunned", F.n("kiln_stun"))


func _draw() -> void:
	if state == "windup":
		var p: float = 1.0 - state_t / F.n("kiln_warn")
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.75))
		draw_circle(Vector2.ZERO, RING * p, Color(1, 0.3, 0.2, 0.22))
		draw_arc(Vector2.ZERO, RING, 0, TAU, 40, Color(1, 0.35, 0.25, 0.9), 2.0)
		draw_set_transform(Vector2.ZERO)
	_shadow(20.0)
	var frame := Vector2i(int(life_t * 7.0) % 4, 0)
	match state:
		"windup":
			frame = Vector2i(clampi(int((1.0 - state_t / F.n("kiln_warn")) * 6.0), 0, 3), 1)
		"rest":
			frame = Vector2i(0 if state_t > REST - 0.15 else 1, 2)
		"stunned":
			frame = Vector2i(2 + int(life_t * 3.0) % 2, 2)
	var shiver := sin(life_t * 40.0) * 0.8 if state == "windup" else 0.0
	_picture(SHEET, Vector2i(64, 64), frame, Vector2(32, 54), F.n("kiln_size"), signf(dir.x + 0.01), shiver)
	if state == "stunned":
		for i in 3:
			var a := life_t * 5.0 + i * TAU / 3.0
			draw_circle(Vector2(cos(a) * 14.0, -44.0 + sin(a) * 4.0), 2.6, DARK)
			draw_circle(Vector2(cos(a) * 14.0, -44.0 + sin(a) * 4.0), 1.7, Color("ffe27a"))
	_frost()
