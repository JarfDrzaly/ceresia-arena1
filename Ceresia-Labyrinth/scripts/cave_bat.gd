extends "res://scripts/hide_foe.gd"
## Cave Bat: hangs asleep until someone lands on its bank. It squeaks, then swoops past
## in a curve and hovers for a while. It never pushes anyone, since it lives over a drop.

const SHEET = preload("res://art/enemies/bandit-hideout/critters/cave-bat.png")
const HP := 3
const DAMAGE := 1
const HANGS := 44.0              # how high up its feet are
const FLIES := 20.0
const LOW := 9.0                 # at the bottom of the swoop
const TOUCH_BAT := 13.0
const PAST := 66.0               # it flies this far beyond

var awake := false
var from := Vector2.ZERO
var bend := Vector2.ZERO
var to_spot := Vector2.ZERO
var fly_time := 1.0
var curve := 1.0
var high := HANGS


func _init() -> void:
	hp = HP
	state = "hang"


func busy() -> bool:
	return state in ["tell", "swoop"]


func beaten_look() -> Array:
	return [SHEET, 64, Vector2(32, 56), [16, 17, 18], F.n("critter_size"), side, 0.0]


func wake(wait: float) -> void:
	if not awake:
		awake = true
		state_t = wait


## It flies, so only the edge of the room stops it.
func tick(dt: float) -> void:
	flash_t = maxf(0.0, flash_t - dt)
	life_t += dt
	queue_redraw()
	if frozen_t > 0.0:
		frozen_t -= dt
		return
	if ai_off:
		return
	state_t -= dt
	_act(arena.lead(), dt)
	var room: Rect2 = arena.level.screen_box(arena.screen).grow(-arena.level.tile * 1.3)
	position = position.clamp(room.position, room.end)


func _act(hero: Node2D, dt: float) -> void:
	match state:
		"hang", "hover":
			if state == "hover":
				high = move_toward(high, FLIES, 40.0 * dt)
				turn_to(hero)
				# Near its own bank, so that a sword can reach it.
				position = position.move_toward(home + Vector2(cos(life_t * 1.6) * 16.0, 34.0 + sin(life_t * 2.3) * 8.0), 45.0 * dt)
			if awake and state_t <= 0.0 and hero.down_t <= 0.0 and hero.fall_t <= 0.0 and arena.may_attack(self):
				_enter("tell", F.n("bat_warn"))
				arena.sfx.play("caw")
		"tell":
			turn_to(hero)
			if state_t <= 0.0:
				_aim(hero)
		"swoop":
			var k := clampf(1.0 - state_t / fly_time, 0.0, 1.0)
			var before := position
			position = from.lerp(bend, k).lerp(bend.lerp(to_spot, k), k)
			high = lerpf(LOW, maxf(high, FLIES) if k < 0.5 else FLIES, absf(k - 0.5) * 2.0)
			if absf(position.x - before.x) > 0.3:
				side = signf(position.x - before.x)
			if hero.z < T.DODGE_HEIGHT and hero.fall_t <= 0.0 and position.distance_to(hero.position) < TOUCH_BAT:
				hero.hurt(DAMAGE, Vector2.ZERO)
			if state_t <= 0.0:
				_enter("hover", F.n("bat_rest"))


## A curve through the spot where the hero is now, bending to the other side each time.
func _aim(hero: Node2D) -> void:
	from = position
	var way := from.direction_to(hero.position)
	curve = -curve
	to_spot = hero.position + way.rotated(curve * 0.8) * PAST
	bend = hero.position * 2.0 - (from + to_spot) / 2.0
	fly_time = maxf(0.55, (from.distance_to(hero.position) + PAST) / F.n("bat_speed"))
	_enter("swoop", fly_time)
	arena.sfx.play("swing")


func take_hit(damage: int, push: Vector2, freeze := 0.0) -> void:
	super.take_hit(damage, Vector2.ZERO, freeze)
	if hp <= 0:
		return
	awake = true
	# Knocked out of a swoop or off its perch, it needs a moment.
	if state != "swoop" or damage >= 2:
		_enter("hover", 0.7)


func _draw() -> void:
	_shadow(6.0)
	if state == "hang" or state == "tell" and high > FLIES + 8.0:
		var i := int(life_t * 1.5) % 2 if state == "hang" else 4 + int(life_t * 14.0) % 2
		show_cell(SHEET, 64, i, Vector2(32, 7), F.n("critter_size"), side, HANGS, tinted(state == "tell"))
	else:
		var i := 8 + int(life_t * 12.0) % 4 if state != "swoop" else 12 + int(life_t * 8.0) % 2
		show_cell(SHEET, 64, i, Vector2(32, 32), F.n("critter_size"), side, high + 4.0, tinted(state == "tell"))
	_frost()
