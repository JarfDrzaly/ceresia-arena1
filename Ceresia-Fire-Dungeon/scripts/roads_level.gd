extends "res://scripts/foundry_level.gd"
## The valley around Fayrock, read from data/levels/fayrock_roads.txt.
## Each SCREEN line starts a new screen, and the screens are placed side by side with
## cliff between them. Characters:
##
##   .  ground      #  cliff      t  trees      h  house      a b e  house doors      :  a drop
##   K  timed flower    F  flower that curls when landed on    M  big flower, always open
##      Touching letters are one flower. One letter wide is small, two is medium, three is big.
##   Q  moving platform, with its track in | or -              ^  steam vent stone
##   H  rope bridge. With a P near it, it is let down there. Without one, it drops by
##      itself when the heroes reach the ground at its west end.
##   =  plank bridge     w  crow's perch     ?  sign     N  townsperson     E  Mallow
##   S  start            1 to 8  a way to the screen with the same number (7 and 8 are the dungeons' doors)
##   l  the way out to Mirror Lake, which isn't part of the test
##   c  a crown piece      ,  dirt path     f  small flowers
##   o  well     n  bench     %  fountain     r  rocks     X  a door that stays shut
##   B  Rime's board    D  Pyra's board. They and their N only show where the two of them are: the fork, then the camp.
##   I  wall of ice, melted by Inferno    Z  wall of flame, broken by Shatter Shot
##   G  snow gate, which the lever L clears

const DARK := Color("1d1a2b")
const PLANK := "b"               # a bridge cell that can be walked on
const DROPS := ":KFM^Q|-wH"      # what hangs over the drop
const HOUSE := "habe"
const WALLS := "#thabeon%BDrXZIG"
const LINKS := "123456789jkmdgsVz①②③④⑤⑥⑦⑧⑨"   # 9 to z are inside the Ice Dungeon, see ice_level.gd. The rest: fire_level.gd
const ENDS := "l"
## Outside a dungeon the valley keeps its own look, and turns into the dungeon's color on
## the way to its door. [the door's way, how far from it the change starts, in tiles]
const APPROACH := {"C2": ["7", 23.0], "C4": ["8", 17.0]}
const DOORSTEP := 5.0            # all the way changed this close to the door
const VALLEY := {"ground": Color("78a655"), "rock": Color("7c6a55"), "drop": Color("16303a"), "face": Color("6f5138"), "leaf": Color("3f7341")}
const ICE := {"ground": Color("dbeaf3"), "rock": Color("9fb8cc"), "drop": Color("16364e"), "face": Color("7f9db5"), "leaf": Color("a9c9d6")}
const FIRE := {"ground": Color("b06944"), "rock": Color("a4452f"), "drop": Color("3a1418"), "face": Color("6d2a20"), "leaf": Color("8a5a34")}
const UNROLL := 0.9              # seconds for a bridge to roll out
const MELT := 0.7                # seconds for a wall of ice or flame to go
const BOARDS := "BD"
const GAP := Vector2i(6, 4)      # cliff between screens, more than the camera can look past the edge
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]


class Screen extends RefCounted:
	var id := ""
	var title := ""
	var cells := Rect2i()


class House extends RefCounted:
	var box := Rect2()
	var door := ""               # a inn, b potions, e war hall. Without one it is a tent.
	var door_x := 0.0


## A flower is a platform that doesn't move and only holds someone while it is open.
class Flower extends Deck:
	var kind_of := "K"           # K timed, F curling, M always open
	var width := 1               # in letters: 1 small, 2 medium, 3 big
	var second := false          # runs behind the beat, so it takes turns with the one before
	var clock := 0.0
	var landed_t := -1.0         # curling only: time since someone landed, below 0 if nobody has
	var bloom := 1.0             # 0 curled, 1 open. Only for the picture.

	func place() -> void:
		at = home

	func start_over() -> void:
		clock = 0.0
		landed_t = -1.0
		bloom = 1.0 if is_open() else 0.0

	func size() -> float:
		return F.n(["flower_size", "flower_medium", "flower_big"][clampi(width, 1, 3) - 1])

	func beat() -> float:
		return F.n("flower_open") + F.n("flower_shut")

	## Where a timed flower is in its beat: 0 is the moment it opens.
	func phase() -> float:
		var behind := F.n("flower_beat") * beat() if second else 0.0
		return fposmod(clock - behind, beat())

	func is_open() -> bool:
		match kind_of:
			"K": return phase() < F.n("flower_open")
			"F": return landed_t < F.n("flower_hold")
		return true

	func trembling() -> bool:
		match kind_of:
			"K": return is_open() and phase() >= F.n("flower_open") - F.n("flower_warn")
			"F": return landed_t >= 0.0 and is_open()
		return false

	## Seconds until a curled flower opens again.
	func opens_in() -> float:
		if is_open():
			return 0.0
		return beat() - phase() if kind_of == "K" else F.n("flower_hold") + F.n("flower_rest") - landed_t

	func land() -> void:
		if kind_of == "F" and landed_t < 0.0:
			landed_t = 0.0

	func step(dt: float) -> void:
		last_at = at
		clock += dt
		if landed_t >= 0.0:
			landed_t += dt
			if landed_t >= F.n("flower_hold") + F.n("flower_rest"):
				landed_t = -1.0
		bloom = move_toward(bloom, 1.0 if is_open() else 0.0, dt * 8.0)

	func holds(p: Vector2) -> bool:
		return is_open() and p.distance_to(at) <= size() / 2.0


