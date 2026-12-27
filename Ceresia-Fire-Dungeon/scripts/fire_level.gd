extends "res://scripts/ice_level.gd"
## The Fire Dungeon, read from data/levels/fire_dungeon.txt and added to the roads and the
## Ice Dungeon. Its file has its own characters:
##
##   ~  lava     ^  fire vent, in the floor     .  floor
##   &  cracked wall     h  hidden cracked wall. Touching ones break together.
##   u  stone to carry     *  the plate it belongs on
##   N  Cinder Newt     R  Red Cinder Newt
##   X  Popstone Bombs     @  an amulet     %  fountain of clarity     ?  sign
##   K  Kilnback, after the Newts     o  a raft of cooled rock, moving along its track of -
##   P  powder, where a fuse is lit     s  the short fuse     l  the long one
##   Y  high brazier, for Flame Arrows     i  the ice it melts, in front of a door
##   B  the Fire Lizard's crystal     +  high ledge, out of reach
##   1 to 9  doors, numbered by the room they lead to     S  the way in from Ember Rise

const FIRE_FILE := "res://data/levels/fire_dungeon.txt"
const EMBER := "FIRE"
const VENTS := "FIRE2"
const SLAG := "FIRE3"
const SHRINE := "FIRE4"
const CELLS := "FIRE5"
const KILN := "FIRE6"
const FUSES := "FIRE7"
const CROWN := "FIRE8"
const ASH := "FIRE9"

## What this file's characters are called once they are in the grid with the others.
const FIRE_NAMES := {"~": "λ", "^": "ν", "&": "κ", "h": "χ", "u": "ς", "*": "π", "N": "η", "R": "ρ", "X": "β", "@": "α",
	"K": "θ", "o": "Q", "P": "ω", "s": "σ", "l": "μ", "Y": "ψ", "i": "ι", "B": "φ", "+": "ξ"}
const FIRE_DOORS := {
	EMBER: {"S": "8", "2": "①", "4": "④"},
	VENTS: {"1": "①", "3": "②"},
	SLAG: {"2": "②", "4": "③"},
	SHRINE: {"3": "③", "1": "④", "5": "⑤"},
	CELLS: {"4": "⑤", "6": "⑥"},
	KILN: {"5": "⑥", "7": "⑦"},
	FUSES: {"6": "⑦", "8": "⑧", "9": "⑨"},
	CROWN: {"7": "⑧"},
	ASH: {"7": "⑨"},
}
const LAVA := "λ"
const JET := "ν"
const CRACKED := "κ"
const HIDDEN := "χ"
const SLAG_DOOR := "③"           # shut on the Slag Works side until a stone lies on the plate
const TWIN_DOOR := "④"           # its two cracked walls, in rooms 1 and 4, are one
const KILN_DOOR := "⑦"           # shut on the Kiln Pit side until everyone there is beaten
const CROWN_DOOR := "⑧"          # opens when both sparks arrive together, shut again during the fight
const ICE_DOOR := "ι"            # in front of the way to the Ash Cache
const POWDER := "ω"
const CORDS := "σμ"
const LEDGE := "ξ"
const RAFT := "Q-"
const HOT := {"ground": Color("8f6457"), "rock": Color("6b2f33"), "drop": Color("e2541c"), "face": Color("3b1a1f"), "leaf": Color("8a5a34")}
const GLOW := Color("ffb238")


## A cracked wall. One bomb by any of its cells breaks all of it.
class Crack extends RefCounted:
	var cells: Array[Vector2i] = []
	var hidden := false
	var open := false


## A fire vent across the floor: calm, then smoke as a warning, then flames too tall to jump.
class Jet extends RefCounted:
	var box := Rect2()
	var second := false          # takes turns with the one before
	var clock := 0.0

	func state() -> String:
		var calm := F.n("jet_calm")
		var beat := calm + F.n("jet_puff") + F.n("jet_blow")
		var t := fposmod(clock - (beat / 2.0 if second else 0.0), beat)
		return "calm" if t < calm else "puff" if t < calm + F.n("jet_puff") else "blow"


