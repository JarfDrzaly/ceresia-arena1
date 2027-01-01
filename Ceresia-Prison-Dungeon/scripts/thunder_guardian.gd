extends "res://scripts/windom_foe.gd"
## The Thunder Guardian of the Conduits. It stays where it is, and two live wires feed its
## shield. While both are frozen the shield breaks, and it is open for a moment.
## It charges up and sends out a low ring of lightning, which can be jumped, and calls bolts
## down on whoever leads. From half health on, two rings come one after the other.
##
## calm, charge, pulse, calm, aim, and over again. open breaks into it.

const DAMAGE := 2
const RING_SPEED := 150.0
const RING_FAR := 190.0
const RING_HALF := 9.0
const BOLT_REACH := 22.0
const BODY := 20.0

var shielded := true
var turns := 0
var pulses := 0
var rings := []                  # each [how wide, whether it has hit]
var bolt_at := Vector2.ZERO
var broke_t := 9.0               # since the shield last broke


func _ready() -> void:
	full = int(F.n("guard_hp"))
	hp = full
	no_hook = true
	_enter("calm", 2.0)


func busy() -> bool:
	return false


func tick(dt: float) -> void:
	flash_t = maxf(0.0, flash_t - dt)
	life_t += dt
	broke_t += dt
	queue_redraw()
	if ai_off:
		return
	state_t -= dt
	var hero: Node2D = arena.lead()
	_wires()
	_act(hero, dt)
	for r in rings.duplicate():
		r[0] += RING_SPEED * dt
		var far: float = hero.position.distance_to(position)
		if not r[1] and absf(far - r[0]) < RING_HALF and strike(hero, hero.position, 1.0, DAMAGE, position.direction_to(hero.position) * 150.0):
			r[1] = true
		if r[0] > RING_FAR:
			rings.erase(r)


## Both wires cold, and only just: then the shield goes.
func _wires() -> void:
	var l: Node2D = arena.level
	if state == "open" or l.frozen_part(l.CONDUITS) < 1.0:
		return
	if l.frozen.values().max() < F.n("live_frozen") - 0.1:
		return
	shielded = false
	broke_t = 0.0
	rings.clear()
	_enter("open", F.n("guard_open"))
	arena.sfx.play("crack")
	arena.shake = maxf(arena.shake, 5.0)
	arena.tool_display.report("Both wires are frozen. The shield is down! Strike!")


func _act(hero: Node2D, _dt: float) -> void:
	match state:
		"calm":
			if state_t <= 0.0 and able(hero):
				turns += 1
				if turns % 2 == 1:
					pulses = 2 if hp * 2 <= full else 1
					_enter("charge", F.n("guard_warn"))
				else:
					bolt_at = hero.position
					_enter("aim", F.n("guard_warn"))
				arena.sfx.play("ready")
		"charge":
			if state_t <= 0.0:
				_enter("pulse", 0.4)
				rings.append([BODY, false])
				arena.sfx.play("fire")
				arena.shake = maxf(arena.shake, 3.0)
		"pulse":
			if state_t <= 0.0:
				pulses -= 1
				if pulses > 0:
					_enter("charge", 0.55)
				else:
					_enter("calm", F.n("guard_calm"))
		"aim":
			if state_t > 0.35:
				bolt_at = hero.position
			if state_t <= 0.0:
				arena.add_fx("bolt", bolt_at)
				arena.sfx.play("crack")
				strike_any(hero, bolt_at, BOLT_REACH)
				_enter("calm", F.n("guard_calm"))
		"open":
			if state_t <= 0.0:
				shielded = true
				arena.sfx.play("ready")
				_enter("calm", 1.0)


## A bolt also hits in the air.
func strike_any(hero: Node2D, at: Vector2, reach: float) -> void:
	if hero.fall_t <= 0.0 and hero.down_t <= 0.0 and hero.safe_t <= 0.0 and hero.position.distance_to(at) <= reach:
		hero.hurt(DAMAGE, at.direction_to(hero.position) * 120.0)


func take_hit(amount: int, push: Vector2, _freeze := 0.0) -> void:
	if shielded:
		flash_t = 0.04
		arena.sfx.play("deny")
		arena.add_fx("spark", position - push.normalized() * 24.0)
		return
	super.take_hit(amount, Vector2.ZERO)


func fallen_look() -> Array:
	return ["thunder-guardian", [12, 13, 14], 1.0, Vector2(0, -14), 0.0]


func _draw() -> void:
	_shadow(26.0)
	if state == "charge":
		draw_arc(Vector2.ZERO, BODY + 60.0 * (1.0 - state_t / F.n("guard_warn")), 0, TAU, 40, Color(1, 0.4, 0.4, 0.8), 2.0)
	elif state == "aim":
		ring(bolt_at - position, BOLT_REACH, 1.0 - state_t / F.n("guard_warn"), Color("ffe36b"))
	for r in rings:
		for i in 3:
			draw_arc(Vector2.ZERO, r[0] - i * 3.0, 0, TAU, 56, Color(1, 0.95, 0.75, 0.9 - i * 0.28), 3.5)
		for i in 14:
			var a := i * TAU / 14.0 + life_t * 5.0
			draw_line(Vector2.from_angle(a) * (r[0] - 5.0), Vector2.from_angle(a + 0.06) * (r[0] + 7.0), Color(0.8, 0.65, 1, 0.9), 2.0)
	var up := Vector2(0, -14 + sin(life_t * 2.0) * 1.5)
	var f := int(life_t * 5.0) % 4
	match state:
		"charge", "aim": f = 4 + int(life_t * 9.0) % 3
		"pulse": f = 7 + int(state_t < 0.2)
		"open": f = 11 if flash_t > 0.0 else 9 + int(life_t * 5.0) % 2
	show_art("thunder-guardian", f, up)
	if shielded:
		Pictures.draw(self, "thunder-guardian-shield", up, int(life_t * 6.0) % 4, Color(1.6, 1.6, 1.6) if flash_t > 0.0 else Color.WHITE)
	elif broke_t < 0.36:
		Pictures.draw(self, "thunder-guardian-shield", up, 4 + int(broke_t / 0.12))
