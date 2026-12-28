extends "res://scripts/ice_foe.gd"
## Nunes, who hides among copies. The real one runs the fight and moves the copies too.
## Only the real one has a shadow. Hitting it makes the copies vanish and leaves it dizzy,
## which is the time to strike. Hitting a copy only makes it vanish. In hard mode it bursts into shards.
##
## appear, then over and over: split, ring, tell_throw or tell_dash and dash, ring, ...
## and once it is hit: dizzy, flee.

const SHEET = preload("res://art/enemies/ice/nunes/nunes-actions.png")
const Pictures = preload("res://scripts/pictures.gd")
const DAMAGE := 2
const ARROW_SIGHT := 900.0
const RING := 4.2                # tiles
const SPLIT := 0.7
const FLEE := 0.7
const SHARDS := 6
const SHARD_WAIT := 0.35
const DASH_LONGEST := 1.4
const THREW := 0.3               # how long the arm stays out after a throw
const HOMES: Array[Vector2] = [Vector2(6, 4), Vector2(21, 4), Vector2(6, 11), Vector2(21, 11), Vector2(13.5, 7)]

var full := 40
var real: Node2D = null          # for a copy: whose it is
var copies: Array = []
var place := 0                   # in the ring
var angle := 0.0
var middle := Vector2.ZERO
var dasher: Node2D = null
var turns := 0
var threw_t := 0.0
var going := Vector2.ZERO        # where it flees to


func _ready() -> void:
	if real:
		return
	full = int(F.n("nunes_hp"))
	hp = full
	middle = position
	_enter("appear", 1.4)


## The copies do what the real one does, so nothing but the shadow tells them apart.
func pose() -> String:
	return real.state if real else state


## How many copies there should be, and the spots to flee to.
func copy_count() -> int:
	return 4 if half_gone() else 2


func homes() -> Array[Vector2]:
	return HOMES


func half_gone() -> bool:
	return hp * 2 <= full


func everyone() -> Array:
	return [self] + copies


func tick(dt: float) -> void:
	flash_t = maxf(0.0, flash_t - dt)
	life_t += dt
	queue_redraw()
	if real or ai_off:
		return
	state_t -= dt
	threw_t = maxf(0.0, threw_t - dt)
	_act(arena.lead(), dt)


func _act(hero: Node2D, dt: float) -> void:
	match state:
		"appear":
			if state_t <= 0.0:
				_split()
		"split":
			_circle(hero, dt, 2.2)
			if state_t <= 0.0:
				_enter("ring", F.n("nunes_circle"))
		"ring":
			_circle(hero, dt, 1.0)
			if state_t <= 0.0 and hero.down_t <= 0.0:
				_begin_attack(hero)
		"tell_throw":
			for n in everyone():
				n.dir = (hero.position - n.position).normalized()
			if state_t <= 0.0:
				threw_t = THREW
				arena.sfx.play("ice")
				for n in everyone():
					arena.throw_icicle(n.position + n.dir * 12.0, n.dir)
				_enter("ring", _pause())
		"tell_dash":
			if state_t > 0.3 * F.n("nunes_warn"):
				dasher.dir = (hero.position - dasher.position).normalized()
			if state_t <= 0.0:
				arena.sfx.play("swing")
				_enter("dash", DASH_LONGEST)
		"dash":
			var blocked: bool = not dasher._slide(dasher.dir * F.n("nunes_dash") * dt)
			dasher.touch(hero, DAMAGE)
			if blocked or state_t <= 0.0:
				_enter("ring", _pause())
		"dizzy":
			if state_t <= 0.0:
				going = _far_home(hero)
				_enter("flee", FLEE)
		"flee":
			position = position.lerp(going, minf(1.0, dt * 7.0))
			if state_t <= 0.0:
				_split()


## Less time between attacks from half health on.
func _pause() -> float:
	return F.n("nunes_circle") * (0.6 if half_gone() else 1.0)


func _begin_attack(hero: Node2D) -> void:
	turns += 1
	if turns % 2 == 1:
		arena.sfx.play("knock")
		_enter("tell_throw", F.n("nunes_warn"))
		return
	var all := everyone()
	dasher = all[randi() % all.size()]
	dasher.dir = (hero.position - dasher.position).normalized()
	arena.sfx.play("knock")
	_enter("tell_dash", F.n("nunes_warn") * (0.75 if half_gone() else 1.0))


func _split() -> void:
	drop_copies()
	var count := copy_count()
	for i in count:
		var c: Node2D = get_script().new()
		c.arena = arena
		c.real = self
		c.hp = 1
		c.position = position
		c.life_t = life_t
		get_parent().add_child(c)
		arena.slimes.append(c)
		copies.append(c)
	# The real one gets any place in the ring.
	var places := range(count + 1)
	places.shuffle()
	for n in everyone():
		n.place = places.pop_back()
	angle = randf() * TAU
	arena.sfx.play("swap")
	arena.add_fx("puff", position + Vector2(0, -12), {"tint": Color(0.8, 0.97, 1)})
	_enter("split", SPLIT)


