extends Node2D
## The Giant Tree. It never leaves the north wall. The ground cracks where a root is about
## to sweep, then the root swings around and has to be jumped. After it, four roots stand up
## and only the red one can be hurt. They come up, strike at the hero together and dive,
## come up somewhere else and strike again, and then stand still for a moment: the opening. From half health it sweeps twice, once from each side.
##
## appear, then over and over: warn, sweep (warn, sweep), rise, strike, dive, rise, strike, roots, rest.

const F = preload("res://scripts/foundry_tuning.gd")
const T = preload("res://scripts/tuning.gd")
const Root = preload("res://scripts/tree_root.gd")
const Pictures = preload("res://scripts/pictures.gd")
const ARM := 226.0              # how long the picture of the sweeping root is
const OUCH := 0.35               # how long its face shows a hit
const DAMAGE := 2
const BASE := Vector2(0, -14)    # where the sweeping root leaves the trunk
const THICK := 8.0
const LIFT := 0.35               # the last part of a warning, when the root comes up
const REST := 0.9
const STAGGER := 0.05            # between one root's strike and the next
const ROUNDS := 2                # how often the roots come up after a sweep
const DIVE := 0.5
const AWAY := 40.0               # no root comes up closer to the hero than this
const SPOTS := [Vector2(8, 6.5), Vector2(20, 6.5), Vector2(4.5, 8.5), Vector2(23.5, 8.5), Vector2(10, 11), Vector2(18, 11), Vector2(12, 8.5), Vector2(16, 8.5)]   # tiles

var arena: Node2D
var full := 40
var hp := 40
var state := "appear"            # warn, sweep, rise, strike, dive, roots, rest or beaten
var state_t := 1.4
var side := 1.0                  # 1 sweeps from east to west
var left := 0                    # sweeps still to come
var rounds := 0                  # root rounds still to come
var last_spots: Array = []
var hit := false                 # this sweep already hit someone
var angle := 0.0
var roots: Array = []
var flash_t := 0.0
var ouch_t := 0.0
var asleep_t := 0.0
var life_t := 0.0
var ai_off := false              # used by the self-test


func _ready() -> void:
	full = int(F.n("tree_hp"))
	hp = full


func half_gone() -> bool:
	return hp * 2 <= full


func reach() -> float:
	return F.n("tree_reach")


func tick(dt: float) -> void:
	life_t += dt
	flash_t = maxf(0.0, flash_t - dt)
	ouch_t = maxf(0.0, ouch_t - dt)
	if state == "beaten":
		asleep_t += dt
	queue_redraw()
	if ai_off or state == "beaten":
		return
	state_t -= dt
	match state:
		"appear", "rest":
			if state_t <= 0.0 and arena.lead().down_t <= 0.0:
				left = 2 if half_gone() else 1
				_warn(1.0)
		"warn":
			angle = _start()
			if state_t <= 0.0:
				hit = false
				_enter("sweep", F.n("tree_sweep"))
				arena.sfx.play("swing")
		"sweep":
			angle = _start() + side * PI * (1.0 - clampf(state_t / F.n("tree_sweep"), 0.0, 1.0))
			_sweep(arena.lead())
			if state_t <= 0.0:
				side = -side
				left -= 1
				if left > 0:
					_warn(0.7)
				else:
					rounds = ROUNDS
					_raise()
		"rise":
			if state_t <= 0.0:
				for i in roots.size():
					roots[i].strike(i * STAGGER)
				_enter("strike", F.n("tree_lash") + (roots.size() - 1) * STAGGER + Root.STRIKE + 0.05)
				arena.sfx.play("knock")
		"strike":
			if state_t <= 0.0:
				rounds -= 1
				if rounds > 0:
					_sink()
					_enter("dive", DIVE)
				else:
					_enter("roots", F.n("tree_roots"))
		"dive":
			if state_t <= 0.0:
				_raise()
		"roots":
			if state_t <= 0.0:
				_sink()
				_enter("rest", REST)


func _enter(next: String, time: float) -> void:
	state = next
	state_t = time


func _start() -> float:
	return 0.0 if side > 0.0 else PI


func _warn(part: float) -> void:
	_enter("warn", F.n("tree_warn") * part)
	arena.sfx.play("knock")
	arena.shake = maxf(arena.shake, 2.0)