## Glides along its track and back, waiting at each end.
class Mover extends Deck:
	const HALF := Vector2(24, 20)
	var path: Array[Vector2] = []
	var gone := 0.0              # how far along the path
	var way := 1.0
	var wait := 0.0

	func place() -> void:
		at = _spot(gone)

	func length() -> float:
		var sum := 0.0
		for i in range(1, path.size()):
			sum += path[i - 1].distance_to(path[i])
		return sum

	func _spot(d: float) -> Vector2:
		for i in range(1, path.size()):
			var part := path[i - 1].distance_to(path[i])
			if d <= part:
				return path[i - 1].move_toward(path[i], d)
			d -= part
		return path[-1]

	func start_over() -> void:
		gone = 0.0
		way = 1.0
		wait = F.n("platform_wait")
		place()
		last_at = at

	func step(dt: float) -> void:
		last_at = at
		if wait > 0.0:
			wait -= dt
			return
		gone = clampf(gone + way * F.n("platform_speed") * dt, 0.0, length())
		if gone <= 0.0 or gone >= length():
			way = -way
			wait = F.n("platform_wait")
		place()

	func holds(p: Vector2) -> bool:
		var q := (p - at).abs()
		return q.x <= HALF.x and q.y <= HALF.y


## A stone that is always there, but blows steam on a beat.
class Vent extends Deck:
	const PUFF := 0.5            # the warning before it blows
	var box := Rect2()
	var second := false
	var clock := 0.0

	func place() -> void:
		at = home

	func start_over() -> void:
		clock = 0.0

	func state() -> String:
		var calm := F.n("vent_calm")
		var beat := calm + PUFF + F.n("vent_blow")
		var t := fposmod(clock - (beat / 2.0 if second else 0.0), beat)
		return "calm" if t < calm else "puff" if t < calm + PUFF else "blow"

	func step(dt: float) -> void:
		last_at = at
		clock += dt

	func holds(p: Vector2) -> bool:
		return box.has_point(p)


class Bridge extends RefCounted:
	var cells: Array[Vector2i] = []   # from the end it is tied up at
	var post := Vector2.INF
	var down := false
	var unrolled := 0.0               # 0 tied up, 1 all the way across


## A wall of ice or flame. One hit anywhere clears the whole of it.
class Barrier extends RefCounted:
	var cells: Array[Vector2i] = []
	var kind := "I"
	var open := false
	var gone := 0.0              # 0 standing, 1 gone. Only for the picture.


var screens: Array[Screen] = []
var flowers: Array[Flower] = []
var movers: Array[Mover] = []
var vents: Array[Vent] = []
var bridges: Array[Bridge] = []
var perches: Array[Vector2] = []
var signs: Array[Vector2] = []
var neighbors: Array[Vector2] = []
var mallow := Vector2.ZERO
var links := {}                  # number: [middle of one side, middle of the other]
var ends := {}                   # letter: middle of that way out
var houses: Array[House] = []
var crowns: Array[Vector2] = []
var crowns_taken: Array[Vector2] = []
var barriers: Array[Barrier] = []
var siblings_at := "C11"         # the screen Pyra, Rime and their boards are on
var gate: Array[Vector2i] = []   # the snow gate's cells
var gate_open := false
var lever := Vector2.INF
var shown: Screen = null         # the only screen that is drawn
var look := PackedStringArray()  # the map as written. `rows` holds what each cell does.


func _init() -> void:
	super()
	path = "res://data/levels/fayrock_roads.txt"
	known = KNOWN
	needs = ["S"]


# --- Reading the map ---

func parse(text: String) -> void:
	for list in [screens, flowers, movers, vents, bridges, perches, signs, neighbors, houses, gate, crowns, barriers]:
		list.clear()
	links.clear()
	ends.clear()
	look = _lay_out(text.replace("\r", ""))
	var plain := PackedStringArray()
	for line in look:
		var out := ""
		for c in line:
			out += "~" if DROPS.contains(c) else "#" if WALLS.contains(c) else PLANK if c == "=" else "S" if c == "S" else "."
		plain.append(out)
	known = KNOWN + PLANK
	super.parse("\n".join(plain))
	_read_things()
	start_over()


## Puts the screens side by side in one grid.
func _lay_out(text: String) -> PackedStringArray:
	var maps: Array[PackedStringArray] = []
	for line in text.split("\n"):
		line = line.strip_edges(false, true)
		if line.begins_with("SCREEN"):
			var part := line.trim_prefix("SCREEN").split("|")
			var s := Screen.new()
			s.id = part[0].strip_edges()
			s.title = part[1].strip_edges() if part.size() > 1 else s.id
			screens.append(s)
			maps.append(PackedStringArray())
		elif line != "" and not maps.is_empty():
			maps[-1].append(line)
	var tall := 0
	var x := GAP.x
	for i in maps.size():
		var wide := 0
		for line in maps[i]:
			wide = maxi(wide, line.length())
		screens[i].cells = Rect2i(x, GAP.y, wide, maps[i].size())
		x += wide + GAP.x
		tall = maxi(tall, maps[i].size())
	var out := PackedStringArray()
	for y in tall + GAP.y * 2:
		var row := "#".repeat(GAP.x)
		for i in maps.size():
			var at_row := y - GAP.y
			var line: String = maps[i][at_row] if at_row >= 0 and at_row < maps[i].size() else ""
			row += line.rpad(screens[i].cells.size.x, "#") + "#".repeat(GAP.x)
		out.append(row)
	return out


func look_at_cell(c: Vector2i) -> String:
	if c.x < 0 or c.y < 0 or c.x >= grid.x or c.y >= grid.y:
		return "#"
	return look[c.y][c.x]


