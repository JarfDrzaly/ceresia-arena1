extends "res://scripts/dark_foe.gd"
## What Stolzar becomes. Only his upper half reaches over the broken edge: the wings, the chest,
## and a long neck. This node is where the head is. The head is out of reach over the drop, and
## comes down to rest only after it breathed fire.
## Orbs with lightning, fire on a third of the floor, a claw across it, and fire again. From half
## health on the fire takes two thirds, one after the other, and orbs come along with the claw.
## The pictures are cut from ChatGPT's approved drawing of him, until there are real ones.

const Body = preload("res://scripts/wyvern_body.gd")
const Man = preload("res://scripts/stolzar.gd")
const HEAD = preload("res://art/enemies/labyrinth/wyvern-rig/head.png")
const NECK_LINK = preload("res://art/enemies/labyrinth/wyvern-rig/neck-link.png")
const Parts = preload("res://scripts/wyvern_parts.gd")
const PATTERN := ["orbs", "fire", "claw", "fire"]
const JAW := Vector2(205, 160)   # in the head's picture, what stands on `position`
const SIZE_W := 0.667

var awake := false
var rise := 1.0
var body: Node2D
var step_i := 0
var glows := 0.0                 # fire in its throat
var goal := Vector2.ZERO
var left := 0
var turn := 1.0
var sank := false
var told := {}


func _ready() -> void:
	full = int(F.n("wyv_hp"))
	hp = full
	no_hook = true
	body = Body.new()
	body.boss = self
	arena.level.add_sibling(body)
	goal = position
	begin()


func _exit_tree() -> void:
	if is_instance_valid(body):
		body.queue_free()


func begin() -> void:
	awake = true
	_enter("hover", 1.4)


func beaten() -> void:
	awake = false
	flash_t = 0.0
	_enter("fall", 99.0)


func busy() -> bool:
	return false


func open() -> bool:
	return state == "rest"


func late() -> bool:
	return hp * 2 <= full


func box() -> Rect2:
	return arena.level.screen_box(arena.screen)


## The broken edge.
func edge() -> float:
	return box().position.y + arena.level.tile


func third(i: int) -> Rect2:
	var t: float = arena.level.tile
	return Rect2(box().position + Vector2(1 + i * 8, 1) * t, Vector2(8, 6) * t)


func third_of(p: Vector2) -> int:
	return clampi(int((p.x - box().position.x - arena.level.tile) / (8.0 * arena.level.tile)), 0, 2)


func still(dt: float) -> void:
	life_t += dt
	flash_t = maxf(0.0, flash_t - dt)
	if state != "fall" or rise < 1.0:
		position = _up_at(arena.lead().position.x) + Vector2(0, (1.0 - rise) * 200.0)
		side = 1.0 if arena.lead().position.x > position.x else -1.0
	queue_redraw()
	body.queue_redraw()


func tick(dt: float) -> void:
	flash_t = maxf(0.0, flash_t - dt)
	life_t += dt
	queue_redraw()
	body.queue_redraw()
	if ai_off:
		return
	state_t -= dt
	_act(arena.lead(), dt)


## Where the head hangs while it is over the drop.
func _up_at(x: float) -> Vector2:
	var mid := box().get_center().x
	return Vector2(clampf(x, mid - 215.0, mid + 215.0), edge() - 22.0 + sin(life_t * 1.8) * 5.0)


func _tell(words: String) -> void:
	if not told.has(words):
		told[words] = true
		arena.tool_display.report(words)


func _act(hero: Node2D, dt: float) -> void:
	glows = move_toward(glows, 1.0 if state == "fire" else 0.0, dt * 2.0)
	match state:
		"hover":
			position = position.move_toward(_up_at(lerpf(box().get_center().x, hero.position.x, 0.8)), 170.0 * dt)
			_look(hero.position)
			if state_t <= 0.0 and able(hero):
				_begin(hero)
		"orbs":
			position = position.move_toward(_up_at(position.x), 60.0 * dt)
			if state_t <= 0.0:
				_next()
		"claw":
			position = position.move_toward(_up_at(box().get_center().x), 120.0 * dt)
			if state_t <= 0.0:
				_next()
		"fire":
			position = position.move_toward(goal, 260.0 * dt)
			_look(goal + Vector2(0, 80))
			if state_t <= 0.0:
				left -= 1
				if left > 0:
					_breathe(hero)
				else:
					goal = Vector2(goal.x, edge() + 62.0)
					_enter("lower", 0.75)
		"lower":
			position = position.move_toward(goal, 230.0 * dt)
			if state_t <= 0.0:
				_enter("rest", F.n("wyv_rest"))
				arena.sfx.play("slam")
				arena.shake = maxf(arena.shake, 4.0)
				_tell("Its head is on the floor. Strike!")
		"rest":
			if state_t <= 0.0:
				_next()


func _look(at: Vector2) -> void:
	if absf(at.x - position.x) > 14.0:
		side = signf(at.x - position.x)


func _next() -> void:
	step_i = (step_i + 1) % PATTERN.size()
	_enter("hover", 0.7 if late() else 1.0)


