extends Node2D
## Builds a level from the characters in a text file, moves its platforms, runs
## its wind, and draws it all with placeholder tiles.
##
##   #  wall     .  ground   ~  pit       S  start
##   O  broad platform (a block of O's is one platform)     o  narrow platform
##   ,  shallow water        w  deep water, calm            >  deep water, current going east
##   =  ice      %  resin    v  wind lane C  cover pillar
##   M  Mothlight upgrade    H  Heart Amulet chest
## Lines starting with ROW and empty lines are skipped.

const F = preload("res://scripts/foundry_tuning.gd")
const DEEP := "w>"
const SOLID := "#CX"          # X is a shut door, see door_level.gd
const PIT := "~Oo"           # platforms hang over a pit
const KNOWN := "#.~SOo,w>=%vCMH"


## One moving platform. Circles around its home and turns, carrying whoever stands on it.
class Deck extends RefCounted:
	var home := Vector2.ZERO
	var broad := false
	var at := Vector2.ZERO
	var turn := 0.0
	var orbit_angle := 0.0
	var last_at := Vector2.ZERO
	var last_turn := 0.0

	func kind() -> String:
		return "broad" if broad else "narrow"

	func half() -> float:
		return F.n(kind() + "_size") / 2.0

	func place() -> void:
		at = home + Vector2.from_angle(orbit_angle) * F.n(kind() + "_orbit")

	func step(dt: float) -> void:
		last_at = at
		last_turn = turn
		orbit_angle = fmod(orbit_angle + TAU / F.n(kind() + "_period") * dt, TAU)
		turn += deg_to_rad(F.n(kind() + "_spin")) * dt
		place()

	func holds(p: Vector2) -> bool:
		var q := (p - at).rotated(-turn).abs()
		return q.x <= half() and q.y <= half()

	## Where a point standing on the platform was taken by the last step.
	func carry(p: Vector2) -> Vector2:
		return at + (p - last_at).rotated(turn - last_turn)


var path := "res://data/levels/trial_foundry.txt"
var known := KNOWN            # a level with more kinds of tile adds them here
var needs := ["S", "H", "M"]
var rows := PackedStringArray()
var tile := 24.0
var grid := Vector2i.ZERO
var start := Vector2.ZERO
var chest := Vector2.ZERO
var mothlight := Vector2.ZERO
var found := {}               # how many of S, H and M the map has
var problems := PackedStringArray()
var decks: Array[Deck] = []
var lanes: Array[Rect2i] = [] # wind lanes from west to east, in tiles
var wind_clock := 0.0
var age := 0.0

var moving: Node2D
var walls: Node2D


func _init() -> void:
	moving = Node2D.new()
	moving.draw.connect(_draw_moving)
	add_child(moving)
	walls = Node2D.new()
	walls.draw.connect(_draw_walls)
	add_child(walls)


# --- Reading the map ---

func load_map() -> void:
	parse(FileAccess.get_file_as_string(path))


func parse(text: String) -> void:
	tile = F.n("tile")
	rows = PackedStringArray()
	problems = PackedStringArray()
	found = {}
	for c in needs:
		found[c] = 0
	decks.clear()
	lanes.clear()
	for line in text.split("\n"):
		line = line.strip_edges(false, true)
		if line == "" or line.begins_with("ROW"):
			continue
		rows.append(line)
	var wide := 0
	for r in rows:
		wide = maxi(wide, r.length())
	grid = Vector2i(wide, rows.size())
	for y in grid.y:
		if rows[y].length() != wide:
			problems.append("Map row %d is %d wide, not %d. The rest is filled with wall." % [y + 1, rows[y].length(), wide])
			rows[y] = rows[y].rpad(wide, "#")
		for x in wide:
			var c := rows[y][x]
			var spot := middle(Vector2i(x, y))
			if not known.contains(c):
				problems.append("Unknown character '%s' in map row %d, column %d. Treated as ground." % [c, y + 1, x + 1])
			if found.has(c):
				found[c] += 1
			match c:
				"S": start = spot
				"H": chest = spot
				"M": mothlight = spot
	for c in found:
		if found[c] != 1:
			problems.append("The map has %d of '%s', it needs exactly one." % [found[c], c])
	if found.get("S", 0) == 0:
		start = middle(Vector2i(1, 1))
	_find_decks()
	_find_lanes()
	for line in problems:
		push_warning(line)
	queue_redraw()
	walls.queue_redraw()


## Touching O's make one broad platform in their middle. Every o is its own narrow one.
func _find_decks() -> void:
	var seen := {}
	for y in grid.y:
		for x in grid.x:
			var cell := Vector2i(x, y)
			var c := rows[y][x]
			if seen.has(cell) or not (c == "O" or c == "o"):
				continue
			seen[cell] = true
			var group: Array[Vector2i] = [cell]
			var i := 0
			while c == "O" and i < group.size():
				for side in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var next: Vector2i = group[i] + side
					if not seen.has(next) and tile_at(next) == "O":
						seen[next] = true
						group.append(next)
				i += 1
			var d := Deck.new()
			for g in group:
				d.home += middle(g) / group.size()
			d.broad = c == "O"
			d.orbit_angle = decks.size() * 1.3
			d.place()
			d.last_at = d.at
			decks.append(d)


