extends "res://scripts/water_foe.gd"
## The Shard-Changed Fish, in the Deep Basin, as tough as the Tide Guardian. Kelsira comes after it. A shadow that circles in the water between the
## nine platforms, then comes up beside the one they stand on. While its eyes are open the
## Latchline can catch one, and its tongue falls out: that is what to strike. Wait too long
## and it gapes, then snaps across the platform where they stood. It hunts whoever swims.
## From half health it also pulls a row or a column of platforms under for a while.

const Tongue = preload("res://scripts/fish_tongue.gd")
const LANES := [8.5, 16.5]       # in tiles, between the columns
const CROSS := [5.0, 10.0]       # and between the rows
const DAMAGE := 3
const BAND := 15.0               # half as wide as what it snaps
const RISE := 0.55
const SNAP := 0.3
const BITE := 0.4

var origin := Vector2.ZERO       # the room's corner
var mark := -1                   # the platform it is after
var spot := Vector2.ZERO         # where it comes up
var round_i := 0
var tongue: Node2D = null
var bit := false
var wet_t := 0.0                 # how long the lead has been in the water
var dip_state := ""              # "", warn or down
var dip_t := 0.0
var dip_list := []
var dips := 0
const LIFT := Vector2(0, -10)     # its picture sits this much higher, so that its mouth is level with them

var gone := 0.0                  # the picture of its defeat


func _ready() -> void:
	full = int(F.n("fish_health"))
	hp = full
	state = "deep"
	state_t = 2.5
	position = at_tiles(LANES[0], CROSS[0])


func at_tiles(x: float, y: float) -> Vector2:
	return origin + Vector2(x, y) * arena.level.tile


func half_gone() -> bool:
	return hp * 2 <= full


func up() -> bool:
	return state in ["look", "gape", "snap", "tongue", "hgape", "bite"]


func eyes_open() -> bool:
	return state in ["look", "gape"]


func eye_spot(i: int) -> Vector2:
	return position + Vector2(side * (14.0 if i == 0 else 35.0), -9.0 - i)


func tick(dt: float) -> void:
	flash_t = maxf(0.0, flash_t - dt)
	life_t += dt
	queue_redraw()
	if hp <= 0:
		gone += dt
		return
	if ai_off:
		return
	state_t -= dt
	var hero: Node2D = arena.lead()
	wet_t = wet_t + dt if hero.swimming and able(hero) else 0.0
	_dip(hero, dt)
	_act(hero, dt)


func _act(hero: Node2D, dt: float) -> void:
	match state:
		"deep":
			var corners := [Vector2(LANES[0], CROSS[0]), Vector2(LANES[1], CROSS[0]), Vector2(LANES[1], CROSS[1]), Vector2(LANES[0], CROSS[1])]
			var c: Vector2 = corners[round_i % 4]
			if _swim_to(at_tiles(c.x, c.y), F.n("fish_speed"), dt):
				round_i += 1
			if wet_t > F.n("fish_mercy") and state_t < 1.5:
				_enter("hunt", 6.0)
			elif state_t <= 0.0 and dip_state == "" and able(hero) and not hero.swimming:
				if half_gone() and F.n("fish_dip") > 0.0 and dips * 2 < round_ups:
					_start_dip(hero)
					_enter("deep", F.n("fish_dip_warn") + F.n("fish_dip_time") + 0.6)
				else:
					_choose(hero)
					_enter("come", 5.0)
		"come":
			if wet_t > F.n("fish_mercy"):
				_enter("hunt", 6.0)
			elif _swim_to(spot, F.n("fish_speed") * 1.35, dt):
				# They may have gone on to another platform meanwhile.
				var now: int = arena.level.platform_at(arena.level.cell_of(hero.position))
				if now != mark and now >= 0 and state_t > 0.0:
					_choose(hero)
				else:
					round_ups += 1
					_enter("rise", RISE)
					arena.sfx.play("stroke")
		"rise":
			if state_t <= 0.0:
				_enter("look", F.n("fish_look") * (0.8 if half_gone() else 1.0))
				arena.sfx.play("splash")
				arena.add_fx("ripple", position, {"size": 34.0})
		"look":
			if state_t <= 0.0:
				_enter("gape", F.n("fish_gape"))
				arena.sfx.play("caw")
		"gape":
			if state_t <= 0.0:
				bit = false
				_enter("snap", SNAP)
				arena.sfx.play("slam")
				arena.shake = maxf(arena.shake, 3.0)
		"snap":
			if not bit and in_band(hero.position) and strike(hero, hero.position, 1.0, DAMAGE, Vector2(side, 0) * 120.0):
				bit = true
			if state_t <= 0.0:
				_sink()
		"tongue":
			if state_t <= 0.0:
				_drop_tongue()
				_sink()
		"sink":
			if state_t <= 0.0:
				_enter("deep", F.n("fish_deep") * (0.75 if half_gone() else 1.0))
		"hunt":
			if not hero.swimming or not able(hero):
				_enter("deep", 1.8)
				return
			position = position.move_toward(hero.position, F.n("fish_hunt") * dt)
			if position.distance_to(hero.position) < 62.0:
				_enter("hgape", F.n("fish_gape") * 0.9)
				arena.sfx.play("caw")
				arena.add_fx("ripple", position, {"size": 30.0})
		"hgape":
			if state_t > 0.2:
				dir = position.direction_to(hero.position)
			if state_t <= 0.0:
				bit = false
				_enter("bite", BITE)
				arena.sfx.play("splash")
		"bite":
			position += dir * F.n("fish_bite") * dt
			if not bit and hero.swimming and strike(hero, position, 25.0, DAMAGE, dir * 200.0):
				bit = true
			if state_t <= 0.0:
				_enter("deep", 2.2)

