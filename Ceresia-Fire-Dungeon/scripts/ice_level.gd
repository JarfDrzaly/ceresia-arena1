extends "res://scripts/roads_level.gd"
## The Ice Dungeon, read from data/levels/ice_dungeon.txt and added to the
## roads. That file is written like the dungeon maps, so its characters differ from the roads':
##
##   =  ice     ~  cold water, too cold to swim in     :  a pit     .  dry floor
##   q  ice block     *  the plate a block has to stop on
##   R  Rime Hopper, on dry floor     T  Frost Shell, on ice
##   X  Flame Arrows     Y  brazier     &  cracked wall, for bombs     %  fountain of clarity
##   o  a floe, moving along its track of -     +  where a bridge freezes once the amulet is taken
##   @  an amulet     H  the gate the plate opens     B  Nunes
##   1 to 9  doors, numbered by the room they lead to     S  the way in from Frost Hollow

const ROOMS_FILE := "res://data/levels/ice_dungeon.txt"
const GATE_ROOM := "ICE"
const SLIP_ROOM := "ICE2"
const BLOCK_ROOM := "ICE3"
const ARROW_ROOM := "ICE4"

const CISTERN := "ICE5"
const RINK := "ICE6"
const FIRE_ROOM := "ICE7"
const COURT := "ICE8"
const CACHE := "ICE9"

## What this file's characters are called once they are in the grid with the roads.
const NAMES := {"=": "i", "~": "u", "*": "p", "Y": "y", "&": "U", "X": "x", "o": "Q", "+": "J", "@": "A", "H": "W", "B": "O"}
const DOORS := {
	GATE_ROOM: {"S": "7", "2": "9", "7": "s", "8": "V"},
	SLIP_ROOM: {"1": "9", "3": "j"},
	BLOCK_ROOM: {"2": "j", "4": "k"},
	ARROW_ROOM: {"3": "k", "5": "m", "9": "z"},
	CISTERN: {"4": "m", "6": "d"},
	RINK: {"5": "d", "7": "g"},
	FIRE_ROOM: {"6": "g", "1": "s"},
	COURT: {"1": "V"},
	CACHE: {"4": "z"},
}
const ICY := "iqpTO"
const COLD := "u"
const PLATE_DOOR := "k"          # shut on the Block Floor side until a block stops on the plate
const FIRE_DOOR := "m"           # shut until the brazier burns
const RINK_DOOR := "g"           # shut until the rink's enemies are beaten
const SHORTCUT := "s"            # this and the great door open once all four braziers burn
const BOSS_DOOR := "V"
const CRACK := "U"
const GATE := "W"
const BRIDGE := "J"
const FROST := Color("dff8ff")

const COLORS := {"ground": Color("cfdbe6"), "rock": Color("4f8fb0"), "drop": Color("0c2036"), "face": Color("3c6d8a"), "leaf": Color("a9c9d6")}
const CYAN := Color("2ce8f4")


## An ice block. It slides from tile to tile until something stops it.
class Block extends RefCounted:
	var home := Vector2i.ZERO
	var cell := Vector2i.ZERO    # where it stands, or where it will stop
	var at := Vector2.ZERO
	var moving := false


var blocks: Array[Block] = []
var plates := {}                 # room: the cells of its plates
var solved := {}                 # rooms whose plates have all been held down at once
var plate_done: bool:            # the Block Floor's
	get: return solved.has(BLOCK_ROOM)
var brazier := Vector2.ZERO
var brazier_lit := false
var arrows := Vector2.ZERO
var arrows_taken := false
var boss_door := Vector2.ZERO
var crack := Vector2.ZERO
var foes: Array = []             # [kind, spot]
var braziers: Array[Vector2] = []   # the four in room 7
var burning: Array[float] = []   # seconds each has left, 0 when it is out
var fires_done := false
var rink_done := false
var amulets := {}                # room: where its amulet is
var amulets_taken := {}
var fountain := Vector2.ZERO
var crack_open := false
var court := Vector2.ZERO        # where Nunes waits
var fighting := false            # Nunes, with the way out shut
var boss_beaten := false
var crystal_taken := false


