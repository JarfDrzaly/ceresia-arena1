extends "res://scripts/ice_foe.gd"
## Kilnback: plods toward the hero, heaves itself up for a long moment, then slams the ground
## all around it. Get out of the ring or jump. A bomb while it is heaved up stuns it.

const HP := 12
const PLOD := 42.0
const NEAR := 44.0               # how close before it winds up
const RING := 46.0               # how far the slam reaches
const REST := 1.3
const THINK := 0.3               # between two looks for the way
const BLAST := 44.0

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


func _draw() -> void:
	if state == "windup":
		var p: float = 1.0 - state_t / F.n("kiln_warn")
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.75))
		draw_circle(Vector2.ZERO, RING * p, Color(1, 0.3, 0.2, 0.22))
		draw_arc(Vector2.ZERO, RING, 0, TAU, 40, Color(1, 0.35, 0.25, 0.9), 2.0)
		draw_set_transform(Vector2.ZERO)
	_shadow(17.0)
	var hide := Color("9a5a44")
	if flash_t > 0.0:
		hide = Color.WHITE
	elif frozen_t > 0.0:
		hide = Color("c9f2ff")
	var up := 0.0
	if state == "windup":
		up = 7.0 * minf(1.0, (F.n("kiln_warn") - state_t) * 3.0) + sin(life_t * 40.0) * 0.8
	var step := sin(life_t * 6.0) * 2.0 if state == "plod" else 0.0
	draw_set_transform(Vector2(0, -up), 0.0, Vector2(signf(dir.x + 0.01), 1))
	for grow in [1.5, 0.0]:
		var skin := DARK if grow > 0.0 else hide
		for x in [-11.0, 9.0]:
			draw_line(Vector2(x, -8), Vector2(x + step * signf(x), 1 + up), DARK if grow > 0.0 else hide.darkened(0.25), 6.0 + grow * 2.0)
		# A brick kiln for a shell.
		draw_colored_polygon(PackedVector2Array([Vector2(-17 - grow, -6 + grow), Vector2(-15 - grow, -22), Vector2(-7, -33 - grow), Vector2(5, -33 - grow), Vector2(12 + grow, -22), Vector2(13 + grow, -6 + grow)]), DARK if grow > 0.0 else Color.WHITE if flash_t > 0.0 else Color("b8694a"))
		draw_circle(Vector2(16, -13), 7.0 + grow, skin)
	for y in [-13.0, -20.0]:
		draw_line(Vector2(-15, y), Vector2(12, y), Color("7a3a2c"), 1.2)
	draw_circle(Vector2(-2, -17), 7.0, DARK)
	var hot := 0.5 + 0.5 * sin(life_t * (24.0 if state == "windup" else 4.0))
	draw_circle(Vector2(-2, -17), 5.4, Color("ff5a2c").lerp(Color("ffe27a"), hot if state != "stunned" else 0.0).darkened(0.5 if state == "stunned" else 0.0))
	draw_circle(Vector2(18, -15), 2.0, Color.WHITE)
	draw_circle(Vector2(18.6, -15), 1.1, DARK)
	draw_set_transform(Vector2.ZERO)
	if state == "stunned":
		for i in 3:
			var a := life_t * 5.0 + i * TAU / 3.0
			draw_circle(Vector2(cos(a) * 14.0, -42.0 + sin(a) * 4.0), 2.6, DARK)
			draw_circle(Vector2(cos(a) * 14.0, -42.0 + sin(a) * 4.0), 1.7, Color("ffe27a"))
	_frost()