## Everyone glides toward their place in a ring that follows the hero.
func _circle(hero: Node2D, dt: float, hurry: float) -> void:
	var box: Rect2 = arena.level.screen_box(arena.level.screen_at(position)).grow(-arena.level.tile * 3.5)
	middle = middle.move_toward(hero.position.clamp(box.position, box.end), 60.0 * dt)
	var far: float = RING * arena.level.tile
	angle += F.n("nunes_ring") / far * dt
	var slots := (4 if copies.size() > 2 or half_gone() else 2) + 1
	for n in everyone():
		var to: Vector2 = middle + Vector2.from_angle(angle + n.place * TAU / slots) * Vector2(far, far * 0.8)
		n.dir = (hero.position - n.position).normalized()
		n.position = arena.collide_enemy(n.position.move_toward(to, F.n("nunes_ring") * 1.8 * hurry * dt), T.SLIME_RADIUS)


## A corner away from the hero, or the middle.
func _far_home(hero: Node2D) -> Vector2:
	var corner: Vector2 = arena.level.screen_box(arena.screen).position
	var list := homes().map(func(p): return corner + p * arena.level.tile)
	list.sort_custom(func(a, b): return a.distance_to(hero.position) > b.distance_to(hero.position))
	return list[randi() % 2]


func drop_copies() -> void:
	for c in copies:
		arena.slimes.erase(c)
		arena.add_fx("puff", c.position + Vector2(0, -12), {"tint": Color(0.8, 0.97, 1)})
		c.queue_free()
	copies.clear()


func take_hit(damage: int, _push: Vector2, _freeze := 0.0) -> void:
	if real:
		real._burst(self)
		return
	if state in ["appear", "flee"] or hp <= 0:
		return
	if state != "dizzy":
		drop_copies()
		dasher = null
		arena.sfx.play("crack")
		_enter("dizzy", F.n("nunes_dizzy"))
	super.take_hit(damage, Vector2.ZERO)


func _burst(c: Node2D) -> void:
	if not copies.has(c):
		return
	copies.erase(c)
	arena.slimes.erase(c)
	c.queue_free()
	arena.sfx.play("crack")
	arena.shake = maxf(arena.shake, 2.0)
	arena.add_fx("puff", c.position + Vector2(0, -12), {"tint": Color(0.8, 0.97, 1)})
	for i in (SHARDS if F.n("nunes_shards") > 0.0 else 0):
		var out := Vector2.from_angle((i + 0.5) * TAU / SHARDS)
		arena.throw_icicle(c.position + out * 10.0, out, SHARD_WAIT)
	if dasher == c:
		dasher = null
		_enter("ring", _pause())


# --- The picture. Only the real one casts a shadow. ---

func _draw() -> void:
	var now := pose()
	var boss: Node2D = real if real else self
	if not real:
		draw_set_transform(Vector2(0, 2), 0.0, Vector2(1, 0.45))
		draw_circle(Vector2.ZERO, 17.0, Color(0.02, 0.05, 0.2, 0.5))
		draw_set_transform(Vector2.ZERO)
	var side := signf(dir.x + 0.01)
	var tint := Color.WHITE
	var lift := 3.0 + sin(life_t * 3.0) * 1.5
	var turn := 0.0
	var frame := Vector2i(int(life_t * 6.0) % 4, 1)
	var mine: bool = now in ["tell_dash", "dash"] and boss.dasher == self
	match now:
		"appear":
			frame = Vector2i(clampi(2 - int(boss.state_t * 4.0), 0, 2), 0)
			tint.a = clampf(1.6 - boss.state_t, 0.3, 1.0)
		"split", "ring":
			if boss.threw_t > 0.0:
				frame = Vector2i(0 if boss.threw_t > THREW / 2.0 else 1, 3)
		"tell_throw":
			frame = Vector2i(0 if boss.state_t > F.n("nunes_warn") * 0.7 else 1, 2)
		"tell_dash":
			if mine:
				frame = Vector2i(0 if boss.state_t > 0.3 * F.n("nunes_warn") else 1, 4)
				tint = _warned()
				draw_dashed_line(dir * 14.0, dir * 190.0, Color(1, 0.35, 0.3, 0.9), 3.0, 7.0)
		"dash":
			if mine:
				frame = Vector2i(int(life_t * 14.0) % 2, 5)
				turn = dir.y * side * 0.5
		"dizzy":
			frame = Vector2i(int(life_t * 6.0) % 4, 6)
			lift = 0.0
		"flee":
			side = signf(boss.going.x - position.x + 0.01)
			frame = Vector2i(int(life_t * 14.0) % 3, 7)
	_picture(SHEET, Vector2i(96, 96), frame, Vector2(48, 78), F.n("nunes_size"), side, lift, tint, turn)
	if now == "tell_throw":
		# The icicle over the open hand.
		Pictures.draw(self, "icicle", Vector2(side * 13.0, -38.0 - lift), 0, Color.WHITE, -PI / 2.0)
	if now == "dizzy":
		for i in 3:
			var a := life_t * 5.0 + i * TAU / 3.0
			draw_circle(Vector2(cos(a) * 13.0, -42.0 + sin(a) * 4.0), 2.6, DARK)
			draw_circle(Vector2(cos(a) * 13.0, -42.0 + sin(a) * 4.0), 1.7, Color("ffe27a"))
