extends "res://scripts/nature_foe.gd"
## Kaspien, the old druid of the Grove Throne. He stands on a raised stone, where nobody reaches
## him, and turns everything away. After two attacks he sinks into the floor and digs after them.
## Star Volcano reaches him there: it throws him out, and then he is dazed for a moment.
##
## wait, hop, stand, then spikes or skulls, hop ... sink, dig, rumble, burst, and over again.
## From half health on two lanes of spikes come at once, and two Pebble Golems help him.

const LANE := 36.0               # half of three tiles
const BURST := 27.0
const SKULL := 11.0
const TINT := Color("6fd07a")

var on: RefCounted = null        # the stone he stands on
var casts := 0
var plan := "spikes"
var lanes_at := []               # each [from, to]
var run_t := -1.0                # how far the spikes have come, in seconds
var spike_hit := false
var skulls := []                 # each [where, which way, seconds]
var to_shoot := 0
var hop_from := Vector2.ZERO
var hop_to := Vector2.ZERO
var mounds := []                 # his trail
var side_x := 1.0
var sunk := 0.0                  # 0 up here, 1 all the way in the floor. Only for the picture.
var helped := false
var gone := false


func _ready() -> void:
	full = int(F.n("kas_hp"))
	hp = full
	no_hook = true
	width = 9.0
	_enter("wait", 1.0)


func busy() -> bool:
	return false


func under() -> bool:
	return state in ["sink", "dig", "rumble"]


func late() -> bool:
	return hp * 2 <= full


func dazed() -> bool:
	return state == "dazed"


func tick(dt: float) -> void:
	flash_t = maxf(0.0, flash_t - dt)
	life_t += dt
	frozen_t = 0.0
	knock = Vector2.ZERO
	queue_redraw()
	if gone:
		return
	high = arena.level.tall(position) and not under()
	var hero: Node2D = arena.lead()
	_fly(hero, dt)
	_run_spikes(hero, dt)
	for m in mounds.duplicate():
		m[1] -= dt
		if m[1] <= 0.0:
			mounds.erase(m)
	if ai_off:
		return
	state_t -= dt
	_act(hero, dt)


func _stone_mid(b: RefCounted) -> Vector2:
	return (Vector2(b.box.position) + Vector2(b.box.size) / 2.0) * arena.level.tile


## The raised stone that stays up longest, away from the one he is on and from the lead.
func _next_stone() -> RefCounted:
	var best: RefCounted = null
	var most := -INF
	for b in arena.level.risers:
		if b.room != arena.level.THRONE or not b.up or b == on or arena.level.stays(b.kind) < 2.9:
			continue
		var mid := _stone_mid(b)
		var much: float = randf() * 60.0 + minf(140.0, mid.distance_to(arena.lead().position))
		if arena.level.riser_at(arena.lead().position) != b and much > most:
			most = much
			best = b
	return best


func _hop(to: Vector2) -> void:
	hop_from = position
	hop_to = to
	side_x = signf(to.x - position.x + 0.01)
	_enter("hop", 0.45)
	arena.sfx.play("jump")


func _act(hero: Node2D, dt: float) -> void:
	match state:
		"wait":
			if state_t > 0.0 or not able(hero):
				return
			var b := _next_stone()
			if b != null:
				on = b
				_hop(_stone_mid(b))
		"hop":
			var k := clampf(1.0 - state_t / 0.45, 0.0, 1.0)
			position = hop_from.lerp(hop_to, k)
			z = sin(k * PI) * 26.0
			if state_t <= 0.0:
				z = 0.0
				_enter("stand", 0.35)
		"stand":
			side_x = signf(hero.position.x - position.x + 0.01)
			if state_t <= 0.0 and able(hero):
				if casts % 2 == 0:
					_mark(hero)
					_enter("spikes", F.n("kas_warn"))
				else:
					to_shoot = 3
					_enter("skulls", 0.6)
				casts += 1
				arena.sfx.play("ready")
		"spikes":
			if state_t <= 0.0:
				run_t = 0.0
				spike_hit = false
				arena.sfx.play("slam")
				_done()
		"skulls":
			if state_t <= 0.0:
				_shoot(hero)
				to_shoot -= 1
				if to_shoot > 0:
					state_t = 0.4
				else:
					_done()
		"after":
			if state_t <= 0.0:
				if casts % 2 == 0:
					_enter("sink", 0.6)
					arena.sfx.play("crack")
				else:
					_enter("wait", 0.0)
		"sink":
			sunk = 1.0 - clampf(state_t / 0.6, 0.0, 1.0)
			if state_t <= 0.0:
				# Off the stone and under it.
				on = null
				_enter("dig", F.n("kas_dig") - 1.0)
				arena.tool_display.report("Kaspien digs under the floor!")
				if late():
					arena.kaspien_calls()
		"dig":
			_chase(hero, F.n("kas_mound"), dt)
			if state_t <= 0.0:
				_enter("rumble", 1.0)
				arena.sfx.play("gust")
		"rumble":
			if state_t > 0.45:
				_chase(hero, F.n("kas_mound"), dt)
			arena.shake = maxf(arena.shake, 2.0)
			if state_t <= 0.0:
				_burst(hero)
		"burst":
			sunk = 0.0
			if state_t <= 0.0:
				_enter("wait", 0.2)
		"dazed":
			sunk = 0.0
			z = maxf(0.0, z - 90.0 * dt)
			if state_t <= 0.0:
				z = 0.0
				_enter("wait", 0.2)


