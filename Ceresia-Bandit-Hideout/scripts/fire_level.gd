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
##   p  pot     b  bush. Both can be broken, and hold bombs.
##   T  pillar that a bomb topples     V  vent to stand on, over the lava, while it is off
##   m  Ember Moth
##   M  mouth in the wall that shoots lava     |  a raft's track, up and down
##   B  the Fire Lizard's crystal     +  high ledge, out of reach
##   1 to 9, ⑩ to ⑬  doors, numbered by the room they lead to     S  the way in from Ember Rise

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
const TOP := "FIRE10"
const STEPS := "FIRE11"
const FERRY := "FIRE12"
const FORGE := "FIRE13"

## What this file's characters are called once they are in the grid with the others.
const FIRE_NAMES := {"~": "λ", "^": "ν", "&": "κ", "h": "χ", "u": "ς", "*": "π", "N": "η", "R": "ρ", "X": "β", "@": "α",
	"K": "θ", "o": "Q", "P": "ω", "s": "σ", "l": "μ", "Y": "ψ", "i": "ι", "B": "φ", "+": "ξ",
	"p": "δ", "b": "γ", "T": "τ", "V": "υ", "M": "Ω", "m": "Σ"}
const FIRE_DOORS := {
	EMBER: {"S": "8", "2": "①", "4": "④"},
	VENTS: {"1": "①", "3": "②"},
	SLAG: {"2": "②", "4": "③"},
	SHRINE: {"3": "③", "1": "④", "5": "⑤"},
	CELLS: {"4": "⑤", "6": "⑥"},
	KILN: {"5": "⑥", "7": "⑦"},
	FUSES: {"6": "⑦", "9": "⑨"},
	TOP: {"7": "⑩", "⑪": "⑪"},
	STEPS: {"⑩": "⑪", "⑫": "⑫"},
	FERRY: {"⑪": "⑫", "⑬": "⑬"},
	FORGE: {"⑫": "⑬", "8": "⑧"},
	CROWN: {"⑬": "⑧"},
	ASH: {"7": "⑨"},
}
const LAVA := "λ"
const JET := "ν"
const CRACKED := "κ"
const HIDDEN := "χ"
const SLAG_DOOR := "③"           # shut on the Slag Works side until a stone lies on the plate
const TWIN_DOOR := "④"           # its two cracked walls, in rooms 1 and 4, are one
const KILN_DOOR := "⑦"           # shut on the Kiln Pit side until everyone there is beaten
const STAIRS := "⑩"              # to the top floor. Opens when both sparks arrive together.
const CROWN_DOOR := "⑧"          # opens when the Forge Gate is clear, shut again during the fight
const ICE_DOOR := "ι"            # in front of the way to the Ash Cache
const POWDER := "ω"
const CORDS := "σμ"
const LEDGE := "ξ"
const RAFT := "Q-|"
const POTS := "δγ"
const PILLAR := "τ"
const PAD := "υ"
const MOUTH := "Ω"
const MOTH := "Σ"
const REACH := 5                 # tiles of lava a fallen pillar crosses
## The way through the two pillar rooms, for starting beyond them: [pillar, where it falls]
const BRIDGES := {
	TOP: [[Vector2i(3, 9), Vector2i.UP], [Vector2i(5, 3), Vector2i.RIGHT]],
	STEPS: [[Vector2i(3, 11), Vector2i.RIGHT], [Vector2i(9, 9), Vector2i.UP], [Vector2i(11, 3), Vector2i.RIGHT], [Vector2i(19, 3), Vector2i.RIGHT]],
}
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


## A pillar falls away from the bomb beside it. Across the lava it stays as a bridge.
## Anywhere else it breaks, and stands again a little later.
class Pillar extends RefCounted:
	var cell := Vector2i.ZERO
	var way := Vector2i.ZERO
	var state := "stands"        # stands, falls, lies or broken
	var t := 0.0


