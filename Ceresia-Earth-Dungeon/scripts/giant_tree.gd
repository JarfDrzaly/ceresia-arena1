extends Node2D
## The Giant Tree. It never leaves the north wall. The ground cracks where a root is about
## to sweep, then the root swings around and has to be jumped. After it, four roots stand up
## and only the red one can be hurt. They come up, strike at the hero together and dive,
## come up somewhere else and strike again, and then stand still for a moment: the opening. From half health it sweeps twice, once from each side.
## Its picture is a placeholder.
##
## appear, then over and over: warn, sweep (warn, sweep), rise, strike, dive, rise, strike, roots, rest.

const F = preload("res://scripts/foundry_tuning.gd")
const T = preload("res://scripts/tuning.gd")
const Root = preload("res://scripts/tree_root.gd")
const DARK := Color("1d1a2b")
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
	var pts := PackedVector2Array()
	var out := Vector2.from_angle(angle)
	for i in 17:
		var t := i / 16.0
		# It bends back a little toward its tip.
		pts.append(BASE + out * reach() * grown * t - out.orthogonal() * side * sin(t * PI) * 5.0 + Vector2(0, -4))
	for part in [[Color(0, 0, 0, 0.35), 3.0, Vector2(0, 7)], [DARK, 3.0, Vector2.ZERO], [Color("8a5f38"), 0.0, Vector2.ZERO], [Color("b08455"), -9.0, Vector2(0, -2)]]:
		for i in 16:
			var wide: float = 17.0 - i * 0.6 + part[1]
			draw_line(pts[i] + part[2], pts[i + 1] + part[2], part[0], maxf(wide, 1.5))
			draw_circle(pts[i + 1] + part[2], maxf(wide, 1.5) / 2.0, part[0])


## As wide as six tiles, with a face of knots in the bark. Beaten, it has only gone to sleep.
func _draw_trunk() -> void:
	var asleep := state == "beaten"
	var bark := Color("6b4a2c")
	if flash_t > 0.0:
		bark = bark.lightened(0.55)
	var sway := sin(life_t * 1.6) * 1.5
	for part in [[3.0, DARK], [0.0, bark]]:
		var g: float = part[0]
		draw_colored_polygon(PackedVector2Array([Vector2(-92 - g, 4 + g), Vector2(-58 - g, -12 - g), Vector2(-46 - g, -40), Vector2(-42 + sway - g, -110), Vector2(42 + sway + g, -110), Vector2(46 + g, -40), Vector2(58 + g, -12 - g), Vector2(92 + g, 4 + g), Vector2(40, 3 + g), Vector2(22, -3 + g), Vector2(0, 5 + g), Vector2(-22, -3 + g), Vector2(-40, 3 + g)]), part[1])
	for x in [-34, -22, 22, 34]:
		draw_polyline(PackedVector2Array([Vector2(x + sway, -106), Vector2(x * 1.08, -46), Vector2(x * 1.3, -8)]), bark.darkened(0.28), 2.5)
	# Eyes and mouth.
	for s in [-1.0, 1.0]:
		var at := Vector2(s * 17.0 + sway * 0.5, -52)
		if asleep:
			draw_arc(at, 7.0, 0.3, PI - 0.3, 10, DARK, 2.5)
			continue
		draw_circle(at, 9.0, DARK)
		draw_circle(at + Vector2(0, 1), 5.0, Color("ffd95a") if state in ["warn", "sweep", "strike"] else Color("e8a23a"))
		draw_circle(at + Vector2(clampf((arena.lead().position.x - position.x) / 60.0, -2.0, 2.0), 2), 2.2, DARK)
		draw_line(at + Vector2(s * 11.0, -13), at + Vector2(-s * 8.0, -7), DARK, 4.0)
	var jaw := 3.0 if asleep or state in ["roots", "rest"] else 9.0
	draw_colored_polygon(PackedVector2Array([Vector2(-15, -31), Vector2(-6, -34), Vector2(6, -34), Vector2(15, -31), Vector2(8, -31 + jaw), Vector2(-8, -31 + jaw)]), DARK)
	# The crown, higher than the room.
	for part in [[2.5, DARK], [0.0, Color("2f6b36") if not asleep else Color("4f9a45")], [-7.0, Color("4a8c44") if not asleep else Color("86c866")]]:
		for i in 9:
			draw_circle(Vector2(-112 + i * 28 + sway * 1.5, -104 + (i * 7) % 3 * 6 + absf(i - 4) * 3.0), 23.0 + part[0], part[1])
