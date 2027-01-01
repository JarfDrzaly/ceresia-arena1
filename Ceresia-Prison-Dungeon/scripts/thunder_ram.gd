extends "res://scripts/windom_foe.gd"
## The Thunder Ram, with Kelsira on its back. All the health is the ram's, and her shield
## covers its front. In turns it charges along a row or a column, she marks platforms for
## lightning while it leaps at whoever leads, and she calls a storm: a fan blows, and low
## waves of lightning cross the arena with the wind.
## It is open for a moment when lightning grounds it, when the Ice Prowler freezes it in a
## charge, and when the storm has worn it out. Then the Latchline catches one of its horns.
##
## stand, leap, paw, charge, land, mark, call, worn, stall, caught, frozen, down

const CHARGE_DAMAGE := 3
const DAMAGE := 2
const BAND := 17.0               # half as wide as what it charges through
const LEAP := 0.7
const LONG_LEAP := 1.3           # onto the platform they stand on: time to see the ring and go
const LEAP_HIGH := 44.0
const EDGE := 34.0              # how far from a platform's middle it charges
const LAND_REACH := 25.0
const FRONT := 75.0              # degrees to either side that the shield covers
const LOCK := 0.25
const ZAP_WARN := 2.4
const SPIN_UP := 1.0
const WAVE_HALF := 11.0
const WINDS := [Vector2.DOWN, Vector2.LEFT, Vector2.UP, Vector2.RIGHT]   # from the north, east, south and west wall
const MOVES := ["charge", "mark", "charge", "call"]

var move_i := 0
var way := Vector2.DOWN
var from := Vector2.ZERO
var goal := Vector2.ZERO
var high := 0.0
var after := ""                  # what comes after this leap
var charges := 0
var bit := false
var marks := []                  # platforms that lightning is about to hit
var mark_t := 0.0                # until it does
var leapt := false
var wall := -1                   # the wall whose fan runs, or -1
var wall_t := 0.0                # since it was turned on
var waves := []                  # each {at, dir, hit}
var sent := 0
var wave_t := 0.0
var zap_t := -1.0
var zap_i := 0
var over: Node2D                 # draws the waves and the wind above everyone
var falls_t := 0.0


func _ready() -> void:
	full = int(F.n("ram_hp"))
	hp = full
	no_hook = true               # the Latchline asks it itself, see windom_tools.gd
	_enter("stand", 1.6)
	over = Node2D.new()
	over.z_index = 3
	over.top_level = true
	over.draw.connect(_draw_over)
	add_child(over)


func busy() -> bool:
	return false


func half_gone() -> bool:
	return hp * 2 <= full


func open() -> bool:
	return state in ["worn", "stall", "caught", "frozen"]


## What the fans push with, in pixels a second.
func wind() -> Vector2:
	return WINDS[wall] * F.n("ram_wind") if wall >= 0 and wall_t >= SPIN_UP and state != "down" else Vector2.ZERO


func tick(dt: float) -> void:
	flash_t = maxf(0.0, flash_t - dt)
	life_t += dt
	queue_redraw()
	over.queue_redraw()
	if ai_off:
		return
	state_t -= dt
	var hero: Node2D = arena.lead()
	_act(hero, dt)
	_storm(hero, dt)
	_bolts(hero, dt)