## A fuse from its powder to the boss door. The spark runs along it, then waits a moment.
class Fuse extends RefCounted:
	var path: Array[Vector2] = []
	var gone := -1.0             # tiles the spark has run, below 0 while it isn't lit
	var waits := 0.0             # above 0 while the spark glows at the door

	func length() -> float:
		return path.size() - 1.0

	func resting() -> bool:
		return gone < 0.0 and waits <= 0.0

	func spark() -> Vector2:
		if waits > 0.0:
			return path[-1]
		var i := mini(int(gone), path.size() - 2)
		return path[i].lerp(path[i + 1], gone - i)


var cracks: Array[Crack] = []
var jets: Array[Jet] = []
var newts: Array = []            # [kind, spot]
var stone_homes: Array[Vector2] = []
var weight := Vector2.ZERO       # the plate in the Slag Works
var weight_done := false
var slabs := {}                  # lava cells where a stone hardened
var bombs := Vector2.ZERO
var bombs_taken := false
var well := Vector2.ZERO         # this dungeon's fountain
var fire_amulets := {}           # room: where its amulet is
var kiln_done := false
var fuses: Array[Fuse] = []
var fuses_done := false
var high_brazier := Vector2.ZERO
var ice_melted := false
var crown := Vector2.ZERO        # where the crystal ends up
var crown_shut := false          # during the fight
var lizard_beaten := false
var fire_crystal_taken := false
var cooled: bool:                # the lava of the Ash Cache, once its amulet is taken
	get: return amulets_taken.has(ASH)


func load_map() -> void:
	parse("\n".join([FileAccess.get_file_as_string(path), _renamed(FileAccess.get_file_as_string(ROOMS_FILE)),
		_renamed(FileAccess.get_file_as_string(FIRE_FILE), FIRE_DOORS, FIRE_NAMES)]))


func in_fire(s: Screen) -> bool:
	return s != null and s.id.begins_with(EMBER)


func _read_things() -> void:
	super._read_things()
	for list in [cracks, jets, newts, stone_homes, fuses]:
		list.clear()
	var seen := {}
	var twin := Crack.new()
	for s in screens:
		if not in_fire(s):
			continue
		for cell in _cells_in(s):
			var c := look_at_cell(cell)
			match c:
				"η", "ρ", "θ": newts.append([c, middle(cell)])
				"ς": stone_homes.append(middle(cell))
				"π": weight = middle(cell)
				"β": bombs = middle(cell)
				"%": well = middle(cell)
				"α": fire_amulets[s.id] = middle(cell)
				"ψ": high_brazier = middle(cell)
				"φ": crown = middle(cell)
				POWDER: fuses.append(_follow_fuse(cell))
			if seen.has(cell) or not (JET + CRACKED + HIDDEN).contains(c):
				continue
			var group := _group(cell, c, seen)
			if c == JET:
				var j := Jet.new()
				var box := _bounds(group)
				j.box = Rect2(Vector2(box.position) * tile, Vector2(box.size) * tile)
				j.second = jets.size() % 2 == 1
				jets.append(j)
			elif group.any(func(g): return SIDES.any(func(side): return look_at_cell(g + side) == TWIN_DOOR)):
				twin.cells.append_array(group)
			else:
				var k := Crack.new()
				k.cells = group
				k.hidden = c == HIDDEN
				cracks.append(k)
	cracks.append(twin)


func start_over() -> void:
	super.start_over()
	for c in cracks:
		c.open = false
	for j in jets:
		j.clock = 0.0
	weight_done = false
	slabs.clear()
	bombs_taken = false
	kiln_done = false
	fuses_done = false
	ice_melted = false
	crown_shut = false
	lizard_beaten = false
	fire_crystal_taken = false
	reset_fuses()
	_lay_fire_floor()


func _lay_fire_floor() -> void:
	for s in screens:
		if in_fire(s):
			for cell in _cells_in(s):
				_put(cell, _fire_floor(cell))
	redraw()