## A vent on a rock in the lava: ground to stand on, until it burns.
class Pad extends Deck:
	var box := Rect2()
	var second := false          # takes turns with the one before
	var clock := 0.0

	func place() -> void:
		at = home

	func step(dt: float) -> void:
		last_at = at
		clock += dt

	func beat() -> float:
		return F.n("pad_calm") + F.n("pad_puff") + F.n("pad_blow")

	func state() -> String:
		var calm := F.n("pad_calm")
		var t := fposmod(clock - (beat() / 2.0 if second else 0.0), beat())
		return "calm" if t < calm else "puff" if t < calm + F.n("pad_puff") else "blow"

	func holds(p: Vector2) -> bool:
		return box.has_point(p)


## A mouth in the wall. It glows, then shoots a ball of lava straight ahead.
class Mouth extends RefCounted:
	var at := Vector2.ZERO
	var dir := Vector2.DOWN
	var second := false
	var clock := 0.0
	var lit := false             # only for the picture

	func until_shot() -> float:
		var beat := F.n("mouth_wait")
		return beat - fposmod(clock - (beat / 2.0 if second else 0.0), beat)

	func glows() -> bool:
		return until_shot() < F.n("mouth_warn")


## A fuse from its powder to the stairs. The spark runs along it, then waits a moment.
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
var wells := {}                  # room: its fountain
var fire_amulets := {}           # room: where its amulet is
var kiln_done := false
var forge_done := false
var pots: Array = []             # [kind, spot], in both dungeons
var pillars: Array[Pillar] = []
var crossed := {}                # pillar rooms that were crossed. Their bridges stay.
var pads: Array[Pad] = []
var mouths: Array[Mouth] = []
var fuses: Array[Fuse] = []
var fuses_done := false
var high_brazier := Vector2.ZERO
var ice_melted := false
var crown := Vector2.ZERO        # where the crystal ends up
var crown_shut := false          # during the fight
var lizard_beaten := false
var fire_crystal_taken := false


func load_map() -> void:
	parse("\n".join([FileAccess.get_file_as_string(path), _renamed(FileAccess.get_file_as_string(ROOMS_FILE)),
		_renamed(FileAccess.get_file_as_string(FIRE_FILE), FIRE_DOORS, FIRE_NAMES)]))


func in_fire(s: Screen) -> bool:
	return s != null and s.id.begins_with(EMBER)


func _read_things() -> void:
	super._read_things()
	for list in [cracks, jets, newts, stone_homes, fuses, pots, pillars, pads, mouths]:
		list.clear()
	var seen := {}
	var twin := Crack.new()
	for s in screens:
		if not in_dungeon(s) and not in_fire(s):
			continue
		for cell in _cells_in(s):
			var c := look_at_cell(cell)
			if POTS.contains(c):
				pots.append([c, middle(cell)])
			if not in_fire(s):
				continue
			match c:
				PILLAR:
					var p := Pillar.new()
					p.cell = cell
					pillars.append(p)
				MOUTH: _add_mouth(cell)
				"η", "ρ", "θ", MOTH: newts.append([c, middle(cell)])
				"ς": stone_homes.append(middle(cell))
				"π": weight = middle(cell)
				"β": bombs = middle(cell)
				"%": wells[s.id] = middle(cell)
				"α": fire_amulets[s.id] = middle(cell)
				"ψ": high_brazier = middle(cell)
				"φ": crown = middle(cell)
				POWDER: fuses.append(_follow_fuse(cell))
			if seen.has(cell) or not (JET + CRACKED + HIDDEN + PAD).contains(c):
				continue
			var group := _group(cell, c, seen)
			if c == PAD:
				_add_pad(group)
			elif c == JET:
				var j := Jet.new()
				var box := _bounds(group)
				j.box = Rect2(Vector2(box.position) * tile, Vector2(box.size) * tile)
				j.second = jets.size() % 2 == 1
				jets.append(j)
			elif group.any(_by_twin_door):
				twin.cells.append_array(group)
			else:
				var k := Crack.new()
				k.cells = group
				k.hidden = c == HIDDEN
				cracks.append(k)
	cracks.append(twin)


func _by_twin_door(cell: Vector2i) -> bool:
	return SIDES.any(func(side): return look_at_cell(cell + side) == TWIN_DOOR)


## A moth starts over whatever lies on both sides of it.
func _over_lava(cell: Vector2i) -> bool:
	return look_at_cell(cell + Vector2i.LEFT) == LAVA and look_at_cell(cell + Vector2i.RIGHT) == LAVA