func _find_lanes() -> void:
	for x in grid.x:
		var top := -1
		var bottom := -1
		for y in grid.y:
			if rows[y][x] == "v":
				top = y if top < 0 else top
				bottom = y
		if top < 0:
			continue
		if not lanes.is_empty() and lanes[-1].end.x == x:
			lanes[-1] = lanes[-1].merge(Rect2i(x, top, 1, bottom - top + 1))
		else:
			lanes.append(Rect2i(x, top, 1, bottom - top + 1))


# --- Asking about the map ---

func size() -> Vector2:
	return Vector2(grid) * tile


func cell_of(p: Vector2) -> Vector2i:
	return Vector2i((p / tile).floor())


func middle(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * tile


func tile_at(cell: Vector2i) -> String:
	if cell.x < 0 or cell.y < 0 or cell.x >= grid.x or cell.y >= grid.y:
		return "#"
	return rows[cell.y][cell.x]


func at(p: Vector2) -> String:
	return tile_at(cell_of(p))


func solid(p: Vector2) -> bool:
	return SOLID.contains(at(p))


func is_pit(p: Vector2) -> bool:
	return PIT.contains(at(p))


func is_deep(p: Vector2) -> bool:
	return DEEP.contains(at(p))


## Firm, still ground to come back to after a fall. Ice, wind lanes, deep water and
## platforms don't count: coming back there could drop the hero straight in again.
func is_safe(p: Vector2) -> bool:
	return not (SOLID + PIT + DEEP + "=v").contains(at(p))


func deck_at(p: Vector2) -> Deck:
	if is_pit(p):
		for d in decks:
			if d.holds(p):
				return d
	return null


## Pushes a circle out of solid tiles. `extra` adds characters that count as solid.
func push_out(p: Vector2, r: float, extra := "") -> Vector2:
	var cell := cell_of(p)
	# Sides before corners, so sliding along a wall doesn't catch on its joints.
	for off in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		var c: Vector2i = cell + off
		if not (SOLID + extra).contains(tile_at(c)):
			continue
		var box := Rect2(Vector2(c) * tile, Vector2(tile, tile))
		if off == Vector2i.ZERO:
			p = _leave_box(p, r, c, extra)
			continue
		var near := p.clamp(box.position, box.end)
		var away := p - near
		if away.length() < r and away.length() > 0.001:
			p = near + away.normalized() * r
	return p


## For a point already inside a solid tile: out through the closest open side.
func _leave_box(p: Vector2, r: float, c: Vector2i, extra: String) -> Vector2:
	var box := Rect2(Vector2(c) * tile, Vector2(tile, tile))
	var best := p
	var best_d := INF
	for side in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if (SOLID + extra).contains(tile_at(c + side)):
			continue
		var q := p
		match side:
			Vector2i.LEFT: q.x = box.position.x - r
			Vector2i.RIGHT: q.x = box.end.x + r
			Vector2i.UP: q.y = box.position.y - r
			Vector2i.DOWN: q.y = box.end.y + r
		if p.distance_to(q) < best_d:
			best_d = p.distance_to(q)
			best = q
	return best


# --- Wind ---

func lane_at(p: Vector2) -> int:
	if at(p) != "v":
		return -1
	var cell := cell_of(p)
	for i in lanes.size():
		if lanes[i].has_point(cell):
			return i
	return -1


## [phase, how far through it from 0 to 1]. Each lane runs a little behind the one before.
func wind(lane: int) -> Array:
	var warn := F.n("wind_warn")
	var gust := F.n("wind_gust")
	var calm := F.n("wind_calm")
	var t := fposmod(wind_clock - lane * F.n("wind_stagger"), warn + gust + calm)
	if t < warn:
		return ["warning", t / warn]
	if t < warn + gust:
		return ["gust", (t - warn) / gust]
	return ["calm", (t - warn - gust) / calm]


func wind_push(p: Vector2) -> Vector2:
	var lane := lane_at(p)
	if lane >= 0 and wind(lane)[0] == "gust":
		return Vector2.DOWN * F.n("wind_force")
	return Vector2.ZERO


func step(dt: float) -> void:
	age += dt
	wind_clock += dt
	for d in decks:
		d.step(dt)
	moving.queue_redraw()


# --- Placeholder tiles ---

func _box(x: int, y: int) -> Rect2:
	return Rect2(x * tile, y * tile, tile, tile)


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	draw_rect(Rect2(Vector2.ZERO, size()).grow(120.0), Color("2b2433"))
	for y in grid.y:
		for x in grid.x:
			var b := _box(x, y)
			var c := rows[y][x]
			var odd := (x + y) % 2 == 0
			match c:
				"#", "C":
					draw_rect(b, Color("4a3d46"))
				"~", "O", "o":
					draw_rect(b, Color("15131f"))
					if not PIT.contains(tile_at(Vector2i(x, y - 1))):
						draw_rect(Rect2(b.position, Vector2(tile, tile * 0.3)), Color("54444c"))
						draw_rect(Rect2(b.position + Vector2(0, tile * 0.3), Vector2(tile, 3)), Color("2b2433"))
				"=":
					draw_rect(b, Color("bfe8f5") if odd else Color("b3e0f0"))
					draw_line(b.position + Vector2(4, tile - 6), b.position + Vector2(tile * 0.5, 5), Color(1, 1, 1, 0.7), 1.5)
				"%":
					draw_rect(b, Color("b06a1e") if odd else Color("a7631b"))
					for i in 3:
						draw_circle(b.position + Vector2(rng.randf_range(4, tile - 4), rng.randf_range(4, tile - 4)), rng.randf_range(1.5, 3.0), Color("e39b3a"))
				",":
					draw_rect(b, Color("79c4cf") if odd else Color("73bfcb"))
				"w", ">":
					draw_rect(b, Color("2f7fb5") if c == "w" else Color("2a6ea8"))
				"v":
					draw_rect(b, Color("a9a595") if odd else Color("a39f8f"))
				_:
					draw_rect(b, Color("c2a587") if odd else Color("bb9e80"))


func _draw_moving() -> void:
	var m := moving
	for y in grid.y:
		for x in grid.x:
			var b := _box(x, y)
			match rows[y][x]:
				",", "w":
					var s := sin(age * 1.6 + x * 1.7 + y * 2.3)
					m.draw_line(b.get_center() + Vector2(-5 + s * 2, s * 3), b.get_center() + Vector2(4 + s * 2, s * 3), Color(1, 1, 1, 0.25), 1.5)
				">":
					var slide := fposmod(age * F.n("current_speed") + y * 9.0, tile)
					var at_x := b.position + Vector2(slide, tile * 0.5)
					var fade := sin(slide / tile * PI) * 0.7
					m.draw_polyline(PackedVector2Array([at_x + Vector2(-4, -5), at_x, at_x + Vector2(-4, 5)]), Color(1, 1, 1, fade), 2.0)
	for i in lanes.size():
		_draw_lane(i)
	for d in decks:
		var h := d.half()
		m.draw_set_transform(d.at + Vector2(0, 5), d.turn)
		m.draw_rect(Rect2(-h, -h, h * 2, h * 2), Color(0, 0, 0, 0.55))
		m.draw_set_transform(d.at, d.turn)
		m.draw_rect(Rect2(-h, -h, h * 2, h * 2), Color("5d6f86"))
		m.draw_rect(Rect2(-h + 2, -h + 2, h * 2 - 4, h * 2 - 4), Color("93a9bf") if d.broad else Color("c7a75a"))
		m.draw_arc(Vector2.ZERO, h * 0.5, 0, TAU, 24, Color("5d6f86"), 2.0)
		for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			m.draw_circle(corner * (h - 5.0), 1.5, Color("3d4b5e"))
		m.draw_set_transform(Vector2.ZERO)


## Calm shows nothing, the warning flickers, and the gust streams south.
func _draw_lane(i: int) -> void:
	var lane := lanes[i]
	var b := Rect2(Vector2(lane.position) * tile, Vector2(lane.size) * tile)
	var now := wind(i)
	var m := moving
	for x in lane.size.x:
		m.draw_rect(Rect2(b.position + Vector2(x * tile + 4, 1), Vector2(tile - 8, 4)), Color("3d3a44"))
	if now[0] == "calm":
		return
	var gust: bool = now[0] == "gust"
	if not gust:
		m.draw_rect(b, Color(1, 0.95, 0.5, 0.10 + 0.14 * absf(sin(age * 16.0))))
	else:
		m.draw_rect(b, Color(0.75, 0.95, 1.0, 0.22))
	var count := 16 if gust else 7
	var speed := 260.0 if gust else 60.0
	for k in count:
		var x := b.position.x + fposmod(k * 37.0 + 11.0, b.size.x)
		var long := 26.0 if gust else 8.0
		var y := b.position.y + fposmod(age * speed + k * 53.0, b.size.y)
		m.draw_line(Vector2(x, y), Vector2(x, minf(y + long, b.end.y)), Color(1, 1, 1, 0.8 if gust else 0.55), 2.0 if gust else 1.2)


func _draw_walls() -> void:
	var m := walls
	for y in grid.y:
		for x in grid.x:
			var b := _box(x, y)
			match rows[y][x]:
				"#":
					var front := not SOLID.contains(tile_at(Vector2i(x, y + 1)))
					m.draw_rect(b, Color("6c5a63"))
					m.draw_rect(b.grow(-1.0), Color("7d6a72"))
					if front:
						m.draw_rect(Rect2(b.position + Vector2(0, tile * 0.55), Vector2(tile, tile * 0.45)), Color("4a3d46"))
				"C":
					m.draw_rect(b.grow(-1.0), Color("3d4657"))
					m.draw_rect(Rect2(b.position + Vector2(2, 1), Vector2(tile - 4, tile * 0.6)), Color("8f9db3"))