func _done() -> void:
	_enter("after", 0.7)


func _chase(hero: Node2D, speed: float, dt: float) -> void:
	var to: Vector2 = hero.position - position
	if to.length() > 3.0:
		var next: Vector2 = position + to.normalized() * minf(speed * dt, to.length())
		position = arena.keep_big(next, "~", width)
	if mounds.is_empty() or mounds[-1][0].distance_to(position) > 13.0:
		mounds.append([position, 1.4])


func _burst(hero: Node2D) -> void:
	_enter("burst", 0.7)
	arena.shake = maxf(arena.shake, 7.0)
	arena.sfx.play("slam")
	arena.add_fx("slam", position, {"size": BURST})
	arena.leave("digging-burst", position, 0, 2, {"size": 1.4})
	for i in 7:
		arena.add_fx("puff", position + Vector2.from_angle(i * TAU / 7.0) * 18.0, {"tint": Color(0.86, 0.66, 0.46)})
	if able(hero) and hero.safe_t <= 0.0 and hero.position.distance_to(position) < BURST:
		hero.hurt(3, position.direction_to(hero.position) * 220.0)


# --- Spikes ---

## From him through the lead to the wall, and in the second half another one across it.
func _mark(hero: Node2D) -> void:
	var box: Rect2 = arena.level.screen_box(arena.screen).grow(-arena.level.tile)
	var dir := position.direction_to(hero.position)
	lanes_at = [[position, _edge(position, dir, box)]]
	if late():
		var over := dir.orthogonal()
		lanes_at.append([_edge(hero.position, -over, box), _edge(hero.position, over, box)])


func _edge(from: Vector2, dir: Vector2, box: Rect2) -> Vector2:
	var p := from
	while box.has_point(p + dir * 6.0):
		p += dir * 6.0
	return p


func _run_spikes(hero: Node2D, dt: float) -> void:
	if run_t < 0.0:
		return
	run_t += dt
	var far: float = run_t * F.n("kas_spikes")
	var last := 0.0
	for lane_of in lanes_at:
		var dir: Vector2 = lane_of[0].direction_to(lane_of[1])
		var to: Vector2 = hero.position - lane_of[0]
		var along := to.dot(dir)
		last = maxf(last, lane_of[0].distance_to(lane_of[1]))
		# Raised stones keep them safe, a jump doesn't.
		if not spike_hit and not arena.high and able(hero) and hero.safe_t <= 0.0 and along > 0.0 and along < far and along > far - 70.0 and absf(to.cross(dir)) < LANE:
			spike_hit = true
			hero.hurt(2, dir.orthogonal() * signf(dir.cross(to) + 0.01) * 160.0)
	if far > last + 80.0:
		run_t = -1.0
		lanes_at = []


# --- Skulls ---

func _shoot(hero: Node2D) -> void:
	var from := position + Vector2(0, -4)
	skulls.append([from, from.direction_to(hero.position), 0.0, on])
	arena.sfx.play("fire")


func _fly(hero: Node2D, dt: float) -> void:
	for s in skulls.duplicate():
		s[2] += dt
		s[0] += s[1] * F.n("kas_skull") * dt
		var l: Node2D = arena.level
		var b: RefCounted = l.riser_at(s[0])
		var stopped: bool = l.solid(s[0]) or b != null and b.up and b != s[3] or s[2] > 8.0
		if strike_shot(hero, s[0]):
			stopped = true
		if stopped:
			arena.leave("green-skull", s[0] + Vector2(0, -10), 3, 5, {"speed": 12.0, "size": 1.3})
			skulls.erase(s)


func strike_shot(hero: Node2D, at: Vector2) -> bool:
	if not able(hero) or hero.safe_t > 0.0 or hero.z >= T.DODGE_HEIGHT or hero.position.distance_to(at) > SKULL:
		return false
	hero.hurt(2, at.direction_to(hero.position) * 140.0)
	return true


# --- Being hit ---

func take_hit(amount: int, push: Vector2, _freeze := 0.0) -> void:
	if gone:
		return
	if under():
		if arena.hit_by == "volcano":
			_thrown_out()
			super.take_hit(amount, Vector2.ZERO)
		return
	if not dazed():
		turn_away(push)
		arena.kaspien_guarded()
		return
	super.take_hit(amount, Vector2.ZERO)