func _fire_floor(cell: Vector2i) -> String:
	var c := look_at_cell(cell)
	if c == LAVA or RAFT.contains(c):
		return "." if slabs.has(cell) or cooled and room(ASH).cells.has_point(cell) else "~"
	if c == LEDGE or c == "ψ":
		return "#"
	if c == KILN_DOOR and room(KILN).cells.has_point(cell):
		return "." if kiln_done else "#"
	if c == CROWN_DOOR:
		return "#" if (crown_shut if room(CROWN).cells.has_point(cell) else not fuses_done) else "."
	if c == ICE_DOOR:
		return "." if ice_melted else "#"
	if c == SLAG_DOOR and room(SLAG).cells.has_point(cell):
		return "." if weight_done else "#"
	if (CRACKED + HIDDEN).contains(c):
		return "." if crack_of(cell).open else "#"
	return "#" if WALLS.contains(c) else "."


## Everything done that comes before this room, for starting in the middle.
func skip_to_fire(id: String) -> void:
	var later := [KILN, FUSES, CROWN, ASH].find(id)
	if id in [SHRINE, CELLS] or later >= 0:
		weight_done = true
		harden(weight + Vector2(tile * 5.0, 0))
	if id == CELLS:
		bombs_taken = true
		# The wall in front of the way to the Cracked Walls.
		for c in cracks:
			if links["⑤"].any(func(at): return cell_of(at) + Vector2i.RIGHT * 3 == c.cells[0]):
				c.open = true
	if later >= 0:
		bombs_taken = true
		for c in cracks:
			c.open = not c.hidden and not room(FUSES).cells.has_point(c.cells[0])
	kiln_done = later >= 1
	fuses_done = id == CROWN
	ice_melted = id == ASH
	_lay_fire_floor()


# --- The way through the later rooms ---

func win_kiln() -> void:
	kiln_done = true
	_lay_fire_floor()


func melt_ice() -> void:
	ice_melted = true
	_lay_fire_floor()


func shut_crown(on: bool) -> void:
	crown_shut = on
	_lay_fire_floor()


func take_amulet(id: String) -> void:
	super.take_amulet(id)
	_lay_fire_floor()


## Where to walk next from here to there: straight, or around lava and rocks by tiles.
func next_step(from: Vector2, to: Vector2) -> Vector2:
	if _clear_walk(from, to):
		return to
	var first := cell_of(from)
	var last := cell_of(to)
	var came := {last: last}
	var queue: Array[Vector2i] = [last]
	while not queue.is_empty() and not came.has(first):
		var c: Vector2i = queue.pop_front()
		for side in SIDES:
			if not came.has(c + side) and tile_at(c + side) == "." and way_out(middle(c + side)) == "":
				came[c + side] = c
				queue.append(c + side)
	if not came.has(first):
		return to
	# The farthest tile on the way that can be walked to in a straight line.
	var best: Vector2i = came[first]
	var c := best
	while c != last:
		c = came[c]
		if not _clear_walk(from, middle(c)):
			break
		best = c
	return middle(best)


func _clear_walk(from: Vector2, to: Vector2) -> bool:
	var wide := from.direction_to(to).orthogonal() * 10.0
	for i in range(1, 25):
		var p := from.lerp(to, i / 24.0)
		if tile_at(cell_of(p + wide)) != "." or tile_at(cell_of(p - wide)) != ".":
			return false
	return true


# --- Fuses ---

## From the powder, over the cracked wall and along the one cord behind it.
func _follow_fuse(first: Vector2i) -> Fuse:
	var f := Fuse.new()
	var cord := ""
	var seen := {}
	var cell := first
	while true:
		seen[cell] = true
		f.path.append(middle(cell))
		var next := cell
		for side in SIDES:
			var c := look_at_cell(cell + side)
			if not seen.has(cell + side) and (c == cord if cord != "" else c == CRACKED or cell != first and CORDS.contains(c)):
				next = cell + side
				break
		if next == cell:
			return f
		if CORDS.contains(look_at_cell(next)):
			cord = look_at_cell(next)
		cell = next
	return f