func _act(hero: Node2D, dt: float) -> void:
	var l: Node2D = arena.level
	var to: Vector2 = hero.position - position
	match state:
		"stand":
			if to.length() > 1.0:
				dir = Vector2.from_angle(rotate_toward(dir.angle(), to.angle(), F.n("ram_turn") * dt))
			if state_t <= 0.0 and able(hero) and hero.z <= 0.0:
				_next(hero)
		"leap":
			var k := clampf(1.0 - state_t / leap_time(), 0.0, 1.0)
			position = from.lerp(goal, k)
			high = sin(k * PI) * LEAP_HIGH
			if state_t <= 0.0:
				high = 0.0
				position = goal
				arena.sfx.play("slam")
				arena.shake = maxf(arena.shake, 4.0)
				if after == "mark":
					strike(hero, position, LAND_REACH, DAMAGE, position.direction_to(hero.position) * 120.0)
				_enter("land", 0.3)
		"land":
			if state_t <= 0.0:
				match after:
					"charge":
						_aim(hero)
						_enter("paw", F.n("ram_warn") * (1.0 if charges == 0 else 0.8))
						arena.sfx.play("ready")
					"call": _call(hero)
					"mark": _enter("mark", 9.0)
					_: _enter("stand", F.n("ram_wait"))
		"paw":
			if state_t > LOCK:
				_aim(hero)
				_line_up(hero, dt)
			dir = way
			if state_t <= 0.0:
				bit = false
				from = position
				_enter("charge", 4.0)
				arena.sfx.play("gust")
				arena.sfx.play("swing")
		"charge":
			position = position.move_toward(goal, F.n("ram_speed") * dt)
			if fmod(life_t, 0.09) < dt:
				arena.add_fx("spark", position - way * 24.0 + Vector2(0, -8))
			if not bit and strike(hero, position + way * 14.0, 25.0, CHARGE_DAMAGE, way * 150.0):
				bit = true
			if position.distance_to(goal) < 1.0 or state_t <= 0.0:
				arena.sfx.play("slam")
				arena.shake = maxf(arena.shake, 4.0)
				charges += 1
				if half_gone() and charges < 2 and able(hero):
					_leap_to_line(hero, "charge")
				else:
					charges = 0
					_enter("stand", F.n("ram_wait"))
		"mark":
			# Until the bolts are down. It leaps at them once, in the middle of it.
			dir = Vector2.from_angle(rotate_toward(dir.angle(), to.angle(), F.n("ram_turn") * dt))
			if not leapt and mark_t < F.n("ram_mark") - 0.8 and hero.fall_t <= 0.0:
				leapt = true
				_leap(l.platform_w(l.platform_by(hero.position)), "mark")
			elif marks.is_empty():
				_enter("stand", F.n("ram_wait"))
		"call":
			dir = Vector2.from_angle(rotate_toward(dir.angle(), to.angle(), F.n("ram_turn") * 0.35 * dt))
			if sent >= 3 and waves.is_empty() and zap_t < 0.0:
				_stop_storm()
				_enter("worn", F.n("ram_open") + F.n("ram_far"))
				arena.sfx.play("hurt")
				arena.tool_display.report("The ram is worn out! Hook it and hit it!")
		"worn", "stall", "caught", "frozen":
			if state == "frozen" and position != goal:
				position = position.move_toward(goal, 260.0 * dt)
			if state_t <= 0.0:
				_enter("stand", 0.5)
		"down":
			falls_t += dt
			if position != goal:
				position = position.move_toward(goal, 260.0 * dt)
			if state_t <= 0.0:
				var i: int = l.platform_by(goal)
				var she: int = i + 1 if i % 3 < 2 else i - 1
				arena.ram_gone(goal, she)


func _next(hero: Node2D) -> void:
	var what: String = MOVES[move_i % MOVES.size()]
	move_i += 1
	charges = 0
	match what:
		"mark": _mark(hero)
		_: _leap_to_line(hero, what)


# --- The charge ---

## Onto a platform at the end of their row or column, so there is a run-up. In the storm it
## stands beside them in their row, where the Latchline can reach it.
func _leap_to_line(hero: Node2D, what: String) -> void:
	var l: Node2D = arena.level
	var i: int = l.platform_by(hero.position)
	var here: int = l.platform_by(position)
	var row := i / 3
	var col := i % 3
	var spots := []
	for k in 3:
		if k != col and (k != 1 or what == "call"):
			spots.append(row * 3 + k)
		if absi(k - row) == 1 and what == "charge":   # never two rows away, that is off the screen
			spots.append(k * 3 + col)
	if what == "call":
		spots = spots.filter(func(p): return absi(p % 3 - col) == 1)
	if spots.has(here):
		after = what
		_enter("land", 0.15)
		return
	_leap(l.platform_w(spots[(move_i + charges) % spots.size()]), what)


func leap_time() -> float:
	return LONG_LEAP if after == "mark" else LEAP


func _leap(to: Vector2, what: String) -> void:
	after = what
	from = position
	goal = to
	if to.distance_to(position) > 1.0:
		dir = position.direction_to(to)
	_enter("leap", leap_time())
	arena.sfx.play("jump")


