extends "res://scripts/dark_foe.gd"
## Stolzar in front of his throne. While he is a ghost he glides around with copies trailing him
## and nothing touches him. He throws beams, three orbs with lightning between them, and at last
## a meteor that takes so much of him that he has to walk on his own feet for a while. That is
## the moment to strike.
## From half health on there are four orbs, two beams and three smaller meteors.

const PATTERN := ["beam", "orbs", "beam", "meteor"]
const SPOTS_S := [Vector2(5, 4), Vector2(12.5, 3.4), Vector2(20, 4), Vector2(4, 8), Vector2(21, 8), Vector2(6, 11.6), Vector2(19, 11.6)]
const GLIDE := 215.0
const WALK := 34.0

var step_i := 0
var ghost := 1.0                 # 1 a ghost, 0 all there
var look_dir := Vector2.DOWN
var goal := Vector2.ZERO
var trail := []
var left := 0                    # beams or meteors still to come in this step
var sink := 0.0
var ghost_told := false
var was_late := false

# Visual timing only. Attack durations and vulnerability still use state_t.
var visual_since := 0.0
var walk_moving := false


func _ready() -> void:
	full = int(F.n("stol_hp"))
	hp = full
	no_hook = true
	goal = position
	_enter("glide", 1.0)


func _enter(next: String, time: float) -> void:
	super._enter(next, time)
	visual_since = life_t
	walk_moving = false


func busy() -> bool:
	return false


func late() -> bool:
	return hp * 2 <= full


func open() -> bool:
	return state in ["walk", "reel"]


func still(dt: float) -> void:
	life_t += dt
	ghost = move_toward(ghost, 0.0, dt * 3.0)
	queue_redraw()


func kneel() -> void:
	_enter("kneel", 99.0)
	look_dir = Vector2.DOWN
	flash_t = 0.0
	trail.clear()


func tick(dt: float) -> void:
	flash_t = maxf(0.0, flash_t - dt)
	life_t += dt
	queue_redraw()
	if ai_off:
		return
	ghost = move_toward(ghost, 0.0 if open() else 1.0, dt * 3.5)
	var trail_pose := _pose()
	trail.append([position, trail_pose[0], trail_pose[1], _visual_frame()])
	if trail.size() > 26:
		trail.pop_front()
	state_t -= dt
	_act(arena.lead(), dt)


func _act(hero: Node2D, dt: float) -> void:
	var to: Vector2 = hero.position - position
	if not state in ["walk", "reel"] and to.length() > 4.0:
		look_dir = to.normalized()
	match state:
		"glide":
			position = position.move_toward(goal, GLIDE * dt)
			if state_t <= 0.0 and position.distance_to(goal) < 2.0 and able(hero):
				_cast(hero)
		"cast":
			if left > 0 and state_t <= 0.0:
				_one_more(hero)
			elif state_t <= 0.0:
				_after_cast()
		"walk":
			# On his own feet, toward the throne.
			var home_at: Vector2 = arena._tiles(12.5, 4)
			walk_moving = position.distance_to(home_at) > 4.0
			if walk_moving:
				look_dir = position.direction_to(home_at)
				position += look_dir * WALK * dt
			else:
				look_dir = Vector2.DOWN
			if state_t <= 0.0:
				_float_on()
		"reel":
			if state_t <= 0.0:
				_float_on()


func _float_on() -> void:
	step_i = 0
	arena.sfx.play("swap")
	arena.add_fx("puff", position + Vector2(0, -20), {"tint": Color(0.8, 0.5, 1)})
	if late() and not was_late:
		was_late = true
		arena.tool_display.report("Stolzar stops smiling.")
	_glide(0.6)


func _glide(least: float) -> void:
	var hero: Node2D = arena.lead()
	var spots := SPOTS_S.map(func(s): return arena._tiles(s.x, s.y))
	spots = spots.filter(func(s): return s.distance_to(hero.position) > 96.0 and s.distance_to(position) > 40.0)
	goal = spots.pick_random() if not spots.is_empty() else arena._tiles(12.5, 3.4)
	_enter("glide", least)


func _cast(hero: Node2D) -> void:
	match PATTERN[step_i]:
		"beam":
			left = 2 if late() else 1
			_one_more(hero)
		"orbs":
			left = 0
			cast_orbs(arena, position + Vector2(0, -26), hero.position, 4 if late() else 3)
			_enter("cast", 3.4)
		"meteor":
			left = 3 if late() else 1
			_one_more(hero)


func _one_more(hero: Node2D) -> void:
	left -= 1
	if PATTERN[step_i] == "beam":
		var way := (hero.position - position).normalized()
		arena.add_hazard("beam", {"at": position + way * 12.0, "to": beam_end(way), "warn": F.n("stol_warn"), "live": 0.4, "damage": 2})
		_enter("cast", 0.55 if left > 0 else F.n("stol_warn") + 0.5)
		return
	var many: bool = late()
	var at: Vector2 = hero.position
	arena.add_hazard("meteor", {"at": at, "warn": F.n("stol_meteor"), "live": 0.5, "reach": arena.level.tile * F.n("stol_meteor_size") * (0.66 if many else 1.0), "damage": int(F.n("stol_meteor_hurts"))})
	_enter("cast", 0.75 if left > 0 else F.n("stol_meteor") + 0.3)