func _add_pad(group: Array[Vector2i]) -> void:
	var p := Pad.new()
	var box := _bounds(group)
	p.box = Rect2(Vector2(box.position) * tile, Vector2(box.size) * tile)
	p.home = p.box.get_center()
	p.second = pads.size() % 2 == 1
	pads.append(p)
	_add_deck(p)


## It faces away from the rock behind it.
func _add_mouth(cell: Vector2i) -> void:
	var m := Mouth.new()
	m.at = middle(cell)
	for side in SIDES:
		if look_at_cell(cell + side) != "#" and look_at_cell(cell - side) == "#":
			m.dir = Vector2(side)
	m.second = mouths.size() % 2 == 1
	mouths.append(m)


func start_over() -> void:
	super.start_over()
	for p in pillars:
		p.state = "stands"
	for list in [pads, mouths]:
		for p in list:
			p.clock = 0.0
	crossed.clear()
	forge_done = false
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
		return "." if slabs.has(cell) else "~"
	if c == PAD or c == MOTH and _over_lava(cell):
		return "~"
	if c == PILLAR:
		return "#" if pillar_at(cell).state in ["stands", "falls"] else "."
	if c == LEDGE or c == "ψ" or c == MOUTH:
		return "#"
	if c == KILN_DOOR and room(KILN).cells.has_point(cell):
		return "." if kiln_done else "#"
	if c == CROWN_DOOR:
		return "#" if (crown_shut if room(CROWN).cells.has_point(cell) else not forge_done) else "."
	if c == STAIRS and room(FUSES).cells.has_point(cell):
		return "." if fuses_done else "#"
	if c == ICE_DOOR:
		return "." if ice_melted else "#"
	if c == SLAG_DOOR and room(SLAG).cells.has_point(cell):
		return "." if weight_done else "#"
	if (CRACKED + HIDDEN).contains(c):
		return "." if crack_of(cell).open else "#"
	return "#" if WALLS.contains(c) else "."


## Everything done that comes before this room, for starting in the middle.
func skip_to_fire(id: String) -> void:
	var later := [KILN, FUSES, ASH, TOP, STEPS, FERRY, FORGE, CROWN].find(id)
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
	fuses_done = later >= 3
	ice_melted = id == ASH
	forge_done = id == CROWN
	for r in BRIDGES:
		if later > [KILN, FUSES, ASH, TOP, STEPS].find(r) and later >= 3:
			crossed[r] = true
			for b in BRIDGES[r]:
				var p := pillar_at(room(r).cells.position + b[0])
				p.way = b[1]
				_lay_down(p)
	_lay_fire_floor()


# --- The way through the later rooms ---

func win_kiln() -> void:
	kiln_done = true
	_lay_fire_floor()


func win_forge() -> void:
	forge_done = true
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


# --- Pillars ---

func pillar_at(cell: Vector2i) -> Pillar:
	for p in pillars:
		if p.cell == cell:
			return p
	return null


## The closest standing pillar on this screen, if it is within reach.
func pillar_near(at_spot: Vector2, reach: float) -> Pillar:
	var best: Pillar = null
	for p in pillars:
		var d := middle(p.cell).distance_to(at_spot)
		if p.state == "stands" and d <= reach and screen_at(at_spot) == screen_at(middle(p.cell)):
			best = p
			reach = d
	return best


func topple(p: Pillar, from: Vector2) -> void:
	var away := middle(p.cell) - from
	p.way = Vector2i(int(signf(away.x)), 0) if absf(away.x) > absf(away.y) else Vector2i(0, 1 if away.y > 0.0 else -1)
	p.state = "falls"
	p.t = 0.0


## True if it reaches from here to ground on the far side.
func spans(p: Pillar) -> bool:
	for i in range(1, REACH + 1):
		if look_at_cell(p.cell + p.way * i) != LAVA:
			return false
	return tile_at(p.cell + p.way * (REACH + 1)) == "."