## Along the row or the column, to the last platform of it.
func _aim(hero: Node2D) -> void:
	var l: Node2D = arena.level
	var to: Vector2 = hero.position - position
	way = Vector2(signf(to.x + 0.01), 0) if absf(to.x) > absf(to.y) else Vector2(0, signf(to.y + 0.01))
	var i: int = l.platform_by(position)
	var last := i / 3 * 3 + (2 if way.x > 0.0 else 0) if way.x != 0.0 else (6 if way.y > 0.0 else 0) + i % 3
	goal = l.platform_w(last)
	if last == i:                # they stand right beside it, at the edge
		way = -way
		goal = l.platform_w(i / 3 * 3 + (2 if way.x > 0.0 else 0) if way.x != 0.0 else (6 if way.y > 0.0 else 0) + i % 3)


## Sideways on its platform while it paws, so the lane follows them until it locks.
func _line_up(hero: Node2D, dt: float) -> void:
	var l: Node2D = arena.level
	var mid: Vector2 = l.platform_w(l.platform_by(position))
	var spot := position
	if way.x != 0.0:
		spot.y = clampf(hero.position.y, mid.y - EDGE, mid.y + EDGE)
	else:
		spot.x = clampf(hero.position.x, mid.x - EDGE, mid.x + EDGE)
	position = position.move_toward(spot, 70.0 * dt)
	goal = Vector2(goal.x, position.y) if way.x != 0.0 else Vector2(position.x, goal.y)


# --- Lightning on the platforms ---

## Theirs is one of the marked ones, and a platform next to it is always free.
func _mark(hero: Node2D) -> void:
	var l: Node2D = arena.level
	var i: int = l.platform_by(hero.position)
	var free := []
	for p in 9:
		if absi(p / 3 - i / 3) + absi(p % 3 - i % 3) == 1:
			free.append(p)
	# Two of the platforms that the Latchline reaches stay free.
	free.shuffle()
	var keep := free.slice(0, 2)
	var rest := range(9).filter(func(p): return p != i and not keep.has(p))
	rest.shuffle()
	marks = [i] + rest.slice(0, 3 if half_gone() else 2)
	mark_t = F.n("ram_mark")
	leapt = false
	_enter("mark", 9.0)
	arena.sfx.play("ready")


func _bolts(hero: Node2D, dt: float) -> void:
	var l: Node2D = arena.level
	if not marks.is_empty():
		mark_t -= dt
		if mark_t <= 0.0:
			var hit := marks
			marks = []
			for p in hit:
				_bolt(hero, p)
			if hit.has(l.platform_by(position)) and high <= 0.0 and state in ["mark", "land", "stand"] and leapt:
				after = ""
				_enter("stall", F.n("ram_open") + F.n("ram_far"))
				arena.tool_display.report("The lightning grounds the ram! Strike!")
	if zap_t >= 0.0:
		zap_t -= dt
		if zap_t < 0.0:
			_bolt(hero, zap_i)


func _bolt(hero: Node2D, p: int) -> void:
	var l: Node2D = arena.level
	for at in [Vector2(-34, -30), Vector2(34, -30), Vector2.ZERO, Vector2(-34, 34), Vector2(34, 34)]:   # all over it
		arena.add_fx("bolt", l.platform_w(p) + at, {"size": 24.0})
	arena.sfx.play("crack")
	arena.shake = maxf(arena.shake, 4.0)
	if l.platform_at(l.cell_of(hero.position)) == p and hero.fall_t <= 0.0 and hero.down_t <= 0.0 and hero.safe_t <= 0.0 and not arena.tool_display.hooking():
		hero.hurt(DAMAGE, Vector2.ZERO)


# --- The storm ---

func _call(_hero: Node2D) -> void:
	_enter("call", 30.0)
	sent = 0
	wave_t = SPIN_UP + 0.5
	_turn_wind(randi() % 4)
	arena.tool_display.report("A fan spins up! Walk against the wind, and jump the lightning.")


func _turn_wind(to: int) -> void:
	wall = to
	wall_t = 0.0
	arena.sfx.play("gust")


func _stop_storm() -> void:
	wall = -1
	waves.clear()
	zap_t = -1.0
	arena.level.still_fans()


