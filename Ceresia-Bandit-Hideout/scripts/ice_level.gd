extends "res://scripts/roads_level.gd"
## The Ice Dungeon, read from data/levels/ice_dungeon.txt and added to the
## roads. That file is written like the dungeon maps, so its characters differ from the roads':
##
##   =  ice     ~  cold water, too cold to swim in     :  a pit     .  dry floor
##   q  ice block     *  the plate a block has to stop on
##   R  Rime Hopper, on dry floor     T  Frost Shell, on ice
##   X  Flame Arrows     Y  brazier     &  cracked wall, for bombs     %  fountain of clarity
##   o  a floe, moving along its track of -     +  where a bridge freezes once the amulet is taken
##   u  a pot to break, see pot.gd
##   @  an amulet     H  the gate the plate opens     B  Nunes
##   I  ice wall     _  ice bridge. Both melt while the room's own brazier burns.
##   G  the Great Frost Shell     !  where the way out freezes once it is beaten
##   1 to 9, ⑩ to ⑬  doors, numbered by the room they lead to     S  the way in from Frost Hollow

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
const THAW := "ICE10"
const LOCK := "ICE11"
const DRIFT := "ICE12"
const SHADOWS := "ICE13"

## What this file's characters are called once they are in the grid with the roads.
const NAMES := {"=": "i", "~": "u", "*": "p", "Y": "y", "&": "U", "X": "x", "o": "Q", "+": "J", "@": "A", "H": "W", "B": "O", "u": "δ",
	"I": "Ψ", "_": "Φ", "G": "Θ", "!": "Γ"}
const DOORS := {
	GATE_ROOM: {"S": "7", "2": "9", "7": "s", "8": "V"},
	SLIP_ROOM: {"1": "9", "3": "j"},
	BLOCK_ROOM: {"2": "j", "4": "k"},
	ARROW_ROOM: {"3": "k", "5": "m", "9": "z"},
	CISTERN: {"4": "m", "6": "d"},
	RINK: {"5": "d", "⑩": "g"},
	THAW: {"6": "g", "⑪": "⑭"},
	LOCK: {"⑩": "⑭", "⑫": "⑮"},
	DRIFT: {"⑪": "⑮", "⑬": "⑯"},
	SHADOWS: {"⑫": "⑯", "7": "⑰"},
	FIRE_ROOM: {"⑬": "⑰", "1": "s"},
	COURT: {"1": "V"},
	CACHE: {"4": "z"},
}
const ICY := "iqpTOΘ"
const COLD := "u"
const PLATE_DOOR := "k"          # shut on the Block Floor side until a block stops on the plate
const FIRE_DOOR := "m"           # shut until the brazier burns
const RINK_DOOR := "g"           # shut until the rink's enemies are beaten
const LOCK_DOOR := "⑮"           # shut until both plates of the Frost Lock are down
const DRIFT_DOOR := "⑯"          # shut until the Great Frost Shell is beaten
const SHADOW_DOOR := "⑰"         # shut until the shadows are gone
const ICE_WALL := "Ψ"
const ICE_BRIDGE := "Φ"
const WAY_OUT := "Γ"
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
var thaw_fires := {}             # room: its own brazier
var thaw := {}                   # room: seconds it still burns
var shell_home := Vector2.ZERO
var shell_beaten := false
var shadow_home := Vector2.ZERO
var shadows_done := false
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
	thaw_fires.clear()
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
					elif s.id in [THAW, LOCK]:
						thaw_fires[s.id] = middle(cell)
					else:
						brazier = middle(cell)
				"A": amulets[s.id] = middle(cell)
				"%": fountain = middle(cell)
				"O":
					if s.id == SHADOWS:
						shadow_home = middle(cell)
					else:
						court = middle(cell)
				"Θ": shell_home = middle(cell)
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
	thaw.clear()
	shell_beaten = false
	shadows_done = false
	crack_open = false
	fighting = false
	boss_beaten = false
	crystal_taken = false
	_lay_floor()
	reset_blocks()