func _read_things() -> void:
	var seen := {}
	var posts: Array[Vector2] = []
	var linked := {}
	for y in grid.y:
		for x in grid.x:
			var cell := Vector2i(x, y)
			var c := look[y][x]
			match c:
				"w": perches.append(middle(cell))
				"?": signs.append(middle(cell))
				"N": neighbors.append(middle(cell))
				"E": mallow = middle(cell)
				"P": posts.append(middle(cell))
				"c": crowns.append(middle(cell))
				"L": lever = middle(cell)
				"G": gate.append(cell)
			if seen.has(cell) or not ("KFMQ^HIZ" + HOUSE + LINKS + ENDS).contains(c):
				continue
			var group := _group(cell, HOUSE if HOUSE.contains(c) else c, seen)
			match c:
				"K", "F", "M": _add_flower(group, c)
				"Q": _add_mover(group)
				"^": _add_vent(group)
				"H":
					var b := Bridge.new()
					b.cells = group
					b.cells.sort_custom(func(p, q): return p.x < q.x if p.x != q.x else p.y < q.y)
					bridges.append(b)
				"I", "Z":
					var b := Barrier.new()
					b.cells = group
					b.kind = c
					barriers.append(b)
				"h", "a", "b", "e": _add_house(group)
				"l": ends[c] = _center(group)
				_:
					if not linked.has(c):
						linked[c] = []
					linked[c].append(_center(group))
	for p in posts:
		for b in bridges:
			if middle(b.cells[-1]).distance_to(p) < tile * 4.0:
				b.cells.reverse()
			if middle(b.cells[0]).distance_to(p) < tile * 4.0:
				b.post = p
	for c in linked:
		if linked[c].size() != 2:
			problems.append("The way %s is on %d screens, it needs two." % [c, linked[c].size()])
			push_warning(problems[-1])
		else:
			links[c] = linked[c]
	queue_redraw()
	walls.queue_redraw()


func _group(first: Vector2i, c: String, seen := {}) -> Array[Vector2i]:
	var out: Array[Vector2i] = [first]
	seen[first] = true
	var i := 0
	while i < out.size():
		for side in SIDES:
			var next: Vector2i = out[i] + side
			if not seen.has(next) and c.contains(look_at_cell(next)):
				seen[next] = true
				out.append(next)
		i += 1
	return out


func _center(group: Array[Vector2i]) -> Vector2:
	var sum := Vector2.ZERO
	for c in group:
		sum += middle(c)
	return sum / group.size()


func _bounds(group: Array[Vector2i]) -> Rect2i:
	var r := Rect2i(group[0], Vector2i.ONE)
	for c in group:
		r = r.merge(Rect2i(c, Vector2i.ONE))
	return r


func _add_house(group: Array[Vector2i]) -> void:
	var h := House.new()
	var box := _bounds(group)
	h.box = Rect2(Vector2(box.position) * tile, Vector2(box.size) * tile)
	for c in group:
		if look_at_cell(c) != "h":
			h.door = look_at_cell(c)
			h.door_x = middle(c).x
	houses.append(h)


func _add_deck(d: Deck) -> void:
	d.place()
	d.last_at = d.at
	decks.append(d)


func _add_flower(group: Array[Vector2i], c: String) -> void:
	var f := Flower.new()
	var box := _bounds(group)
	f.kind_of = c
	f.width = box.size.x
	f.home = _center(group)
	f.second = c == "K" and _timed_before(Vector2i(box.end.x, box.position.y)) % 2 == 1
	flowers.append(f)
	_add_deck(f)


## How many timed flowers come before this one in its gap, counting from the east.
func _timed_before(cell: Vector2i) -> int:
	var count := 0
	while DROPS.contains(look_at_cell(cell)):
		if look_at_cell(cell) == "K" and look_at_cell(cell + Vector2i.LEFT) != "K":
			count += 1
		cell += Vector2i.RIGHT
	return count


func _add_mover(group: Array[Vector2i]) -> void:
	var m := Mover.new()
	m.home = _center(group)
	m.path = [m.home]
	for cell in group:
		for side in SIDES:
			var c := look_at_cell(cell + side)
			if m.path.size() == 1 and (c == "|" or c == "-"):
				_follow_track(m, _bounds(_group(cell + side, c)), c)
	if m.path.size() == 1:
		problems.append("A platform has no track.")
		push_warning(problems[-1])
		m.path.append(m.home)
	movers.append(m)
	_add_deck(m)


## Straight to the line of the track, then to its far end.
func _follow_track(m: Mover, track: Rect2i, c: String) -> void:
	var low := Vector2(track.position) * tile
	var high := Vector2(track.end) * tile
	var mid := (low + high) / 2.0
	if c == "|":
		var top := low.y + tile / 2.0
		var bottom := high.y - tile / 2.0
		m.path.append(Vector2(mid.x, top if absf(top - m.home.y) > absf(bottom - m.home.y) else bottom))
		return
	var turn := Vector2(m.home.x, mid.y)
	if turn.distance_to(m.home) > 2.0:
		m.path.append(turn)
	var west := low.x + tile
	var east := high.x - tile
	m.path.append(Vector2(west if absf(west - m.home.x) > absf(east - m.home.x) else east, mid.y))


func _add_vent(group: Array[Vector2i]) -> void:
	var v := Vent.new()
	var box := _bounds(group)
	v.box = Rect2(Vector2(box.position) * tile, Vector2(box.size) * tile)
	v.box = v.box.grow_individual(0, 6, 0, 6)   # deeper than one tile, since this road is the easy one
	v.home = v.box.get_center()
	v.second = vents.size() % 2 == 1
	vents.append(v)
	_add_deck(v)


## The bridges tied up again and everything back on its first beat.
func start_over() -> void:
	crowns_taken.clear()
	for b in barriers:
		b.open = false
		b.gone = 0.0
		for c in b.cells:
			_put(c, "#")
	move_siblings("C11")
	gate_open = false
	for c in gate:
		_put(c, "#")
	for b in bridges:
		b.down = false
		b.unrolled = 0.0
		for c in b.cells:
			_put(c, "~")
	for list in [flowers, movers, vents]:
		for d in list:
			d.start_over()


func _put(cell: Vector2i, c: String) -> void:
	var line := rows[cell.y]
	rows[cell.y] = line.substr(0, cell.x) + c + line.substr(cell.x + 1)


func open_gate() -> void:
	gate_open = true
	for c in gate:
		_put(c, ".")
	redraw()


func clear_barrier(b: Barrier) -> void:
	b.open = true
	for c in b.cells:
		_put(c, ".")
	redraw()


