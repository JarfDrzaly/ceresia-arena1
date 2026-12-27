extends "res://scripts/ice_foe.gd"
## The Fire Lizard. It runs around the high ledge and spits at spots that glow first, then
## stops, shows its path and charges across. A bomb in its way flips it onto its back,
## which is the time to strike. Without one it only stops for breath after a charge.
## From half health it charges twice in a row and leaves a burning trail.
##
## appear, then over and over: circle, aim, charge, breath (or flipped), climb.

const ARROW_SIGHT := 900.0
const TOUCHES := 20.0
const ON_BOMB := 24.0            # this close to a bomb, it sets it off
const LOCK := 0.45               # the path stops following the hero this long before the charge
const BREATH := 2.0
const CLIMB := 0.7
const CIRCLE_SPEED := 170.0
const VOLLEY := 1.6              # between two volleys
const GLOW := 0.85
const TRAIL := 18.0              # pixels between two flames
const LONGEST := 2.5

var full := 50
var ring := Rect2()              # the middle of the ledge
var around := 0.0                # how far along it
var turn := 1.0
var spit_t := 0.0
var charges := 0
var on_floor := false            # this charge has reached the arena
var touched := false
var trail_at := Vector2.ZERO
var from := Vector2.ZERO         # of a climb


func _ready() -> void:
	full = int(F.n("lizard_hp"))
	hp = full
	var tile: float = arena.level.tile
	ring = arena.level.screen_box(arena.level.room(arena.level.CROWN)).grow(-tile * 1.5)
	around = ring.size.x / 2.0
	position = _on_ring(around)
	dir = Vector2.DOWN
	_enter("appear", 1.4)


func half_gone() -> bool:
	return hp * 2 <= full


func tick(dt: float) -> void:
	flash_t = maxf(0.0, flash_t - dt)
	life_t += dt
	queue_redraw()
	if ai_off:
		return
	state_t -= dt
	_act(arena.lead(), dt)


func _act(hero: Node2D, dt: float) -> void:
	match state:
		"appear":
			if state_t <= 0.0:
				_circle()
		"circle":
			var before := position
			around += CIRCLE_SPEED * turn * dt
			position = _on_ring(around)
			dir = before.direction_to(position)
			spit_t -= dt
			if spit_t <= 0.0 and hero.down_t <= 0.0:
				spit_t = VOLLEY
				_spit(hero)
			if state_t <= 0.0 and hero.down_t <= 0.0:
				charges = 2 if half_gone() else 1
				_aim(hero, 1.0)
		"aim":
			if state_t > LOCK:
				dir = position.direction_to(hero.position)
			if state_t <= 0.0:
				arena.sfx.play("swing")
				on_floor = _is_floor(position)
				touched = false
				trail_at = position
				_enter("charge", LONGEST)
		"charge":
			_charge(hero, dt)
		"breath":
			if state_t <= 0.0:
				if charges > 0 and hero.down_t <= 0.0:
					_aim(hero, 0.7)
				else:
					_climb()
		"flipped":
			if state_t <= 0.0:
				_climb()
		"climb":
			position = from.lerp(_on_ring(around), 1.0 - clampf(state_t / CLIMB, 0.0, 1.0))
			z = sin(clampf(state_t / CLIMB, 0.0, 1.0) * PI) * 22.0
			if state_t <= 0.0:
				z = 0.0
				_circle()


func _circle() -> void:
	turn = 1.0 if randf() < 0.5 else -1.0
	spit_t = 0.5
	_enter("circle", F.n("lizard_circle") * (0.7 if half_gone() else 1.0))


func _aim(hero: Node2D, part: float) -> void:
	charges -= 1
	dir = position.direction_to(hero.position)
	arena.sfx.play("knock")
	_enter("aim", F.n("lizard_warn") * part)


## One glob where the hero stands and two beside it.
func _spit(hero: Node2D) -> void:
	arena.sfx.play("jump")
	var turn_by := randf() * TAU
	for i in 3:
		var at: Vector2 = hero.position + (Vector2.ZERO if i == 0 else Vector2.from_angle(turn_by + i * 2.4) * 46.0)
		if _is_floor(at):
			arena.spit_glob(position, at, GLOW + i * 0.12)


func _charge(hero: Node2D, dt: float) -> void:
	var to: Vector2 = position + dir * F.n("lizard_charge") * dt
	if _is_floor(to):
		on_floor = true
	elif on_floor or arena.level.look_at_cell(arena.level.cell_of(to)) == "#":
		_stop(false)
		return
	position = to
	if half_gone() and on_floor and position.distance_to(trail_at) >= TRAIL:
		trail_at = position
		arena.leave_fire(position)
	var tools: Node2D = arena.tool_display
	if tools.bomb_left > 0.0 and position.distance_to(tools.bomb_pos) < ON_BOMB:
		tools.bomb_left = 0.001
	if not touched and hero.z < T.DODGE_HEIGHT and hero.fall_t <= 0.0 and position.distance_to(hero.position) < TOUCHES:
		touched = true
		hero.hurt(int(F.n("lizard_damage")), dir.orthogonal() * signf(dir.orthogonal().dot(hero.position - position) + 0.01) * 90.0)
	if state_t <= 0.0:
		_stop(false)


func _stop(flipped: bool) -> void:
	arena.shake = maxf(arena.shake, 3.0)
	if flipped:
		charges = 0
		arena.sfx.play("crack")
		arena.tool_display.report("The blast flips the Fire Lizard over!")
		_enter("flipped", F.n("lizard_flip"))
	else:
		arena.sfx.play("slam")
		_enter("breath", BREATH * (0.4 if charges > 0 else 1.0))