func _sweep(hero: Node2D) -> void:
	if hit or hero.z >= T.DODGE_HEIGHT or hero.down_t > 0.0:
		return
	var out := Vector2.from_angle(angle)
	var to: Vector2 = hero.position - position - BASE
	var along := to.dot(out)
	if along < 0.0 or along > reach() or absf(to.cross(out)) > THICK:
		return
	hit = true
	hero.hurt(DAMAGE, out.orthogonal() * side * 210.0)


func _raise() -> void:
	_enter("rise", Root.RISE + 0.05)
	var corner: Vector2 = Vector2(arena.screen.cells.position) * arena.level.tile
	var spots := SPOTS.map(func(p): return corner + p * arena.level.tile).filter(func(p): return p.distance_to(arena.lead().position) > AWAY)
	spots.shuffle()
	# Somewhere else than the last time, as far as there is room.
	spots = spots.filter(func(p): return not last_spots.has(p)) + spots.filter(func(p): return last_spots.has(p))
	last_spots = spots.slice(0, 4)
	for i in 4:
		var r: Node2D = Root.new()
		r.arena = arena
		r.tree = self
		r.red = i == 0
		r.knot = Root.KNOT if i == 0 and half_gone() else 0
		r.position = spots[i]
		arena.world.add_child(r)
		arena.slimes.append(r)
		roots.append(r)
	arena.sfx.play("crack")


func _sink() -> void:
	for r in roots:
		arena.slimes.erase(r)
		r.leave()
	var gone := roots
	roots = []
	arena.free_later(gone, 0.35)


func wound(damage: int, at: Vector2) -> void:
	hp = maxi(0, hp - damage)
	flash_t = 0.15
	ouch_t = OUCH
	arena.damage_log.append(damage)
	arena.hitstop = 0.05 if damage < 4 else 0.1
	arena.shake = maxf(arena.shake, 1.5 + damage * 0.6)
	arena.sfx.play("hit")
	arena.add_fx("spark", at + Vector2(0, -16))
	if arena.show_damage:
		arena.add_fx("popup", at + Vector2(0, -40), {"text": str(damage)})
	if hp <= 0:
		_sink()
		state = "beaten"
		arena.tree_down()


func _draw() -> void:
	_draw_trunk()
	if state == "warn":
		_draw_cracks()
		if state_t < LIFT:
			_draw_arm(1.0 - state_t / LIFT)
	elif state == "sweep":
		_draw_arm(1.0)


## A dashed line over everything the root will reach, and arrows for the way it goes.
func _draw_cracks() -> void:
	var on := 0.75 + 0.25 * sin(life_t * 18.0)
	var red := Color(1, 0.36, 0.28, on)
	for k in 3:
		var far := reach() * (k + 1) / 3.0
		var steps := 14 + k * 10
		for i in steps:
			if i % 2 == 0:
				draw_arc(BASE, far - 3.0, PI * i / steps, PI * (i + 1) / steps, 5, red if k == 2 else Color(0.16, 0.1, 0.07, 0.7), 2.5)
	for i in 5:
		var a := _start() + side * PI * (i + 0.5 + fposmod(life_t * 1.5, 1.0)) / 6.0
		var at := BASE + Vector2.from_angle(a) * reach() * 0.83
		var ahead := Vector2.from_angle(a).orthogonal() * side
		var out := Vector2.from_angle(a)
		draw_colored_polygon(PackedVector2Array([at + ahead * 9.0, at - ahead * 5.0 + out * 7.0, at - ahead * 5.0 - out * 7.0]), red)


func _draw_arm(grown: float) -> void:
	var size := Vector2(reach() / ARM * maxf(grown, 0.02), 1.0)
	for part in [[Vector2(0, 3), Color(0, 0, 0, 0.35)], [Vector2(0, -4), Color.WHITE]]:
		Pictures.draw(self, "root-sweep", BASE + part[0], 0, part[1], angle, size)


## Its face shows what it is up to. Beaten, it has only gone to sleep.
func _draw_trunk() -> void:
	var frame := 1 if fmod(life_t, 3.0) < 0.25 else 0
	if state == "beaten":
		frame = 5 if asleep_t < 1.2 else 6
	elif ouch_t > 0.0:
		frame = 4
	elif state in ["sweep", "strike"]:
		frame = 3
	elif state in ["warn", "rise", "dive"]:
		frame = 2
	Pictures.draw(self, "giant-tree", Vector2(0, 5), frame, Color(1.6, 1.6, 1.6) if flash_t > 0.0 else Color.WHITE)