func load_map() -> void:
	parse(FileAccess.get_file_as_string(path) + "\n" + _renamed(FileAccess.get_file_as_string(ROOMS_FILE)))


func _renamed(text: String, all_doors := DOORS, names := NAMES) -> String:
	var out := PackedStringArray()
	var doors := {}
	for line in text.replace("\r", "").split("\n"):
		if line.begins_with("SCREEN"):
			doors = all_doors.get(line.trim_prefix("SCREEN").split("|")[0].strip_edges(), {})
			out.append(line)
			continue
		var row := ""
		for c in line:
			row += doors.get(c, names.get(c, c))
		out.append(row)
	return "\n".join(out)


func _read_things() -> void:
	super._read_things()
	blocks.clear()
	foes.clear()
	plates.clear()
	braziers.clear()
	amulets.clear()
	for s in screens:
		if not in_dungeon(s):
			continue
		for cell in _cells_in(s):
			match look_at_cell(cell):
				"q":
					var b := Block.new()
					b.home = cell
					blocks.append(b)
				"p": plates.get_or_add(s.id, []).append(cell)
				"y":
					if s.id == FIRE_ROOM:
						braziers.append(middle(cell))
					else:
						brazier = middle(cell)
				"A": amulets[s.id] = middle(cell)
				"%": fountain = middle(cell)
				"O": court = middle(cell)
				"x": arrows = middle(cell)
				"V":
					if s.id == GATE_ROOM:
						boss_door = middle(cell)
				"U": crack = middle(cell)
				"R", "T": foes.append([look_at_cell(cell), middle(cell)])


func _cells_in(s: Screen) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(s.cells.position.y, s.cells.end.y):
		for x in range(s.cells.position.x, s.cells.end.x):
			out.append(Vector2i(x, y))
	return out


func in_dungeon(s: Screen) -> bool:
	return s != null and s.id.begins_with(GATE_ROOM)


func room(id: String) -> Screen:
	for s in screens:
		if s.id == id:
			return s
	return null


## Doors shut, blocks back, the braziers out.
func start_over() -> void:
	super.start_over()
	solved.clear()
	brazier_lit = false
	arrows_taken = false
	burning.assign(braziers.map(func(_b): return 0.0))
	fires_done = false
	rink_done = false
	amulets_taken.clear()
	crack_open = false
	fighting = false
	boss_beaten = false
	crystal_taken = false
	_lay_floor()
	reset_blocks()


## Everything done that comes before this room, for starting in the middle.
func skip_to(id: String) -> void:
	var order := [CISTERN, RINK, FIRE_ROOM, COURT]
	if id == CACHE:
		crack_open = true
	elif not order.has(id):
		return
	solved[BLOCK_ROOM] = true
	arrows_taken = true
	brazier_lit = true
	if order.find(id) >= order.find(FIRE_ROOM):
		rink_done = true
	if id == COURT:
		solved[FIRE_ROOM] = true
		fires_done = true
	_lay_floor()
	reset_blocks()


func _lay_floor() -> void:
	for s in screens:
		if in_dungeon(s):
			for cell in _cells_in(s):
				_put(cell, _floor(cell))
	redraw()


## What a cell of the dungeon does while no block stands on it.
func _floor(cell: Vector2i) -> String:
	var c := look_at_cell(cell)
	if "Q-".contains(c) and look_at_cell(cell + Vector2i.UP) == COLD:
		return COLD
	if DROPS.contains(c):
		return "~"
	if c == BRIDGE:
		return "." if amulets_taken.has(CISTERN) else "~"
	if WALLS.contains(c) or c == "y" or _is_shut(cell):
		return "#"
	return "=" if ICY.contains(c) else COLD if c == COLD else "."