func reset_fuses() -> void:
	for f in fuses:
		f.gone = -1.0
		f.waits = 0.0


## The fuse whose powder, or the wall in front of it, is this close.
func fuse_near(p: Vector2, reach: float) -> Fuse:
	for f in fuses:
		if screen_at(p) == screen_at(f.path[0]) and minf(p.distance_to(f.path[0]), p.distance_to(f.path[1])) <= reach:
			return f
	return null


func near_cord(p: Vector2, reach: float) -> bool:
	return screen_at(p) == room(FUSES) and fuses.any(func(f): return f.path.any(func(q): return q.distance_to(p) <= reach))


## Moves the sparks. Says what happened: "" or "arrived", "alone" or "open".
func burn_fuses(dt: float) -> String:
	var news := ""
	for f in fuses:
		if f.waits > 0.0:
			f.waits -= dt
			if f.waits <= 0.0:
				news = "alone"
		elif f.gone >= 0.0:
			f.gone += F.n("fuse_speed") * dt
			if f.gone >= f.length():
				f.gone = -1.0
				f.waits = F.n("fuse_window")
				news = "arrived"
	if news == "arrived" and fuses.all(func(f): return f.waits > 0.0):
		fuses_done = true
		reset_fuses()
		_lay_fire_floor()
		return "open"
	return news


# --- Cracked walls ---

func crack_of(cell: Vector2i) -> Crack:
	for c in cracks:
		if c.cells.has(cell):
			return c
	return null


## The unbroken cracked walls on this screen with a cell this close.
func cracks_near(p: Vector2, reach: float) -> Array:
	return cracks.filter(func(c): return not c.open and c.cells.any(func(cell):
		var b := _box(cell.x, cell.y)
		return screen_at(p) == screen_at(b.get_center()) and p.distance_to(p.clamp(b.position, b.end)) <= reach))


func break_wall(c: Crack) -> void:
	c.open = true
	_lay_fire_floor()


# --- Stones in the slag ---

## A stone hardens into a slab two tiles wide, all of it on the slag if it fits.
func harden(p: Vector2) -> void:
	var first := Vector2i((p / tile - Vector2(0.5, 0.5)).floor())
	var best: Array[Vector2i] = []
	for off in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
		var cells: Array[Vector2i] = []
		for add in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
			if look_at_cell(first + off + add) == LAVA:
				cells.append(first + off + add)
		if cells.size() > best.size():
			best = cells
	for cell in best:
		slabs[cell] = true
	_lay_fire_floor()


func press_weight() -> void:
	weight_done = true
	_lay_fire_floor()


## The slag is as it was, unless the puzzle is done: then the way back stays.
func reset_slag() -> void:
	if not weight_done:
		slabs.clear()
		_lay_fire_floor()


# --- Fire vents ---

func step(dt: float) -> void:
	super.step(dt)
	for j in jets:
		j.clock += dt


func jet_at(p: Vector2) -> Jet:
	for j in jets:
		if j.box.has_point(p):
			return j
	return null


## Nobody comes back from a fall onto a vent.
func is_safe(p: Vector2) -> bool:
	return super.is_safe(p) and look_at_cell(cell_of(p)) != JET


# --- Placeholder pictures ---

func _colors(cell: Vector2i) -> Dictionary:
	return HOT if in_fire(shown) else super._colors(cell)