## What a pillar covers as it comes down.
func under_pillar(p: Pillar) -> Rect2:
	var from := middle(p.cell)
	return Rect2(from, Vector2.ZERO).expand(from + Vector2(p.way) * tile * (REACH + 0.5)).grow(tile * 0.6)


func _lay_down(p: Pillar) -> void:
	p.state = "lies"
	for i in range(1, REACH + 1):
		slabs[p.cell + p.way * i] = true


## Moves the falling ones along. Returns those that came down just now.
func fall_pillars(dt: float) -> Array[Pillar]:
	var down: Array[Pillar] = []
	for p in pillars:
		p.t += dt
		if p.state == "falls" and p.t >= F.n("pillar_fall"):
			if spans(p):
				_lay_down(p)
			else:
				p.state = "broken"
			p.t = 0.0
			down.append(p)
	if not down.is_empty():
		_lay_fire_floor()
	return down


func raise_pillar(p: Pillar) -> void:
	p.state = "stands"
	_lay_fire_floor()


## They all stand again, unless the room was crossed.
func reset_pillars(id: String) -> void:
	if crossed.has(id) or not id in [TOP, STEPS, FORGE]:
		return
	var here := room(id).cells
	for p in pillars:
		if here.has_point(p.cell):
			p.state = "stands"
	for cell in slabs.keys():
		if here.has_point(cell):
			slabs.erase(cell)
	_lay_fire_floor()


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
		return screen_at(p) == screen_at(b.get_center()) and maxf(absf(p.x - clampf(p.x, b.position.x, b.end.x)), absf(p.y - clampf(p.y, b.position.y, b.end.y))) <= reach))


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
		for cell in slabs.keys():
			if room(SLAG).cells.has_point(cell):
				slabs.erase(cell)
		_lay_fire_floor()


# --- Fire vents ---

func step(dt: float) -> void:
	super.step(dt)
	for j in jets:
		j.clock += dt
	for m in mouths:
		m.clock += dt
		if m.lit != m.glows():
			m.lit = m.glows()
			walls.queue_redraw()


func jet_at(p: Vector2) -> Jet:
	for j in jets:
		if j.box.has_point(p):
			return j
	return null


## Nobody comes back from a fall onto a vent.
func is_safe(p: Vector2) -> bool:
	return super.is_safe(p) and look_at_cell(cell_of(p)) != JET


func ice_foot() -> Vector2:
	for cell in _cells_in(room(FUSES)):
		if look_at_cell(cell) == ICE_DOOR:
			return _foot(_box(cell.x, cell.y))
	return high_brazier


# --- Pictures ---

func _colors(cell: Vector2i) -> Dictionary:
	return HOT if in_fire(shown) else super._colors(cell)


func _draw() -> void:
	super._draw()
	if not in_fire(shown):
		return
	_fill_outside(HOT["rock"])
	for cell in _cells_in(shown):
		var b := _box(cell.x, cell.y)
		var c := look_at_cell(cell)
		var lava := c == LAVA or c == PAD or c == MOTH and _over_lava(cell) or RAFT.contains(c)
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
			# A slab is two tiles wide.
			var left := cell
			while tile_at(left + Vector2i.LEFT) != "~" and look_at_cell(left + Vector2i.LEFT) == c:
				left += Vector2i.LEFT
			draw_rect(b, Color("2a2226"))
			Pictures.piece(self, "slag-slab", Rect2(36 * ((cell.x - left.x) % 2), 0, 36, 36), b)
		elif c == JET:
			draw_rect(b, Color("4a2a2c"))
			draw_rect(b.grow(-2.0), Color("633a38"))
		elif c == LEDGE:
			draw_rect(b, HOT["rock"].lightened(0.16 if (cell.x + cell.y) % 2 == 0 else 0.2))
			if look_at_cell(cell + Vector2i.DOWN) != LEDGE:
				draw_rect(Rect2(b.position + Vector2(0, tile * 0.55), Vector2(tile, tile * 0.45)), HOT["face"])
		elif c == "ψ":
			draw_rect(b, HOT["ground"])
		elif (CRACKED + HIDDEN).contains(c) and crack_of(cell).open:
			Pictures.draw(self, "cracked-wall", b.get_center(), 1)
	if shown.id == FUSES:
		_draw_fuses()
	if shown.id == SLAG:
		var b := Rect2(weight - Vector2(tile, tile) / 2.0, Vector2(tile, tile)).grow(-2.0)
		draw_rect(b, DARK)
		draw_rect(b.grow(-1.5), Color("8ed06a") if weight_done else Color("f3c64a"))
		draw_rect(b.grow(-5.0), Color("5c9a45") if weight_done else Color("c4922a"))


