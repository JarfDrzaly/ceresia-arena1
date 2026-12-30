extends "res://scripts/nature_foe.gd"
## The Stone Colossus of the Star Shrine, about three tiles wide. It walks after them, lunges
## and slams its fist down where they stood. Then the fist is stuck for a moment, and the crack in it can be
## hit. From a raised stone, the star on its forehead takes double. When someone gets close it
## stomps instead, and a ring runs over the floor. From half health on it slams twice.

const Fist = preload("res://scripts/colossus_fist.gd")
const BODY := 27.0
const FIST := 31.0               # how wide the slam hits
const ARM := 100.0               # how far it reaches
const RING_FAR := 250.0
const RING_HALF := 9.0
const LUNGE := 0.2              # the end of the warning, when it throws itself forward
const KNUCKLES := Vector2(-18, 3) # where the fist lies beside it, turned around for the other side
const FOREHEAD := 74.0           # how close to its middle a raised stone has to be

var fist_at := Vector2.ZERO
var fist: Node2D = null
var brow: Node2D = null          # the star on its forehead, while the fist is stuck
var from := Vector2.ZERO         # where it lunged from
var backs := 0.0                 # how long it still walks back
var side_x := 1.0
var walk_dir := Vector2.DOWN      # visual direction, independent of attack side
var slams := 0                   # still to come in this attack
var turns := 0
var rings := []                  # each [how wide, whether it has hit]


func _ready() -> void:
	full = int(F.n("col_hp"))
	hp = full
	width = 22.0
	no_hook = true
	_enter("walk", 2.0)


func busy() -> bool:
	return false


func open() -> bool:
	return state == "stuck"


func late() -> bool:
	return hp * 2 <= full


func tick(dt: float) -> void:
	frozen_t = 0.0
	super.tick(dt)
	if ai_off:
		return
	var hero: Node2D = arena.lead()
	for r in rings.duplicate():
		r[0] += F.n("col_ring") * dt
		if not r[1] and absf(hero.position.distance_to(position) - r[0]) < RING_HALF and strike(hero, hero.position, 1.0, int(F.n("col_damage")), position.direction_to(hero.position) * 150.0):
			r[1] = true
		if r[0] > RING_FAR:
			rings.erase(r)


func _act(hero: Node2D, dt: float) -> void:
	var to: Vector2 = hero.position - position
	match state:
		"walk":
			if not able(hero):
				return
			if backs > 0.0:
				# Back towards the middle first, so that nobody stays pinned to a wall.
				backs -= dt
				var mid: Vector2 = arena.level.screen_box(arena.screen).get_center()
				if position.distance_to(mid) > 20.0:
					_walk_with_facing(mid, F.n("col_walk") * 1.6, dt)
			elif to.length() > 46.0:
				_walk_with_facing(hero.position, F.n("col_walk"), dt)
			if state_t > 0.0 or to.length() > ARM * 1.7:
				return
			turns += 1
			if to.length() < 62.0 and turns % 2 == 0 or turns % 4 == 0:
				_enter("lift", 0.9)
				arena.sfx.play("ready")
			else:
				slams = 2 if late() else 1
				_raise(F.n("col_warn"))
		"raise":
			if state_t > 0.5:
				_aim(hero)
				from = position
			elif state_t < LUNGE:
				var goal := fist_at - Vector2(KNUCKLES.x * side_x, KNUCKLES.y)
				position = arena.keep_big(from.lerp(goal, 1.0 - maxf(0.0, state_t) / LUNGE), "~" + arena.level.TALL, width)
			if state_t <= 0.0:
				_slam(hero)
		"down":
			# The first of two doesn't stick, and it draws back.
			position = arena.keep_big(position.move_toward(from, 260.0 * dt), "~" + arena.level.TALL, width)
			if state_t <= 0.0:
				_raise(F.n("col_warn") * 0.7)
		"stuck":
			if state_t <= 0.0:
				_drop_fist()
				backs = 1.0
				_enter("walk", F.n("col_calm"))
		"lift":
			if state_t <= 0.0:
				rings.append([BODY, false])
				_enter("stomp", 0.5)
				arena.sfx.play("slam")
				arena.shake = maxf(arena.shake, 6.0)
		"stomp":
			if state_t <= 0.0:
				_enter("walk", F.n("col_calm"))


## Keep the walking picture facing actual travel, including the retreat to the middle.
func _walk_with_facing(goal: Vector2, speed: float, dt: float) -> void:
	var before := position
	walk_to(goal, speed, dt)
	var moved := position - before
	if moved.length_squared() > 0.0001:
		walk_dir = moved.normalized()


func _aim(hero: Node2D) -> void:
	var to: Vector2 = hero.position - position
	fist_at = position + to.limit_length(ARM)
	side_x = 1.0 if to.x <= 0.0 else -1.0