func _draw() -> void:
	super._draw()
	if not in_fire(shown):
		return
	# Beyond the edge of the whole map there is only rock.
	var all := Rect2(Vector2.ZERO, size())
	draw_rect(Rect2(-160, -160, all.size.x + 320, 160), HOT["rock"])
	draw_rect(Rect2(-160, all.size.y, all.size.x + 320, 160), HOT["rock"])
	draw_rect(Rect2(-160, 0, 160, all.size.y), HOT["rock"])
	draw_rect(Rect2(all.size.x, 0, 160, all.size.y), HOT["rock"])
	for cell in _cells_in(shown):
		var b := _box(cell.x, cell.y)
		var c := look_at_cell(cell)
		var lava := c == LAVA or RAFT.contains(c)
		if lava and tile_at(cell) == "~":
			draw_rect(b, HOT["drop"] if (cell.x + cell.y) % 2 == 0 else HOT["drop"].lightened(0.04))
			# A dark crust along every bank, so the edge is easy to see.
			for side in SIDES:
				if tile_at(cell + side) == "~":
					continue
				var mid := b.get_center() + Vector2(side) * (tile / 2.0 - 2.0)
				var along := Vector2(side.y, side.x).abs() * tile / 2.0
				draw_line(mid - along, mid + along, HOT["face"], 8.0 if side == Vector2i.UP else 4.0)
		elif lava:
			draw_rect(b, Color("55474d"))
			draw_rect(b.grow(-1.5), Color("7d6d72"))
			draw_line(b.position + Vector2(5, 8), b.position + Vector2(15, 14), Color("55474d"), 1.5)
		elif c == JET:
			draw_rect(b, Color("4a2a2c"))
			draw_rect(b.grow(-2.0), Color("633a38"))
		elif c == LEDGE:
			draw_rect(b, HOT["rock"].lightened(0.16 if (cell.x + cell.y) % 2 == 0 else 0.2))
			if look_at_cell(cell + Vector2i.DOWN) != LEDGE:
				draw_rect(Rect2(b.position + Vector2(0, tile * 0.55), Vector2(tile, tile * 0.45)), HOT["face"])
		elif c == "ψ":
			draw_rect(b, HOT["ground"])
	if shown.id == FUSES:
		_draw_fuses()
	if shown.id == SLAG:
		var b := Rect2(weight - Vector2(tile, tile) / 2.0, Vector2(tile, tile)).grow(-2.0)
		draw_rect(b, DARK)
		draw_rect(b.grow(-1.5), Color("8ed06a") if weight_done else Color("f3c64a"))
		draw_rect(b.grow(-5.0), Color("5c9a45") if weight_done else Color("c4922a"))


func _draw_moving() -> void:
	if not in_fire(shown):
		super._draw_moving()
		return
	# The lava first, so that a raft lies on top of it.
	var m := moving
	for cell in _cells_in(shown):
		if tile_at(cell) != "~":
			continue
		var mid := middle(cell)
		var s := sin(age * 1.1 + cell.x * 1.7 + cell.y * 2.3)
		if (cell.x * 3 + cell.y * 5) % 3 == 0:
			m.draw_line(mid + Vector2(-8 + s * 3, s * 2), mid + Vector2(6 + s * 3, s * 2), Color(GLOW, 0.75), 3.0)
		var pop := fposmod(age * 0.6 + (cell.x * 7 + cell.y * 13) % 10 / 10.0, 1.0)
		if (cell.x * 5 + cell.y * 7) % 6 == 0:
			m.draw_circle(mid + Vector2(5, 4), 1.0 + 4.0 * pop, Color(1, 0.88, 0.45, 0.9 * (1.0 - pop)))
	super._draw_moving()
	for f in fuses:
		if shown.id == FUSES and not f.resting():
			_draw_spark(f)
	for j in jets:
		if screen_at(j.box.get_center()) == shown:
			_draw_jet(j)
	for c in cracks:
		if not c.open:
			for cell in c.cells:
				if shown.cells.has_point(cell):
					_draw_embers(cell, c.hidden)


## A cord on the floor, orange for the short one and pale for the long one.
func _draw_fuses() -> void:
	for f in fuses:
		var tint := Color("f08a3c") if f.length() < 20.0 else Color("f2e2b0")
		var line := PackedVector2Array(f.path)
		draw_polyline(line, DARK, 6.0)
		draw_polyline(line, tint, 3.0)
		for i in range(1, f.path.size()):
			var mid := f.path[i - 1].lerp(f.path[i], 0.5)
			draw_circle(mid, 1.6, tint.darkened(0.45))
		draw_circle(f.path[0], 10.0, DARK)
		draw_circle(f.path[0], 8.5, Color("6a6472"))
		draw_circle(f.path[0], 6.0, Color("2a2630"))
		for k in 5:
			draw_circle(f.path[0] + Vector2.from_angle(k * 1.4) * 3.2, 1.3, tint)