func _is_shut(cell: Vector2i) -> bool:
	match look_at_cell(cell):
		PLATE_DOOR: return not plate_done and room(BLOCK_ROOM).cells.has_point(cell)
		FIRE_DOOR: return not brazier_lit and room(ARROW_ROOM).cells.has_point(cell)
		RINK_DOOR: return not rink_done and room(RINK).cells.has_point(cell)
		SHORTCUT: return not fires_done
		BOSS_DOOR: return not fires_done if room(GATE_ROOM).cells.has_point(cell) else fighting
		CRACK: return not crack_open
		GATE: return not solved.has(CACHE)
	return false


## Every cell of these doors, after what they wait for has happened.
func _open(doors: String) -> void:
	for s in screens:
		if in_dungeon(s):
			for cell in _cells_in(s):
				if doors.contains(look_at_cell(cell)):
					_put(cell, _floor(cell))
	redraw()


func light_brazier() -> void:
	brazier_lit = true
	_open(FIRE_DOOR)


func win_rink() -> void:
	rink_done = true
	_open(RINK_DOOR)


func break_crack() -> void:
	crack_open = true
	_open(CRACK)


func set_fight(on: bool) -> void:
	fighting = on
	_open(BOSS_DOOR)


func take_amulet(id: String) -> void:
	amulets_taken[id] = true
	if id == CISTERN:
		_open(BRIDGE)
	redraw()


# --- The four braziers ---

## Their frost melts once both plates are held down.
func thawed() -> bool:
	return solved.has(FIRE_ROOM)


func is_burning(i: int) -> bool:
	return fires_done or burning[i] > 0.0


## True if this was the last one that was out.
func light(i: int) -> bool:
	burning[i] = F.n("fire_time")
	if burning.any(func(left): return left <= 0.0):
		return false
	fires_done = true
	_open(SHORTCUT + BOSS_DOOR)
	return true


## True if one of them went out.
func burn_down(dt: float) -> bool:
	if fires_done:
		return false
	var out := false
	for i in burning.size():
		if burning[i] > 0.0:
			burning[i] = maxf(0.0, burning[i] - dt)
			out = out or burning[i] <= 0.0
	return out


# --- Ice blocks ---

## The blocks of one room go back, or all of them.
func reset_blocks(id := "") -> void:
	var those := blocks.filter(func(b): return id == "" or room(id).cells.has_point(b.home))
	for b in those:
		if not b.moving:
			_put(b.cell, _floor(b.cell))
	for b in those:
		b.moving = false
		b.cell = b.home
		b.at = middle(b.home)
		_put(b.cell, "#")
	redraw()


func block_at(cell: Vector2i) -> Block:
	for b in blocks:
		if not b.moving and b.cell == cell:
			return b
	return null


## Slides a block until something stops it. Doorways do. False if it can't move at all.
func shove(b: Block, way: Vector2i) -> bool:
	var to := b.cell
	while _block_fits(to + way):
		to += way
	if to == b.cell:
		return false
	_put(b.cell, _floor(b.cell))
	b.cell = to
	b.moving = true
	redraw()
	return true


func _block_fits(cell: Vector2i) -> bool:
	return "=.".contains(tile_at(cell)) and not (LINKS + GATE + CRACK).contains(look_at_cell(cell)) and not blocks.any(func(b): return b.moving and b.cell == cell)


## Moves the sliding blocks. Returns the ones that stopped.
func slide_blocks(dt: float) -> Array[Block]:
	var stopped: Array[Block] = []
	for b in blocks:
		if not b.moving:
			continue
		b.at = b.at.move_toward(middle(b.cell), F.n("block_speed") * dt)
		if b.at == middle(b.cell):
			b.moving = false
			_put(b.cell, "#")
			stopped.append(b)
			_check_plates(screen_at(b.at).id)
		redraw()
	return stopped


