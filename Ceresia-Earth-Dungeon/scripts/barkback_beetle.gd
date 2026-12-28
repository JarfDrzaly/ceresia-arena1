extends "res://scripts/ice_foe.gd"
## Barkback Beetle: turns toward the hero, raises its head, then charges in a straight line.
## Its bark turns away blows from the front. A stump stuns it, and then everything hurts,
## as does Rose's Thorn, which comes from below. Its picture is a placeholder.

const HP := 8
const DAMAGE := 2
const WAKES := 10.0              # tiles
const FRONT := 65.0              # degrees to either side of where it looks
const LOCK := 0.3                # stops turning this long before it charges
const LONGEST := 2.5             # seconds of charging
const DAZE := 0.8                # after an outer wall
const NOSE := T.SLIME_RADIUS + 5.0
const REACH := T.SLIME_RADIUS + 8.0

var below := false               # the hit that is coming doesn't meet its bark


func _init() -> void:
	hp = HP
	state = "rest"
	state_t = 1.5


func _act(hero: Node2D, dt: float) -> void:
	var to: Vector2 = hero.position - position
	match state:
		"rest":
			_turn(to, 1.0, dt)
			_make_room(dt)
			if state_t <= 0.0 and hero.down_t <= 0.0 and hero.fall_t <= 0.0 and to.length() < WAKES * arena.level.tile:
				_enter("tell", F.n("beetle_warn"))
				arena.sfx.play("knock")
		"tell":
			if state_t > LOCK:
				_turn(to, 2.0, dt)
			if state_t <= 0.0:
				_enter("charge", LONGEST)
				arena.sfx.play("swing")
		"charge":
			_charge(hero, dt)
		"stun", "daze":
			if state_t <= 0.0:
				_enter("rest", F.n("beetle_rest"))


func _turn(to: Vector2, times: float, dt: float) -> void:
	dir = Vector2.from_angle(rotate_toward(dir.angle(), to.angle(), F.n("beetle_turn") * times * dt))


## Two of them never stand in the same spot.
func _make_room(dt: float) -> void:
	for s in arena.slimes:
		var away: Vector2 = position - s.position
		if s != self and away.length() < 26.0:
			_go((away.normalized() if away.length() > 0.01 else Vector2.UP) * 50.0 * dt)


func _charge(hero: Node2D, dt: float) -> void:
	if hero.z < T.DODGE_HEIGHT and hero.fall_t <= 0.0 and position.distance_to(hero.position) < REACH:
		hero.hurt(DAMAGE, dir * 230.0)
	var free := _slide(dir * F.n("beetle_speed") * dt)
	if free and state_t > 0.0:
		return
	var side := dir.orthogonal() * T.SLIME_RADIUS
	var pillar: bool = not free and [Vector2.ZERO, side, -side].any(func(off): return arena.level.is_pillar(position + dir * NOSE + off))
	_enter("stun" if pillar else "daze", F.n("beetle_stun") if pillar else DAZE)
	if free:
		return
	arena.sfx.play("slam" if pillar else "knock")
	arena.add_fx("puff", position + dir * NOSE, {"tint": Color(0.8, 0.68, 0.5)})
	arena.shake = maxf(arena.shake, 4.0 if pillar else 1.5)


func from_below() -> void:
	below = true


func open_to_hits() -> bool:
	return state in ["stun", "daze"] or frozen_t > 0.0


func take_hit(damage: int, push: Vector2, freeze := 0.0) -> void:
	var front := not below and not open_to_hits() and push.length() > 1.0 and absf(dir.angle_to(-push)) < deg_to_rad(FRONT)
	below = false
	if not front:
		super.take_hit(damage, push * 0.4, freeze)
		return
	flash_t = 0.06
	arena.sfx.play("deny")
	arena.add_fx("spark", position + dir * 12.0 + Vector2(0, -8))
	if arena.show_damage:
		arena.add_fx("popup", position + Vector2(0, -24), {"text": "0"})
	arena.bark_struck()


func _draw() -> void:
	_shadow(14.0)
	var tint := Color("8a5f38")
	var shake := 0.0
	var head := 0.0
	if frozen_t > 0.0:
		tint = Color("c9f2ff")
	elif flash_t > 0.0:
		tint = Color.WHITE
	elif state == "tell":
		shake = sin(life_t * 55.0) * 1.2
		head = 5.0
		tint = tint.lerp(Color("ff6b5e"), 0.35 + 0.35 * sin(life_t * 28.0))
		draw_dashed_line(dir * 18.0, dir * 90.0, Color(1, 0.35, 0.3, 0.85), 3.0, 7.0)
	var stunned := state == "stun" or state == "daze"
	var mid := Vector2(shake, -8.0 - (absf(sin(life_t * 22.0)) * 2.0 if state == "charge" else 0.0))
	var side := dir.orthogonal()
	# Legs, then the head behind the shell when it looks away from the camera.
	for i in 3:
		var kick := sin(life_t * (26.0 if state == "charge" else 5.0) + i * 2.0) * (3.0 if not stunned else 0.5)
		for s in [-1.0, 1.0]:
			var hip: Vector2 = Vector2(shake, -4) + dir * ((i - 1) * 7.0) + side * s * 8.0
			draw_line(hip, hip + side * s * 7.0 + dir * kick * s + Vector2(0, 4), DARK, 2.5)
	if dir.y < 0.0:
		_head(mid, head, tint)
	for part in [[1.5, DARK], [0.0, tint]]:
		draw_set_transform(mid, dir.angle(), Vector2(1.15, 0.95))
		draw_circle(Vector2(-2, 0), 12.0 + part[0], part[1])
	draw_line(Vector2(-13, 0), Vector2(9, 0), Color("4e3520"), 1.5)
	for x in [-8.0, -2.0, 4.0]:
		draw_line(Vector2(x, -8), Vector2(x + 2, -2), Color("4e3520"), 1.2)
		draw_line(Vector2(x, 8), Vector2(x + 2, 2), Color("4e3520"), 1.2)
	draw_circle(Vector2(-6, -5), 3.0, Color("6f9a4c"))
	draw_circle(Vector2(-3, 6), 2.2, Color("6f9a4c"))
	draw_set_transform(Vector2.ZERO)
	if dir.y >= 0.0:
		_head(mid, head, tint)
	if state == "stun":
		for i in 3:
			var a := life_t * 5.0 + i * TAU / 3.0
			draw_circle(Vector2(cos(a) * 13.0, -28.0 + sin(a) * 4.0), 3.0, DARK)
			draw_circle(Vector2(cos(a) * 13.0, -28.0 + sin(a) * 4.0), 2.0, Color("ffe27a"))
	_frost()


## A blunt bark plate with two eyes, lifted as a warning.
func _head(mid: Vector2, lift: float, tint: Color) -> void:
	var at := mid + dir * 14.0 + Vector2(0, -lift)
	var side := dir.orthogonal()
	draw_circle(at, 8.0, DARK)
	draw_circle(at, 6.5, tint.lightened(0.18))
	draw_line(at + side * 7.0 + dir * 4.0, at - side * 7.0 + dir * 4.0, Color("d9c08a"), 3.5)
	if dir.y > -0.5:
		for s in [-1.0, 1.0]:
			draw_circle(at + side * s * 3.2 + Vector2(0, -2), 1.7, Color("fff6d8") if state != "stun" else DARK)
