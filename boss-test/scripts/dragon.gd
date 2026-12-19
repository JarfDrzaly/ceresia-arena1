extends Node2D
## The test boss. Slow on purpose: it rests between moves and warns before each one.
## Three moves: a fireball, a tail spin up close, and a flight toward or away from you.
## art/dragon_test.png is a local stand-in that is never uploaded. Without it, a simple
## dragon is drawn in code. Put original art at that path to replace both.

const T = preload("res://scripts/tuning.gd")
const Shot = preload("res://scripts/dragon_shot.gd")
const PICTURE := "res://art/dragon_test.png"

const MAX_HP := 40
const REST := 1.5              # pause between moves
const BREATH_TELL := 0.9
const SPIN_TELL := 0.8
const SPIN_TIME := 0.4
const SPIN_REACH := 74.0
const RISE := 0.6
const GLIDE := 1.1
const DROP := 0.35
const FLY_HEIGHT := 36.0
const LAND_REACH := 42.0
const STUN_WAIT := 5.0         # can't be stunned again for this long afterwards

var arena: Node2D
var radius := 24.0
var heavy := true
var hp := MAX_HP
var state := "rest"            # rest, breath, coil, spin, rise, glide or drop
var state_t := 2.0
var z := 0.0
var knock := Vector2.ZERO
var frozen_t := 0.0
var stun_wait := 0.0
var flash_t := 0.0
var life_t := 0.0
var look := -1.0               # -1 faces left, as the picture does
var aim := Vector2.LEFT
var fly_from := Vector2.ZERO
var fly_to := Vector2.ZERO
var moves := 0
var spin_hit := false
var ai_off := false            # used by the checks
var picture: Texture2D


func _ready() -> void:
	if ResourceLoader.exists(PICTURE):
		picture = load(PICTURE)
	elif FileAccess.file_exists(PICTURE):
		picture = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(PICTURE)))


func tick(dt: float) -> void:
	life_t += dt
	flash_t = maxf(0.0, flash_t - dt)
	stun_wait = maxf(0.0, stun_wait - dt)
	queue_redraw()
	if frozen_t > 0.0:
		frozen_t -= dt
		return
	if ai_off:
		return
	var hero: Node2D = arena.lead()
	var to: Vector2 = hero.position - position
	state_t -= dt
	if (state == "rest" or state == "breath") and absf(to.x) > 6.0:
		look = signf(to.x)
	match state:
		"rest":
			if state_t <= 0.0:
				_choose(to)
		"breath":
			# Stops tracking just before it fires, so a late sidestep works.
			if state_t > 0.25:
				aim = to.normalized()
			if state_t <= 0.0:
				_fire()
				_go("rest", REST)
		"coil":
			if state_t <= 0.0:
				spin_hit = false
				arena.sfx.play("slam")
				_go("spin", SPIN_TIME)
		"spin":
			if not spin_hit and to.length() < SPIN_REACH and hero.z < T.DODGE_HEIGHT:
				spin_hit = true
				hero.hurt(1, to.normalized() * 210.0)
			if state_t <= 0.0:
				_go("rest", REST)
		"rise":
			z = FLY_HEIGHT * smoothstep(0.0, 1.0, 1.0 - state_t / RISE)
			if state_t <= 0.0:
				_go("glide", GLIDE)
		"glide":
			z = FLY_HEIGHT + sin(life_t * 9.0) * 3.0
			position = fly_from.lerp(fly_to, smoothstep(0.0, 1.0, 1.0 - state_t / GLIDE))
			if state_t <= 0.0:
				position = fly_to
				_go("drop", DROP)
		"drop":
			z = FLY_HEIGHT * maxf(0.0, state_t / DROP)
			if state_t <= 0.0:
				_land(hero)


func _go(next: String, time: float) -> void:
	state = next
	state_t = time


## Every third move is a flight. Otherwise it spins if you are close, or breathes fire.
func _choose(to: Vector2) -> void:
	moves += 1
	if moves % 3 == 0:
		take_off(to)
	elif to.length() < SPIN_REACH + 6.0:
		_go("coil", SPIN_TELL)
	else:
		_go("breath", BREATH_TELL)