var round_ups := 0               # how often it came up


## Whether this spot is where it snaps: along the platform at its own height, from the water on.
func in_band(p: Vector2) -> bool:
	return absf(p.y - position.y) < BAND and (p.x - position.x) * side > -10.0 and (p.x - position.x) * side < arena.level.tile * 5.6


## The platform they stand on, and the water beside it.
func _choose(hero: Node2D) -> void:
	mark = arena.level.platform_at(arena.level.cell_of(hero.position))
	if mark < 0:
		var best := INF
		for i in 9:
			var far: float = arena.level.platform_mid(i).distance_to(hero.position)
			if far < best:
				best = far
				mark = i
	var lane := 0 if mark % 3 == 0 else 1 if mark % 3 == 2 else 0 if position.x < at_tiles(12.5, 0).x else 1
	var mid: Vector2 = arena.level.platform_mid(mark)
	spot = Vector2(at_tiles(LANES[lane], 0).x, clampf(hero.position.y, mid.y - 20.0, mid.y + 20.0))   # level with them
	side = signf(mid.x - spot.x)


## Through the water between the platforms. True once it is there.
func _swim_to(goal: Vector2, speed: float, dt: float) -> bool:
	var step := speed * dt
	var next := goal
	if absf(position.x - goal.x) > 3.0:
		var ys: Array = CROSS.map(func(y): return at_tiles(0, y).y)
		var cross: float = ys[0] if absf(position.y - ys[0]) < absf(position.y - ys[1]) else ys[1]
		next = Vector2(position.x, cross) if absf(position.y - cross) > 3.0 else Vector2(goal.x, cross)
	var before := position
	position = position.move_toward(next, step)
	if position.distance_to(before) > 0.01:
		dir = before.direction_to(position)
	return position.distance_to(goal) < 2.0


func _sink() -> void:
	_enter("sink", 0.6)
	arena.add_fx("ripple", position, {"size": 34.0})
	arena.sfx.play("splash")


func eye_caught() -> void:
	if not eyes_open():
		return
	_enter("tongue", F.n("fish_open"))
	arena.sfx.play("hurt")
	arena.shake = maxf(arena.shake, 4.0)
	tongue = Tongue.new()
	tongue.arena = arena
	tongue.fish = self
	tongue.position = Vector2(arena.level.platform_mid(mark).x - side * 17.0, position.y)
	arena.world.add_child(tongue)
	arena.slimes.append(tongue)


func _drop_tongue() -> void:
	if tongue:
		arena.slimes.erase(tongue)
		tongue.queue_free()
		tongue = null


func struck(amount: int) -> void:
	hp = maxi(0, hp - amount)
	flash_t = 0.12
	if hp <= 0:
		_drop_tongue()
		_end_dip()
		arena.fish_beaten()


# --- The platforms that go under ---

func _start_dip(hero: Node2D) -> void:
	dips += 1
	var i: int = arena.level.platform_at(arena.level.cell_of(hero.position))
	i = maxi(i, 0)
	dip_list = [i / 3 * 3, i / 3 * 3 + 1, i / 3 * 3 + 2] if dips % 2 == 1 else [i % 3, i % 3 + 3, i % 3 + 6]
	dip_state = "warn"
	dip_t = F.n("fish_dip_warn")
	for k in dip_list:
		arena.level.warned[k] = true
	arena.sfx.play("gust")
	arena.tool_display.report("The platforms tremble. Get off this %s!" % ("row" if dips % 2 == 1 else "column"))


func _dip(_hero: Node2D, dt: float) -> void:
	if dip_state == "":
		return
	dip_t -= dt
	if dip_t > 0.0:
		return
	if dip_state == "warn":
		dip_state = "down"
		dip_t = F.n("fish_dip_time")
		arena.level.warned.clear()
		arena.level.dip(dip_list, true)
		arena.sfx.play("splash")
		arena.shake = maxf(arena.shake, 3.0)
	else:
		_end_dip()
		arena.sfx.play("stroke")


