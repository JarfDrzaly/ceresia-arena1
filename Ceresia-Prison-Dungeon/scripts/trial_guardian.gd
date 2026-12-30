extends "res://scripts/dark_foe.gd"
## The Trial Guardian of the Star Seal. It fights with what the last three dungeons taught:
##   light  it stands in the middle and turns a low beam once around. Jump it, then strike.
##   dark   four of them stand there. The lantern bursts the copies and holds the real one.
##   stone  it leaps at them, and its fist stays stuck in the floor.
## Near the end it calls six Imps and can't be touched until they are gone.

const DAMAGE := 3
const SPOTS_L := [Vector2(5, 7.2), Vector2(20, 7.2), Vector2(5, 12.6), Vector2(20, 12.6), Vector2(12.5, 7.4), Vector2(12.5, 12.6)]
const SWEEP := 2.2
const LEAP := 0.9
const SLAM := 48.0
const HIDES := 12.0
const TINTS := {"light": Color(1.35, 1.2, 0.8), "dark": Color(1, 1, 1), "stone": Color(1.0, 0.8, 0.62)}
const SIZE_G := 1.25

var mode := "light"
var away := false
var others := []
var burst := []
var called := false
var turn := 1.0
var leaps := 0
var quiet_t := 1.2
var ring_i := 0
var from := Vector2.ZERO
var goal := Vector2.ZERO
var up := 0.0
var told := {}


func _ready() -> void:
	full = int(F.n("trial_hp"))
	hp = full
	no_hook = true
	_enter("start", 1.6)
	arena.tool_display.report("The Trial Guardian. It asks for everything they learned.")


func busy() -> bool:
	return false


func open() -> bool:
	return state == "open"


func late() -> bool:
	return hp * 2 <= full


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
	_act(arena.lead(), dt)


func _tell(words: String) -> void:
	if not told.has(words):
		told[words] = true
		arena.tool_display.report(words)


func _act(hero: Node2D, dt: float) -> void:
	match state:
		"start", "rise":
			if state_t <= 0.0:
				_begin_mode()
		"light":
			if state_t <= 0.0:
				_open(F.n("trial_open"), "It is out of breath. Strike!")
		"dark":
			_stand_dark(hero, dt)
		"crouch":
			goal = hero.position if state_t > 0.12 else goal
			if state_t <= 0.0:
				from = position
				goal = _inside(goal)
				_enter("leap", LEAP)
				arena.add_hazard("slam", {"at": goal, "warn": LEAP, "reach": SLAM, "damage": DAMAGE, "live": 0.3})
				arena.sfx.play("jump")
		"leap":
			var k := clampf(1.0 - state_t / LEAP, 0.0, 1.0)
			position = from.lerp(goal, k)
			up = sin(k * PI) * 95.0
			if state_t <= 0.0:
				up = 0.0
				leaps -= 1
				if leaps > 0:
					_enter("crouch", 0.45)
				else:
					_open(F.n("trial_stuck"), "Its fist is stuck in the floor!")
		"open":
			if state_t <= 0.0:
				_enter("sink", 0.6)
				arena.sfx.play("gust")
		"sink":
			if state_t <= 0.0:
				mode = {"light": "dark", "dark": "stone", "stone": "light"}[mode]
				if not called and hp * 4 <= full:
					called = true
					away = true
					arena.call_imps()
					_enter("hide", HIDES)
				else:
					_come_up(hero)
		"hide":
			if state_t <= 0.0 or arena.imps_left() == 0:
				away = false
				arena.send_imps_off()
				_come_up(hero)


func _come_up(hero: Node2D) -> void:
	others.clear()
	position = arena.level.trial_home
	if mode == "dark":
		var spots := SPOTS_L.map(func(s): return arena._tiles(s.x, s.y))
		spots = spots.filter(func(s): return s.distance_to(hero.position) > 86.0)
		spots.shuffle()
		position = spots[0]
		others = spots.slice(1, 4)
	elif position.distance_to(hero.position) < 40.0:
		hero.position = arena.collide(position + Vector2(0, 46), hero.RADIUS)
	_enter("rise", 0.7)
	arena.sfx.play("swap")