func _draw_spark(f: Fuse) -> void:
	var p := f.spark()
	moving.draw_circle(p, 11.0 + sin(age * 30.0) * 2.0, Color(1, 0.7, 0.2, 0.35))
	moving.draw_circle(p, 4.5, Color("fff0b0"))
	for i in 6:
		var way := Vector2.from_angle(i * TAU / 6.0 + age * 7.0)
		moving.draw_line(p + way * 5.0, p + way * (9.0 + 3.0 * sin(age * 25.0 + i)), GLOW, 1.8)


## A raft of cooled rock. Nothing moves once the lava has cooled.
func _draw_mover(d: Mover) -> void:
	if not in_fire(shown):
		super._draw_mover(d)
		return
	if cooled:
		return
	var b := Rect2(d.at - Mover.HALF, Mover.HALF * 2.0)
	moving.draw_rect(b.grow(3.0), Color(GLOW, 0.6))
	moving.draw_rect(b, DARK)
	moving.draw_rect(b.grow(-1.5), Color("6a5a60"))
	moving.draw_rect(b.grow_individual(-1.5, -1.5, -1.5, -8.0), Color("8a787d"))
	moving.draw_line(d.at + Vector2(-14, -10), d.at + Vector2(-4, 2), Color("55474d"), 1.5)
	moving.draw_line(d.at + Vector2(5, -6), d.at + Vector2(15, 4), Color("55474d"), 1.5)


func deck_at(p: Vector2) -> Deck:
	if in_fire(screen_at(p)) and tile_at(cell_of(p)) != "~":
		return null
	return super.deck_at(p)


## Along the wall's face, a few sparks now and then. For a hidden one they are the only sign.
func _draw_embers(cell: Vector2i, hidden: bool) -> void:
	var t := fposmod(age, 3.0 if hidden else 2.2) / 1.1
	if t >= 1.0:
		return
	var mid := middle(cell)
	for i in 4:
		var at_spot := mid + Vector2(-8 + i * 5.5 + sin(age * 5.0 + i) * 1.5, 7.0 - t * (10.0 + i % 3 * 4.0))
		moving.draw_circle(at_spot, 1.8 * (1.0 - t) + 0.4, Color(GLOW, 0.9 * (1.0 - t)))


func _draw_jet(j: Jet) -> void:
	var m := moving
	var now := j.state()
	var wide := j.box.size.x > j.box.size.y
	var count := roundi(maxf(j.box.size.x, j.box.size.y) / tile)
	for i in count:
		var hole := j.box.position + (Vector2(i + 0.5, 0.5) if wide else Vector2(0.5, i + 0.5)) * tile
		m.draw_circle(hole, 7.0, DARK)
		m.draw_circle(hole, 5.0, Color("ffb238") if now == "blow" else Color("c4481e") if now == "puff" else Color("4a1a1a"))
		if now == "puff":
			for k in 3:
				var up := fposmod(age * 30.0 + k * 8.0 + i * 5.0, 24.0)
				m.draw_circle(hole + Vector2(sin(age * 9.0 + k * 2.0) * 3.0, -up), 3.5 + up * 0.12, Color(0.85, 0.82, 0.82, 0.75 - up * 0.025))
		elif now == "blow":
			for part in [[10.0, 46.0, Color("e8431c")], [7.0, 36.0, Color("ff9a2c")], [4.0, 24.0, Color("ffe27a")]]:
				var tip: float = part[1] + sin(age * 24.0 + i * 2.0 + part[0]) * 4.0
				m.draw_colored_polygon(PackedVector2Array([hole + Vector2(-part[0], 5), hole + Vector2(-part[0] * 0.8, -tip * 0.5), hole + Vector2(sin(age * 17.0 + i) * 2.5, -tip), hole + Vector2(part[0] * 0.8, -tip * 0.5), hole + Vector2(part[0], 5)]), part[2])


