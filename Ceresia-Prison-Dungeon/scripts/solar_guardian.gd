extends "res://scripts/light_foe.gd"
## The Solar Guardian, the boss of the Light Dungeon: a giant sun spirit that rises behind
## the north edge of the Halo Ring, as wide as the room. A shield of light covers it, and a
## low beam sweeps the floor. When all three sun plates glow at once, the shield goes out and
## it sinks onto the edge: strike it there, from any of the three landings. From half health
## the beam comes back the other way too, and it gathers the sun: light the plates in time, or
## a ring of light crosses the floor. Beaten, it bows.
##
## calm, warn, sweep, bare, open, sun, burst, kneel

const WIDE := 7.0                # half as wide as the beam
const SWEEP_FROM := 0.42         # of a half turn, on either side of south
const CORE := 24.0
const RING_WIDE := 9.0
const REACH_X := 262.0           # its hands lie this far out, so it can be struck all along the edge

var turn := 0.0                  # where the beam points now
var way_g := 1.0                 # which way it turns
var passes := 0
var hit_this := false
var called := false              # the red ones came
var beams := 0                   # sweeps since the last opening or sunburst
var sink := 0.0                  # 1 when it lies on the edge
var ring := -1.0                 # how wide the ring of light is, or -1
var ring_from := Vector2.ZERO
var ring_hit := false


func _init() -> void:
	super()
	no_hook = true
	hp = 1


func _ready() -> void:
	full = int(F.n("solar_hp"))
	hp = full
	_enter("calm", 2.0)


func shielded() -> bool:
	return not state in ["bare", "open", "kneel"]


func ram_reach() -> float:
	return 14.0


## Only a run straight into it counts. One that goes by along the edge doesn't.
func rammed(way: Vector2) -> bool:
	if way.y > -0.5:
		return false
	if shielded():
		arena.sfx.play("deny")
		arena.add_fx("spark", position)
		arena.tool_display.report("The light throws them back! The three sun plates feed it.")
	elif state != "kneel":
		take_hit(3, Vector2.ZERO)
	return true


## All three plates glow.
func go_dark() -> void:
	if not shielded():
		return
	_enter("bare", F.n("solar_bare"))
	beams = 0
	arena.sfx.play("crack")
	arena.sfx.play("slam")
	arena.shake = maxf(arena.shake, 5.0)
	arena.tool_display.report("Its shield goes out, and it sinks down! Strike it!")


## It is as wide as the floor, so it is always right north of whoever comes close.
func tick(dt: float) -> void:
	var mid: Vector2 = arena.level.solar_home()
	position = mid + Vector2(clampf(arena.lead().position.x - mid.x, -REACH_X, REACH_X), 0)
	sink = move_toward(sink, 0.0 if shielded() else 1.0, 5.0 * dt)
	super.tick(dt)


func _act(hero: Node2D, dt: float) -> void:
	_spread_ring(hero, dt)
	match state:
		"calm":
			if state_t <= 0.0:
				if hp * 2 <= full and beams >= 2:
					beams = 0
					_enter("sun", F.n("solar_sun"))
					arena.sfx.play("ready")
					arena.tool_display.report("It gathers the sun! Light the plates, or jump!")
				else:
					passes = 0
					way_g = -way_g
					_warn_beam(F.n("solar_warn"))
		"warn":
			if state_t <= 0.0:
				hit_this = false
				_enter("sweep", F.n("solar_sweep"))
				arena.sfx.play("fire")
		"sweep":
			var k := 1.0 - clampf(state_t / F.n("solar_sweep"), 0.0, 1.0)
			turn = PI / 2.0 - way_g * PI * lerpf(SWEEP_FROM, -SWEEP_FROM, k)
			if not hit_this and beam_hits(hero.position):
				hit_this = strike(hero, hero.position, 1.0, 2, Vector2.from_angle(turn) * 130.0)
			if state_t <= 0.0:
				passes += 1
				if hp * 2 <= full and passes < 2:
					way_g = -way_g
					_warn_beam(F.n("solar_warn") * 0.55)
				else:
					beams += 1
					_enter("calm", F.n("solar_calm"))
		"bare", "open":
			if state_t <= 0.0:
				_close()
		"sun":
			if state_t <= 0.0:
				ring = 20.0
				ring_from = arena.level.solar_home()
				ring_hit = false
				arena.sfx.play("slam")
				arena.shake = maxf(arena.shake, 5.0)
				_enter("burst", 0.6)
		"burst":
			if state_t <= 0.0:
				_enter("calm", F.n("solar_calm"))