func blasted(at: Vector2) -> void:
	if state == "charge" and position.distance_to(at) < ON_BOMB + 14.0:
		_stop(true)


func _climb() -> void:
	from = position
	var best := INF
	for i in 80:
		var d := i * _around_length() / 80.0
		var far := _on_ring(d).distance_to(position)
		if far < best:
			best = far
			around = d
	arena.sfx.play("jump")
	_enter("climb", CLIMB)


func _is_floor(p: Vector2) -> bool:
	return arena.level.tile_at(arena.level.cell_of(p)) == "." and arena.level.screen_at(p) == arena.screen


func _around_length() -> float:
	return (ring.size.x + ring.size.y) * 2.0


func _on_ring(d: float) -> Vector2:
	d = fposmod(d, _around_length())
	for side in [[ring.position, Vector2.RIGHT, ring.size.x], [Vector2(ring.end.x, ring.position.y), Vector2.DOWN, ring.size.y], [ring.end, Vector2.LEFT, ring.size.x]]:
		if d <= side[2]:
			return side[0] + side[1] * d
		d -= side[2]
	return Vector2(ring.position.x, ring.end.y) + Vector2.UP * d


func take_hit(damage: int, _push: Vector2, _freeze := 0.0) -> void:
	if state == "appear":
		return
	super.take_hit(damage, Vector2.ZERO)


# --- Placeholder picture: a long lizard with a frill and a burning tail ---

func _draw() -> void:
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, 26.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO)
	var body := Color("d8432c")
	var aiming := state == "aim"
	if aiming:
		_draw_path()
		body = body.lerp(Color("ffe27a"), 0.35 + 0.35 * sin(life_t * 26.0))
	if flash_t > 0.0:
		body = Color.WHITE
	var on_back := state == "flipped"
	var fast := state in ["circle", "charge"]
	var run := sin(life_t * (30.0 if fast else 16.0 if aiming or on_back else 3.0)) * (5.0 if fast or on_back else 3.0 if aiming else 0.0)
	var facing := signf(dir.x + 0.01)
	draw_set_transform(Vector2(0, -z - (24.0 if on_back else 0.0)), 0.0, Vector2(facing, -1.0 if on_back else 1.0))
	var tail := Vector2(-40, -16 + sin(life_t * 6.0) * 3.0)
	for grow in [2.0, 0.0]:
		var tint := DARK if grow > 0.0 else body
		var leg := DARK if grow > 0.0 else body.darkened(0.3)
		for i in 4:
			var x: float = [-15.0, -8.0, 8.0, 15.0][i]
			draw_line(Vector2(x, -9), Vector2(x + run * (1.0 if i % 2 == 0 else -1.0), 2), leg, 5.0 + grow * 2.0)
		draw_line(Vector2(-14, -12), tail, tint, 9.0 + grow * 2.0)
		draw_circle(Vector2(-12, -13), 11.0 + grow, tint)
		draw_circle(Vector2(0, -14), 12.0 + grow, tint)
		draw_circle(Vector2(11, -15), 10.5 + grow, tint)
		# The frill, then the head.
		draw_colored_polygon(PackedVector2Array([Vector2(16, -8 + grow), Vector2(10 - grow, -36 - grow), Vector2(20, -31), Vector2(27, -39 - grow), Vector2(30 + grow, -14)]), DARK if grow > 0.0 else Color("ffb238"))
		draw_circle(Vector2(27, -19), 10.5 + grow, tint)
		draw_circle(Vector2(35, -16), 6.5 + grow, tint)
	draw_line(Vector2(-16, -7), Vector2(14, -7), Color("ffd9a0"), 5.0)
	for x in [-15.0, -6.0, 3.0]:
		draw_colored_polygon(PackedVector2Array([Vector2(x - 4, -23), Vector2(x, -32), Vector2(x + 4, -23)]), Color("ffb238"))
	for part in [[8.0, Color("ff5a2c")], [5.0, Color("ffe27a")]]:
		var high: float = part[0] * 2.4 + sin(life_t * 14.0) * 2.5
		draw_colored_polygon(PackedVector2Array([tail + Vector2(-part[0], 2), tail + Vector2(sin(life_t * 11.0) * 3.0, -high), tail + Vector2(part[0], 2), tail + Vector2(0, 5)]), part[1])
	draw_circle(Vector2(29, -23), 3.6, Color.WHITE)
	draw_circle(Vector2(30, -23), 1.9, DARK)
	draw_line(Vector2(28, -13), Vector2(40, -14), DARK, 1.5)
	draw_set_transform(Vector2.ZERO)
	if on_back:
		for i in 3:
			var a := life_t * 5.0 + i * TAU / 3.0
			draw_circle(Vector2(cos(a) * 18.0, -46.0 + sin(a) * 5.0), 3.0, DARK)
			draw_circle(Vector2(cos(a) * 18.0, -46.0 + sin(a) * 5.0), 2.0, Color("ffe27a"))


## The whole way it will run. It turns red once it no longer follows the hero.
func _draw_path() -> void:
	var p := position
	var on := _is_floor(p)
	while p.distance_to(position) < 700.0:
		var next := p + dir * 6.0
		if _is_floor(next):
			on = true
		elif on or arena.level.look_at_cell(arena.level.cell_of(next)) == "#":
			break
		p = next
	draw_dashed_line(dir * 20.0, p - position, Color(1, 0.25, 0.2, 0.95) if state_t <= LOCK else Color(1, 0.8, 0.3, 0.75), 3.0, 8.0)
