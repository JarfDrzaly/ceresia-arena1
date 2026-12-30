extends "res://scripts/water_foe.gd"
## Siltjaw Eel. In high water it swims alongside, puts its head up, then lunges.
## With the water gone it is stranded: in a drop it ripples and leaps across the way the
## Latchline would pull someone, and on wet floor it thrashes about and snaps.

const HP := 9
const HP_RED := 11
const LOCK := 0.2                # stops turning this long before a lunge
const LUNGE := 0.55
const LEAP := 0.7
const ACROSS := 54.0             # how far to each side of the line it leaps
const SNAP := 0.4
const BACK := 20.0               # its picture reaches this much farther back than ahead

var mode := "swim"               # swim, leap or floor
var past := PackedVector2Array() # where its body is
var from := Vector2.ZERO
var to_spot := Vector2.ZERO
var bit := false


func set_up(how: String, is_red: bool) -> void:
	mode = how
	red = is_red
	hp = HP_RED if red else HP
	full = hp
	ground = {"swim": "._/~", "leap": "", "floor": "./~w"}[mode]
	no_hook = mode == "leap"
	state = {"swim": "prowl", "leap": "lurk", "floor": "thrash"}[mode]
	state_t = 1.2


func damage() -> int:
	return 3 if red else 2


func busy() -> bool:
	return state in ["surface", "lunge", "ripple", "leap", "coil", "snap"]


func under() -> bool:
	return state in ["lurk", "ripple"]


func warn_time() -> float:
	return F.n("eel_warn") * (0.85 if red else 1.0)


func _act(hero: Node2D, dt: float) -> void:
	match state:
		"prowl": _prowl(hero, dt)
		"surface":
			if state_t > LOCK:
				dir = position.direction_to(hero.position)
			if state_t <= 0.0:
				bit = false
				_enter("lunge", LUNGE)
				arena.sfx.play("splash")
		"lunge":
			_go(dir * F.n("eel_lunge") * dt)
			if not bit and strike(hero, position, 17.0, damage(), dir * 150.0):
				bit = true
			if state_t <= 0.0:
				_enter("rest", F.n("eel_rest"))
		"rest":
			if state_t <= 0.0:
				_enter("prowl" if mode == "swim" else "thrash", 1.4)
		"lurk":
			if state_t <= 0.0 and able(hero) and arena.may_attack(self) and _pick_line(hero):
				_enter("ripple", warn_time() + 0.15)
				arena.sfx.play("stroke")
		"ripple":
			if state_t <= 0.0:
				bit = false
				_enter("leap", LEAP)
				arena.sfx.play("splash")
				arena.add_fx("ripple", from, {"size": 18.0})
		"leap":
			var k := clampf(1.0 - state_t / LEAP, 0.0, 1.0)
			position = from.lerp(to_spot, k)
			z = sin(k * PI) * 26.0
			# Only the middle of its leap is on the line. The line holds, whatever it does.
			if not bit and absf(k - 0.5) < 0.3 and hero.position.distance_to(position) < 19.0 and hero.safe_t <= 0.0 and able(hero):
				bit = true
				hero.hurt(damage(), Vector2.ZERO)
			if state_t <= 0.0:
				z = 0.0
				arena.add_fx("ripple", position, {"size": 18.0})
				_enter("lurk", F.n("eel_leap_rest"))
		"thrash":
			z = absf(sin(life_t * 7.0)) * 3.0
			_go(Vector2.from_angle(life_t * 1.3 + home.x) * 16.0 * dt)
			dir = dir.rotated(sin(life_t * 9.0) * 0.06)
			if state_t <= 0.0 and able(hero) and arena.lower and position.distance_to(hero.position) < 110.0 and arena.may_attack(self):
				_enter("coil", warn_time())
				arena.sfx.play("tick")
		"coil":
			z = 0.0
			if state_t > LOCK:
				dir = position.direction_to(hero.position)
			if state_t <= 0.0:
				bit = false
				_enter("snap", SNAP)
				arena.sfx.play("swing")
		"snap":
			_go(dir * F.n("eel_lunge") * dt)
			if not bit and strike(hero, position, 16.0, damage(), dir * 150.0):
				bit = true
			if state_t <= 0.0:
				_enter("rest", F.n("eel_rest"))