## The ring of light crosses the whole floor. A jump clears it.
func _spread_ring(hero: Node2D, dt: float) -> void:
	if ring < 0.0:
		return
	var before := ring
	ring += F.n("solar_ring") * dt
	var far := hero.position.distance_to(ring_from)
	if not ring_hit and far > before - RING_WIDE and far < ring + RING_WIDE and strike(hero, hero.position, 1.0, 3, ring_from.direction_to(hero.position) * 150.0):
		ring_hit = true
	if ring > 460.0:
		ring = -1.0


## Beaten: it stays where it is, and harms nobody any more.
func kneel() -> void:
	hp = 1
	ring = -1.0
	_enter("kneel", 1.0)


func under() -> bool:
	return state == "kneel"


func _warn_beam(long: float) -> void:
	turn = PI / 2.0 - way_g * PI * SWEEP_FROM
	_enter("warn", long)
	arena.sfx.play("ready")


## Its light comes back, and helpers with it. From half health on, red ones.
func _close() -> void:
	arena.level.dim_plates()
	arena.sfx.play("swap")
	var late := hp * 2 <= full
	if late and not called:
		called = true
		beams = 2   # the sunburst comes next
		arena.tool_display.report("It calls the red ones!")
	arena.call_helpers(late)
	_enter("calm", F.n("solar_calm") * 0.6)


func beam_hits(p: Vector2) -> bool:
	var to: Vector2 = p - arena.level.solar_home()
	var along := to.dot(Vector2.from_angle(turn))
	return along > CORE and along < F.n("solar_reach") * arena.level.tile and absf(to.cross(Vector2.from_angle(turn))) < WIDE + 4.0


func take_hit(amount: int, _push: Vector2, _freeze := 0.0) -> void:
	if state == "kneel":
		return
	if shielded():
		flash_t = 0.06
		arena.sfx.play("deny")
		arena.add_fx("spark", position)
		if arena.show_damage:
			arena.add_fx("popup", position + Vector2(0, -20), {"text": "0"})
		return
	# The time runs from the first blow, so getting there doesn't cost any of it.
	var was := "open"
	var left: float = F.n("solar_open") if state == "bare" else state_t
	super.take_hit(amount, Vector2.ZERO)
	knock = Vector2.ZERO
	if state == "kneel":
		return
	state = was
	state_t = left


