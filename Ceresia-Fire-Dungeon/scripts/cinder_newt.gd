extends "res://scripts/ice_foe.gd"
## Cinder Newt: scuttles to a new spot, puffs up, spits three embers in a line, then rests.
## The rest is the time to hit it. The red one has more health and hits harder.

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
	_shadow(10.0)
	var body := Color("c9302c") if red else Color("e07a3a")
	var belly := Color("ffd9a0")
	var tell := state == "tell" and frozen_t <= 0.0
	if tell:
		body = body.lerp(Color("fff0a0"), 0.4 + 0.4 * sin(life_t * 30.0))
	if flash_t > 0.0:
		body = Color.WHITE
	elif frozen_t > 0.0:
		body = Color("c9f2ff")
	var side := signf((dir.x if state != "rest" else arena.lead().position.x - position.x) + 0.01)
	var run := sin(life_t * 34.0) * 2.0 if state == "lunge" else 0.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(side, 1))
	# A long low body with a burning tail and round cheeks.
	var tail := Vector2(-15, -7 + sin(life_t * 6.0) * 1.5)
	for grow in [1.5, 0.0]:
		var tint := DARK if grow > 0.0 else body
		draw_line(Vector2(-6, -5), tail, tint, 5.0 + grow * 2.0)
		for x in [-6.0, 4.0]:
			draw_line(Vector2(x, -4), Vector2(x + run * (1.0 if x > 0.0 else -1.0), 1), DARK if grow > 0.0 else body.darkened(0.25), 3.0 + grow * 2.0)
		draw_circle(Vector2(-4, -6), 5.5 + grow, tint)
		draw_circle(Vector2(1, -6), 5.5 + grow, tint)
		draw_circle(Vector2(8, -9), (8.0 if tell else 6.2) + grow, tint)
	draw_circle(Vector2(8, -6), 4.6 if tell else 3.4, belly)
	for part in [[4.6, Color("ff5a2c")], [3.0, Color("ffb238")]]:
		var high: float = part[0] * 2.4 + sin(life_t * 14.0) * 1.5
		draw_colored_polygon(PackedVector2Array([tail + Vector2(-part[0], 1), tail + Vector2(sin(life_t * 11.0) * 2.0, -high), tail + Vector2(part[0], 1), tail + Vector2(0, 3)]), part[1])
	for x in [-6.0, -1.0]:
		draw_circle(Vector2(x, -10), 1.4, Color("5a1a20") if red else Color("8a3a1c"))
	draw_circle(Vector2(9.5, -12), 2.2, Color.WHITE)
	draw_circle(Vector2(10.2, -12), 1.2, DARK)
	draw_set_transform(Vector2.ZERO)
	_frost()