func _draw_walls() -> void:
	super._draw_walls()
	if not in_fire(shown):
		return
	var m := walls
	for cell in _cells_in(shown):
		var b := _box(cell.x, cell.y)
		var c := look_at_cell(cell)
		if c == SLAG_DOOR and tile_at(cell) == "#":
			_draw_shut_door(m, b, Color("f3c64a"))
		elif c == KILN_DOOR and tile_at(cell) == "#":
			_draw_shut_door(m, b, Color("e8506a"))
		elif c == CROWN_DOOR:
			_draw_crown_door(m, b, tile_at(cell) == "#")
		elif c == ICE_DOOR and not ice_melted:
			m.draw_rect(b, DARK)
			m.draw_rect(b.grow(-1.0), Color("8fdcf0"))
			m.draw_colored_polygon(PackedVector2Array([b.position + Vector2(3, 21), b.position + Vector2(8, 3), b.position + Vector2(13, 21)]), Color("e3f8ff"))
			m.draw_colored_polygon(PackedVector2Array([b.position + Vector2(12, 21), b.position + Vector2(17, 7), b.position + Vector2(21, 21)]), Color("c4effb"))
		elif (CRACKED + HIDDEN).contains(c) and not crack_of(cell).open:
			_draw_hot_stone(m, b, tile_at(cell + Vector2i.DOWN) != "#")
			# The rock above has no front here, which would give a hidden one away.
			if look_at_cell(cell + Vector2i.UP) == "#":
				_draw_hot_stone(m, _box(cell.x, cell.y - 1), false)
			if c == CRACKED:
				var top := b.position
				m.draw_polyline(PackedVector2Array([top + Vector2(12, 1), top + Vector2(8, 7), top + Vector2(14, 12), top + Vector2(10, 18), top + Vector2(13, 23)]), DARK, 2.5)
				m.draw_line(top + Vector2(14, 12), top + Vector2(21, 15), DARK, 2.0)
				m.draw_line(top + Vector2(8, 7), top + Vector2(2, 10), DARK, 2.0)


## Bigger than the other doors on the side it is entered from.
func _draw_crown_door(m: Node2D, b: Rect2, shut: bool) -> void:
	if shown.id == CROWN:
		if shut:
			_draw_shut_door(m, b, Color("e8506a"))
		return
	var big := b.grow_individual(tile * 0.6, tile * 0.7, tile * 0.6, 0)
	m.draw_rect(big.grow(2.0), DARK)
	m.draw_rect(big, Color("8c3f34"))
	if not shut:
		m.draw_rect(big.grow_individual(-7, -6, -7, 0), DARK)
		return
	m.draw_line(big.position + Vector2(big.size.x / 2.0, 0), big.position + Vector2(big.size.x / 2.0, big.size.y), DARK, 2.0)
	var mid := big.get_center()
	m.draw_colored_polygon(PackedVector2Array([mid + Vector2(-12, 8), mid + Vector2(-13, -9), mid + Vector2(-6, -1), mid + Vector2(0, -12), mid + Vector2(6, -1), mid + Vector2(13, -9), mid + Vector2(12, 8)]), DARK)
	m.draw_colored_polygon(PackedVector2Array([mid + Vector2(-10, 6), mid + Vector2(-11, -5), mid + Vector2(-5, 2), mid + Vector2(0, -8), mid + Vector2(5, 2), mid + Vector2(11, -5), mid + Vector2(10, 6)]), Color("f3c64a"))


func _draw_hot_stone(m: Node2D, b: Rect2, front: bool) -> void:
	m.draw_rect(b, HOT["rock"].darkened(0.12))
	m.draw_rect(b.grow(-1.0), HOT["rock"])
	if front:
		m.draw_rect(Rect2(b.position + Vector2(0, tile * 0.5), Vector2(tile, tile * 0.5)), HOT["rock"].darkened(0.4))
