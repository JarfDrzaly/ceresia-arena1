extends "res://scripts/nature_foe.gd"
## Stone Golem: big and slow, with a shell of rock. A sword and arrows bounce off it. Angela's
## hammer cracks the shell for good, and then everything hurts. Only the slam cracks the cobalt one.
## It lifts both fists, slams the floor in front of it, and needs a while to get up again.

const AHEAD := 34.0
const REACH := 33.0

var look_dir := Vector2.DOWN
var cracked := false
var reel := 0.0                  # it staggers as its shell cracks. Only a picture.


func _ready() -> void:
	full = 12
	hp = full
	width = 15.0
	_enter("walk", 1.0)


func busy() -> bool:
	return state in ["raise", "slam"]


func _act(hero: Node2D, dt: float) -> void:
	var to: Vector2 = hero.position - position
	match state:
		"walk":
			if not able(hero) or to.length() > 10.0 * arena.level.tile or arena.high != high:
				return
			look_dir = Vector2.from_angle(rotate_toward(look_dir.angle(), to.angle(), 2.6 * dt))
			if to.length() > 38.0:
				walk_to(hero.position, F.n("golem_walk"), dt)
			make_room(dt)
			if state_t <= 0.0 and to.length() < 62.0 and absf(look_dir.angle_to(to)) < 0.7 and arena.may_attack(self):
				_enter("raise", F.n("golem_warn"))
				arena.sfx.play("ready")
		"raise":
			if state_t <= 0.0:
				_enter("slam", 0.25)
				arena.sfx.play("slam")
				arena.shake = maxf(arena.shake, 5.0)
				arena.add_fx("slam", position + look_dir * AHEAD, {"size": REACH * 0.8})
				strike(hero, position + look_dir * AHEAD, REACH, 4, to.normalized() * 230.0)
		"slam":
			if state_t <= 0.0:
				_enter("rest", F.n("golem_rest"))
		"rest":
			if state_t <= 0.0:
				_enter("walk", 0.6)


func take_hit(amount: int, push: Vector2, freeze := 0.0) -> void:
	if not cracked:
		var by := blow()
		if not (by in ["slam", "volcano"] or by == "hammer" and not red):
			turn_away(push)
			arena.golem_guarded(red, by)
			return
		cracked = true
		reel = 0.6
		arena.sfx.play("crack")
		arena.shake = maxf(arena.shake, 4.0)
		for i in 6:
			arena.add_fx("puff", position + Vector2.from_angle(i * TAU / 6.0) * 16.0 + Vector2(0, -18), {"tint": Color(0.85, 0.7, 0.55)})
		arena.tool_display.report("The shell cracks! Now every blow hurts it.")
	super.take_hit(amount, push * 0.2, freeze)


func tick(dt: float) -> void:
	reel = maxf(0.0, reel - dt)
	super.tick(dt)


func fall_apart() -> void:
	arena.leave("stone-golem-%s%s" % [facing_of(look_dir)[0], "-cobalt" if red else ""], position, 14, 16, {"stays": 1.6, "speed": 6.0, "side": facing_of(look_dir)[1]})


func _draw() -> void:
	var way := facing_of(look_dir)
	if state == "raise":
		ring(look_dir * AHEAD, REACH, 1.0 - state_t / F.n("golem_warn"))
	_shadow(21.0)
	var frame := 9
	match state:
		"walk": frame = int(life_t * 6.0) % 4 if ai_off or arena.high == high else 9
		"raise": frame = 4 if state_t > F.n("golem_warn") * 0.6 else 5
		"slam": frame = 6 + mini(2, int((0.25 - state_t) / 0.08))
		"rest": frame = 8 if state_t > F.n("golem_rest") * 0.4 else 9 + int(life_t * 3.0) % 2
	if reel > 0.0 and state in ["walk", "rest"]:
		frame = 11 + mini(2, int((0.6 - reel) / 0.2))
	sprite("stone-golem-%s%s" % [way[0], "-cobalt" if red else ""], Vector2.ZERO, frame, way[1], _warned() if state == "raise" else Color.WHITE)
	if cracked and frame < 11:
		var glow := Color("ffb347")
		var mid := Vector2(0, -34 + (9 if frame in [7, 8] else 0))
		draw_polyline(PackedVector2Array([mid + Vector2(-8, -7), mid + Vector2(-1, -2), mid + Vector2(-4, 4), mid + Vector2(5, 11)]), INK, 3.5)
		draw_polyline(PackedVector2Array([mid + Vector2(-8, -7), mid + Vector2(-1, -2), mid + Vector2(-4, 4), mid + Vector2(5, 11)]), glow, 1.5)
