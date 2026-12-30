extends "res://scripts/dark_foe.gd"
## The Dark Guardian of the Eye Gallery. It stands among three shadow copies of itself, and in
## the dark all four look the same. Light bursts a copy. On the real one, light shows the pale
## eye in its chest and holds it still, and it can be struck. Then it sinks into the floor and
## comes up again with new copies.
## One at a time they send a low ring of shadow along the floor, which can be jumped. From half
## health on, two rings come in a row.
##
## stand, open, sink, away, and over again.

const SPOTS := [Vector2(9.5, 4), Vector2(15.5, 3.6), Vector2(21.5, 4), Vector2(9.5, 10.6), Vector2(15.5, 10.8), Vector2(21.5, 10.6), Vector2(12, 7.4), Vector2(19, 7.4)]   # in tiles
const DAMAGE := 2
const RING_SPEED := 150.0
const RING_FAR := 200.0
const RING_HALF := 9.0
const BODY := 14.0
const FREE := 104.0              # this far from the hero at least when it comes up
const WALL_X := 6.0              # the arena begins here

var others := []                 # where the copies stand
var rings := []                  # each [middle, how wide, whether it has hit]
var caster := Vector2.INF        # who is about to send a ring
var warn_t := 0.0
var more := 0
var quiet_t := 1.5
var turn_i := 0
var awake := false
var burst := []                  # [where, time] of the copies that just burst
var struck := {}                 # where a ring just started: when


func _ready() -> void:
	full = int(F.n("dguard_hp"))
	hp = full
	no_hook = true
	_spread(arena.lead())
	_enter("stand", 0.0)


func busy() -> bool:
	return false


func origin() -> Vector2:
	return Vector2(arena.screen.cells.position) * arena.level.tile


func here_too(hero: Node2D) -> bool:
	return hero.position.x > origin().x + (WALL_X - 0.2) * arena.level.tile


func tick(dt: float) -> void:
	flash_t = maxf(0.0, flash_t - dt)
	life_t += dt
	queue_redraw()
	for b in burst.duplicate():
		b[1] += dt
		if b[1] > 0.5:
			burst.erase(b)
	if ai_off:
		return
	state_t -= dt
	var hero: Node2D = arena.lead()
	if not awake:
		if here_too(hero):
			awake = true
			quiet_t = 1.5
			arena.tool_display.report("Four of them. Which one does the light not burst?")
		return
	_act(hero, dt)
	for r in rings.duplicate():
		r[1] += RING_SPEED * dt
		var far: float = hero.position.distance_to(r[0])
		if not r[2] and here_too(hero) and absf(far - r[1]) < RING_HALF and strike(hero, hero.position, 1.0, DAMAGE, r[0].direction_to(hero.position) * 150.0):
			r[2] = true
		if r[1] > RING_FAR:
			rings.erase(r)


func _act(hero: Node2D, dt: float) -> void:
	match state:
		"stand":
			for at in others.duplicate():
				if arena.level.lit_at(at):
					others.erase(at)
					burst.append([at, 0.0])
					arena.add_fx("puff", at + Vector2(0, -16), {"tint": Color(0.5, 0.45, 0.8)})
					arena.sfx.play("splat")
					if caster == at:
						caster = Vector2.INF
						quiet_t = F.n("dguard_calm") * 0.6
			if in_light():
				_catch()
				return
			_send(hero, dt)
		"open":
			if state_t <= 0.0:
				_enter("sink", 0.7)
				arena.sfx.play("gust")
		"sink":
			if state_t <= 0.0:
				_enter("away", 0.8)
		"away":
			if state_t <= 0.0:
				_spread(hero)
				_enter("stand", 0.0)
				quiet_t = 1.0
				arena.sfx.play("swap")


## The light holds it. Its copies go with its strength.
func _catch() -> void:
	caster = Vector2.INF
	for at in others:
		burst.append([at, 0.0])
		arena.add_fx("puff", at + Vector2(0, -16), {"tint": Color(0.5, 0.45, 0.8)})
	others.clear()
	_enter("open", F.n("dguard_open"))
	arena.sfx.play("crack")
	arena.shake = maxf(arena.shake, 3.0)
	arena.tool_display.report("The light holds it. Strike!")


