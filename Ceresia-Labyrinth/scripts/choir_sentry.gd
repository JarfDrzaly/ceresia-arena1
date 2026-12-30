extends "res://scripts/light_foe.gd"
## Choir Sentry: a robed guard behind a tall shield, which turns away every blow from the
## front. It raises the shield and sings, and the note bursts out in front of it. A run with
## the Springheels knocks the shield aside.

const HP := 10
const HP_RED := 12
const FRONT := 80.0              # degrees to either side
const REACH_S := 58.0            # how far the note goes
const WIDE_S := 52.0             # degrees to either side
const LOCK := 0.2

var pair: Node2D = null          # the light it shares with another, in the Choir Loft


func set_up(is_red: bool) -> void:
	red = is_red
	hp = HP_RED if red else HP
	full = hp
	ground = "~w"
	state = "guard"
	state_t = 1.0
	dir = Vector2.LEFT


func damage() -> int:
	return 3 if red else 2


func busy() -> bool:
	return state == "sing"


func ram_reach() -> float:
	return 15.0


func covered() -> bool:
	return pair != null and pair.on


func rammed(way: Vector2) -> bool:
	if covered():
		return true
	_enter("open", F.n("sentry_open"))
	knock = way * 150.0
	flash_t = 0.12
	arena.sfx.play("slam")
	arena.shake = maxf(arena.shake, 3.0)
	arena.add_fx("spark", position + Vector2(0, -14))
	arena.tool_display.report("The shield is knocked aside!")
	return arena.solar == null   # beside the Solar Guardian the run goes on, the suns are what counts


func _act(hero: Node2D, dt: float) -> void:
	var to: Vector2 = hero.position - position
	match state:
		"guard":
			dir = Vector2.from_angle(rotate_toward(dir.angle(), to.angle(), 3.0 * dt))
			make_room(dt)
			var near: bool = to.length() < F.n("sentry_sight") * arena.level.tile and able(hero)
			if covered():
				position = position.move_toward(home, 60.0 * dt)
			elif near and to.length() > 40.0:
				_go(to.normalized() * F.n("sentry_walk") * dt)
			if near and state_t <= 0.0 and to.length() < REACH_S - 4.0 and arena.may_attack(self):
				_enter("sing", F.n("sentry_warn"))
				arena.sfx.play("ready")
		"sing":
			if state_t > LOCK:
				dir = Vector2.from_angle(rotate_toward(dir.angle(), to.angle(), 2.2 * dt))
			if state_t <= 0.0:
				arena.sfx.play("solved") if red else arena.sfx.play("upgrade")
				arena.shake = maxf(arena.shake, 2.0)
				if absf(dir.angle_to(to)) <= deg_to_rad(WIDE_S):
					strike(hero, position, REACH_S, damage(), dir * 210.0)
				_enter("rest", F.n("sentry_rest"))
		"rest", "open":
			if state_t <= 0.0:
				_enter("guard", 0.5)


func take_hit(amount: int, push: Vector2, freeze := 0.0) -> void:
	if covered():
		pair.struck()
		return
	if state != "open" and push.length() > 1.0 and absf(dir.angle_to(-push)) < deg_to_rad(FRONT):
		flash_t = 0.06
		arena.sfx.play("deny")
		arena.add_fx("spark", position + dir * 13.0 + Vector2(0, -10))
		if arena.show_damage:
			arena.add_fx("popup", position + Vector2(0, -40), {"text": "0"})
		arena.sentry_struck()
		return
	super.take_hit(amount, push * 0.3, freeze)


func _draw() -> void:
	var cloth := Color("c9483a") if red else Color("6f8fd0")
	if state == "sing":
		var k := 1.0 - state_t / F.n("sentry_warn")
		var fan := PackedVector2Array([Vector2.ZERO])
		for i in 13:
			fan.append(dir.rotated(deg_to_rad(lerpf(-WIDE_S, WIDE_S, i / 12.0))) * REACH_S)
		draw_colored_polygon(fan, Color(1, 0.45, 0.25, 0.1 + 0.25 * k))
		fan.append(Vector2.ZERO)
		draw_polyline(fan, Color(1, 0.4, 0.3, 0.85), 1.5)
	elif state == "rest" and F.n("sentry_rest") - state_t < 0.25:
		var k := (F.n("sentry_rest") - state_t) / 0.25
		for i in 3:
			draw_arc(Vector2(0, -6), REACH_S * k * (1.0 - i * 0.2), dir.angle() - deg_to_rad(WIDE_S), dir.angle() + deg_to_rad(WIDE_S), 18, Color(1, 0.95, 0.55, 1.0 - k * 0.7), 4.0)
	_shadow(12.0)
	var open := state == "open"
	var up := Vector2(sin(life_t * 40.0) * 0.8 if state == "sing" else 0.0, 0)
	if not open and dir.y < -0.2:
		_tall_shield(up + dir * Vector2(12, 7) + Vector2(0, -13))
	shape(PackedVector2Array([up + Vector2(-5, -27), up + Vector2(5, -27), up + Vector2(11, 0), up + Vector2(-11, 0)]), cloth)
	draw_line(up + Vector2(0, -24), up + Vector2(0, -1), paint(Color("fff3d0")), 3.0)
	draw_circle(up + Vector2(0, -31), 7.4, DARK)
	draw_circle(up + Vector2(0, -31), 6.0, paint(Color("f3d9b8")))
	draw_arc(up + Vector2(0, -32), 5.6, PI, TAU, 12, paint(cloth.darkened(0.25)), 4.0)
	var face := up + Vector2(dir.x * 2.0, -30)
	for s in [-2.2, 2.2]:
		draw_circle(face + Vector2(s, 0), 1.1, DARK)
	draw_circle(face + Vector2(0, 3.2), 2.2 if state == "sing" else 0.9, DARK)
	draw_set_transform(up + Vector2(0, -41), 0.0, Vector2(1, 0.4))
	draw_arc(Vector2.ZERO, 7.0, 0, TAU, 20, Color("ffe27a"), 2.5)
	draw_set_transform(Vector2.ZERO)
	if open:
		_tall_shield(up + dir.orthogonal() * 15.0 + Vector2(0, -7), 1.1)
		for i in 3:
			var a := life_t * 5.0 + i * TAU / 3.0
			draw_circle(up + Vector2(cos(a) * 12.0, -43.0 + sin(a) * 3.5), 2.2, Color("ffe27a"))
	elif dir.y >= -0.2:
		_tall_shield(up + dir * Vector2(12, 7) + Vector2(0, -13))
	_frost()


func _tall_shield(at: Vector2, turn := 0.0) -> void:
	draw_set_transform(at, turn, Vector2(lerpf(0.55, 1.0, absf(dir.y)) if turn == 0.0 else 1.0, 1))
	shape(PackedVector2Array([Vector2(-8, -13), Vector2(8, -13), Vector2(8, 8), Vector2(0, 14), Vector2(-8, 8)]), Color("e9b93c"))
	draw_colored_polygon(PackedVector2Array([Vector2(-5, -10), Vector2(5, -10), Vector2(5, 6), Vector2(0, 10), Vector2(-5, 6)]), paint(Color("fff3d0")))
	draw_circle(Vector2(0, -2), 3.4, paint(Color("e9b93c")))
	draw_set_transform(Vector2.ZERO)