## Lands beside you from far away, or gets clear of you when you are close.
func take_off(to: Vector2) -> void:
	fly_from = position
	if to.length() > 130.0:
		fly_to = landing(arena.lead().position - to.normalized() * 60.0)
	else:
		var best := -1.0
		for p in [Vector2(320, 130), Vector2(530, 215), Vector2(320, 300), Vector2(130, 215)]:
			var d: float = p.distance_to(arena.lead().position)
			if d > best:
				best = d
				fly_to = landing(p)
	look = signf(fly_to.x - position.x) if absf(fly_to.x - position.x) > 6.0 else look
	arena.sfx.play("jump")
	_go("rise", RISE)


## Nearest clear spot to land: inside the walls and off the rocks.
func landing(p: Vector2) -> Vector2:
	for i in 3:
		for rock in arena.rocks:
			var c := Vector2(rock.x, rock.y)
			var gap: float = rock.z + radius + 2.0
			if p.distance_to(c) < gap:
				p = c + ((p - c).normalized() if p != c else Vector2.DOWN) * gap
		p = p.clamp(Vector2(60, 100), arena.area - Vector2(60, 36))
	return p


func _land(hero: Node2D) -> void:
	z = 0.0
	arena.shake = 5.0
	arena.sfx.play("slam")
	arena.add_fx("slam", position, {"size": LAND_REACH})
	var to: Vector2 = hero.position - position
	if to.length() < LAND_REACH and hero.z < T.DODGE_HEIGHT:
		hero.hurt(1, (to.normalized() if to.length() > 0.1 else Vector2.DOWN) * 200.0)
	_go("rest", REST)


func _fire() -> void:
	var f: Node2D = Shot.new()
	f.arena = arena
	f.position = position + Vector2(look * 16.0, 0)
	f.dir = aim
	f.lift = 82.0
	arena.fx_layer.add_child(f)
	arena.effects.append(f)
	arena.sfx.play("fire")


## Latchline and ice hold it still and break off a warning, but not over and over.
func stun_for(time: float) -> void:
	if stun_wait > 0.0 or z > 0.0:
		return
	frozen_t = time
	stun_wait = time + STUN_WAIT
	_go("rest", 0.6)


func take_hit(damage: int, _push: Vector2, freeze := 0.0) -> void:
	if hp <= 0:
		return
	if z > 16.0:
		arena.add_fx("popup", position + Vector2(0, -z - 60.0), {"text": "Miss"})
		return
	hp -= damage
	arena.damage_log.append(damage)
	flash_t = 0.12
	arena.hitstop = 0.05 if damage < 4 else 0.1
	arena.shake = maxf(arena.shake, 1.0 + damage * 0.6)
	arena.sfx.play("hit")
	arena.add_fx("spark", position + Vector2(0, -24))
	if arena.show_damage:
		arena.add_fx("popup", position + Vector2(0, -70), {"text": str(damage)})
	if freeze > 0.0:
		stun_for(freeze)
	if hp <= 0:
		arena.slime_beaten(self)