## Swims beside them, a few strokes away, before it comes up.
func _prowl(hero: Node2D, dt: float) -> void:
	var goal := home + Vector2.from_angle(life_t * 0.7) * 34.0
	var near: bool = hero.swimming and able(hero) and position.distance_to(hero.position) < F.n("eel_sight") * arena.level.tile
	if near:
		var way: Vector2 = hero.vel.normalized() if hero.vel.length() > 20.0 else position.direction_to(hero.position)
		var across := way.orthogonal()
		goal = hero.position + across * (58.0 if across.dot(position - hero.position) >= 0.0 else -58.0) + way * 14.0
	var step := (goal - position).limit_length(F.n("eel_speed") * dt)
	if step.length() > 0.05:
		dir = dir.slerp(step.normalized(), 0.12).normalized() if dir.dot(step) > -0.99 * step.length() else step.normalized()
	_go(step)
	if near and state_t <= 0.0 and position.distance_to(hero.position) < 100.0 and arena.may_attack(self):
		_enter("surface", warn_time())
		arena.sfx.play("caw")


## The way the Latchline would go from where they stand, over this drop.
func _pick_line(hero: Node2D) -> bool:
	var best := 190.0
	var line := []
	var spot: Vector2 = hero.position if not arena.tool_display.hooking() else arena.tool_display.hook_start
	for ring in arena.level.open_rings(arena.screen.id):
		var far: float = spot.distance_to(ring)
		var mid: Vector2 = spot.lerp(ring, 0.5)
		if far > 80.0 and far < best and arena.level.is_pit(mid) and mid.distance_to(home) < 130.0:
			best = far
			line = [mid, spot.direction_to(ring).orthogonal()]
	if line.is_empty():
		return false
	var flip := 1.0 if randf() < 0.5 else -1.0
	from = line[0] - line[1] * ACROSS * flip
	to_spot = line[0] + line[1] * ACROSS * flip
	position = from
	dir = from.direction_to(to_spot)
	return true


func take_hit(amount: int, push: Vector2, freeze := 0.0) -> void:
	if under():
		return
	super.take_hit(amount, push * (0.0 if mode == "leap" else 0.5), freeze)
	# A strong blow while its head is up sends it down again.
	if hp > 0 and amount >= 2 and state in ["surface", "coil"]:
		_enter("rest", 0.8)


## How it lies: [first frame of the sheet, side, turn]. Drawn swimming to the right, and slanting
## up; to the left they are turned over, and the rest of the way they are turned.
func _pose() -> Array:
	if absf(dir.x) > 0.2:
		side = signf(dir.x)
	var slant := atan2(dir.y, absf(dir.x) if side == signf(dir.x) else 0.0)
	if slant < -PI / 8.0:
		return [20, side, (slant + PI / 6.0) * side]
	return [0, side, slant * side]


func _sheet() -> String:
	return "siltjaw-eel-red" if red else "siltjaw-eel"


func fallen_look() -> Array:
	var p := _pose()
	return [_sheet(), [p[0] + 17, p[0] + 18, p[0] + 19], p[1], -dir * BACK * 0.5, p[2]]


func _draw() -> void:
	if state == "ripple":
		var k := 1.0 - state_t / (warn_time() + 0.15)
		for i in 3:
			var wide := fposmod(life_t * 24.0 + i * 8.0, 24.0)
			draw_arc(Vector2.ZERO, wide, 0, TAU, 24, Color(0.7, 0.92, 1, 0.9 - wide / 30.0), 2.0)
		draw_dashed_line(dir * 10.0, dir * (ACROSS * 2.0), Color(1, 0.35, 0.3, 0.35 + 0.5 * k), 3.0, 7.0)
		return
	if state == "lurk":
		return
	var p := _pose()
	var at := -dir * BACK + Vector2(0, -z)
	var tint := Color.WHITE
	var i := int(life_t * 7.0) % 4
	match state:
		"prowl": tint = Color(0.5, 0.62, 0.85, 0.6)   # seen through the water
		"surface", "coil":
			i = 4 + int(life_t * 8.0) % 2
			tint = _warned()
			draw_dashed_line(dir * 14.0, dir * (F.n("eel_lunge") * (LUNGE if state == "surface" else SNAP)), Color(1, 0.35, 0.3, 0.8), 3.0, 7.0)
		"lunge": i = 6 + int(state_t < LUNGE * 0.7)
		"snap": i = 6 + int(state_t < SNAP * 0.7)
		"rest": i = 8 + int(life_t * 3.0) % 2
		"thrash": i = 10 + int(life_t * 9.0) % 4
		"leap": i = 14 + clampi(int((1.0 - state_t / LEAP) * 3.0), 0, 2)
	if mode != "swim":
		draw_set_transform(-dir * BACK, dir.angle(), Vector2(1, 0.4))
		draw_circle(Vector2.ZERO, 26.0 if mode == "floor" else 18.0, Color(0, 0, 0, 0.28))
		draw_set_transform(Vector2.ZERO)
	show_art(_sheet(), p[0] + i, at, p[1], tint, p[2])