func _begin_mode() -> void:
	var hero: Node2D = arena.lead()
	match mode:
		"light":
			turn = -turn
			var way := position.direction_to(hero.position).rotated(-turn * 0.9)
			arena.add_hazard("sweep", {"at": position, "way": way, "turn": turn, "warn": 1.0, "live": SWEEP, "reach": 330.0, "damage": DAMAGE, "tint": Color("ffd76a")})
			if late():
				arena.add_hazard("sweep", {"at": position, "way": -way, "turn": turn, "warn": 1.0, "live": SWEEP, "reach": 330.0, "damage": DAMAGE, "tint": Color("ffd76a")})
			_enter("light", 1.0 + SWEEP + 0.1)
			_tell("A low beam. Jump over it as it comes around!")
		"dark":
			quiet_t = 0.7
			ring_i = randi() % 4
			_enter("dark", 0.0)
			_tell("Four of them. The lantern knows which is real.")
		"stone":
			leaps = 2 if late() else 1
			_enter("crouch", 0.7)
			_tell("It leaps! Get out of the circle.")


func _stand_dark(hero: Node2D, dt: float) -> void:
	for spot in others.duplicate():
		if arena.level.lit_at(spot):
			_pop(spot)
			arena.sfx.play("splat")
	if in_light():
		for spot in others.duplicate():
			_pop(spot)
		arena.sfx.play("crack")
		_open(F.n("trial_held"), "The light holds it. Strike!")
		return
	quiet_t -= dt
	if quiet_t > 0.0 or not able(hero):
		return
	var all := others + [position]
	ring_i = (ring_i + 1) % all.size()
	quiet_t = 1.9 if late() else 2.6
	arena.add_hazard("ring", {"at": all[ring_i], "warn": 1.0, "reach": 14.0, "speed": 150.0, "damage": DAMAGE})


func _pop(spot: Vector2) -> void:
	others.erase(spot)
	burst.append([spot, 0.0])
	arena.add_fx("puff", spot + Vector2(0, -16), {"tint": Color(0.5, 0.45, 0.8)})


func _open(time: float, words: String) -> void:
	_enter("open", time)
	arena.shake = maxf(arena.shake, 3.0)
	_tell(words)


func _inside(p: Vector2) -> Vector2:
	return p.clamp(arena._tiles(2, 6.8), arena._tiles(24, 13.4))


func take_hit(amount: int, push: Vector2, _freeze := 0.0) -> void:
	if away:
		return
	if state != "open":
		if state != "leap":
			flash_t = 0.03
			arena.sfx.play("deny")
			arena.add_fx("spark", position - push.normalized() * 14.0 + Vector2(0, -16))
		return
	super.take_hit(amount, Vector2.ZERO)


func _draw() -> void:
	for spot in others:
		_figure(spot - position, _frame(spot), Color.WHITE)
	for b in burst:
		Pictures.draw(self, "guardian-copy-smoke", b[0] - position + Vector2(0, -24), part(b[1] / 0.5, 4))
	if state == "hide":
		return
	var tint: Color = Color(5, 5, 5) if flash_t > 0.0 else TINTS[mode]
	_figure(Vector2.ZERO, _frame(position), tint)
	if state == "open":
		for n in 3:
			var a := life_t * 5.0 + n * TAU / 3.0
			draw_circle(Vector2(cos(a) * 16.0, -64.0 + sin(a) * 5.0), 2.6, Color("ffe27a"))


func _frame(_spot: Vector2) -> int:
	match state:
		"rise": return 24 + part(1.0 - state_t / 0.7, 3)
		"sink": return 20 + part(1.0 - state_t / 0.6, 3)
		"light": return 4 + part(1.0 - (state_t - SWEEP) / 1.0, 3) if state_t > SWEEP else 8 + int(life_t * 6.0) % 2
		"crouch": return 4 + part(1.0 - state_t / 0.7, 3)
		"leap": return 8 + part(1.0 - state_t / LEAP, 2)
		"open": return 16 if flash_t > 0.0 else 12 + int(life_t * 4.0) % 2
	return int(life_t * 3.0) % 4


func _figure(spot: Vector2, f: int, tint: Color) -> void:
	draw_set_transform(spot, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 24.0 - up * 0.1, Color(0, 0, 0, 0.4))
	draw_set_transform(Vector2.ZERO)
	Pictures.draw(self, "dark-guardian", spot + Vector2(0, 3 - up), f, tint, 0.0, Vector2.ONE * SIZE_G)


func fallen_look() -> Array:
	return ["dark-guardian", [28, 29, 30], 1.0, Vector2(0, 3), 0.0]