## Beyond the edge of the whole map there is only rock.
func _fill_outside(rock: Color) -> void:
	var all := size()
	draw_rect(Rect2(-160, -160, all.x + 320, 160), rock)
	draw_rect(Rect2(-160, all.y, all.x + 320, 160), rock)
	draw_rect(Rect2(-160, 0, 160, all.y), rock)
	draw_rect(Rect2(all.x, 0, 160, all.y), rock)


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
	for p in pads:
		if screen_at(p.home) == shown:
			_draw_pad(p)
	super._draw_moving()
	for p in pillars:
		if p.state == "lies" and shown.cells.has_point(p.cell):
			_draw_fallen(p)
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
		var tint := Color(1.25, 0.95, 0.7) if f.length() < 20.0 else Color(1.7, 1.8, 1.9)
		for i in range(1, f.path.size()):
			var back := f.path[i].direction_to(f.path[i - 1])
			var ahead := f.path[i].direction_to(f.path[i + 1]) if i + 1 < f.path.size() else -back
			if back == -ahead:
				Pictures.draw(self, "fuse-straight", f.path[i], 0, tint, back.angle())
			else:
				# The corner's picture goes from the top to the left.
				var first := back if back.is_equal_approx(ahead.rotated(PI / 2.0)) else ahead
				Pictures.draw(self, "fuse-corner", f.path[i], 0, tint, Vector2.UP.angle_to(first))
		Pictures.draw(self, "fuse-powder-dish", f.path[0])


func _draw_spark(f: Fuse) -> void:
	var p := f.spark()
	moving.draw_circle(p, 11.0 + sin(age * 30.0) * 2.0, Color(1, 0.7, 0.2, 0.35))
	Pictures.draw(moving, "fuse-spark", p, int(age * 14.0) % 3, Color.WHITE, 0.0, Vector2.ONE * 1.5)


## The rock under a vent. The vent itself is drawn like the ones in the floor.
func _draw_pad(p: Pad) -> void:
	var top := p.box.position + Mover.HALF
	for y in 3:
		Pictures.draw(moving, "cooled-rock-raft", top + Vector2(0, y * (p.box.size.y / 2.0 - Mover.HALF.y)))
	var now := p.state()
	if now == "blow":
		moving.draw_rect(p.box.grow(-3.0), Color(1, 0.35, 0.1, 0.35))
	for y in 3:
		_draw_hole(p.box.position + Vector2(p.box.size.x / 2.0, (y + 0.5) * tile), now, y)


func _draw_fallen(p: Pillar) -> void:
	var from := middle(p.cell)
	var way := Vector2(p.way)
	Pictures.draw(moving, "pillar-fallen-horizontal" if way.x != 0.0 else "pillar-fallen-vertical", from + way * tile * REACH / 2.0)


## A raft of cooled rock.
func _draw_mover(d: Mover) -> void:
	if not in_fire(shown):
		super._draw_mover(d)
		return
	Pictures.draw(moving, "cooled-rock-raft", d.at)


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
	var now := j.state()
	var wide := j.box.size.x > j.box.size.y
	var count := roundi(maxf(j.box.size.x, j.box.size.y) / tile)
	for i in count:
		_draw_hole(j.box.position + (Vector2(i + 0.5, 0.5) if wide else Vector2(0.5, i + 0.5)) * tile, now, i)


func _draw_hole(hole: Vector2, now: String, i: int) -> void:
	var frame := 0
	if now == "puff":
		frame = 1 + (int(age * 8.0) + i) % 3
	elif now == "blow":
		frame = 4 + (int(age * 12.0) + i) % 4
	Pictures.draw(moving, "fire-vent", hole + Vector2(0, 8), frame)


