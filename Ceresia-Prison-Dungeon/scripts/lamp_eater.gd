extends "res://scripts/dark_foe.gd"
## The Lamp Eater of the Unlit Nave, a giant moth. It flies out of reach and goes for the light
## that is closest to it. A red strip shows its dive. If it dives at a mothlamp, it clamps on
## and feeds, and only then can it be struck. The lamp it ate stays dead for a while.
##
## From half health on the floor between the five islands is gone, and it is cat and mouse: it
## races from corner to corner, very fast in the dark and slow in the light. The lamp it picks
## flickers, then it lands and feeds. With no lamp left it comes for the lantern, which flickers too.
##
## first half: calm, dust or tell, dive, feed, climb. Then roar once. Second half: race, land
## (feed), climb, or hunt, rush, climb.

const DIVE := 430.0
const DAMAGE := 3
const HIT := 21.0
const LOCK := 0.4                # the strip stands still this long before the dive
const HIGH := 64.0
const DUST_REACH := 25.0
const DUST_DAMAGE := 2

var high := HIGH
var lamp: RefCounted = null      # the one it wants, or is feeding on
var last_lamp: RefCounted = null
var goal := Vector2.ZERO
var from := Vector2.ZERO
var way := Vector2.RIGHT
var bit := false
var dusted := false              # dust came last
var dust := []                   # the middles of its marked circles
var dust_t := 0.0
var puffs := []                  # [where, time] of dust that came down
var ring_a := 0.0
var late := false
var seen_k := 0.0                # how clearly it shows
var said := false


func _init() -> void:
	ground = ""


func _ready() -> void:
	full = int(F.n("eater_hp"))
	hp = full
	no_hook = true
	z_index = 3
	_enter("calm", 2.2)


func busy() -> bool:
	return false


func open() -> bool:
	return state == "feed"


func tick(dt: float) -> void:
	flash_t = maxf(0.0, flash_t - dt)
	life_t += dt
	knock = Vector2.ZERO
	frozen_t = 0.0
	queue_redraw()
	for p in puffs.duplicate():
		p[1] += dt
		if p[1] > 0.45:
			puffs.erase(p)
	seen_k = move_toward(seen_k, 1.0 if open() or in_light() or state in ["tell", "dive", "hunt", "rush", "roar"] else 0.0, dt * 5.0)
	if ai_off:
		return
	state_t -= dt
	_act(arena.lead(), dt)
	_dust_falls(arena.lead(), dt)
	z_index = 0 if open() else 3


func _act(hero: Node2D, dt: float) -> void:
	var l: Node2D = arena.level
	match state:
		"calm":
			_circle(dt)
			if state_t <= 0.0 and able(hero):
				_choose(hero)
		"dust":
			_circle(dt)
			if state_t <= 0.0:
				_enter("calm", F.n("eater_calm"))
		"tell":
			high = move_toward(high, 26.0, 40.0 * dt)
			if state_t > LOCK:
				_aim_closest()
			if state_t <= 0.0:
				_fly("dive")
		"dive", "rush":
			high = move_toward(high, 4.0, 160.0 * dt)
			position = position.move_toward(goal, DIVE * dt)
			if not bit and hero.z < T.DODGE_HEIGHT and bite(hero, position, HIT, DAMAGE, way * 170.0):
				bit = true
			if position.distance_to(goal) < 2.0:
				if state == "dive" and lamp != null and lamp.dead <= 0.0:
					_clamp_on(F.n("eater_feed"))
				else:
					_climb()
		"feed":
			lamp.left = maxf(lamp.left, 0.6)
			if state_t <= 0.0:
				_let_go()
		"climb":
			high = move_toward(high, HIGH, 110.0 * dt)
			if state_t <= 0.0:
				if late:
					_race()
				else:
					_enter("calm", F.n("eater_calm"))
		"roar":
			high = move_toward(high, HIGH, 60.0 * dt)
			position = position.move_toward(l.nave_middle(), 120.0 * dt)
			l.nave_cracks = maxf(0.0, state_t)
			if state_t <= 0.0:
				l.nave_cracks = 0.0
				late = true
				arena.nave_falls()
				_race()
		"race":
			_race_on(hero, dt)
		"hunt":
			high = move_toward(high, 24.0, 40.0 * dt)
			l.lantern_shakes = true
			if state_t > LOCK:
				var at: Vector2 = arena.tool_display.light_from()
				if at != Vector2.INF:
					goal = at
				_aim(goal, 130.0)
			if state_t <= 0.0:
				_fly("rush")