## Everything done that comes before this room, for starting in the middle.
func skip_to(id: String) -> void:
	var order := [CISTERN, RINK, THAW, LOCK, DRIFT, SHADOWS, FIRE_ROOM, COURT]
	if id == CACHE:
		crack_open = true
	elif not order.has(id):
		return
	solved[BLOCK_ROOM] = true
	arrows_taken = true
	brazier_lit = true
	var at_room := order.find(id)
	rink_done = at_room >= order.find(THAW)
	if at_room >= order.find(DRIFT):
		solved[LOCK] = true
	shell_beaten = at_room >= order.find(SHADOWS)
	shadows_done = at_room >= order.find(FIRE_ROOM)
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
	if c == ICE_WALL:
		return "#" if not is_thawed(cell) else "=" if room(LOCK).cells.has_point(cell) else "."
	if c == ICE_BRIDGE:
		return COLD if is_thawed(cell) else "="
	if c == WAY_OUT:
		return "." if shell_beaten else COLD
	if c == BRIDGE:
		return "." if amulets_taken.has(CISTERN) else "~"
	if WALLS.contains(c) or c == "y" or _is_shut(cell):
		return "#"
	if c == "B" and room(SHADOWS).cells.has_point(cell):
		return "."
	return "=" if ICY.contains(c) else COLD if c == COLD else "."


func _is_shut(cell: Vector2i) -> bool:
	match look_at_cell(cell):
		PLATE_DOOR: return not plate_done and room(BLOCK_ROOM).cells.has_point(cell)
		FIRE_DOOR: return not brazier_lit and room(ARROW_ROOM).cells.has_point(cell)
		RINK_DOOR: return not rink_done and room(RINK).cells.has_point(cell)
		LOCK_DOOR: return not solved.has(LOCK) and room(LOCK).cells.has_point(cell)
		DRIFT_DOOR: return not shell_beaten and room(DRIFT).cells.has_point(cell)
		SHADOW_DOOR: return not shadows_done and room(SHADOWS).cells.has_point(cell)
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


func win_shell() -> void:
	shell_beaten = true
	_open(DRIFT_DOOR + WAY_OUT)


func win_shadows() -> void:
	shadows_done = true
	_open(SHADOW_DOOR)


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


# --- Thawing rooms ---

func is_thawed(cell: Vector2i) -> bool:
	return thaw.keys().any(func(id): return room(id).cells.has_point(cell))


func light_thaw(id: String) -> void:
	thaw[id] = F.n("thaw_time")


## Burns down, then lets things melt or freeze. Nothing freezes on top of someone or of a
## block. True when a room has just frozen again.
func tick_thaw(id: String, who: Vector2, dt: float) -> bool:
	var out := false
	if thaw.has(id):
		thaw[id] -= dt
		out = thaw[id] <= 0.0
		if out:
			thaw.erase(id)
	var changed := false
	for cell in _cells_in(room(id)):
		if not (ICE_WALL + ICE_BRIDGE).contains(look_at_cell(cell)) or blocks.any(func(b): return b.cell == cell):
			continue
		var want := _floor(cell)
		if tile_at(cell) == want or want == "#" and _box(cell.x, cell.y).grow(9.0).has_point(who):
			continue
		_put(cell, want)
		changed = true
	if changed:
		redraw()
	return out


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
	_open(PLATE_DOOR + GATE + LOCK_DOOR)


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


# --- Pictures ---

## The floes are drawn later, over the water.
func _draw_mover(d: Mover) -> void:
	if not in_dungeon(shown):
		super._draw_mover(d)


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
		elif c == ICE_BRIDGE and tile_at(cell) == "=":
			draw_rect(b, Color("1f5f9e"))
			Pictures.draw(self, "ice-bridge", _foot(b))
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
				Pictures.draw(self, "ice-bridge", _foot(_box(cell.x, cell.y)))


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
			Pictures.draw(m, "ice-floe", d.at)
	# Now and then a puff of snow comes through the crack.
	if shown.id == ARROW_ROOM and not crack_open:
		var t := fposmod(age, 2.6) / 0.9
		if t < 1.0:
			for i in 7:
				var at_spot := crack + Vector2((i - 3) * (3.0 + 6.0 * t), 12.0 + (10.0 + (i * 7) % 12) * t)
				m.draw_circle(at_spot, 3.4 * (1.0 - t) + 0.6, Color(1, 1, 1, 0.9 * (1.0 - t)))