func _draw_walls() -> void:
	super._draw_walls()
	if not in_fire(shown):
		return
	var m := walls
	for cell in _cells_in(shown):
		var b := _box(cell.x, cell.y)
		var c := look_at_cell(cell)
		if not (STAIRS + CROWN_DOOR).contains(c) and _faces_us(cell):
			Pictures.draw(m, "dungeon-door", _foot(b), 1)
		elif c == SLAG_DOOR and tile_at(cell) == "#":
			_draw_shut_door(m, b, Color("f3c64a"))
		elif c == KILN_DOOR and tile_at(cell) == "#":
			_draw_shut_door(m, b, Color("e8506a"))
		elif c == STAIRS and shown.id == FUSES:
			_draw_stairs(m, b, tile_at(cell) == "#")
		elif c == PILLAR:
			if pillar_at(cell).state != "lies":
				m.draw_rect(b, HOT["ground"])
		elif c == MOUTH:
			_draw_hot_stone(m, b, tile_at(cell + Vector2i.DOWN) != "#")
			for q in mouths:
				if q.at == b.get_center():
					if q.lit:
						m.draw_circle(q.at + Vector2(0, 3), 15.0, Color(1, 0.6, 0.15, 0.35))
					Pictures.draw(m, "lava-mouth", q.at, 1 if q.lit else 0)
		elif c == CROWN_DOOR:
			_draw_crown_door(m, b, tile_at(cell) == "#")
		elif c == ICE_DOOR and not ice_melted:
			Pictures.draw(m, "clear-ice-block", _foot(b))
		elif (CRACKED + HIDDEN).contains(c) and not crack_of(cell).open:
			_draw_hot_stone(m, b, tile_at(cell + Vector2i.DOWN) != "#")
			# The rock above has no front here, which would give a hidden one away.
			if look_at_cell(cell + Vector2i.UP) == "#":
				_draw_hot_stone(m, _box(cell.x, cell.y - 1), false)
			if c == CRACKED:
				Pictures.draw(m, "cracked-wall", b.get_center())


## Steps going up. Shut, they are behind the same bars as the other doors.
func _draw_stairs(m: Node2D, b: Rect2, shut: bool) -> void:
	var big := b.grow_individual(tile * 0.5, tile * 0.7, tile * 0.5, 0)
	m.draw_rect(big.grow(2.0), DARK)
	for i in 5:
		var h := big.size.y / 5.0
		m.draw_rect(Rect2(big.position + Vector2(0, h * i), Vector2(big.size.x, h - 1.0)), Color("c49a86").darkened(0.6 - i * 0.12))
	if shut:
		for i in 5:
			var x := big.position.x + big.size.x * (i + 0.5) / 5.0
			m.draw_line(Vector2(x, big.position.y), Vector2(x, big.end.y), DARK, 4.0)
			m.draw_line(Vector2(x, big.position.y), Vector2(x, big.end.y), Color("7a8699"), 2.0)
		m.draw_circle(big.get_center(), 6.0, DARK)
		m.draw_circle(big.get_center(), 4.5, Color("ff8a3c"))


## Bigger than the other doors on the side it is entered from.
func _draw_crown_door(m: Node2D, b: Rect2, shut: bool) -> void:
	if shown.id == CROWN:
		if shut:
			_draw_shut_door(m, b, Color("e8506a"))
		return
	Pictures.draw(m, "boss-door", _foot(b))
	if not shut:
		_draw_way_in(m, b, 13.0, 28.0)


func _draw_shut_door(m: Node2D, b: Rect2, mark: Color) -> void:
	if not in_fire(shown):
		super._draw_shut_door(m, b, mark)
		return
	m.draw_rect(b, HOT["rock"].darkened(0.4))
	Pictures.draw(m, "dungeon-door", _foot(b))
	_draw_mark(m, b, mark)


func _draw_hot_stone(m: Node2D, b: Rect2, front: bool) -> void:
	m.draw_rect(b, HOT["rock"].darkened(0.12))
	m.draw_rect(b.grow(-1.0), HOT["rock"])
	if front:
		m.draw_rect(Rect2(b.position + Vector2(0, tile * 0.5), Vector2(tile, tile * 0.5)), HOT["rock"].darkened(0.4))