func _send(hero: Node2D, dt: float) -> void:
	if caster != Vector2.INF:
		warn_t -= dt
		if warn_t <= 0.0:
			rings.append([caster, BODY, false])
			struck[caster] = life_t
			arena.sfx.play("fire")
			arena.shake = maxf(arena.shake, 2.0)
			more -= 1
			if more > 0:
				warn_t = 0.55
			else:
				caster = Vector2.INF
				quiet_t = F.n("dguard_calm")
		return
	quiet_t -= dt
	if quiet_t > 0.0 or not able(hero) or not here_too(hero):
		return
	var all := others + [position]
	turn_i = (turn_i + 1) % all.size()
	caster = all[turn_i]
	warn_t = F.n("dguard_warn")
	more = 2 if hp * 2 <= full else 1
	arena.sfx.play("ready")


## Four different spots, none of them close to the hero.
func _spread(hero: Node2D) -> void:
	var spots := SPOTS.map(func(s): return origin() + s * arena.level.tile)
	spots = spots.filter(func(s): return s.distance_to(hero.position) > FREE)
	spots.shuffle()
	position = spots[0]
	home = position
	others = spots.slice(1, 4)
	turn_i = randi() % 4


func take_hit(amount: int, push: Vector2, _freeze := 0.0) -> void:
	if state != "open":
		if state == "stand":
			flash_t = 0.03
			arena.sfx.play("deny")
			arena.add_fx("spark", position - push.normalized() * 14.0 + Vector2(0, -16))
			arena.dark_guarded()
		return
	super.take_hit(amount, Vector2.ZERO)


func _draw() -> void:
	for r in rings:
		var c: Vector2 = r[0] - position
		for i in 3:
			draw_arc(c, r[1] - i * 3.0, 0, TAU, 56, Color(0.62, 0.42, 1, 0.95 - i * 0.28), 3.5)
		draw_arc(c, r[1] + 1.5, 0, TAU, 56, Color(1, 0.85, 1, 0.7), 1.2)
	if caster != Vector2.INF:
		draw_arc(caster - position, BODY + 46.0 * (1.0 - clampf(warn_t / F.n("dguard_warn"), 0.0, 1.0)), 0, TAU, 40, Color(1, 0.4, 0.4, 0.85), 2.0)
	for at in others:
		_figure(at - position, _stand_frame(at))
	for b in burst:
		Pictures.draw(self, "guardian-copy-smoke", b[0] - position + Vector2(0, -24), part(b[1] / 0.5, 4))
	match state:
		"stand": _figure(Vector2.ZERO, _stand_frame(position))
		"open": _figure(Vector2.ZERO, 16 if flash_t > 0.0 else 12 + int(life_t * 4.0) % 2, true)
		"sink": _figure(Vector2.ZERO, 20 + part(1.0 - state_t / 0.7, 3), true)


## All four look the same here, or the dark would give the real one away.
func _stand_frame(at: Vector2) -> int:
	if state_t > -0.4 and awake:
		return 24 + part(-state_t / 0.4, 3)
	if caster == at:
		return 4 + part(1.0 - warn_t / F.n("dguard_warn"), 3)
	if life_t - struck.get(at, -9.0) < 0.35:
		return 8 + part((life_t - struck[at]) / 0.35, 2)
	return int(life_t * 3.0 + at.x * 0.02) % 4


func _figure(at: Vector2, f: int, real := false) -> void:
	draw_set_transform(at, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 20.0, Color(0, 0, 0, 0.4))
	draw_set_transform(Vector2.ZERO)
	Pictures.draw(self, "dark-guardian", at + Vector2(0, 3), f, Color(5, 5, 5) if real and flash_t > 0.0 else Color.WHITE)


func fallen_look() -> Array:
	return ["dark-guardian", [28, 29, 30], 1.0, Vector2(0, 3), 0.0]