## Their boards go with them.
func move_siblings(id: String) -> void:
	siblings_at = id
	for s in screens:
		for y in range(s.cells.position.y, s.cells.end.y):
			for x in range(s.cells.position.x, s.cells.end.x):
				if BOARDS.contains(look[y][x]):
					_put(Vector2i(x, y), "#" if s.id == id else ".")
	redraw()


# --- Asking about the map ---

func screen_at(p: Vector2) -> Screen:
	for s in screens:
		if s.cells.has_point(cell_of(p)):
			return s
	return null


func screen_box(s: Screen) -> Rect2:
	return Rect2(Vector2(s.cells.position) * tile, Vector2(s.cells.size) * tile)


func way_out(p: Vector2) -> String:
	var c := look_at_cell(cell_of(p))
	return c if (LINKS + ENDS).contains(c) else ""


## Where someone using this way arrives, and which way they face.
func arrival(way: String, from: Vector2) -> Array:
	var pair: Array = links[way]
	var to: Vector2 = pair[0] if pair[0].distance_to(from) > pair[1].distance_to(from) else pair[1]
	# Into the screen: away from the nearest edge that has ground on this side of it.
	var box := screen_box(screen_at(to))
	var gaps := {Vector2.RIGHT: to.x - box.position.x, Vector2.LEFT: box.end.x - to.x, Vector2.DOWN: to.y - box.position.y, Vector2.UP: box.end.y - to.y}
	var ways := gaps.keys()
	ways.sort_custom(func(a, b): return gaps[a] < gaps[b])
	for far in [1.6, 1.1]:   # the short one is for the shut snow gate
		for inward in ways:
			if is_safe(to + inward * tile * far):
				return [to + inward * tile * far, inward]
	return [to, Vector2.DOWN]


## A way out is not a place to come back to after a fall.
func is_safe(p: Vector2) -> bool:
	return super.is_safe(p) and way_out(p) == ""


func flower_at(p: Vector2) -> Flower:
	return deck_at(p) as Flower


func step(dt: float) -> void:
	super.step(dt)
	for b in barriers:
		if b.open:
			b.gone = minf(1.0, b.gone + dt / MELT)
	for b in bridges:
		if b.down and b.unrolled < 1.0:
			var before := int(b.unrolled * b.cells.size())
			b.unrolled = minf(1.0, b.unrolled + dt / UNROLL)
			for i in range(before, int(b.unrolled * b.cells.size())):
				_put(b.cells[i], PLANK)


# --- Placeholder pictures: the still ones ---

func show_screen(s: Screen) -> void:
	shown = s
	redraw()


func redraw() -> void:
	queue_redraw()
	walls.queue_redraw()


## The cells to draw: this screen and the cliff the camera can see around it.
func _view() -> Rect2i:
	var all := Rect2i(Vector2i.ZERO, grid)
	return shown.cells.grow_individual(GAP.x + 1, GAP.y, 0, GAP.y).intersection(all) if shown else all


func _in_view(p: Vector2) -> bool:
	return shown == null or shown.cells.grow(2).has_point(cell_of(p))


## 0 is the valley's own look, 1 is all the way changed to the dungeon's.
func dungeon_tint(cell: Vector2i) -> float:
	if shown == null or not APPROACH.has(shown.id):
		return 1.0 if shown and shown.id in ["ICE", "FIRE"] else 0.0
	var info: Array = APPROACH[shown.id]
	var away := 999.0
	for at in links.get(info[0], []):
		if screen_at(at) == shown:
			away = middle(cell).distance_to(at) / tile
	# Uneven from tile to tile, so it reads as patches and not as a gradient.
	var patch := fposmod(sin(cell.x * 12.9898 + cell.y * 78.233) * 43758.5453, 1.0) - 0.5
	var t: float = 1.0 - (away - DOORSTEP) / (info[1] - DOORSTEP)
	return smoothstep(0.0, 1.0, t + patch * 0.22 * clampf(4.0 * t * (1.0 - t), 0.0, 1.0))


## What the ground, the cliffs and the drop look like here.
func _colors(cell: Vector2i) -> Dictionary:
	var t := dungeon_tint(cell)
	if t <= 0.0:
		return VALLEY
	var to: Dictionary = ICE if shown.id in ["C2", "ICE"] else FIRE
	if t >= 1.0:
		return to
	var out := {}
	for key in VALLEY:
		out[key] = VALLEY[key].lerp(to[key], t)
	return out


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size()).grow(160.0), Color("3a4a3c"))
	var view := _view()
	for y in range(view.position.y, view.end.y):
		for x in range(view.position.x, view.end.x):
			var cell := Vector2i(x, y)
			var look_of := _colors(cell)
			var b := _box(x, y)
			var odd := (x + y) % 2 == 0
			match rows[y][x]:
				"#":
					# Trees and small things stand on the ground.
					if "ton%BDrGIZ".contains(look[y][x]):
						draw_rect(b, look_of["ground"])
				"~":
					# Deeper and mistier further down.
					draw_rect(b, look_of["drop"].lightened(0.0 if odd else 0.02))
					if (x * 7 + y * 13) % 11 == 0:
						draw_circle(b.get_center(), 9.0, Color(1, 1, 1, 0.035))
				_:
					if look[y][x] == "=":
						_draw_planks(self, cell)
						continue
					var ground: Color = look_of["ground"].lightened(0.05 if odd else 0.0)
					if look[y][x] == ",":
						ground = Color("bfe6f5") if shown and shown.id == "ICE" else Color("c2a26e") if odd else Color("bc9c69")
					elif way_out(b.get_center()) != "" or (y * 3 + x) % 17 == 0:
						ground = ground.lightened(0.08)
					draw_rect(b, ground)
					if look[y][x] == "f":
						for i in 5:
							var at := b.position + Vector2(4 + (i * 11 + x * 5) % 17, 4 + (i * 7 + y * 3) % 17)
							draw_circle(at, 2.6, [Color("f6d1e6"), Color("fff1b8"), Color("cdb8f2")][i % 3])
							draw_circle(at, 1.0, Color("e0a030"))
	# Cliff faces under every edge, over the drop.
	for y in range(view.position.y, view.end.y):
		for x in range(view.position.x, view.end.x):
			if rows[y][x] == "~" and not "~#".contains(tile_at(Vector2i(x, y - 1))) and look_at_cell(Vector2i(x, y - 1)) != "=":
				var look_of := _colors(Vector2i(x, y))
				var b := _box(x, y)
				draw_rect(Rect2(b.position, Vector2(tile, tile * 0.45)), look_of["face"])
				draw_rect(Rect2(b.position + Vector2(0, tile * 0.45), Vector2(tile, 3)), look_of["face"].darkened(0.3))
	for m in movers:
		if not _in_view(m.home):
			continue
		for i in range(1, m.path.size()):
			draw_dashed_line(m.path[i - 1], m.path[i], Color(1, 1, 1, 0.28), 2.0, 5.0)