## Where a picture one tile wide stands.
func _foot(b: Rect2) -> Vector2:
	return b.position + Vector2(tile / 2.0, tile)


## The ice of a room that fire is about to melt: [picture, where it stands]
func melting(id: String) -> Array:
	var out := []
	for cell in _cells_in(room(id)):
		var c := look_at_cell(cell)
		if (ICE_WALL + ICE_BRIDGE).contains(c) and not blocks.any(func(b): return b.cell == cell):
			out.append(["clear-ice-block" if c == ICE_WALL else "ice-bridge", _foot(_box(cell.x, cell.y))])
	return out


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
			ICE_WALL:
				if tile_at(cell) == "#":
					m.draw_rect(b, CYAN.lightened(0.38) if shown.id == LOCK else COLORS["ground"])
					Pictures.draw(m, "clear-ice-block", _foot(b))
			PLATE_DOOR, FIRE_DOOR, RINK_DOOR, SHORTCUT, GATE, LOCK_DOOR, DRIFT_DOOR, SHADOW_DOOR:
				if _is_shut(cell):
					_draw_shut_door(m, b, {FIRE_DOOR: Color("ff8a3c"), SHORTCUT: Color("ff8a3c"), RINK_DOOR: Color("e8506a"), DRIFT_DOOR: Color("e8506a"), SHADOW_DOOR: Color("e8506a")}.get(look_at_cell(cell), Color("f3c64a")))
	for cell in _cells_in(shown):
		if _faces_us(cell):
			Pictures.draw(m, "ice-door", _foot(_box(cell.x, cell.y)), 1)
	for block in blocks:
		if _in_view(block.at):
			Pictures.draw(m, "sliding-ice-block", block.at + Vector2(0, tile / 2.0))


func _draw_stone(m: Node2D, b: Rect2) -> void:
	m.draw_rect(b, COLORS["rock"].darkened(0.12))
	m.draw_rect(b.grow(-1.0), COLORS["rock"])
	m.draw_rect(Rect2(b.position + Vector2(0, tile * 0.5), Vector2(tile, tile * 0.5)), COLORS["rock"].darkened(0.4))


## An open way out in the wall behind the room, seen from the front.
func _faces_us(cell: Vector2i) -> bool:
	return LINKS.contains(look_at_cell(cell)) and look_at_cell(cell) != BOSS_DOOR and tile_at(cell) != "#" and tile_at(cell + Vector2i.DOWN) != "#" and not shown.cells.has_point(cell + Vector2i.UP)


## The color says what opens it.
func _draw_shut_door(m: Node2D, b: Rect2, mark: Color) -> void:
	m.draw_rect(b, COLORS["rock"].darkened(0.4))
	Pictures.draw(m, "ice-door", _foot(b))
	_draw_mark(m, b, mark)


func _draw_mark(m: Node2D, b: Rect2, mark: Color) -> void:
	m.draw_circle(b.get_center() + Vector2(0, 3), 4.2, DARK)
	m.draw_circle(b.get_center() + Vector2(0, 3), 3.0, mark)


## Bigger than the other doors. Once it has thawed it stands open.
func _draw_boss_door(m: Node2D, b: Rect2) -> void:
	Pictures.draw(m, "ice-boss-door", _foot(b))
	if fires_done:
		_draw_way_in(m, b, 13.0, 27.0)


## The dark opening of a great door.
func _draw_way_in(m: Node2D, b: Rect2, half: float, high: float) -> void:
	var foot := _foot(b)
	m.draw_rect(Rect2(foot + Vector2(-half, half - high), Vector2(half * 2.0, high - half)), DARK)
	m.draw_circle(foot + Vector2(0, half - high), half, DARK)
