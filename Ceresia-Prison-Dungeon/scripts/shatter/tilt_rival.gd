extends RefCounted
## The rival. It only pushes a stick, like a player does: the board does the rest.
## It picks one orb and one hole, steers that orb there, then picks again.
## `skill` from 0 to 1 sets how fast it dares to roll, how often it looks and how well it aims.

const F = preload("res://scripts/shatter/tilt_tuning.gd")
const CELL := 6.0

var board: RefCounted
var skill := 0.5
var slack := 0.0              # below skill 0 it only gets slower between orbs
var rng := RandomNumberGenerator.new()
var orb := -1
var hole := -1
var stick := Vector2.ZERO
var look_t := 0.0
var rest_t := 0.6
var try_t := 0.0
var miss := Vector2.ZERO         # how far off it is aiming right now
var maps := {}                   # hole -> steps to it from every cell


func _init(on: RefCounted, how_good: float, rng_seed := -1) -> void:
	board = on
	skill = clampf(how_good, 0.0, 1.0)
	slack = maxf(-how_good, 0.0)
	if rng_seed >= 0:
		rng.seed = rng_seed
	else:
		rng.randomize()


func think(dt: float) -> Vector2:
	if board.done():
		return Vector2.ZERO
	if orb >= 0 and (board.home[orb] >= 0 or board.filled[hole] >= 0):
		# Got one: a breath before the next.
		orb = -1
		rest_t = (lerpf(2.8, 0.2, skill) + slack * 4.0) * rng.randf_range(0.7, 1.3)
		stick = Vector2.ZERO
	if rest_t > 0.0:
		rest_t -= dt
		return stick
	try_t += dt
	if orb < 0 or try_t > 6.0:
		_pick(try_t > 6.0)
	look_t -= dt
	if look_t <= 0.0:
		look_t = lerpf(0.3, 0.06, skill)
		var wide := lerpf(48.0, 4.0, skill)
		miss = miss.lerp(Vector2(rng.randf_range(-wide, wide), rng.randf_range(-wide, wide)), 0.35)
		_steer()
	return stick


func _pick(shuffle: bool) -> void:
	try_t = 0.0
	var best := INF
	for i in board.pos.size():
		if board.home[i] >= 0:
			continue
		for h in board.holes.size():
			if board.filled[h] >= 0:
				continue
			var far: float = _steps(h, board.pos[i]) * CELL
			if shuffle:
				far = rng.randf()          # it was stuck, so try anything else
			if far < best:
				best = far
				orb = i
				hole = h


func _steer() -> void:
	var at: Vector2 = board.pos[orb]
	var goal: Vector2 = board.holes[hole]
	var left := at.distance_to(goal)
	var aim := goal
	if not _clear(at, goal):
		aim = _corner(at)
	var fast := lerpf(36.0, 185.0, skill)
	if aim == goal:
		# Slow down in time to drop in.
		fast = minf(fast, F.n("catch_speed") * 0.7 + left * 1.2)
	var want := (aim + miss * clampf(left / 40.0, 0.45, 1.0) - at).normalized() * fast
	stick = ((want - board.vel[orb]) * 5.0 / F.n("push")).limit_length(1.0)


## The farthest cell along the way round the pillars that can be rolled to in a straight line.
func _corner(from: Vector2) -> Vector2:
	var map: Dictionary = _map(hole)
	var cell := _cell(from)
	var out := from
	for i in 60:
		var next := cell
		for d in _around():
			if map.get(cell + d, INF) < map.get(next, INF):
				next = cell + d
		if next == cell:
			break
		cell = next
		if i > 1 and not _clear(from, Vector2(cell) * CELL):
			break
		out = Vector2(cell) * CELL
	return out


func _steps(h: int, from: Vector2) -> float:
	return _map(h).get(_cell(from), 60.0)


func _cell(p: Vector2) -> Vector2i:
	return Vector2i((p / CELL).round())


func _around() -> Array:
	return [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]


func _map(h: int) -> Dictionary:
	if maps.has(h):
		return maps[h]
	var out := {_cell(board.holes[h]): 0.0}
	var line := [_cell(board.holes[h])]
	while not line.is_empty():
		var c: Vector2i = line.pop_front()
		for d in _around():
			var to: Vector2i = c + d
			var cost: float = out[c] + Vector2(d).length()
			if cost < out.get(to, INF) - 0.001 and _open(Vector2(to) * CELL):
				out[to] = cost
				line.append(to)
	maps[h] = out
	return out


func _open(p: Vector2) -> bool:
	var r := F.n("orb_size")
	if maxf(absf(p.x), absf(p.y)) > board.HALF - r:
		return false
	for q in board.pillars:
		if p.distance_to(q) < r + board.PILLAR + 1.0:
			return false
	return true


func _clear(a: Vector2, b: Vector2) -> bool:
	for q in board.pillars:
		if Geometry2D.get_closest_point_to_segment(q, a, b).distance_to(q) < F.n("orb_size") + board.PILLAR:
			return false
	return true