func _draw_planks(on: Node2D, cell: Vector2i) -> void:
	var b := _box(cell.x, cell.y)
	on.draw_rect(b, Color("5d4430"))
	for k in 3:
		on.draw_rect(Rect2(b.position + Vector2(1 + k * tile / 3.0, 1), Vector2(tile / 3.0 - 2, tile - 2)), Color("b98a55"))


func _draw_walls() -> void:
	var m := walls
	var view := _view()
	for y in range(view.position.y, view.end.y):
		for x in range(view.position.x, view.end.x):
			if rows[y][x] != "#":
				continue
			var cell := Vector2i(x, y)
			var look_of := _colors(cell)
			var b := _box(x, y)
			var mid := b.get_center()
			match look[y][x]:
				"t":
					var leaf: Color = look_of["leaf"]
					m.draw_rect(b, leaf.darkened(0.25))
					m.draw_circle(mid + Vector2(0, 2), 11.0, leaf.darkened(0.35))
					m.draw_circle(mid + Vector2(-1, -1), 9.0, leaf)
					m.draw_circle(mid + Vector2(-3, -4), 4.0, leaf.lightened(lerpf(0.18, 0.5, dungeon_tint(cell)) if shown and shown.id == "C2" else 0.18))
				"#", "X":
					var rock: Color = look_of["rock"]
					m.draw_rect(b, rock.darkened(0.12))
					m.draw_rect(b.grow(-1.0), rock)
					if not WALLS.contains(look_at_cell(cell + Vector2i.DOWN)):
						m.draw_rect(Rect2(b.position + Vector2(0, tile * 0.5), Vector2(tile, tile * 0.5)), rock.darkened(0.4))
					if look[y][x] == "X":
						m.draw_rect(b.grow(-1.0), DARK)
						m.draw_rect(b.grow(-3.0), Color("6d6a78"))
						m.draw_circle(mid, 4.0, Color("e8c35a"))
				"o":
					m.draw_circle(mid + Vector2(0, 5), 12.0, Color(0, 0, 0, 0.25))
				"n":
					m.draw_rect(Rect2(b.position + Vector2(-6, 9), Vector2(36, 12)), DARK)
					m.draw_rect(Rect2(b.position + Vector2(-5, 10), Vector2(34, 5)), Color("b98a55"))
					m.draw_rect(Rect2(b.position + Vector2(-5, 16), Vector2(34, 3)), Color("8a6a4a"))
				"%":
					m.draw_circle(mid + Vector2(0, 2), 12.0, DARK)
					m.draw_circle(mid + Vector2(0, 2), 10.5, Color("b9bfd1"))
					m.draw_circle(mid + Vector2(0, 2), 8.0, Color("4fa8e0"))
					m.draw_circle(mid + Vector2(0, -2), 3.0, Color("e9f6ff"))
				"r":
					m.draw_circle(mid, 12.5, look_of["face"].darkened(0.3))
					m.draw_circle(mid + Vector2(-1, -2), 10.0, look_of["rock"].lightened(0.1))
				"G":
					m.draw_circle(mid + Vector2(0, 2), 14.0, Color("9fc0d6"))
					m.draw_circle(mid + Vector2(0, -2), 13.0, Color("f4fbff"))
				"B":
					m.draw_rect(b, Color("6b4a2c"))
					m.draw_rect(b.grow(-2.0), Color("8fdcf0"))
					m.draw_circle(mid, 4.0, DARK)
				"D":
					var odd := (x + y) % 2 == 1
					m.draw_rect(b, Color("6b4a2c"))
					m.draw_rect(b.grow(-2.0), Color("2d3050"))
					m.draw_rect(Rect2(b.position + Vector2(4, 4), Vector2(7, 7)), Color("e8562a") if odd else Color("f3c64a"))
					m.draw_rect(Rect2(b.position + Vector2(12, 12), Vector2(7, 7)), Color("8ed06a") if odd else Color("e8562a"))
	for cell_well in _cells_of("o"):
		_draw_well(m, middle(cell_well))
	for h in houses:
		if _in_view(h.box.get_center()):
			_draw_house(m, h)
	for way in ["7", "8"]:
		if links.has(way) and shown:
			for at in links[way]:
				if screen_at(at) == shown and shown.id in ["C2", "C4"]:
					_draw_dungeon(m, at, way == "7")