func held(cell: Vector2i) -> bool:
	return block_at(cell) != null


## Every plate in the room has to be held down at the same time.
func _check_plates(id: String) -> void:
	if solved.has(id) or not plates.has(id) or not plates[id].all(held):
		return
	solved[id] = true
	_open(PLATE_DOOR + GATE)


## Whether someone here can still walk out. Once the puzzle is done, every open way
## has to be free, so that a block can't be left in front of one.
func can_leave(p: Vector2) -> bool:
	var s := screen_at(p)
	var open := _cells_in(s).filter(func(c): return (LINKS + GATE).contains(look_at_cell(c)) and tile_at(c) != "#")
	var near := _group_open(cell_of(p))
	if solved.has(s.id):
		return open.all(func(c): return near.has(c))
	return open.any(func(c): return near.has(c))


func _group_open(first: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = [first]
	var seen := {first: true}
	var i := 0
	while i < out.size():
		for side in SIDES:
			var next: Vector2i = out[i] + side
			if not seen.has(next) and tile_at(next) != "#":
				seen[next] = true
				out.append(next)
		i += 1
	return out


## Also out of a block that is sliding by.
func push_out(p: Vector2, r: float, extra := "") -> Vector2:
	p = super.push_out(p, r, extra)
	for b in blocks:
		if not b.moving:
			continue
		var box := Rect2(b.at - Vector2(tile, tile) / 2.0, Vector2(tile, tile))
		var near := p.clamp(box.position, box.end)
		var away := p - near
		if near == p:
			p = b.at + (p - b.at).normalized() * (tile / 2.0 + r)
		elif away.length() < r:
			p = near + away.normalized() * r
	return p


func is_safe(p: Vector2) -> bool:
	return super.is_safe(p) and at(p) != COLD


## Arriving in this room through this door.
func into(way: String, id: String) -> Array:
	var ends: Array = links[way]
	return arrival(way, ends[1] if screen_at(ends[0]).id == id else ends[0])


## Ice lies in front of the great door, so coming out of it goes to the dry floor beyond.
func arrival(way: String, from: Vector2) -> Array:
	var spot := super.arrival(way, from)
	if way == BOSS_DOOR and screen_at(spot[0]).id == GATE_ROOM:
		return [boss_door + Vector2(0, tile * 4.0), Vector2.DOWN]
	return spot


## Floes also float on cold water.
func deck_at(p: Vector2) -> Deck:
	if at(p) != COLD:
		return super.deck_at(p)
	for m in movers:
		if m.holds(p):
			return m
	return null


# --- Placeholder pictures ---

func _colors(cell: Vector2i) -> Dictionary:
	return COLORS if in_dungeon(shown) else super._colors(cell)


func _draw() -> void:
	super._draw()
	if not in_dungeon(shown):
		return
	for cell in _cells_in(shown):
		var b := _box(cell.x, cell.y)
		var odd := (cell.x + cell.y) % 2 == 0
		var c := look_at_cell(cell)
		var is_floor := _floor(cell)
		if c == "y":
			draw_rect(b, COLORS["ground"])
		elif is_floor == "=":
			draw_rect(b, CYAN.lightened(0.38 if odd else 0.3))
			if (cell.x * 5 + cell.y * 3) % 4 == 0:
				draw_line(b.position + Vector2(5, tile - 6), b.position + Vector2(tile * 0.55, 5), Color(1, 1, 1, 0.85), 1.5)
				draw_line(b.position + Vector2(12, tile - 6), b.position + Vector2(tile * 0.55 + 5, 9), Color(1, 1, 1, 0.55), 1.0)
		elif is_floor == COLD:
			draw_rect(b, Color("1f5f9e") if odd else Color("215f9a"))
	# A pale rim where ice meets dry floor, so the edge is easy to see.
	for cell in _cells_in(shown):
		if _floor(cell) != "=":
			continue
		var b := _box(cell.x, cell.y)
		for side in SIDES:
			if _floor(cell + side) == ".":
				var mid := b.get_center() + Vector2(side) * (tile / 2.0 - 1.0)
				var along := Vector2(side.y, side.x).abs() * tile / 2.0
				draw_line(mid - along, mid + along, Color(1, 1, 1, 0.9), 2.0)
	for cell in plates.get(shown.id, []):
		var b := _box(cell.x, cell.y).grow(-3.0)
		draw_rect(b, DARK)
		draw_rect(b.grow(-1.5), Color("8ed06a") if solved.has(shown.id) else Color("f3c64a"))
		draw_rect(b.grow(-5.0), Color("5c9a45") if solved.has(shown.id) else Color("c4922a"))
	for m in movers:
		if screen_at(m.home) == shown:
			draw_dashed_line(m.path[0], m.path[-1], Color(1, 1, 1, 0.4), 2.0, 5.0)
	if amulets_taken.has(shown.id) and shown.id == CISTERN:
		for cell in _cells_in(shown):
			if look_at_cell(cell) == BRIDGE:
				draw_rect(_box(cell.x, cell.y), CYAN.lightened(0.6))
				draw_rect(_box(cell.x, cell.y).grow_individual(-3, 0, -3, 0), FROST)


func _draw_moving() -> void:
	super._draw_moving()
	if not in_dungeon(shown):
		return
	var m := moving
	for cell in _cells_in(shown):
		if _floor(cell) != COLD:
			continue
		var mid := middle(cell)
		var s := sin(age * 1.4 + cell.x * 1.7 + cell.y * 2.3)
		m.draw_line(mid + Vector2(-6 + s * 2, 5 + s * 2), mid + Vector2(4 + s * 2, 5 + s * 2), Color(1, 1, 1, 0.3), 1.5)
		if (cell.x * 3 + cell.y * 5) % 7 == 0:
			m.draw_rect(Rect2(mid + Vector2(-6, -6 + s), Vector2(11, 7)), Color("e9fbff"))
			m.draw_rect(Rect2(mid + Vector2(-6, -1 + s), Vector2(11, 2)), Color("9ed6e8"))
	for d in movers:
		if screen_at(d.home) == shown:
			_draw_floe(d.at)
	# Now and then a puff of snow comes through the crack.
	if shown.id == ARROW_ROOM and not crack_open:
		var t := fposmod(age, 2.6) / 0.9
		if t < 1.0:
			for i in 7:
				var at_spot := crack + Vector2((i - 3) * (3.0 + 6.0 * t), 12.0 + (10.0 + (i * 7) % 12) * t)
				m.draw_circle(at_spot, 3.4 * (1.0 - t) + 0.6, Color(1, 1, 1, 0.9 * (1.0 - t)))


func _draw_floe(p: Vector2) -> void:
	var m := moving
	var b := Rect2(p - Mover.HALF, Mover.HALF * 2.0)
	m.draw_rect(Rect2(b.position + Vector2(2, 6), b.size), Color("123a5c"))
	m.draw_rect(b, Color("5fa9c9"))
	m.draw_rect(b.grow_individual(-1, -1, -1, -5), Color("f4fdff"))
	m.draw_line(p + Vector2(-14, -6), p + Vector2(-2, -12), CYAN, 1.5)
	m.draw_line(p + Vector2(4, 6), p + Vector2(14, 0), CYAN, 1.5)


func _draw_walls() -> void:
	super._draw_walls()
	if not in_dungeon(shown):
		return
	var m := walls
	for cell in _cells_in(shown):
		var b := _box(cell.x, cell.y)
		match look_at_cell(cell):
			BOSS_DOOR:
				if shown.id == GATE_ROOM:
					_draw_boss_door(m, b)
				elif fighting:
					_draw_shut_door(m, b, Color("e8506a"))
			CRACK:
				if crack_open:
					continue
				_draw_stone(m, b)
				var top := b.position
				m.draw_polyline(PackedVector2Array([top + Vector2(12, 1), top + Vector2(8, 7), top + Vector2(14, 12), top + Vector2(10, 18), top + Vector2(13, 23)]), DARK, 2.0)
				m.draw_line(top + Vector2(14, 12), top + Vector2(20, 15), DARK, 1.5)
				m.draw_line(top + Vector2(8, 7), top + Vector2(3, 10), DARK, 1.5)
			PLATE_DOOR, FIRE_DOOR, RINK_DOOR, SHORTCUT, GATE:
				if _is_shut(cell):
					_draw_shut_door(m, b, {FIRE_DOOR: Color("ff8a3c"), SHORTCUT: Color("ff8a3c"), RINK_DOOR: Color("e8506a")}.get(look_at_cell(cell), Color("f3c64a")))
	for block in blocks:
		if _in_view(block.at):
			_draw_block(m, block.at)


func _draw_stone(m: Node2D, b: Rect2) -> void:
	m.draw_rect(b, COLORS["rock"].darkened(0.12))
	m.draw_rect(b.grow(-1.0), COLORS["rock"])
	m.draw_rect(Rect2(b.position + Vector2(0, tile * 0.5), Vector2(tile, tile * 0.5)), COLORS["rock"].darkened(0.4))


func _draw_shut_door(m: Node2D, b: Rect2, mark: Color) -> void:
	m.draw_rect(b, DARK)
	m.draw_rect(b.grow(-2.0), Color("7a8699"))
	for x in [7.0, 12.0, 17.0]:
		m.draw_line(b.position + Vector2(x, 3), b.position + Vector2(x, tile - 3), Color("4c5668"), 1.5)
	m.draw_circle(b.get_center(), 5.0, DARK)
	m.draw_circle(b.get_center(), 3.8, mark)


## Bigger than the other doors, under ice that has a glow of its own.
func _draw_boss_door(m: Node2D, b: Rect2) -> void:
	var big := b.grow_individual(tile * 0.6, tile * 0.7, tile * 0.6, 0)
	m.draw_rect(big.grow(2.0), DARK)
	m.draw_rect(big, Color("4a5a8c"))
	if fires_done:
		# Thawed, and standing open.
		m.draw_rect(big.grow_individual(-7, -6, -7, 0), DARK)
		return
	m.draw_circle(big.get_center(), 8.0, DARK)
	m.draw_circle(big.get_center(), 6.5, Color("e8c35a"))
	m.draw_rect(big, Color(CYAN, 0.5))
	for i in 6:
		var x := big.position.x + big.size.x * (i + 0.5) / 6.0
		var long := 9.0 + (i * 5) % 9
		m.draw_colored_polygon(PackedVector2Array([Vector2(x - 4, big.position.y), Vector2(x + 4, big.position.y), Vector2(x, big.position.y + long)]), Color("e9fdff"))
	m.draw_rect(big, Color("e9fdff"), false, 1.5)


func _draw_block(m: Node2D, at_spot: Vector2) -> void:
	var b := Rect2(at_spot - Vector2(tile, tile) / 2.0, Vector2(tile, tile))
	m.draw_rect(b.grow(-0.5), Color("0d4a6b"))
	m.draw_rect(Rect2(b.position + Vector2(2, 2), Vector2(tile - 4, tile * 0.55)), Color("e6fcff"))
	m.draw_rect(Rect2(b.position + Vector2(2, tile * 0.55 + 2), Vector2(tile - 4, tile * 0.45 - 4)), Color("3fa9cf"))
	m.draw_line(b.position + Vector2(5, 11), b.position + Vector2(11, 5), CYAN, 2.0)
	m.draw_line(b.position + Vector2(9, 12), b.position + Vector2(17, 5), CYAN, 1.5)
