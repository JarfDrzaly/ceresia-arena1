extends "res://scripts/light_foe.gd"
## Avain Skirmisher: a bird soldier with a spear. It circles overhead, out of reach, then
## marks a lane and dives along it. For a while after landing it can be struck.

const HP := 8
const DAMAGE := 2
const HIGH_UP := 40.0
const LANE := 11.0
const LOCK := 0.22

var high := HIGH_UP
var goal := Vector2.ZERO
var from := Vector2.ZERO
var bit := false
var spin := 1.0


func _init() -> void:
	super()
	hp = HP
	full = HP
	state = "soar"
	state_t = 1.4


func busy() -> bool:
	return state in ["mark", "dive"]


func out_of_reach() -> bool:
	return high > 20.0


func rammed(way: Vector2) -> bool:
	if not out_of_reach():
		super.rammed(way)
	return false


func _act(hero: Node2D, dt: float) -> void:
	match state:
		"soar":
			high = move_toward(high, HIGH_UP, 90.0 * dt)
			var mid: Vector2 = hero.position if position.distance_to(hero.position) < 9.0 * arena.level.tile else home
			var spot := mid + Vector2.from_angle(life_t * 1.3 * spin) * Vector2(92, 62)
			dir = position.direction_to(spot)
			position = arena.keep_foe(position.move_toward(spot, F.n("avain_soar") * dt), ground)
			if state_t <= 0.0 and high >= HIGH_UP and able(hero) and position.distance_to(hero.position) < 6.0 * arena.level.tile and arena.may_attack(self):
				_enter("mark", F.n("avain_warn"))
				_aim_at(hero)
				arena.sfx.play("caw")
		"mark":
			if state_t > LOCK:
				_aim_at(hero)
			if state_t <= 0.0:
				bit = false
				from = position
				_enter("dive", from.distance_to(goal) / F.n("avain_dive"))
				arena.sfx.play("gust")
		"dive":
			var k := 1.0 - clampf(state_t / maxf(0.01, from.distance_to(goal) / F.n("avain_dive")), 0.0, 1.0)
			position = from.lerp(goal, k)
			high = maxf(0.0, HIGH_UP * (1.0 - k * 2.4))
			if high < 14.0 and not bit and strike(hero, position, 18.0, DAMAGE, dir * 180.0):
				bit = true
			if state_t <= 0.0:
				high = 0.0
				_enter("land", F.n("avain_land"))
				arena.sfx.play("knock")
		"land":
			if state_t <= 0.0:
				spin = -spin
				_enter("soar", F.n("avain_wait"))


## Through where they stand and a little past, but down onto floor.
func _aim_at(hero: Node2D) -> void:
	dir = position.direction_to(hero.position) if position.distance_to(hero.position) > 2.0 else Vector2.DOWN
	goal = hero.position
	for past in [44.0, 30.0, 16.0]:
		var spot: Vector2 = hero.position + dir * past
		if arena.level.at(spot) == ".":
			goal = spot
			break


func take_hit(amount: int, push: Vector2, freeze := 0.0) -> void:
	if out_of_reach():
		return
	super.take_hit(amount, push * 0.4, freeze)


func _draw() -> void:
	if state in ["mark", "dive"]:
		var k := 1.0 - state_t / F.n("avain_warn") if state == "mark" else 1.0
		lane(Vector2.ZERO, goal - position, LANE, k)
	_shadow(lerpf(12.0, 7.0, high / HIGH_UP))
	var up := Vector2(0, -high - 14.0)
	var way := signf(dir.x + 0.01)
	var coat := Color("4b86c9")
	var beat := sin(life_t * (6.0 if state == "land" else 13.0))
	var wing := 0.25 if state == "land" else 1.0
	for s in [-1.0, 1.0]:
		shape(PackedVector2Array([up + Vector2(5 * s, -3), up + Vector2(24 * s * wing + 7 * s, -11 - beat * 8.0 * wing), up + Vector2(20 * s * wing + 6 * s, 2 - beat * 3.0), up + Vector2(6 * s, 6)]), Color("f4efe2"))
	# The spear points where it goes.
	var tip := up + dir * 23.0
	draw_line(up - dir * 14.0, tip, DARK, 5.0)
	draw_line(up - dir * 14.0, tip, paint(Color("a9743f")), 2.6)
	draw_circle(tip, 4.0, DARK)
	draw_circle(tip, 2.6, paint(Color("e6eef5")))
	shape(PackedVector2Array([up + Vector2(-6, -7), up + Vector2(6, -7), up + Vector2(5, 8), up + Vector2(0, 14), up + Vector2(-5, 8)]), coat)
	draw_circle(up + Vector2(0, -12), 7.0, DARK)
	draw_circle(up + Vector2(0, -12), 5.6, paint(Color("f4efe2")))
	shape(PackedVector2Array([up + Vector2(4 * way, -14), up + Vector2(12 * way, -10.5), up + Vector2(4 * way, -8.5)]), Color("f0a63c"), 1.0)
	draw_circle(up + Vector2(2.2 * way, -13), 1.4, DARK)
	draw_line(up + Vector2(-3 * way, -18), up + Vector2(-9 * way, -22), paint(Color("e9b93c")), 3.0)
	if state == "land":
		for i in 3:
			var a := life_t * 5.0 + i * TAU / 3.0
			draw_circle(up + Vector2(cos(a) * 11.0, -24.0 + sin(a) * 3.0), 2.0, Color("ffe27a"))
	_frost()