func _storm(hero: Node2D, dt: float) -> void:
	var l: Node2D = arena.level
	wall_t += dt
	for i in 4:
		l.fans[i] = 0.0 if i != wall else clampf(0.3 + wall_t / SPIN_UP * 0.7, 0.0, 1.0)
	var box: Rect2 = l.screen_box(arena.screen)
	if state == "call" and sent < 3:
		wave_t -= dt
		if wave_t <= 0.0:
			if half_gone() and sent == 2 and wall_t > 2.6:
				# The wind changes before the last wave.
				_turn_wind((wall + 1 + randi() % 3) % 4)
				wave_t = SPIN_UP + 0.5
				return
			sent += 1
			wave_t = F.n("ram_waves")
			var blow: Vector2 = WINDS[wall]
			waves.append({"at": box.get_center() - blow * (box.size.x if blow.x != 0.0 else box.size.y) / 2.0, "dir": blow, "hit": false})
			arena.sfx.play("fire")
			if sent == 3 and half_gone():
				zap_i = -1
				zap_t = 99.0
	for w in waves.duplicate():
		w["at"] += w["dir"] * F.n("ram_wave_speed") * dt
		var off: float = absf((hero.position - w["at"]).dot(w["dir"]))
		if not w["hit"] and off < WAVE_HALF and not arena.tool_display.hooking() and strike(hero, hero.position, 1.0, DAMAGE, Vector2.ZERO):
			w["hit"] = true
		if not box.grow(6.0).has_point(w["at"]):
			waves.erase(w)
	# After the last wave is past them, one bolt more, where they stand now.
	if zap_t > 90.0 and (waves.is_empty() or (waves[-1]["at"] - hero.position).dot(waves[-1]["dir"]) > 30.0) and hero.fall_t <= 0.0:
		zap_i = l.platform_by(hero.position)
		zap_t = ZAP_WARN
		arena.sfx.play("ready")


# --- Being hit ---

func guarded(push: Vector2) -> bool:
	return not open() and push.length() > 1.0 and absf(dir.angle_to(-push)) < deg_to_rad(FRONT)


func take_hit(amount: int, push: Vector2, freeze := 0.0) -> void:
	if hp <= 0 or state == "leap":
		return
	if freeze > 0.0 and state in ["paw", "charge"]:
		# The cold catches it in mid-run, on the nearest platform.
		goal = arena.level.platform_w(arena.level.platform_by(position))
		charges = 0
		_enter("frozen", F.n("ram_open") + F.n("ram_far"))
		arena.sfx.play("ice")
		arena.tool_display.report("Frozen in mid-charge! Strike!")
	elif guarded(push):
		flash_t = 0.05
		arena.sfx.play("deny")
		arena.add_fx("spark", position + dir * 26.0 + Vector2(0, -26))
		if arena.show_damage:
			arena.add_fx("popup", position + Vector2(0, -80), {"text": "0"})
		arena.ram_guarded()
		return
	hp = maxi(0, hp - amount)
	flash_t = 0.12
	arena.damage_log.append(amount)
	arena.hitstop = 0.05 if amount < 4 else 0.1
	arena.shake = maxf(arena.shake, 1.0 + amount * 0.6)
	arena.sfx.play("hit")
	arena.add_fx("spark", position + Vector2(0, -26))
	if arena.show_damage:
		arena.add_fx("popup", position + Vector2(0, -80), {"text": str(amount)})
	if hp <= 0:
		marks.clear()
		_stop_storm()
		high = 0.0
		goal = arena.level.platform_w(arena.level.platform_by(position))
		if arena.level.platform_by(goal) == 4:
			goal.y -= 16.0       # the crystal comes in front of it
		falls_t = 0.0
		_enter("down", 2.2)
		arena.ram_falls()


## The Latchline has one of its horns.
func caught() -> void:
	_enter("caught", F.n("ram_open"))
	arena.shake = maxf(arena.shake, 3.0)


# --- Pictures: four to a row, one row for each thing it does ---

