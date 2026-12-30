extends "res://scripts/windom_foe.gd"
## Coil Knight: slow and armored. Its plates turn every blow, but the coil on its back is
## bare. It raises an arm, slams the floor in front of it, and rests. A shock coil going off
## beside it opens its plates for a while. The cobalt one closes its plates after each hit.

const FRONT := 85.0              # degrees to either side that the plates cover
const SLAM := 30.0
const AHEAD := 24.0
const SHUT := 1.3                # the cobalt one's plates stay closed this long

var look_dir := Vector2.DOWN
var walking_now := false
var shut_t := 0.0
var open_t := 0.0                # shocked by a coil


func _ready() -> void:
	full = 12
	hp = full
	_enter("walk", 0.8)


func busy() -> bool:
	return state in ["raise", "slam"]


func tick(dt: float) -> void:
	shut_t = maxf(0.0, shut_t - dt)
	open_t = maxf(0.0, open_t - dt)
	super.tick(dt)


func _act(hero: Node2D, dt: float) -> void:
	var to: Vector2 = hero.position - position
	walking_now = false
	match state:
		"walk":
			if not able(hero) or to.length() > SIGHT * 1.4 * arena.level.tile:
				return
			look_dir = Vector2.from_angle(rotate_toward(look_dir.angle(), to.angle(), F.n("knight_turn") * dt))
			if to.length() > 30.0 and shut_t <= 0.0:
				var before := position
				walk_to(hero.position, F.n("knight_walk"), dt)
				walking_now = position.distance_squared_to(before) > 0.0001
			make_room(dt)
			if state_t <= 0.0 and to.length() < 50.0 and absf(look_dir.angle_to(to)) < 0.6 and arena.may_attack(self):
				_enter("raise", F.n("knight_warn"))
				arena.sfx.play("ready")
		"raise":
			if state_t <= 0.0:
				_enter("slam", 0.3)
				arena.sfx.play("slam")
				arena.shake = maxf(arena.shake, 3.0)
				arena.add_fx("slam", position + look_dir * AHEAD, {"size": SLAM * 0.75})
				strike(hero, position + look_dir * AHEAD, SLAM, 4 if red else 3, to.normalized() * 210.0)
		"slam":
			if state_t <= 0.0:
				_enter("rest", F.n("knight_rest"))
		"rest", "jolt":
			if state_t <= 0.0:
				_enter("walk", 0.5)


func shocked() -> void:
	open_t = F.n("knight_open")
	shut_t = 0.0
	_enter("jolt", F.n("knight_open"))


## Whether a blow that goes this way hits the plates.
func guarded(push: Vector2) -> bool:
	if open_t > 0.0 or frozen_t > 0.0 or push.length() < 1.0:
		return false
	return shut_t > 0.0 or absf(look_dir.angle_to(-push)) < deg_to_rad(FRONT)


func take_hit(amount: int, push: Vector2, freeze := 0.0) -> void:
	if guarded(push):
		flash_t = 0.05
		if freeze > 0.0:
			frozen_t = maxf(frozen_t, freeze)   # the cold gets through where a blow doesn't
		arena.sfx.play("deny")
		arena.add_fx("spark", position - push.normalized() * 12.0 + Vector2(0, -20))
		if arena.show_damage:
			arena.add_fx("popup", position + Vector2(0, -52), {"text": "0"})
		arena.coil_guarded()
		return
	super.take_hit(amount, push * 0.3, freeze)
	if red and hp > 0 and open_t <= 0.0 and frozen_t <= 0.0:
		shut_t = SHUT


func fallen_look() -> Array:
	return [_sheet(), [20, 21, 22], _side(), Vector2.ZERO, 0.0]


func _sheet() -> String:
	return "cobalt-coil-knight" if red else "coil-knight"


func _side() -> float:
	return -1.0 if look_dir.x < 0.0 else 1.0


func _draw() -> void:
	if state == "raise":
		ring(look_dir * AHEAD, SLAM, 1.0 - state_t / F.n("knight_warn"))
	_shadow(15.0)
	var s := _side()
	var steep := absf(look_dir.y) > absf(look_dir.x) * 1.2
	if red and shut_t > 0.0 and not steep:
		show_art("cobalt-coil-knight-close", 2 if shut_t > 0.15 else 1, Vector2.ZERO, s)
	elif steep and state in ["walk", "rest"]:
		var north := look_dir.y < 0.0
		var tint := Color(0.75, 0.8, 1) if shut_t > 0.0 else Color.WHITE
		if state == "walk" and walking_now and frozen_t <= 0.0 and not ai_off:
			var f := (4 if north else 0) + int(life_t * 5.0) % 4
			show_art(_sheet() + "-move-sn", f, Vector2.ZERO, 1.0, tint)
		else:
			show_art(_sheet() + "-facings", 2 if north else 0, Vector2.ZERO, 1.0, tint)
	else:
		var f := int(life_t * 5.0) % 4
		match state:
			"raise": f = 4 + int(state_t < F.n("knight_warn") * 0.6)
			"slam": f = 8 + clampi(int((0.3 - state_t) / 0.1), 0, 2)
			"rest": f = 12 + int(life_t * 2.5) % 2
			"jolt": f = 16 + int(life_t * 8.0) % 2
		show_art(_sheet(), f, Vector2.ZERO, s, _warned() if state == "raise" else Color.WHITE)
	if state == "jolt":
		for i in 3:
			var a := life_t * 9.0 + i * TAU / 3.0
			draw_line(Vector2(0, -26), Vector2(0, -26) + Vector2.from_angle(a) * 20.0, Color(0.85, 0.7, 1, 0.8), 1.5)