func _draw() -> void:
	var o: Vector2 = arena.level.solar_home() - position   # everything hangs on the middle of the edge
	if ring >= 0.0:
		draw_arc(o, ring, 0, TAU, 72, Color(1, 0.7, 0.25, 0.55), RING_WIDE * 2.0)
		draw_arc(o, ring, 0, TAU, 72, Color(1, 0.96, 0.65), 5.0)
	var dim := state in ["bare", "open"]
	var sway := Vector2(sin(life_t * 34.0) * 1.5 if state == "open" else 0.0, sink * 20.0 - 4.0 + (0.0 if sink > 0.5 else sin(life_t * 1.6) * 3.0))
	draw_set_transform(o + sway)
	var stone := Color("d9caa6")
	var gold := Color("e9b93c")
	# Robe, collar and the two long arms that lie along the edge.
	shape(PackedVector2Array([Vector2(-62, -44), Vector2(62, -44), Vector2(104, 2), Vector2(-104, 2)]), stone, 3.0)
	for i in 5:
		var x := -48.0 + i * 24.0
		draw_line(Vector2(x * 0.8, -36), Vector2(x * 1.5, 0), paint(stone.darkened(0.18)), 3.0)
	for s in [-1.0, 1.0]:
		var arm := PackedVector2Array([Vector2(54 * s, -46), Vector2(120 * s, -38), Vector2(196 * s, -20)])
		draw_polyline(arm, DARK, 32.0)
		draw_polyline(arm, paint(stone.darkened(0.08)), 26.0)
		draw_line(Vector2(120 * s, -38) + Vector2(-5, -12), Vector2(120 * s, -38) + Vector2(5, 13), paint(gold), 6.0)
		var hand := Vector2(218 * s, -13)
		draw_circle(hand, 21.0, DARK)
		draw_circle(hand, 18.0, paint(stone))
		for i in 4:
			var tip := hand + Vector2((-15.0 + i * 10.0) + 4.0 * s, 13.0)
			draw_circle(tip, 7.0, DARK)
			draw_circle(tip, 5.4, paint(stone.lightened(0.15)))
	draw_polyline(PackedVector2Array([Vector2(-58, -42), Vector2(0, -20), Vector2(58, -42)]), DARK, 11.0)
	draw_polyline(PackedVector2Array([Vector2(-58, -42), Vector2(0, -20), Vector2(58, -42)]), paint(gold), 7.0)
	# The sun that is its head.
	var head := Vector2(0, -60)
	var sun := Color("8d7a55") if dim else Color("fee861")
	for i in 14:
		var a := i * TAU / 14.0 + life_t * (0.05 if dim else 0.25)
		var long := 50.0 if i % 2 == 0 else 43.0
		var side := Vector2.from_angle(a).orthogonal() * 7.0
		var at := head + Vector2.from_angle(a) * 28.0
		shape(PackedVector2Array([at - side, head + Vector2.from_angle(a) * long, at + side]), gold if not dim else Color("a08850"), 2.0)
	draw_circle(head, 35.0, DARK)
	draw_circle(head, 32.0, paint(sun))
	draw_circle(head + Vector2(-9, -11), 9.0, Color(1, 1, 1, 0.12 if dim else 0.45))
	for s in [-1.0, 1.0]:
		var eye := head + Vector2(12 * s, -3)
		if dim or state == "kneel":
			draw_arc(eye, 5.5, 0.2, PI - 0.2, 10, DARK, 2.6)
		else:
			draw_circle(eye, 4.6, DARK)
			draw_circle(eye + Vector2(-1.2, -1.4), 1.4, Color.WHITE)
			draw_line(eye + Vector2(7 * s, -10), eye + Vector2(-6 * s, -6), DARK, 3.0)
	if state == "kneel":
		draw_arc(head + Vector2(0, 8), 9.0, 0.4, PI - 0.4, 12, DARK, 2.6)
	elif state == "open":
		draw_circle(head + Vector2(0, 14), 5.0, DARK)
	else:
		draw_line(head + Vector2(-9, 13), head + Vector2(9, 13), DARK, 2.8)
	draw_set_transform(o)
	if shielded():
		var shine := 0.2 + 0.03 * sin(life_t * 3.0)
		var veil := PackedVector2Array()
		for i in 25:
			veil.append(Vector2(cos(PI + i * PI / 24.0) * 278.0, sin(PI + i * PI / 24.0) * 112.0 + 4.0))
		draw_colored_polygon(veil, Color(1, 0.93, 0.5, shine))
		veil.append(veil[0])
		draw_polyline(veil, Color(1, 0.95, 0.6, 0.95), 3.0)
	elif state != "kneel":
		# Where to strike, and for how long.
		var k := clampf(state_t / F.n("solar_open" if state == "open" else "solar_bare"), 0.0, 1.0)
		draw_line(Vector2(-REACH_X, 5), Vector2(REACH_X, 5), Color(0.2, 0.15, 0.25, 0.5), 5.0)
		draw_line(Vector2(-REACH_X * k, 5), Vector2(REACH_X * k, 5), Color(1, 0.55, 0.2), 4.0)
		for i in 5:
			var a := life_t * 4.0 + i * TAU / 5.0
			draw_circle(head + sway + Vector2(cos(a) * 44.0, -30.0 + sin(a) * 9.0), 4.0, Color("ffe27a"))
	if state == "sun":
		var k := 1.0 - state_t / F.n("solar_sun")
		for i in 18:
			var a := i * TAU / 18.0 + life_t * 1.4
			draw_line(head + sway + Vector2.from_angle(a) * 52.0, head + sway + Vector2.from_angle(a) * (60.0 + 34.0 * k + sin(life_t * 14.0 + i) * 4.0), Color(1, 0.86, 0.3), 5.0)
		draw_circle(head + sway, 44.0 + 16.0 * k, Color(1, 0.95, 0.5, 0.25 + 0.35 * k))
		# The time that is left, along the edge.
		draw_line(Vector2(-REACH_X * (1.0 - k), 5), Vector2(REACH_X * (1.0 - k), 5), Color(1, 0.4, 0.2), 4.0)
	var out := Vector2.from_angle(turn)
	var far: float = F.n("solar_reach") * arena.level.tile
	if state == "warn":
		draw_dashed_line(out * CORE, out * far, Color(1, 0.4, 0.3, 0.9), 3.0, 8.0)
		draw_arc(Vector2.ZERO, 60.0, turn, turn + way_g * 0.7, 12, Color(1, 0.4, 0.3, 0.9), 3.0)
		var tip := Vector2.from_angle(turn + way_g * 0.7) * 60.0
		var on := Vector2.from_angle(turn + way_g * (0.7 + PI / 2.0))
		draw_polyline(PackedVector2Array([tip - on.rotated(0.6) * 9.0, tip, tip - on.rotated(-0.6) * 9.0]), Color(1, 0.4, 0.3, 0.9), 3.0)
	elif state == "sweep":
		draw_line(out * CORE, out * far, Color(1, 0.8, 0.3, 0.45), WIDE * 2.0 + 6.0)
		draw_line(out * CORE, out * far, Color(1, 0.95, 0.6), WIDE * 1.4)
		draw_line(out * CORE, out * far, Color.WHITE, 4.0)
	draw_set_transform(Vector2.ZERO)