## Around the nave, out of reach.
func _circle(dt: float) -> void:
	high = move_toward(high, HIGH, 80.0 * dt)
	ring_a += dt * 0.9
	var to: Vector2 = arena.level.nave_middle() + Vector2(cos(ring_a) * 210.0, sin(ring_a) * 120.0)
	var step := position.move_toward(to, 190.0 * dt)
	side = signf(to.x - position.x) if absf(to.x - position.x) > 2.0 else side
	position = step


## Every light it can see: [where, its lamp or null].
func _lights() -> Array:
	var out := []
	var at: Vector2 = arena.tool_display.light_from()
	if at != Vector2.INF:
		out.append([at, null])
	for one in arena.level.lamps_in(arena.level.NAVE):
		if one.lit():
			out.append([one.spot, one])
	return out


func _closest() -> Array:
	var best := []
	for one in _lights():
		if best.is_empty() or one[0].distance_to(position) < best[0].distance_to(position):
			best = one
	return best


func _choose(hero: Node2D) -> void:
	var it := _closest()
	if it.is_empty() or it[1] == null and not dusted:
		dusted = true
		_throw_dust(hero)
		return
	dusted = false
	_enter("tell", F.n("eater_warn"))
	_aim_closest()
	arena.sfx.play("ready")


## The strip goes past someone with a lantern, and ends at a lamp.
func _aim_closest() -> void:
	var it := _closest()
	if it.is_empty():
		return   # the light went out, but it saw where it was
	lamp = it[1]
	_aim(it[0], 0.0 if lamp else 60.0)


func _aim(at: Vector2, past: float) -> void:
	from = position
	way = position.direction_to(at) if at.distance_to(position) > 2.0 else way
	goal = at + way * past
	var box: Rect2 = arena.level.screen_box(arena.screen).grow(-20.0)
	goal = goal.clamp(box.position, box.end)
	side = signf(way.x) if absf(way.x) > 0.05 else side


func _fly(how: String) -> void:
	bit = false
	from = position
	arena.level.lantern_shakes = false
	_enter(how, 3.0)
	arena.sfx.play("gust")


func _clamp_on(seconds: float) -> void:
	position = lamp.spot
	high = 4.0
	lamp.flicker = 0.0
	last_lamp = lamp
	_enter("feed", seconds)
	arena.sfx.play("slam")
	arena.shake = maxf(arena.shake, 3.0)
	if not said:
		said = true
		arena.tool_display.report("It clamps onto the lamp to feed. Strike its glowing belly!")


func _let_go() -> void:
	lamp.left = 0.0
	lamp.dead = F.n("eater_dead_late" if late else "eater_dead")
	lamp = null
	arena.sfx.play("gust")
	arena.eater_fed()
	if not late and hp * 2 <= full:
		roar()
	else:
		_climb()


func _climb() -> void:
	lamp = null
	_enter("climb", 0.6 if late else 0.8)


func roar() -> void:
	dust.clear()
	_enter("roar", 2.4)
	arena.sfx.play("gust")
	arena.sfx.play("crack")
	arena.shake = 5.0
	arena.tool_display.report("The floor is breaking! Stay in a corner or in the middle.")


# --- Dust ---

## On the hero and on two spots around them. The other side always stays free.
func _throw_dust(hero: Node2D) -> void:
	_enter("dust", F.n("eater_dust") + 0.35)
	dust_t = F.n("eater_dust")
	var turn := randf() * TAU
	dust = [hero.position, hero.position + Vector2.from_angle(turn) * 54.0, hero.position + Vector2.from_angle(turn + 1.3) * 60.0]
	arena.sfx.play("ready")


func _dust_falls(hero: Node2D, dt: float) -> void:
	if dust.is_empty():
		return
	dust_t -= dt
	if dust_t > 0.0:
		return
	for at in dust:
		puffs.append([at, 0.0])
		if hero.fall_t <= 0.0 and hero.down_t <= 0.0 and hero.safe_t <= 0.0 and hero.position.distance_to(at) <= DUST_REACH:
			hero.hurt(DUST_DAMAGE, Vector2.ZERO)
	arena.sfx.play("splat")
	dust.clear()


# --- The second half ---

## Picks what it goes for next: a burning light first, then any lamp it can still eat.
func _race() -> void:
	arena.level.lantern_shakes = false
	var alive: Array = arena.level.lamps_in(arena.level.NAVE).filter(func(one): return one.dead <= 0.0)
	var it := _closest()
	if not it.is_empty() and it[1] != null:
		lamp = it[1]
	elif not alive.is_empty():
		var other := alive.filter(func(one): return one != last_lamp)
		lamp = (other if not other.is_empty() else alive).pick_random()
	else:
		lamp = null
	_enter("race", F.n("eater_warn"))
	if lamp:
		lamp.flicker = F.n("eater_warn")
		arena.sfx.play("ready")