func _draw() -> void:
	var l: Node2D = arena.level
	for p in marks:
		_mark_platform(p, 1.0 - mark_t / F.n("ram_mark"), Color(1, 0.35, 0.3))
	if zap_t >= 0.0 and zap_t <= ZAP_WARN:
		_mark_platform(zap_i, 1.0 - zap_t / ZAP_WARN, Color("ffe36b"))
	if state == "paw":
		lane(Vector2.ZERO, goal - position + way * 30.0, BAND + 6.0, clampf(1.0 - state_t / F.n("ram_warn"), 0.0, 1.0))
	elif state == "leap":
		ring(goal - position, LAND_REACH, 1.0 - state_t / leap_time())
	if l.platform_at(l.cell_of(position)) >= 0:
		_shadow(30.0)
	var facing := way if state in ["paw", "charge"] else dir
	var east := absf(facing.x) >= absf(facing.y)
	var sheet := "thunder-ram-e" if east or state == "down" else "thunder-ram-s" if facing.y > 0.0 else "thunder-ram-n"
	show_art(sheet, _frame(), Vector2(0, 8.0 - high), -1.0 if (east or state == "down") and facing.x < 0.0 else 1.0, _warned() if state == "paw" else Color.WHITE)
	if state in ["stall", "caught", "worn"]:
		for i in 3:
			var a := life_t * 5.0 + i * TAU / 3.0
			draw_circle(Vector2(cos(a) * 18.0, -88.0 + sin(a) * 5.0), 3.0, Color("ffe27a"))


func _frame() -> int:
	match state:
		"paw": return 4 + int(life_t * 8.0) % 3
		"charge": return 8 + int(life_t * 13.0) % 4
		"leap":
			var k := 1.0 - state_t / leap_time()
			return 12 + (0 if k < 0.2 else 1 if k < 0.75 else 2)
		"land": return 16 + int(state_t < 0.15)
		"call", "mark": return 20 + int(life_t * 6.0) % 3
		"worn", "stall": return 36 if flash_t > 0.0 else 24 + int(life_t * 3.0) % 2
		"caught": return 36 if flash_t > 0.0 else 28 + int(life_t * 5.0) % 2
		"frozen": return 32
		"down": return 40 + mini(3, int(falls_t / 0.4))
	return 36 if flash_t > 0.0 else int(life_t * 2.0) % 2


func _mark_platform(p: int, k: float, tint: Color) -> void:
	var at: Vector2 = arena.level.platform_w(p) - position
	var box := Rect2(at - Vector2.ONE * 57.0, Vector2.ONE * 114.0)
	draw_rect(box, Color(tint, 0.12 + 0.22 * k + 0.08 * sin(life_t * 18.0)))
	draw_rect(box, Color(tint, 0.95), false, 2.5)
	draw_arc(at, 50.0 * (1.0 - k) + 6.0, 0, TAU, 32, Color(tint, 0.95), 2.5)


func _draw_over() -> void:
	if not arena.screen or not arena.level.in_windom(arena.screen):
		return
	var box: Rect2 = arena.level.screen_box(arena.screen)
	if wall >= 0:
		var blow: Vector2 = WINDS[wall]
		var on := wall_t >= SPIN_UP
		var name_of: String = ["wind-gust-s", "wind-gust-e", "wind-gust-n", "wind-gust-e"][wall]
		var long: float = box.size.x if blow.x != 0.0 else box.size.y
		var wide: float = box.size.y if blow.x != 0.0 else box.size.x
		var start := box.get_center() - blow * long / 2.0
		for i in (15 if on else 5):
			var gone := fposmod(life_t * (300.0 if on else 120.0) + i * 97.0, long)
			var at := start + blow * gone + blow.orthogonal() * (fposmod(i * 71.0 + 20.0, wide) - wide / 2.0)
			Pictures.draw(over, name_of, at, (int(life_t * 10.0) + i) % 4, Color(1, 1, 1, (0.6 if on else 0.35) * sin(gone / long * PI)), 0.0, Vector2(-1.0 if wall == 1 else 1.0, 1.0))
	for w in waves:
		var flat: bool = w["dir"].y != 0.0
		var count := int((box.size.x if flat else box.size.y) / 24.0)
		for i in count:
			var at := Vector2(box.position.x + 12.0 + i * 24.0, w["at"].y) if flat else Vector2(w["at"].x, box.position.y + 12.0 + i * 24.0)
			Pictures.draw(over, "lightning-wave-h" if flat else "lightning-wave-v", at, (int(life_t * 14.0) + i) % 4)