func _begin(hero: Node2D) -> void:
	match PATTERN[step_i]:
		"orbs":
			Man.cast_orbs(arena, position + Vector2(side * 20.0, -10), hero.position, 4 if late() else 3)
			_enter("orbs", 0.6 + F.n("orb_faint") + F.n("orb_shock") * 0.8)
		"claw":
			turn = -turn
			var t: float = arena.level.tile
			var y: float = clampf(hero.position.y - 1.5 * t, box().position.y + t, box().position.y + 4.0 * t)
			arena.add_hazard("claw", {"box": Rect2(box().position.x + t, y, 24.0 * t, 3.0 * t), "warn": F.n("wyv_claw"), "live": 0.75, "damage": 3, "turn": turn})
			if late():
				Man.cast_orbs(arena, position + Vector2(side * 20.0, -10), hero.position, 3)
				_enter("claw", 3.4)
			else:
				_enter("claw", F.n("wyv_claw") + 1.0)
			_tell("The claw! Jump it, or get out of its way.")
		"fire":
			left = 2 if late() else 1
			_breathe(hero)


func _breathe(hero: Node2D) -> void:
	var i := third_of(hero.position)
	goal = Vector2(third(i).get_center().x, edge() - 8.0)
	arena.add_hazard("fire", {"box": third(i), "at": goal, "warn": F.n("wyv_fire"), "live": 0.9, "damage": 4})
	_enter("fire", F.n("wyv_fire") + 0.3 if left > 1 else F.n("wyv_fire") + 0.55)
	_tell("A third of the floor glows. Get off it!")


func take_hit(amount: int, push: Vector2, _freeze := 0.0) -> void:
	if state != "rest":
		if state != "fall":
			arena.sfx.play("deny")
		return
	super.take_hit(amount, Vector2.ZERO * push.x)


func _draw() -> void:
	if state == "rest" or state == "lower":
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.4))
		draw_circle(Vector2.ZERO, 46.0, Color(0, 0, 0, 0.35))
		draw_set_transform(Vector2.ZERO)
	if rise >= 1.0:
		_neck()
	else:
		_rising()
		return
	var tint := Color(4, 4, 4) if flash_t > 0.0 else Color.WHITE
	var bob := sin(life_t * 2.0) * (1.0 if state == "rest" else 3.0)
	var lean := 0.12 * side if state == "rest" else sin(life_t * 1.3) * 0.04
	draw_set_transform(Vector2(0, bob), lean, Vector2(side, 1) * SIZE_W)
	draw_texture(HEAD, -JAW, tint)
	draw_set_transform(Vector2.ZERO)
	if glows > 0.05:
		var mouth := Vector2(side * 28.0, -20.0 + bob)
		draw_circle(mouth, 20.0 * glows, Color(0.8, 0.35, 1, 0.35))
		draw_circle(mouth, 10.0 * glows + 2.0 * sin(life_t * 20.0), Color(1, 0.85, 1, 0.9))
	var fire_on: bool = state == "fire" and arena.hazards.any(func(n): return n.kind == "fire" and n.t >= n.warn)
	if fire_on:
		var from := Vector2(side * 28.0, -18.0 + bob)
		for i in 9:
			var k := fposmod(life_t * 2.6 + i / 9.0, 1.0)
			draw_circle(from + Vector2(side * 30.0 * k + sin(i * 2.0) * 34.0 * k, 85.0 * k), 6.0 + 20.0 * k, Color(0.75, 0.35 + 0.4 * (1.0 - k), 1, 0.6 * (1.0 - k)))
	if state == "rest":
		for n in 3:
			var a := life_t * 4.0 + n * TAU / 3.0
			draw_circle(Vector2(cos(a) * 26.0 - side * 14.0, -118.0 + sin(a) * 7.0), 3.4, Color("ffe27a"))


## Coming up, or going down: only what is above the edge shows.
func _rising() -> void:
	var shows: float = clampf((edge() - position.y) / SIZE_W + JAW.y, 0.0, HEAD.get_height())
	if shows > 1.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(side, 1) * SIZE_W)
		draw_texture_rect_region(HEAD, Rect2(-JAW, Vector2(HEAD.get_width(), shows)), Rect2(0, 0, HEAD.get_width(), shows))
		draw_set_transform(Vector2.ZERO)


## From the chest up in a bow and down to the head.
func _neck() -> void:
	var from: Vector2 = body.neck_base() - position
	var to := Vector2(-side * 58.0, -30.0)
	var bow := (from + to) / 2.0 + Vector2(-side * 34.0, -34.0 if not state in ["rest", "lower"] else -6.0)
	var thick := lerpf(25.0, 30.0, clampf((from.distance_to(to) - 90.0) / 90.0, 0.0, 1.0))
	if from.distance_to(to) < 150.0:
		bow = from.lerp(to, 0.5) + Vector2(side * 10.0, -4)
	# Link art follows the existing curved neck anchors. Draw farther segments before the
	# head; sprites overlap so the joint remains closed while it tracks or lowers.
	var count := clampi(int(ceil(from.distance_to(to) / 21.0)), 4, 12)
	var tint := Color(4, 4, 4) if flash_t > 0.0 else Color.WHITE
	for i in count:
		var k0 := i / float(count)
		var k1 := (i + 1) / float(count)
		var a := from.lerp(bow, k0).lerp(bow.lerp(to, k0), k0)
		var b := from.lerp(bow, k1).lerp(bow.lerp(to, k1), k1)
		var wide := lerpf(thick, minf(thick, 21.0) - 2.0, (k0 + k1) * 0.5)
		Parts.link(self, NECK_LINK, a, b, wide * 2.1, wide * 0.65, tint)


func fallen_look() -> Array:
	return []