func _draw() -> void:
	var up := z / FLY_HEIGHT
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.5))
	draw_circle(Vector2.ZERO, 36.0 - 10.0 * up, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO)
	# Red rings on the floor show where a spin or landing will hit.
	if state == "coil" or state == "spin":
		_danger(Vector2.ZERO, SPIN_REACH)
	elif state == "rise" or state == "glide" or state == "drop":
		_danger(fly_to - position, LAND_REACH)

	var scale_x := -look
	var stretch := Vector2.ONE
	var shiver := 0.0
	match state:
		"rest":
			stretch.y = 1.0 + sin(life_t * 3.0) * 0.015
		"breath":
			stretch.y = 1.0 + 0.05 * minf(1.0, (BREATH_TELL - state_t) * 3.0)
		"coil":
			stretch = Vector2(1.08, 0.9)
			shiver = sin(life_t * 60.0) * 1.2
		"spin":
			scale_x = cos((1.0 - state_t / SPIN_TIME) * TAU * 2.0)
			if absf(scale_x) < 0.15:
				scale_x = 0.15
		"rise", "glide":
			stretch.y = 1.0 + sin(life_t * 14.0) * 0.04
	if frozen_t > 0.0:
		shiver = 0.0
	var tint := Color.WHITE
	if flash_t > 0.0:
		tint = Color(2.6, 2.6, 2.6)
	elif frozen_t > 0.0:
		tint = Color(0.7, 1.1, 1.5)
	elif state == "coil":
		tint = Color.WHITE.lerp(Color(1.7, 0.75, 0.7), 0.5 + 0.5 * sin(life_t * 25.0))
	# The picture faces left, so looking right mirrors it.
	draw_set_transform(Vector2(shiver, -z), 0.0, Vector2(scale_x * stretch.x, stretch.y))
	if picture:
		draw_texture(picture, Vector2(-48, -102), tint)
	else:
		_placeholder(tint)
	draw_set_transform(Vector2.ZERO)
	if state == "spin":
		var a := (1.0 - state_t / SPIN_TIME) * TAU * 2.0
		for i in 10:
			var b := a - i * 0.16
			var at := Vector2.from_angle(b) * (SPIN_REACH - 8.0) + Vector2(0, -6)
			draw_circle(at, 7.0 - i * 0.55, Color(1, 0.85, 0.55, 0.9 - i * 0.08))
	elif state == "breath":
		var p := clampf(1.0 - state_t / BREATH_TELL, 0.0, 1.0)
		var mouth := Vector2(look * 16.0, -80.0)
		draw_circle(mouth, 3.0 + 7.0 * p, Color(1, 0.4, 0.15, 0.75))
		draw_circle(mouth, 1.5 + 4.0 * p, Color(1, 0.92, 0.55))
	if frozen_t > 0.0:
		for i in 3:
			var b := life_t * 4.0 + i * TAU / 3.0
			draw_circle(Vector2(cos(b) * 18.0, -108.0 + sin(b) * 5.0), 2.5, Color("ffe97a"))


## A plain blocky dragon facing left, the same size as the picture.
func _placeholder(tint: Color) -> void:
	var dark := Color("1d1a2b")
	var body := Color("2f9e8f") * tint
	var shade := Color("1f6f6b") * tint
	var belly := Color("f0d9a0") * tint
	var horn := Color("f4efe0") * tint
	for wing in [[Vector2(-14, -62), Vector2(-46, -80), Vector2(-40, -44)], [Vector2(16, -62), Vector2(46, -80), Vector2(40, -44)]]:
		draw_colored_polygon(PackedVector2Array(wing), shade)
		draw_polyline(PackedVector2Array([wing[0], wing[1], wing[2], wing[0]]), dark, 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(18, -22), Vector2(44, -8), Vector2(18, -4)]), body)
	var parts := [
		[-22, -12, 16, 14, shade], [8, -12, 16, 14, shade], [-24, -56, 48, 48, body], [-14, -50, 24, 40, belly],
		[-12, -80, 18, 28, body], [-30, -98, 38, 22, body], [-30, -84, 20, 8, belly], [2, -104, 5, 10, horn], [-8, -104, 5, 10, horn],
	]
	for p in parts:
		draw_rect(Rect2(p[0], p[1], p[2], p[3]).grow(1.0), dark)
	for p in parts:
		draw_rect(Rect2(p[0], p[1], p[2], p[3]), p[4])
	draw_rect(Rect2(-18, -93, 5, 5), Color.WHITE * tint)
	draw_rect(Rect2(-18, -92, 3, 4), dark)
	draw_line(Vector2(-29, -84), Vector2(-12, -84), dark, 1.5)


func _danger(at: Vector2, r: float) -> void:
	draw_circle(at, r, Color(1, 0.25, 0.2, 0.18))
	draw_arc(at, r, 0, TAU, 40, Color(1, 0.4, 0.3, 0.9), 1.5)