func _end_dip() -> void:
	arena.level.warned.clear()
	if dip_state == "down":
		arena.level.dip(dip_list, false)
	dip_state = ""


## Leaves nothing behind when the fight stops.
func clear() -> void:
	_drop_tongue()
	_end_dip()


# --- Its pictures: eight rows of four, drawn looking right, and right and away ---

func _draw() -> void:
	if hp <= 0:
		if gone < 1.6:
			_fish(28 + mini(int(gone / 0.3), 2), Vector2(0, gone * 6.0), Color(1, 1, 1, clampf((1.6 - gone) / 0.6, 0.0, 1.0)))
		return
	if state in ["deep", "come", "hunt"] or state == "rise" and state_t > RISE * 0.5 or state == "sink" and state_t < 0.2:
		_shadow_shape()
		return
	if state == "gape":
		var k := 1.0 - state_t / F.n("fish_gape")
		var box := Rect2(Vector2(minf(0.0, side * arena.level.tile * 5.6), -BAND), Vector2(arena.level.tile * 5.6, BAND * 2.0))
		draw_rect(box, Color(1, 0.3, 0.25, 0.12 + 0.28 * k))
		draw_rect(box, Color(1, 0.4, 0.35, 0.9), false, 2.0)
	elif state == "hgape":
		draw_dashed_line(dir * 26.0, dir * (26.0 + F.n("fish_bite") * BITE), Color(1, 0.35, 0.3, 0.9), 4.0, 8.0)
	draw_set_transform(Vector2(0, 8), 0.0, Vector2(1, 0.55))
	draw_arc(Vector2.ZERO, 44.0 + sin(life_t * 4.0) * 2.0, 0, TAU, 40, Color(1, 1, 1, 0.55), 2.5)
	draw_set_transform(Vector2.ZERO)
	var ahead := Vector2.ZERO
	var i := 8 + int(life_t * 3.0) % 2
	var tint := Color.WHITE
	match state:
		"rise": i = 4 + clampi(int((1.0 - state_t / (RISE * 0.5)) * 3.0), 0, 2)
		"gape", "hgape":
			i = 12 + int(state_t < F.n("fish_gape") * 0.6)
			tint = _warned()
		"snap":
			var k := clampf(1.0 - state_t / SNAP, 0.0, 1.0)
			ahead = Vector2(side * 62.0 * sin(k * PI), 0)
			i = 16 if k < 0.2 else 17 if k < 0.75 else 18
		"bite": i = 16 if state_t > BITE * 0.8 else 17
		"tongue": i = 20 + int(life_t * 2.5) % 2
		"sink": i = 24 + clampi(int((0.6 - state_t) / 0.14), 0, 2)
	_fish(i, ahead, tint)
	for n in 2 if eyes_open() else 0:
		draw_arc(eye_spot(n) - position, 7.5 + sin(life_t * 8.0) * 1.5, 0, TAU, 20, Color(1, 0.9, 0.4, 0.9), 1.5)


## [sheet, side]. In the open water it turns toward the one it hunts.
func _sheet() -> Array:
	var free := state in ["deep", "come", "hunt", "hgape", "bite"]
	var away := free and dir.y < -0.5
	var way := signf(dir.x) if free and absf(dir.x) > 0.2 else side
	return ["shard-fish-%s-%s" % ["ne" if away else "e", "purple" if half_gone() else "blue"], way]


func _fish(frame: int, at: Vector2, tint: Color) -> void:
	var s := _sheet()
	show_art(s[0], frame, at + LIFT, s[1], tint)


## Dark in the water, and hidden where it swims under a platform.
func _shadow_shape() -> void:
	var s := _sheet()
	var what: Array = Pictures.ALL[s[0]]
	var from := Vector2(int(life_t * 5.0) % 4 * what[1].x, 0)
	var box := Rect2(-what[1] / 2.0 * Pictures.SCALE, what[1] * Pictures.SCALE)
	var t: float = arena.level.tile
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var first: Vector2i = arena.level.cell_of(position + box.position)
	var last: Vector2i = arena.level.cell_of(position + box.end)
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var middle := (Vector2(x, y) + Vector2(0.5, 0.5)) * t
			if arena.level.at(middle) != "w":
				continue
			var part := Rect2(middle - position - Vector2.ONE * t / 2.0, Vector2.ONE * t).intersection(box)
			if not part.has_area():
				continue
			var left := part.position.x - box.position.x if s[1] > 0.0 else box.end.x - part.end.x
			var cut := Rect2(from + Vector2(left, part.position.y - box.position.y) / Pictures.SCALE, part.size / Pictures.SCALE)
			if s[1] < 0.0:
				part.size.x = -part.size.x   # turned over inside the same box
			draw_texture_rect_region(what[0], part, cut)
