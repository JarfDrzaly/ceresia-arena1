extends "res://scripts/ice_foe.gd"
## Cinder Newt: scuttles to a new spot, puffs up, spits three embers in a line, then rests.
## The rest is the time to hit it. The red one has more health and hits harder.

const SHEET = preload("res://art/enemies/fire/cinder-newt.png")
const RED_SHEET = preload("res://art/enemies/fire/cinder-newt-red.png")
const HP := 8
const DAMAGE := 2
const RED_HP := 10
const RED_DAMAGE := 3
const SEES := 8.0                # tiles, and only with no wall in between
const SCUTTLE := 0.55
const SCUTTLE_SPEED := 105.0
const EMBERS := 3
const EMBER_GAP := 0.14
const LIKES := 4.0               # tiles it would rather keep from the hero

var red := false
var left := 0                    # embers still to spit


func _init() -> void:
	hp = HP
	state = "rest"
	state_t = 0.9


func make_red() -> void:
	red = true
	hp = RED_HP


func damage() -> int:
	return RED_DAMAGE if red else DAMAGE


func sees(hero: Node2D) -> bool:
	if hero.down_t > 0.0 or hero.fall_t > 0.0 or hero.position.distance_to(position) > SEES * arena.level.tile:
		return false
	for i in range(1, 16):
		if arena.level.solid(position.lerp(hero.position, i / 16.0)):
			return false
	return true


func _act(hero: Node2D, dt: float) -> void:
	match state:
		"rest":
			if state_t <= 0.0 and sees(hero):
				dir = _way(hero)
				_enter("lunge", SCUTTLE)
		"lunge":
			if not _slide(dir * SCUTTLE_SPEED * dt) or state_t <= 0.0:
				dir = (hero.position - position).normalized()
				_enter("tell", F.n("newt_warn"))
		"tell":
			if state_t <= 0.0:
				left = EMBERS
				_enter("spit", 0.0)
		"spit":
			if state_t <= 0.0 and left > 0:
				left -= 1
				state_t = EMBER_GAP
				arena.spit_ember(position + dir * 10.0, dir, damage())
			elif left <= 0:
				_enter("rest", F.n("newt_rest"))
	touch(hero, damage())


## To the side of the hero, a little closer or farther to keep its distance.
func _way(hero: Node2D) -> Vector2:
	var to := hero.position - position
	var side := to.orthogonal().normalized() * (1.0 if randf() < 0.5 else -1.0)
	var step := to.normalized() * clampf(to.length() / arena.level.tile - LIKES, -1.0, 1.0)
	var best := (side + step).normalized()
	for turn in [0.0, PI, PI / 2.0, -PI / 2.0]:
		var way := best.rotated(turn)
		var goal := position + way * 30.0
		if arena.collide_enemy(goal, T.SLIME_RADIUS).distance_to(goal) < 2.0:
			return way
	return best


func _draw() -> void:
	_shadow(13.0)
	var frame := Vector2i.ZERO
	var tint := Color.WHITE
	match state:
		"lunge":
			frame.x = [1, 2, 3, 2][int(life_t * 12.0) % 4]
		"tell":
			var part := 1.0 - state_t / F.n("newt_warn")
			frame = Vector2i(clampi(int(part * 4.0), 0, 3), 1)
			tint = tint.lerp(Color(1.7, 1.5, 0.9), 0.5 + 0.5 * sin(life_t * 30.0))
		"spit":
			frame = Vector2i(0 if state_t > EMBER_GAP / 2.0 else 1, 2)
		"rest":
			# Out of breath first, then ready again.
			frame = Vector2i(2 + int(life_t * 3.0) % 2, 2) if state_t > 0.3 and F.n("newt_rest") - state_t < 1.2 else Vector2i.ZERO
	var side := signf((dir.x if state != "rest" else arena.lead().position.x - position.x) + 0.01)
	_picture(RED_SHEET if red else SHEET, Vector2i(64, 64), frame, Vector2(32, 54), F.n("newt_size"), side, 0.0, tint)
	_frost()