func _raise(time: float) -> void:
	_enter("raise", time)
	from = position
	_aim(arena.lead())
	arena.sfx.play("ready")


## Its fist comes down on raised stones too.
func _slam(hero: Node2D) -> void:
	slams -= 1
	arena.sfx.play("slam")
	arena.shake = maxf(arena.shake, 7.0)
	arena.add_fx("slam", fist_at, {"size": FIST})
	if able(hero) and hero.safe_t <= 0.0 and hero.z < T.DODGE_HEIGHT and hero.position.distance_to(fist_at) < FIST:
		hero.hurt(int(F.n("col_damage")), fist_at.direction_to(hero.position) * 230.0)
	if slams > 0:
		_enter("down", 0.45)
		return
	_enter("stuck", F.n("col_stuck"))
	arena.leave("dust-ring", fist_at, 0, 3, {"speed": 10.0, "size": 1.6})
	fist = Fist.new()
	fist.boss = self
	arena._put_foe(fist, knuckles())
	brow = Fist.new()
	brow.boss = self
	brow.brow = true
	arena._put_foe(brow, position)


func _drop_fist() -> void:
	for f in [fist, brow]:
		if f:
			arena.slimes.erase(f)
			f.queue_free()
	fist = null
	brow = null


## Where the fist really lies.
func knuckles() -> Vector2:
	return position + Vector2(KNUCKLES.x * side_x, KNUCKLES.y)


func fall_apart() -> void:
	arena.leave("stone-colossus", position, 21, 24, {"stays": 2.5, "speed": 3.5, "side": side_x})


func star_near(p: Vector2) -> bool:
	return p.distance_to(position) < FOREHEAD


## The body turns everything away. Only the star on its forehead doesn't, from up on a stone.
func take_hit(amount: int, push: Vector2, _freeze := 0.0) -> void:
	var hero: Node2D = arena.lead()
	if open() and (arena.hit_by != "" or arena.high or fist and fist.position.distance_to(hero.position) < 64.0):
		return   # the blow is on the fist or on the star
	turn_away(push)
	arena.colossus_guarded(open())


func struck(amount: int, push: Vector2, at_spot: Vector2) -> void:
	if hp <= 0:
		return
	super.take_hit(amount, Vector2.ZERO)
	arena.add_fx("spark", at_spot)
	if hp <= 0:
		_drop_fist()


func _draw() -> void:
	if state == "raise":
		ring(fist_at - position, FIST, 1.0 - state_t / F.n("col_warn"))
	elif state == "lift":
		draw_arc(Vector2.ZERO, BODY + 50.0 * (1.0 - state_t / 0.9), 0, TAU, 44, Color(1, 0.4, 0.35, 0.8), 2.5)
	for r in rings:
		for i in 3:
			draw_arc(Vector2.ZERO, r[0] - i * 4.0, 0, TAU, 64, Color(1, 0.93, 0.76, 0.95 - i * 0.3), 4.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.42))
	draw_circle(Vector2(0, -12), 37.0, Color(0, 0, 0, 0.32))
	draw_set_transform(Vector2.ZERO)
	var frame := 1
	match state:
		"walk": frame = 3 + int(life_t * 5.0) % 4 if position.distance_to(arena.lead().position) > 46.0 else 1 + int(life_t * 2.0) % 2
		"raise": frame = 10 if state_t < LUNGE else 7 + mini(2, int((1.0 - state_t / F.n("col_warn")) * 5.0))
		"down": frame = 11
		"stuck": frame = 11 if state_t > 0.75 else 12 + mini(3, int((0.75 - state_t) / 0.19))
		"lift": frame = 16 + int(state_t < 0.6)
		"stomp": frame = 18 + int(state_t < 0.3)
	if (fist and fist.flash_t > 0.0 or flash_t > 0.0) and frame < 7:
		frame = 20
	if state == "walk" and frame >= 3 and frame <= 6:
		var way := facing_of(walk_dir)
		if way[0] == "s":
			sprite("stone-colossus", Vector2.ZERO, frame, 1.0)
		else:
			sprite("stone-colossus-%s-walk" % way[0], Vector2.ZERO, frame - 3, way[1])
	else:
		# Keep all combat art and attack-side overlays aligned with the original hit geometry.
		sprite("stone-colossus", Vector2.ZERO, frame, side_x, _warned() if state == "raise" and state_t > LUNGE else Color.WHITE)
	if open():
		# The two places to hit.
		var pulse := 0.5 + 0.5 * sin(life_t * 9.0)
		for i in 3:
			draw_circle(knuckles() - position + Vector2(0, -8), 16.0 - i * 4.0 + pulse * 2.0, Color(1, 0.75, 0.3, 0.16))
		var star := Vector2(2.0 * side_x, -51)
		draw_circle(star, 8.0 + pulse * 2.0, Color(1, 0.9, 0.5, 0.35))
		arena.level._star(self, star, 5.0 + pulse, Color("fff0b0"))