func _race_on(hero: Node2D, dt: float) -> void:
	high = move_toward(high, 40.0, 80.0 * dt)
	if lamp == null:
		# Nothing left to eat but the lantern.
		_circle(dt)
		if state_t > 0.0 or not able(hero):
			return
		var at: Vector2 = arena.tool_display.light_from()
		if arena.level.lamps_in(arena.level.NAVE).any(func(one): return one.dead <= 0.0):
			_race()
		elif at != Vector2.INF:
			goal = at
			_enter("hunt", F.n("eater_warn"))
			_aim(at, 130.0)
			arena.sfx.play("ready")
			arena.tool_display.report("Every lamp is out. It comes for your lantern! Jump!")
		else:
			state_t = 0.3
		return
	var slow: float = 0.3 if arena.tool_display.light_from() != Vector2.INF and arena.tool_display.light_from().distance_to(position) < F.n("lantern_reach") * arena.level.tile else 1.0
	way = position.direction_to(lamp.spot)
	side = signf(way.x) if absf(way.x) > 0.1 else side
	position = position.move_toward(lamp.spot, F.n("eater_fast") * slow * dt)
	lamp.flicker = maxf(0.05, state_t)
	if state_t <= 0.0 and position.distance_to(lamp.spot) < 3.0 and able(hero):
		lamp.left = maxf(lamp.left, 0.6)
		bite(hero, lamp.spot, HIT, DAMAGE, Vector2.ZERO)
		_clamp_on(F.n("eater_feed_late"))


func take_hit(amount: int, _push: Vector2, _freeze := 0.0) -> void:
	if not open():
		return
	super.take_hit(amount, Vector2.ZERO)


# --- Pictures ---

func _draw() -> void:
	for at in dust:
		ring(at - position, DUST_REACH, 1.0 - clampf(dust_t / F.n("eater_dust"), 0.0, 1.0), Color(0.8, 0.5, 1))
	if state in ["tell", "hunt"]:
		lane(Vector2.ZERO, goal - position, HIT - 3.0, 1.0 - clampf(state_t / F.n("eater_warn"), 0.0, 1.0))
	elif state == "race" and lamp:
		ring(lamp.spot - position, HIT, 1.0 - clampf(state_t / F.n("eater_warn"), 0.0, 1.0))
	for p in puffs:
		Pictures.draw(self, "wing-dust", p[0] - position, part(p[1] / 0.45, 4), Color(1.5, 1.3, 1.8))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, 30.0 - high * 0.12, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO)
	if state == "race" and lamp and seen_k < 0.5:
		# In the dark only its eyes and the streak behind them. They turn around their own middle.
		var f := 2 if position.distance_to(lamp.spot) > 30.0 else 0
		show_art("lamp-eater-dark-race", f, Vector2(0, -high - 22.0), 1.0, Color(1.5, 1.4, 1.6), way.angle(), Vector2(1, -1 if way.x < 0.0 else 1))
		return
	var tint := Color(0.42, 0.4, 0.62).lerp(Color.WHITE, seen_k)
	if open():
		var g := part(1.0 - state_t / F.n("eater_feed_late" if late else "eater_feed"), 4)
		show_art("lamp-eater-feed", g if int(life_t * 8.0) % 2 == 0 else maxi(g - 1, 0), Vector2(0, 8), 1.0)
		return
	var v := _view()
	var f := int(life_t * 9.0) % 4
	match state:
		"tell", "hunt": f = 5 + part(1.0 - state_t / F.n("eater_warn"), 3)
		"dive", "rush": f = 10 + int(life_t * 10.0) % 2
		"dust": f = 20 + int(life_t * 10.0) % 3
		"roar": f = 25 + int(life_t * 8.0) % 4
	if state in ["tell", "hunt"]:
		tint = tint.lerp(_warned(), 0.5)
	show_art(v[0], f, Vector2(0, -high + 8.0), v[1], tint)


func _view() -> Array:
	var v := view("lamp-eater", way if state in ["tell", "dive", "hunt", "rush"] else Vector2(side, 0) if state in ["calm", "race"] else Vector2.DOWN)
	if v[0] == "lamp-eater":
		v[0] = "lamp-eater-e"
	return v


func fallen_look() -> Array:
	return ["lamp-eater-s", [30, 31, 32, 33, 34], 1.0, Vector2(0, 4), 0.0]