func _cells_of(c: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var view := _view()
	for y in range(view.position.y, view.end.y):
		for x in range(view.position.x, view.end.x):
			if look[y][x] == c:
				out.append(Vector2i(x, y))
	return out


func _draw_well(m: Node2D, at: Vector2) -> void:
	m.draw_circle(at + Vector2(0, 2), 13.0, DARK)
	m.draw_circle(at + Vector2(0, 2), 11.5, Color("a9a49a"))
	m.draw_circle(at + Vector2(0, 1), 7.5, Color("23495c"))
	for x in [-12.0, 10.0]:
		m.draw_rect(Rect2(at + Vector2(x, -22), Vector2(3, 24)), Color("6b4a2c"))
	m.draw_colored_polygon(PackedVector2Array([at + Vector2(-18, -20), at + Vector2(0, -34), at + Vector2(18, -20)]), DARK)
	m.draw_colored_polygon(PackedVector2Array([at + Vector2(-15, -21), at + Vector2(0, -32), at + Vector2(15, -21)]), Color("7d8f5a"))


## Houses with a door get a roof, windows and a hanging sign. The inn is the big one,
## two floors tall with a smoking chimney. A house without a door is a tent.
func _draw_house(m: Node2D, h: House) -> void:
	var b := h.box
	if h.door == "":
		var top := Vector2(b.get_center().x, b.position.y - 6)
		var cold := b.get_center().x < screen_box(shown).get_center().x if shown else false
		m.draw_colored_polygon(PackedVector2Array([top + Vector2(0, -3), b.end + Vector2(3, 0), Vector2(b.position.x - 3, b.end.y)]), DARK)
		m.draw_colored_polygon(PackedVector2Array([top, b.end, Vector2(b.position.x, b.end.y)]), Color("a9d8ea") if cold else Color("c0643c"))
		m.draw_colored_polygon(PackedVector2Array([top + Vector2(0, 14), Vector2(top.x + 11, b.end.y), Vector2(top.x - 11, b.end.y)]), DARK)
		return
	var inn := h.door == "a"
	var roof: Color = {"a": Color("8a4436"), "b": Color("4f7a6a"), "e": Color("5d5f7a")}[h.door]
	var roof_h := tile * (1.7 if inn else 1.3)
	m.draw_rect(b.grow(1.0), DARK)
	m.draw_rect(b, Color("e4d3b0"))
	for x in range(0, int(b.size.x), int(tile * 2.0)):
		m.draw_rect(Rect2(b.position + Vector2(x, 0), Vector2(3, b.size.y)), Color("7a5636"))
	m.draw_rect(Rect2(Vector2(b.end.x - 3, b.position.y), Vector2(3, b.size.y)), Color("7a5636"))
	if inn:
		m.draw_rect(Rect2(b.end + Vector2(-46, -b.size.y - 20), Vector2(16, 26)), DARK)
		m.draw_rect(Rect2(b.end + Vector2(-44, -b.size.y - 18), Vector2(12, 24)), Color("9a8f86"))
	var eave := b.position.y + roof_h
	m.draw_colored_polygon(PackedVector2Array([b.position + Vector2(8, -10), Vector2(b.end.x - 8, b.position.y - 10), Vector2(b.end.x + 7, eave), Vector2(b.position.x - 7, eave)]), DARK)
	m.draw_colored_polygon(PackedVector2Array([b.position + Vector2(9, -8), Vector2(b.end.x - 9, b.position.y - 8), Vector2(b.end.x + 5, eave - 2), Vector2(b.position.x - 5, eave - 2)]), roof)
	for i in range(1, 5):
		var y := b.position.y - 8 + (roof_h + 6) * i / 5.0
		m.draw_line(Vector2(b.position.x + 7 - i * 2, y), Vector2(b.end.x - 7 + i * 2, y), roof.darkened(0.25), 2.0)
	var floors := [b.end.y - tile * 0.95]
	if inn:
		floors.append(b.end.y - tile * 1.95)
		m.draw_rect(Rect2(Vector2(b.position.x, b.end.y - tile * 1.2), Vector2(b.size.x, 3)), Color("7a5636"))
	for y in floors:
		var x := b.position.x + tile * 0.9
		while x < b.end.x - tile * 0.8:
			if y != floors[0] or absf(x - h.door_x) > tile * 1.2:
				m.draw_rect(Rect2(x - 7, y, 14, 13), DARK)
				m.draw_rect(Rect2(x - 6, y + 1, 12, 11), Color("ffdf8e") if inn else Color("9cc7d8"))
				m.draw_line(Vector2(x, y + 1), Vector2(x, y + 12), Color("7a5636"), 1.0)
				if inn:
					m.draw_rect(Rect2(x - 8, y + 12, 16, 3), Color("c96f8f"))
			x += tile * 1.6
	m.draw_rect(Rect2(h.door_x - 10, b.end.y - 24, 20, 24), DARK)
	m.draw_rect(Rect2(h.door_x - 8, b.end.y - 22, 16, 22), Color("6b4a2c"))
	m.draw_circle(Vector2(h.door_x + 4, b.end.y - 10), 1.5, Color("f3c64a"))
	# The hanging sign: a bed, a bottle or a shield.
	var at := Vector2(h.door_x + 24, b.end.y - 17)
	m.draw_rect(Rect2(at - Vector2(9, 8), Vector2(18, 16)), DARK)
	m.draw_rect(Rect2(at - Vector2(8, 7), Vector2(16, 14)), Color("c79a62"))
	match h.door:
		"a":
			m.draw_rect(Rect2(at + Vector2(-6, 0), Vector2(12, 3)), DARK)
			m.draw_rect(Rect2(at + Vector2(-6, -4), Vector2(2, 9)), DARK)
			m.draw_rect(Rect2(at + Vector2(-4, -2), Vector2(4, 2)), Color.WHITE)
			m.draw_rect(Rect2(at + Vector2(4, 0), Vector2(2, 5)), DARK)
		"b":
			m.draw_circle(at + Vector2(0, 2), 4.0, Color("c4315a"))
			m.draw_rect(Rect2(at + Vector2(-1.5, -6), Vector2(3, 5)), Color("fff1e0"))
		"e":
			m.draw_colored_polygon(PackedVector2Array([at + Vector2(-5, -5), at + Vector2(5, -5), at + Vector2(4, 2), at + Vector2(0, 6), at + Vector2(-4, 2)]), Color("4c5b8f"))


## The outside of a dungeon, around its door in the cliff.
func _draw_dungeon(m: Node2D, door: Vector2, ice: bool) -> void:
	var base := door.y + tile / 2.0
	var wall := Color("7fb6d8") if ice else Color("7a2a22")
	var trim := Color("e9f8ff") if ice else Color("e0703a")
	for part in [[-4.5, 2.3], [-3.2, 3.6], [3.2, 3.6], [4.5, 2.3], [0.0, 5.0]]:
		var x: float = door.x + part[0] * tile
		var half := tile * (2.3 if part[0] == 0.0 else 0.9)
		var high: float = part[1] * tile
		var tip := tile * (1.6 if ice else 0.5)
		m.draw_colored_polygon(PackedVector2Array([Vector2(x - half - 2, base), Vector2(x - half - 2, base - high + tip), Vector2(x, base - high - 3), Vector2(x + half + 2, base - high + tip), Vector2(x + half + 2, base)]), DARK)
		m.draw_colored_polygon(PackedVector2Array([Vector2(x - half, base), Vector2(x - half, base - high + tip), Vector2(x, base - high), Vector2(x + half, base - high + tip), Vector2(x + half, base)]), wall)
		m.draw_polyline(PackedVector2Array([Vector2(x - half, base - high + tip), Vector2(x, base - high), Vector2(x + half, base - high + tip)]), trim, 3.0)
	var arch := door + Vector2(0, -8)
	m.draw_circle(arch, 19.0, trim)
	m.draw_rect(Rect2(arch.x - 19, arch.y, 38, base - arch.y), trim)
	m.draw_circle(arch, 15.0, DARK)
	m.draw_rect(Rect2(arch.x - 15, arch.y, 30, base - arch.y), DARK)
	# Its crystal's sign over the arch.
	var top := door + Vector2(0, -tile * 2.3)
	m.draw_colored_polygon(PackedVector2Array([top + Vector2(0, -13), top + Vector2(9, 0), top + Vector2(0, 13), top + Vector2(-9, 0)]), DARK)
	m.draw_colored_polygon(PackedVector2Array([top + Vector2(0, -10), top + Vector2(7, 0), top + Vector2(0, 10), top + Vector2(-7, 0)]), Color("2ce8f4") if ice else Color("e33c44"))


# --- The moving ones ---

func _draw_moving() -> void:
	for p in perches:
		if not _in_view(p):
			continue
		moving.draw_line(p + Vector2(0, 4), p + Vector2(0, 40), Color("4a3524"), 5.0)
		moving.draw_line(p + Vector2(-9, 3), p + Vector2(9, 3), Color("6b4e35"), 4.0)
	for v in vents:
		if _in_view(v.home):
			_draw_vent(v)
	for f in flowers:
		if _in_view(f.home):
			_draw_flower(f)
	for b in bridges:
		if _in_view(middle(b.cells[0])):
			_draw_bridge(b)
	for d in movers:
		if _in_view(d.home):
			_draw_mover(d)
	for b in barriers:
		if b.gone < 1.0 and _in_view(middle(b.cells[0])):
			for cell in b.cells:
				if b.kind == "I":
					_draw_ice(middle(cell), 1.0 - b.gone)
				else:
					_draw_flame(middle(cell), 1.0 - b.gone)
	for h in houses:
		if h.door == "a" and _in_view(h.box.get_center()):
			for k in 3:
				var up := fposmod(age * 9.0 + k * 12.0, 36.0)
				moving.draw_circle(h.box.position + Vector2(h.box.size.x - 38 + sin(age + k * 2.0) * 3.0, -24 - up), 4.0 + up * 0.15, Color(1, 1, 1, 0.45 - up * 0.012))
	for at in crowns:
		if not crowns_taken.has(at) and _in_view(at):
			_draw_crown_piece(at + Vector2(0, -8 + sin(age * 3.0) * 2.0))


## Tall crystals that sink into a puddle.
func _draw_ice(p: Vector2, left: float) -> void:
	var foot := p.y + 12.0
	if left < 1.0:
		moving.draw_rect(Rect2(p.x - 13, foot - 5, 26, 6), Color(0.55, 0.8, 0.95, 0.7 * left))
	for part in [[-7.0, 26.0, 8.0], [7.0, 30.0, 8.0], [0.0, 38.0, 9.0]]:
		var x: float = p.x + part[0]
		var tip: float = foot - part[1] * left
		var half: float = part[2]
		var side: float = foot - part[1] * left * 0.7
		moving.draw_colored_polygon(PackedVector2Array([Vector2(x - half - 1.5, foot), Vector2(x - half - 1.5, side), Vector2(x, tip - 2.0), Vector2(x + half + 1.5, side), Vector2(x + half + 1.5, foot)]), DARK)
		moving.draw_colored_polygon(PackedVector2Array([Vector2(x - half, foot), Vector2(x - half, side), Vector2(x, tip), Vector2(x + half, side), Vector2(x + half, foot)]), Color("8fdcf0"))
		moving.draw_colored_polygon(PackedVector2Array([Vector2(x - half + 2, foot), Vector2(x - half + 2, side), Vector2(x, tip + 3.0 * left), Vector2(x, foot)]), Color("e3f8ff"))


func _draw_flame(p: Vector2, left := 1.0) -> void:
	for k in 4:
		var up := (22.0 + 8.0 * absf(sin(age * 6.0 + k * 1.7 + p.x))) * left - 12.0
		var x := p.x - 9.0 + k * 6.0
		moving.draw_colored_polygon(PackedVector2Array([Vector2(x - 5, p.y + 12), Vector2(x + 5, p.y + 12), Vector2(x, p.y - up)]), Color("e8562a"))
		moving.draw_colored_polygon(PackedVector2Array([Vector2(x - 3, p.y + 12), Vector2(x + 3, p.y + 12), Vector2(x, p.y + 12 - (up + 12.0) * 0.6)]), Color("ffd057"))


## One gold point of a broken crown, with a gem.
func _draw_crown_piece(p: Vector2) -> void:
	var m := moving
	m.draw_circle(p, 14.0 + sin(age * 4.0) * 1.5, Color(1, 0.95, 0.6, 0.25))
	m.draw_colored_polygon(PackedVector2Array([p + Vector2(-9, 9), p + Vector2(-7, -3), p + Vector2(-2, 1), p + Vector2(2, -12), p + Vector2(9, 9)]), DARK)
	m.draw_colored_polygon(PackedVector2Array([p + Vector2(-7, 7), p + Vector2(-6, 0), p + Vector2(-1, 3), p + Vector2(2, -8), p + Vector2(7, 7)]), Color("f3c64a"))
	m.draw_circle(p + Vector2(2, 3), 2.2, Color("e33c44"))


func _draw_mover(d: Mover) -> void:
	var m := moving
	var box := Rect2(d.at - Mover.HALF, Mover.HALF * 2.0)
	m.draw_rect(Rect2(box.position + Vector2(0, 7), box.size), Color(0, 0, 0, 0.4))
	m.draw_rect(Rect2(box.position + Vector2(0, 5), box.size), Color("5d4a36"))
	m.draw_rect(box, DARK)
	m.draw_rect(box.grow(-1.5), Color("a9b38a"))
	m.draw_rect(box.grow(-5.0), Color("c3cc9f"))
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		m.draw_circle(d.at + corner * (Mover.HALF - Vector2(5, 5)), 2.0, Color("6d7a56"))
	# Which way it goes next.
	var to := d._spot(clampf(d.gone + d.way * 4.0, 0.0, d.length())) - d.at
	if to.length() > 0.1:
		var way := to.normalized()
		var side := way.orthogonal() * 5.0
		m.draw_colored_polygon(PackedVector2Array([d.at + way * 7.0, d.at - way * 3.0 + side, d.at - way * 3.0 - side]), Color("6d7a56"))


func _draw_vent(v: Vent) -> void:
	var m := moving
	m.draw_rect(Rect2(v.box.position + Vector2(0, 6), v.box.size), Color(0, 0, 0, 0.45))
	m.draw_rect(v.box, DARK)
	m.draw_rect(v.box.grow(-1.5), Color("9a5a42"))
	var now := v.state()
	for i in 3:
		var hole := v.box.position + Vector2(v.box.size.x * (i + 0.5) / 3.0, v.box.size.y / 2.0)
		m.draw_circle(hole, 5.0, DARK)
		m.draw_circle(hole, 3.0, Color("ffb35a") if now != "calm" else Color("5a2f28"))
		if now == "puff":
			m.draw_circle(hole + Vector2(sin(age * 20.0 + i) * 2.0, -6), 4.0, Color(1, 1, 1, 0.6))
		elif now == "blow":
			for k in 5:
				var up := fposmod(age * 90.0 + k * 9.0, 45.0)
				m.draw_circle(hole + Vector2(sin(age * 18.0 + k * 2.0) * 3.0, -up), 5.0 + up * 0.12, Color(1, 1, 1, 0.75 - up * 0.014))


## Open: wide petals. Trembling: shakes and pales. Curled: a small green bud, which
## swells just before it opens. Big ones are purple and never close.
func _draw_flower(f: Flower) -> void:
	var m := moving
	var r := f.size() / 2.0
	var tint: Color = {"K": Color("f08ac0"), "F": Color("f6cf4a"), "M": Color("a78be8")}[f.kind_of]
	var c := f.at
	m.draw_line(c + Vector2(0, 6), c + Vector2(0, r + 26.0), Color("2f5a36"), 4.0 + f.width)
	if f.trembling():
		c += Vector2(sin(age * 55.0), cos(age * 43.0)) * 1.5
		tint = tint.lerp(Color.WHITE, 0.35 + 0.35 * sin(age * 22.0))
	if f.bloom < 0.3:
		var swell := clampf(1.0 - f.opens_in() / 0.5, 0.0, 1.0)
		var bud := r / 3.0 + swell * 4.0
		m.draw_circle(c, bud + 1.5, DARK)
		m.draw_circle(c, bud, Color("4c8f4f"))
		m.draw_circle(c + Vector2(0, -bud * 0.45), bud * (0.35 + swell * 0.25), tint.darkened(0.15))
		return
	var spread := r * f.bloom
	var petals := 6 + f.width * 2
	m.draw_circle(c + Vector2(0, 4), spread, Color(0, 0, 0, 0.45))
	m.draw_circle(c, spread * 0.82, DARK)
	for i in petals:
		m.draw_circle(c + Vector2.from_angle((i + 0.5) * TAU / petals) * spread * 0.68, spread * 0.32 + 1.2, DARK)
	for i in petals:
		m.draw_circle(c + Vector2.from_angle((i + 0.5) * TAU / petals) * spread * 0.68, spread * 0.32, tint if i % 2 == 0 else tint.darkened(0.1))
	m.draw_circle(c, spread * 0.7, tint)
	m.draw_circle(c, spread * 0.36, Color("b9762c") if f.kind_of == "F" else Color("fff1b8"))


## Tied up it is a roll of planks at the west end. Let down, it rolls out from there.
func _draw_bridge(b: Bridge) -> void:
	var m := moving
	var shown := int(b.unrolled * b.cells.size())
	for i in shown:
		var box := _box(b.cells[i].x, b.cells[i].y)
		_draw_planks(m, b.cells[i])
		for side in [Vector2i.UP, Vector2i.DOWN]:
			if not b.cells.has(b.cells[i] + side):
				var y := 1.0 if side == Vector2i.UP else tile - 1.0
				m.draw_line(box.position + Vector2(0, y), box.position + Vector2(tile, y), Color("e6d2a0"), 2.0)
	if shown < b.cells.size():
		var box := _bounds(b.cells)
		var tall := box.size.y * tile
		var roll := Rect2(Vector2(b.cells[shown].x, box.position.y) * tile, Vector2(12, tall))
		m.draw_rect(roll, DARK)
		m.draw_rect(roll.grow(-1.0), Color("b98a55"))
		m.draw_line(roll.position + Vector2(6, 1), roll.position + Vector2(6, tall - 1), Color("5d4430"), 2.0)