func _thrown_out() -> void:
	sunk = 0.0
	z = 24.0
	_enter("dazed", F.n("kas_daze"))
	arena.shake = maxf(arena.shake, 6.0)
	arena.sfx.play("crack")
	arena.leave("digging-burst", position, 0, 2, {"size": 1.4})
	for i in 7:
		arena.add_fx("puff", position + Vector2.from_angle(i * TAU / 7.0) * 14.0, {"tint": Color(0.86, 0.66, 0.46)})
	arena.tool_display.report("The star throws him out of the ground! Strike!")


## After the last blow he stays, for the scene.
func give_up() -> void:
	gone = true
	flash_t = 0.0
	state = "kneel"
	z = 0.0
	sunk = 0.0
	skulls.clear()
	lanes_at = []
	run_t = -1.0
	mounds.clear()


# --- Picture ---

func fall_apart() -> void:
	pass


func _draw() -> void:
	for m in mounds:
		Pictures.draw(self, "digging-mound", m[0] - position + Vector2(0, 2), 0, Color(0.85, 0.85, 0.85, clampf(m[1], 0.0, 1.0)), 0.0, Vector2.ONE * clampf(m[1], 0.35, 0.9))
	for l in lanes_at:
		_draw_lane(l)
	if state in ["dig", "rumble"]:
		var wob := Vector2(sin(life_t * 45.0) * 1.5, 0)
		if state == "rumble":
			ring(Vector2.ZERO, BURST, 1.0 - state_t)
		Pictures.draw(self, "digging-mound", wob + Vector2(0, 3), int(life_t * 9.0) % 4, Color.WHITE, 0.0, Vector2.ONE * 1.5)
	else:
		var way := Vector2.DOWN
		if state in ["stand", "spikes", "skulls", "after"]:
			way = position.direction_to(arena.lead().position)
		elif state == "hop":
			way = hop_from.direction_to(hop_to)
		draw_kaspien(self, Vector2(0, -z), state, way, sunk, life_t, state_t, tone())
	for s in skulls:
		var at: Vector2 = s[0] - position + Vector2(0, -10)
		draw_circle(at, 10.0 + sin(s[2] * 12.0), Color(TINT, 0.35))
		Pictures.draw(self, "green-skull", at, int(s[2] * 8.0) % 3, Color.WHITE, 0.0, Vector2.ONE * 1.15)


func _draw_lane(l: Array) -> void:
	var from: Vector2 = l[0] - position
	var to: Vector2 = l[1] - position
	var dir := from.direction_to(to)
	var long := from.distance_to(to)
	if run_t < 0.0:
		lane(from, to, LANE, 1.0 - state_t / F.n("kas_warn"))
		for i in int(long / 26.0):
			Pictures.draw(self, "stone-spike", from + dir * (i * 26.0 + 13.0) + dir.orthogonal() * (i % 3 - 1) * 20.0, int(state_t < 0.5), Color(1, 1, 1, 0.8))
		return
	var far: float = run_t * F.n("kas_spikes")
	var rows := []
	for k in 6:
		var along := far - k * 14.0
		if along < 0.0 or along > long:
			continue
		for i in 5:
			rows.append([from + dir * along + dir.orthogonal() * (i - 2) * 15.0, [2, 3, 3, 3, 4, 5][k]])
	rows.sort_custom(func(a, b): return a[0].y < b[0].y)
	for r in rows:
		Pictures.draw(self, "stone-spike", r[0], r[1])


## `how` is what he does, `deep` how far he is in the floor, `size` is for the scene.
static func draw_kaspien(c: CanvasItem, at: Vector2, how: String, way: Vector2, deep: float, t: float, left: float, tint := Color.WHITE, size := 1.0) -> void:
	if deep >= 1.0:
		return
	c.draw_set_transform(at, 0.0, Vector2(1, 0.42) * size)
	c.draw_circle(Vector2.ZERO, 14.0, Color(0, 0, 0, 0.3))
	c.draw_set_transform(Vector2.ZERO)
	var frame := int(t * 2.5) % 2
	match how:
		"hop": frame = 7 + clampi(int((0.45 - left) / 0.15), 0, 2)
		"spikes": frame = 2 + int(left < 0.5)
		"skulls": frame = 4 + int(t * 7.0) % 3
		"burst": frame = 13 + clampi(int((0.7 - left) / 0.15), 0, 2)
		"dazed": frame = 18 + int(t * 3.0) % 2
		"kneel": frame = 18
	if deep > 0.0:
		frame = 10 + mini(2, int(deep * 3.0))
	var facing := facing_of(way)
	Pictures.draw(c, "kaspien-" + facing[0], at, frame, tint, 0.0, Vector2(facing[1], 1) * size)
	if how == "dazed":
		for i in 3:
			var a := t * 5.0 + i * TAU / 3.0
			c.draw_circle(at + Vector2(cos(a) * 14.0, -38 + sin(a) * 4.0), 2.6, INK)
			c.draw_circle(at + Vector2(cos(a) * 14.0, -38 + sin(a) * 4.0), 1.8, Color("ffe27a"))