## As far as the wall.
func beam_end(way: Vector2) -> Vector2:
	var box: Rect2 = arena.level.screen_box(arena.screen).grow(-arena.level.tile)
	var far := 900.0
	if absf(way.x) > 0.001:
		far = minf(far, ((box.end.x if way.x > 0.0 else box.position.x) - position.x) / way.x)
	if absf(way.y) > 0.001:
		far = minf(far, ((box.end.y if way.y > 0.0 else box.position.y) - position.y) / way.y)
	return position + way * maxf(far, 20.0)


## The wyvern throws the same ones.
static func cast_orbs(where: Node2D, from: Vector2, around: Vector2, count: int) -> void:
	var box: Rect2 = where.level.screen_box(where.screen).grow(-where.level.tile - 10.0)
	var out := []
	var a0 := randf() * TAU
	for i in count:
		out.append((around + Vector2.from_angle(a0 + i * TAU / count) * 84.0).clamp(box.position, box.end))
	where.add_hazard("orbs", {"at": from, "spots": out, "warn": 0.6 + F.n("orb_faint"), "live": F.n("orb_shock"), "damage": 2})


func _after_cast() -> void:
	if PATTERN[step_i] == "meteor":
		_enter("walk", F.n("stol_walk"))
		arena.sfx.play("knock")
		if not ghost_told:
			ghost_told = true
			arena.tool_display.report("The ghost is gone from him. Strike!")
		return
	step_i = (step_i + 1) % PATTERN.size()
	_glide(0.35)


func take_hit(amount: int, push: Vector2, _freeze := 0.0) -> void:
	if state == "kneel":
		return
	if not open():
		arena.sfx.play("deny")
		arena.add_fx("spark", position - push.normalized() * 10.0 + Vector2(0, -20))
		if not told_once:
			told_once = true
			arena.tool_display.report("The blow goes through him. Wait until he walks.")
		return
	if state == "walk":
		_enter("reel", F.n("stol_open"))
	super.take_hit(amount, Vector2.ZERO)


var told_once := false


func _pose() -> Array:
	if absf(look_dir.x) > absf(look_dir.y):
		return [1, signf(look_dir.x)]
	return [0 if look_dir.y >= 0.0 else 2, 1.0]


## Keep the original direction order S/E/N. West mirrors the independently drawn E profile.
func _sheet(direction: int) -> String:
	return ["stolzar-action-s", "stolzar-action-e", "stolzar-action-n"][direction]


## All frames are on the opaque native atlases. The ghost fade/trails remain a separate
## runtime effect, so switching to the vulnerable phase does not swap to different geometry.
func _visual_frame() -> int:
	var age := maxf(0.0, life_t - visual_since)
	match state:
		"glide":
			if ghost > 0.1:
				return floori(age * 5.0) % 2
		"cast":
			var first := 2
			match PATTERN[step_i]:
				"orbs":
					first = 4
				"meteor":
					first = 6
			# _enter is also called for each additional late-phase cast: replay its tell.
			return first + (1 if age >= 0.18 else 0)
		"walk":
			if walk_moving:
				return 8 + floori(age * 7.0) % 4
		"reel":
			return 12 + (1 if age >= 0.18 else 0)
	return 14 + floori(age * 2.5) % 2


func _draw() -> void:
	var pose := _pose()
	if state == "kneel":
		var small := 1.0 - sink * 0.75
		if sink >= 1.0:
			return
		_shadow(14.0 * small)
		var kneel_frame := 2 if sink > 0.32 else (1 if life_t - visual_since > 0.35 else 0)
		var kneel_tint := Color.WHITE.lerp(Color(0.2, 0.15, 0.35), sink)
		show_art("stolzar-kneel", kneel_frame, Vector2(0, 2 + sink * 26.0), 1.0, kneel_tint, sink * 0.8, Vector2.ONE * small)
		return
	var lift := 6.0 * ghost + sin(life_t * 3.0) * 2.5 * ghost
	if ghost > 0.1:
		for i in 3:
			var n := trail.size() - 1 - (i + 1) * 7
			if n >= 0:
				var past: Array = trail[n]
				var past_at: Vector2 = past[0] - position + Vector2(sin(life_t * 2.0 + i * 2.0) * 3.0, -lift)
				show_art(_sheet(past[1]), past[3], past_at, past[2], Color(0.75, 0.55, 1.25, 0.3 * ghost * (1.0 - i * 0.25)))
	_shadow(13.0)
	var tint := Color.WHITE.lerp(Color(0.8, 0.7, 1.3, 0.45), ghost)
	if state == "cast":
		var k := 0.5 + 0.5 * sin(life_t * 14.0)
		draw_circle(Vector2(pose[1] * 10.0, -44.0 - lift), 9.0 + 4.0 * k, Color(0.85, 0.5, 1, 0.35))
		draw_circle(Vector2(pose[1] * 10.0, -44.0 - lift), 4.0 + 2.0 * k, Color(1, 0.9, 1, 0.9))
	if state == "reel":
		for n in 3:
			var a := life_t * 5.0 + n * TAU / 3.0
			draw_circle(Vector2(cos(a) * 14.0, -80.0 + sin(a) * 4.0), 2.6, Color("ffe27a"))
	show_art(_sheet(pose[0]), _visual_frame(), Vector2(0, 2 - lift), pose[1], tint)


func fallen_look() -> Array:
	return []
