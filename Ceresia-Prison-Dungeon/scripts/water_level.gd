extends "res://scripts/hideout_level.gd"
## The Water Dungeon, read from data/levels/water_dungeon.txt and added to the others.
## Its file has its own characters:
##
##   .  floor     ~  channel: swum while the water is high, a drop when it is low     < > ^ v  the same, with a current
##   R  a race too strong to swim     w  whirlpool     s  sunken floor, under water until it drains
##   /  steps between the sunken floor and the rest     :  a drop     j  a drop with a water spout in it
##   !  a pole for the Latchline     h  one that hangs low on a bank     n  one on the sunken floor. h and n only hold when the water is low.
##   W  wheel     F  the faucet     I  wall of ice     H  gate that the boss key lifts     k  where the key drops
##   %  fountain of clarity     @  amulet     p  pot     ?  sign
##   1 to 9, a b c (10, 11, 12)  doors, or stairs in the middle of a room     S  the way in from outside
##
## `water` counts what has been drained: 0 nothing, 1 the top floor, 2 the middle, 3 the
## bottom, and 4 is the top floor filled again by the faucet.

const WATER_FILE := "res://data/levels/water_dungeon.txt"
const WATER := "WATER"
const TIDE_GATE := "WATER1"
const CALM_POOL := "WATER2"
const CANAL := "WATER3"
const WHIRL_WELL := "WATER4"
const SLUICE := "WATER5"
const WEIR := "WATER6"
const TIDE_SHRINE := "WATER7"
const BASIN := "WATER8"
const GROTTO := "WATER9"
const LOCK_HOUSE := "WATER10"
const DROWNED := "WATER11"
const CHAIN_STAIR := "WATER12"

const WATER_NAMES := {"~": "あ", "s": "い", "/": "う", "!": "え", "h": "お", "n": "か", "<": "き", ">": "く", "^": "け", "v": "こ", "R": "さ", "w": "し",
	":": "す", "j": "せ", "W": "そ", "F": "た", "H": "ち", "@": "つ", "k": "て", "p": "と"}
const WATER_DOORS := {
	TIDE_GATE: {"S": "㋀", "2": "㊳", "5": "㊴"},
	CALM_POOL: {"1": "㊳", "6": "㊵"},
	CANAL: {"5": "㊷", "4": "㊹", "c": "㊺"},
	WHIRL_WELL: {"3": "㊹", "7": "㊻", "b": "㊼"},
	SLUICE: {"1": "㊴", "6": "㊶", "3": "㊷", "8": "㊸"},
	WEIR: {"2": "㊵", "5": "㊶"},
	TIDE_SHRINE: {"4": "㊻", "9": "㊽"},
	BASIN: {"5": "㊸"},
	GROTTO: {"7": "㊽"},
	LOCK_HOUSE: {"b": "㊾", "c": "㊿"},
	DROWNED: {"4": "㊼", "a": "㊾"},
	CHAIN_STAIR: {"a": "㊿", "3": "㊺"},
}
const HUB_DOOR := "㊴"           # between the Tide Gate and the Sluice Hall, under water at first
const DOWN_DOOR := "㊷"          # from the Sluice Hall to the middle floor
const DRAIN_DOOR := "㊼"         # from the Whirl Well to the bottom floor
const LOCK_DOOR_W := "㊾"        # from the Drowned Hall to the Lock House
const CLIMB_DOOR := "㊺"         # barred in the canal until someone comes up it
const FISH_DOOR := "㊸"          # opens when the top floor is full again
const GUARD_DOOR := "㊻"
const SUNK_DOORS := {"㊴": [TIDE_GATE, SLUICE], "㊷": [SLUICE], "㊼": [WHIRL_WELL], "㊾": [DROWNED]}   # the rooms where each is under water
const FLOORS := {TIDE_GATE: 1, CALM_POOL: 1, WEIR: 1, SLUICE: 1, BASIN: 0, CANAL: 2, WHIRL_WELL: 2, TIDE_SHRINE: 2, GROTTO: 2, DROWNED: 3, LOCK_HOUSE: 3, CHAIN_STAIR: 3}
const WHEELS := {SLUICE: 1, TIDE_SHRINE: 2, DROWNED: 3}   # what the water counts after each

const CHANNEL := "あ"
const SUNKEN := "い"
const STEPS_W := "う"
const HIGH_RING := "え"
const BANK_RING := "お"
const LOW_RING := "か"
const RACE := "さ"
const WHIRL := "し"
const PIT_W := "す"
const SPOUT := "せ"
const WHEEL := "そ"
const FAUCET := "た"
const KEY_GATE := "ち"
const WAYS := {"き": Vector2.LEFT, "く": Vector2.RIGHT, "け": Vector2.UP, "こ": Vector2.DOWN}
const LOW := "_"                 # sunken floor without its water. Lower than the rest, so there is no walking up from it.
const STAIRS_W := "㊷㊺㊼"
## Arriving where the usual rule wouldn't fit: [the way, the room]: [spot in tiles, facing]
const ARRIVALS := {
	["㊷", SLUICE]: [Vector2(24.5, 11.65), Vector2.DOWN], ["㊷", CANAL]: [Vector2(4.8, 3.5), Vector2.RIGHT],
	["㊺", CANAL]: [Vector2(24.5, 2.75), Vector2.DOWN], ["㊺", CHAIN_STAIR]: [Vector2(3.5, 2.75), Vector2.DOWN],
	["㊼", WHIRL_WELL]: [Vector2(12.5, 7.75), Vector2.DOWN], ["㊼", DROWNED]: [Vector2(11.5, 12.5), Vector2.DOWN],
	["㊸", SLUICE]: [Vector2(21.5, 1.9), Vector2.DOWN], ["㊸", BASIN]: [Vector2(12.5, 12.95), Vector2.UP],
}
const PLATFORMS_X := [3, 11, 19]
const PLATFORMS_Y := [1, 6, 11]
const DRAINS := 1.6              # seconds the picture takes to change
const TIDE := {"ground": Color("90b4c4"), "rock": Color("3c5f8c"), "drop": Color("081222"), "face": Color("2d4a6b"), "leaf": Color("7fd0c8")}
const SEA := Color("2a72c8")
const SEA_DEEP := Color("1f58a6")
const WET := Color("5d8096")

var water := 0
var ice_cells_w := {}            # cell: its wall of ice
var rings_here := {}             # room: [[character, spot], ...]
var whirls := {}                 # room: [[middle, half its size in pixels], ...]
var spouts := {}                 # room: [the cells of each, ...]
var wheels := {}                 # room: where its wheel is
var faucet := Vector2.ZERO
var key_gate := Vector2.ZERO     # its middle
var boss_key := Vector2.ZERO
var water_amulets := {}          # room: where its amulet is
var tide_in := Vector2.ZERO      # the way in from outside
var guardian_beaten := false
var lock_done := false           # both Sentinels are beaten, so the key is out
var has_faucet_key := false
var fish_beaten := false
var fish_shut := false           # during the fight
var kelsira_met := false         # she has said her piece
var kelsira_beaten := false
var wall_t := -1.0               # since she broke through the north wall
var water_crystal_taken := false
var dipped := {}                 # platforms of the boss arena that are under water now
var warned := {}                 # and those about to be
var drain_t := 0.0
var filling := false
var changed: Array[Vector2i] = []   # cells whose water came or went last


func load_map() -> void:
	parse("\n".join([FileAccess.get_file_as_string(path), _renamed(FileAccess.get_file_as_string(ROOMS_FILE)),
		_renamed(FileAccess.get_file_as_string(FIRE_FILE), FIRE_DOORS, FIRE_NAMES),
		_renamed(FileAccess.get_file_as_string(EARTH_FILE), EARTH_DOORS, EARTH_NAMES),
		_renamed(FileAccess.get_file_as_string(HIDE_FILE), HIDE_DOORS, HIDE_NAMES),
		_renamed(FileAccess.get_file_as_string(WATER_FILE), WATER_DOORS, WATER_NAMES)]))


func in_water(s: Screen) -> bool:
	return s != null and s.id.begins_with(WATER)


func _read_things() -> void:
	super._read_things()
	for d in [rings_here, whirls, spouts, wheels, water_amulets, ice_cells_w]:
		d.clear()
	tide_in = ends.get("㋀", Vector2.ZERO)
	for b in barriers:
		for cell in b.cells:
			ice_cells_w[cell] = b
	var seen := {}
	for s in screens:
		if not in_water(s):
			continue
		rings_here[s.id] = []
		whirls[s.id] = []
		spouts[s.id] = []
		for cell in _cells_in(s):
			var c := look_at_cell(cell)
			var spot := middle(cell)
			match c:
				"%": springs[s.id] = spot
				"つ": water_amulets[s.id] = spot
				"と": pots.append(["δ", spot])
				"て": boss_key = spot
				WHEEL: wheels[s.id] = spot
				FAUCET: faucet = spot
				HIGH_RING, BANK_RING, LOW_RING: rings_here[s.id].append([c, spot])
			if seen.has(cell):
				continue
			if c == KEY_GATE:
				key_gate = _center(_group(cell, c, seen))
			elif c == SPOUT:
				spouts[s.id].append(_group(cell, c, seen))
			elif c == WHIRL:
				var box := _bounds(_group(cell, c, seen))
				whirls[s.id].append([(Vector2(box.position) + Vector2(box.size) / 2.0) * tile, Vector2(box.size) * tile / 2.0])
		_move_poles_in(s)


## The poles stand one tile in from the edge, away from the gap that the Latchline crosses.
func _move_poles_in(s: Screen) -> void:
	var out := []
	for r in rings_here[s.id]:
		var cell := cell_of(r[1])
		if s.id != BASIN:   # there they are in the middle already
			for side in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
				var c := look_at_cell(cell + side)
				if (CHANNEL + RACE + WHIRL + PIT_W + SPOUT).contains(c) or WAYS.has(c):
					cell -= side
					break
		if not out.any(func(o): return cell_of(o[1]) == cell):
			out.append([r[0], middle(cell)])
	rings_here[s.id] = out


func start_over() -> void:
	super.start_over()
	water = 0
	guardian_beaten = false
	lock_done = false
	has_faucet_key = false
	fish_beaten = false
	fish_shut = false
	kelsira_met = false
	kelsira_beaten = false
	wall_t = -1.0
	water_crystal_taken = false
	dipped.clear()
	warned.clear()
	drain_t = 0.0
	changed.clear()
	lay_water_floor()


# --- The water ---

## Whether this room has lost its water.
func is_low(id: String) -> bool:
	return id != BASIN and FLOORS[id] <= water and not (water == 4 and FLOORS[id] == 1)


func lay_water_floor() -> void:
	for s in screens:
		if in_water(s):
			for cell in _cells_in(s):
				_put(cell, _water_floor(cell, s))
	redraw()


func _water_floor(cell: Vector2i, s: Screen) -> String:
	var c := look_at_cell(cell)
	var low := is_low(s.id)
	match c:
		"#", "%", WHEEL, FAUCET: return "#"
		"I": return "." if ice_cells_w[cell].open else "#"
		KEY_GATE: return "." if has_faucet_key else "#"
		CHANNEL, RACE: return "~" if low else "w"
		WHIRL, PIT_W, SPOUT: return "~"
		STEPS_W: return "/"
		SUNKEN, LOW_RING:
			if low:
				return LOW
			return "~" if s.id == WHIRL_WELL else "w"   # the middle of the great whirlpool
	if WAYS.has(c):
		return "~" if low else "w"
	if SUNK_DOORS.has(c) and s.id in SUNK_DOORS[c]:
		if low:
			return LOW
		return "~" if s.id == WHIRL_WELL else "w" if STAIRS_W.contains(c) else "#"
	if (LINKS + ENDS).contains(c) and way_shut(c, s.id):
		return "#"
	if s.id == BASIN and dipped.has(platform_at(cell)):
		return "w"
	return "."


func set_water(to: int) -> void:
	var before := rows.duplicate()
	filling = to == 4
	water = to
	lay_water_floor()
	changed.clear()
	drain_t = DRAINS
	if shown:
		for cell in _cells_in(shown):
			if before[cell.y][cell.x] != rows[cell.y][cell.x]:
				changed.append(cell)


## Whether this door is shut as seen from this room.
func way_shut(way: String, id: String) -> bool:
	for room_id in SUNK_DOORS.get(way, []):
		if not is_low(room_id):
			return true
	match [way, id]:
		[CLIMB_DOOR, CANAL]: return not has_faucet_key
		[FISH_DOOR, SLUICE]: return water != 4
		[FISH_DOOR, BASIN]: return fish_shut
	return false


## Shut stairs can lie under someone who swims over them.
func way_out(p: Vector2) -> String:
	var way := super.way_out(p)
	if way != "" and links.has(way):
		var s := screen_at(p)
		if in_water(s) and way_shut(way, s.id):
			return ""
	return way


func arrival(way: String, from: Vector2) -> Array:
	var pair: Array = links[way]
	var to: Vector2 = pair[0] if pair[0].distance_to(from) > pair[1].distance_to(from) else pair[1]
	var s := screen_at(to)
	if in_water(s) and ARRIVALS.has([way, s.id]):
		var spot: Array = ARRIVALS[[way, s.id]]
		return [(Vector2(s.cells.position) + spot[0]) * tile, spot[1]]
	return super.arrival(way, from)


## Whether this pole, [character, spot], stands clear of the water.
func pole_free(r: Array, id: String) -> bool:
	return not dipped.has(platform_at(cell_of(r[1]))) if r[0] == HIGH_RING else is_low(id)


## The poles in this room that a Latchline can catch now.
func open_rings(id: String) -> Array:
	return rings_here.get(id, []).filter(func(r): return pole_free(r, id)).map(func(r): return r[1])


func sunken_rings(id: String) -> Array:
	return rings_here.get(id, []).filter(func(r): return r[0] != HIGH_RING and not is_low(id)).map(func(r): return r[1])


## Where the water carries someone who swims here, in pixels a second.
func flow_at(p: Vector2) -> Vector2:
	var s := screen_at(p)
	if not in_water(s) or is_low(s.id):
		return Vector2.ZERO
	var c := look_at_cell(cell_of(p))
	var push := Vector2.ZERO
	if WAYS.has(c):
		push = WAYS[c] * F.n("water_current")
	elif c == RACE:
		push = Vector2.DOWN * F.n("water_race")
	for w in whirls[s.id]:
		var d := whirl_near(w, p)
		if d > 0.0:
			push += p.direction_to(w[0]) * F.n("whirl_pull") * d
	return push


## Only the channels' own current, for what floats on it.
func current_at(p: Vector2) -> Vector2:
	return WAYS.get(look_at_cell(cell_of(p)), Vector2.ZERO) * F.n("water_current")


## How much this whirlpool reaches here: 1 at its rim, 0 out of reach.
func whirl_near(w: Array, p: Vector2) -> float:
	var off: Vector2 = ((p - w[0]).abs() - w[1]).max(Vector2.ZERO)
	return clampf(1.0 - off.length() / (F.n("whirl_reach") * tile), 0.0, 1.0)


## "calm", "warn" or "blow". They take turns.
func spout_state(id: String, i: int) -> String:
	var calm := F.n("spout_calm")
	var warn := F.n("spout_warn")
	var beat := calm + warn + F.n("spout_blow")
	var t := fposmod(age + i * beat * 0.37, beat)
	return "calm" if t < calm else "warn" if t < calm + warn else "blow"


func spout_blows(p: Vector2) -> bool:
	var s := screen_at(p)
	if not in_water(s):
		return false
	for i in spouts[s.id].size():
		if spouts[s.id][i].has(cell_of(p)) and spout_state(s.id, i) == "blow":
			return true
	return false


# --- What was done here ---

## `to` is what the water counts, `key` whether they carry the boss key.
func skip_to_water(to: int, key: bool) -> void:
	water = to
	guardian_beaten = to >= 2
	lock_done = key
	has_faucet_key = key
	for cell in ice_cells_w:
		if screen_at(middle(cell)).id == TIDE_GATE and to > 0 or to == 4 and look_at_cell(cell + Vector2i.UP) == FAUCET:
			ice_cells_w[cell].open = true
			ice_cells_w[cell].gone = 1.0
	lay_water_floor()


func take_faucet_key() -> void:
	has_faucet_key = true
	lay_water_floor()


func shut_fish(on: bool) -> void:
	fish_shut = on
	lay_water_floor()


func faucet_free() -> bool:
	return tile_at(cell_of(faucet) + Vector2i.DOWN) != "#"


func open_hole() -> void:
	wall_t = 0.0
	redraw()


# --- The nine platforms ---

## 0 to 8, row by row, or -1.
func platform_at(cell: Vector2i) -> int:
	var here := cell - room(BASIN).cells.position
	for r in 3:
		for c in 3:
			if Rect2i(PLATFORMS_X[c], PLATFORMS_Y[r], 3, 3).has_point(here):
				return r * 3 + c
	return -1


func platform_mid(i: int) -> Vector2:
	return (Vector2(room(BASIN).cells.position) + Vector2(PLATFORMS_X[i % 3] + 1.5, PLATFORMS_Y[i / 3] + 1.5)) * tile


func dip(which: Array, on: bool) -> void:
	for i in which:
		if on:
			dipped[i] = true
		else:
			dipped.erase(i)
	lay_water_floor()


func step(dt: float) -> void:
	super.step(dt)
	drain_t = maxf(0.0, drain_t - dt)
	if wall_t >= 0.0:
		wall_t += dt


# --- Placeholder pictures ---

func _colors(cell: Vector2i) -> Dictionary:
	if not in_water(shown):
		return super._colors(cell)
	return TIDE


func _shade() -> float:
	return [0.0, 0.0, 0.07, 0.15][FLOORS[shown.id]]


func _wet(cell: Vector2i) -> bool:
	return tile_at(cell) == "w" or tile_at(cell) == "~" and not is_low(shown.id) and not (PIT_W + SPOUT).contains(look_at_cell(cell))


func _draw() -> void:
	super._draw()
	if not in_water(shown):
		return
	_fill_outside(TIDE["rock"].darkened(_shade()))
	if shown.id == BASIN:
		# The camera sees more than the room here: rock all around it.
		var box := screen_box(shown)
		var rock: Color = TIDE["rock"].darkened(_shade())
		var wide := box.grow(tile * 9.0)
		for part in [Rect2(wide.position, Vector2(wide.size.x, tile * 9.0)), Rect2(Vector2(wide.position.x, box.end.y), Vector2(wide.size.x, tile * 9.0)),
			Rect2(Vector2(wide.position.x, box.position.y), Vector2(tile * 9.0, box.size.y)), Rect2(Vector2(box.end.x, box.position.y), Vector2(tile * 9.0, box.size.y))]:
			draw_rect(part, rock.darkened(0.12))
			for y in int(part.size.y / tile):
				for x in int(part.size.x / tile):
					draw_rect(Rect2(part.position + Vector2(x, y) * tile, Vector2.ONE * tile).grow(-0.75), rock)
	for cell in _cells_in(shown):
		var c := look_at_cell(cell)
		if c == "#":
			continue
		var b := _box(cell.x, cell.y)
		var t := tile_at(cell)
		var odd := (cell.x + cell.y) % 2 == 0
		if _wet(cell):
			_draw_sea(cell, b, c, odd)
		elif t == "~":
			draw_rect(b, TIDE["drop"].lightened(0.0 if odd else 0.02))
			_draw_face(cell, b, 0.5)
		elif t == LOW:
			var wet := WET.darkened(_shade() + (0.0 if odd else 0.04))
			draw_rect(b, wet)
			if (cell.x * 7 + cell.y * 5) % 6 == 0:
				draw_set_transform(b.get_center(), 0.0, Vector2(1, 0.5))
				draw_circle(Vector2.ZERO, 8.0, SEA.lightened(0.15))
				draw_set_transform(Vector2.ZERO)
			elif (cell.x * 3 + cell.y * 11) % 7 == 0:
				draw_line(b.position + Vector2(8, 18), b.position + Vector2(6, 9), TIDE["leaf"].darkened(0.3), 2.0)
				draw_line(b.position + Vector2(12, 18), b.position + Vector2(14, 11), TIDE["leaf"].darkened(0.4), 2.0)
			_draw_face(cell, b, 0.4)
			# The rim of the higher floor around it.
			for side in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
				if tile_at(cell + side) == ".":
					var from := b.position if side == Vector2i.LEFT else b.position + Vector2(tile - 2, 0) if side == Vector2i.RIGHT else b.position + Vector2(0, tile - 2)
					draw_rect(Rect2(from, Vector2(2, tile) if side.y == 0 else Vector2(tile, 2)), TIDE["face"])
		elif t == "/":
			draw_rect(b, WET.darkened(_shade()))
			for i in 4:
				draw_rect(Rect2(b.position + Vector2(1, i * 6.0), Vector2(tile - 2, 5.0)), TIDE["ground"].darkened(_shade() + 0.08 * absf(i - 1.0)))
		else:
			_draw_slab(cell, b, odd)


## Big smooth tiles, each with a rim.
func _draw_slab(cell: Vector2i, b: Rect2, odd: bool) -> void:
	var stone: Color = TIDE["ground"].darkened(_shade())
	draw_rect(b, stone.darkened(0.14))
	draw_rect(b.grow(-1.0), stone.lightened(0.04 if odd else 0.0))
	if (cell.x * 5 + cell.y * 9) % 11 == 0:
		draw_arc(b.get_center(), 6.0, 0, TAU, 16, stone.darkened(0.12), 1.5)
	elif (cell.x * 7 + cell.y * 3) % 13 == 0:
		draw_line(b.position + Vector2(5, 6), b.position + Vector2(13, 15), stone.darkened(0.16), 1.0)


func _draw_face(cell: Vector2i, b: Rect2, part: float) -> void:
	var above := cell + Vector2i.UP
	if not "./".contains(tile_at(above)) and look_at_cell(above) != "#" and not (tile_at(above) == LOW and tile_at(cell) == "~"):
		return
	draw_rect(Rect2(b.position, Vector2(tile, tile * part)), TIDE["face"].darkened(_shade()))
	draw_rect(Rect2(b.position + Vector2(0, tile * part), Vector2(tile, 2)), TIDE["face"].darkened(0.4))


## Paler where the bottom is near, so the sunken floor shows through.
func _draw_sea(cell: Vector2i, b: Rect2, c: String, odd: bool) -> void:
	var blue := SEA.darkened(_shade())
	if tile_at(cell) == "~" and c != WHIRL:
		blue = SEA_DEEP.darkened(_shade() + 0.12)
	elif c == RACE or c == WHIRL and shown.id == WEIR:
		blue = SEA_DEEP.darkened(_shade())
	elif WAYS.has(c):
		blue = SEA.lerp(SEA_DEEP, 0.5).darkened(_shade())
	elif c == SUNKEN or c == LOW_RING or (LINKS + "え.と").contains(c):
		blue = SEA.lerp(WET, 0.45).darkened(_shade())
	draw_rect(b, blue.lightened(0.03 if odd else 0.0))
	if STAIRS_W.contains(c):
		draw_rect(b.grow(3.0), Color(DARK, 0.35))
		for i in 3:
			draw_line(b.position + Vector2(2, 6 + i * 6), b.position + Vector2(tile - 2, 6 + i * 6), Color(1, 1, 1, 0.14), 1.5)
	if "./#".contains(tile_at(cell + Vector2i.UP)) and look_at_cell(cell + Vector2i.UP) != "":
		draw_rect(Rect2(b.position, Vector2(tile, 6)), TIDE["face"].darkened(_shade()))
		draw_rect(Rect2(b.position + Vector2(0, 6), Vector2(tile, 1.5)), Color(1, 1, 1, 0.35))


func _draw_moving() -> void:
	super._draw_moving()
	if not in_water(shown):
		return
	var m := moving
	var low := is_low(shown.id)
	for cell in _cells_in(shown):
		var c := look_at_cell(cell)
		var b := _box(cell.x, cell.y)
		if not _wet(cell) or tile_at(cell) == "~":
			continue
		if WAYS.has(c):
			_draw_flow(b, WAYS[c], F.n("water_current"), 0.55, cell)
		elif c == RACE:
			_draw_race(b, cell)
		elif (cell.x * 3 + cell.y * 5) % 4 == 0:
			var s := sin(age * 1.4 + cell.x * 1.7 + cell.y * 2.3)
			m.draw_line(b.get_center() + Vector2(-6 + s * 2, s * 3), b.get_center() + Vector2(4 + s * 2, s * 3), Color(1, 1, 1, 0.22), 1.5)
	if not low:
		for w in whirls[shown.id]:
			_draw_whirl(w)
	for i in spouts[shown.id].size():
		_draw_spout(spouts[shown.id][i], spout_state(shown.id, i))
	for i in warned:
		var box := Rect2(platform_mid(i) - Vector2.ONE * tile * 1.5, Vector2.ONE * tile * 3.0)
		m.draw_rect(box, Color(0.3, 0.6, 1.0, 0.25 + 0.2 * sin(age * 14.0)))
		for k in 3:
			var wide := fposmod(age * 26.0 + k * 14.0, 42.0)
			m.draw_arc(box.get_center(), wide, 0, TAU, 28, Color(1, 1, 1, 0.8 - wide / 60.0), 2.0)
	if shown.id == BASIN and wall_t >= 0.0 and wall_t < 0.9:
		# Pieces of the wall fly out ahead of her.
		var hole := _box(shown.cells.position.x + 12, shown.cells.position.y).get_center()
		for i in 7:
			var k := wall_t / 0.9
			var out := Vector2((i - 3) * 30.0, 50.0 + i * 37 % 60) * k - Vector2(0, sin(k * PI) * 30.0)
			Pictures.draw(m, "flying-stones", hole + out, 0, Color(1, 1, 1, minf(1.0, (1.0 - k) * 3.0)), (i - 3) * k * 1.5, Vector2.ONE * (0.6 + i % 3 * 0.25))
	if drain_t > 0.0:
		var k := drain_t / DRAINS
		for cell in changed:
			m.draw_rect(_box(cell.x, cell.y), Color(TIDE["drop"], k) if filling else Color(SEA, k))


func _draw_flow(b: Rect2, way: Vector2, speed: float, strong: float, cell: Vector2i) -> void:
	if (cell.x + cell.y * 2) % 3 != 0:
		return
	var slide := fposmod(age * speed + cell.y * 9.0 + cell.x * 5.0, tile)
	var tip := b.get_center() + way * (slide - tile / 2.0)
	var side := way.orthogonal() * 5.0
	moving.draw_polyline(PackedVector2Array([tip - way * 5.0 + side, tip, tip - way * 5.0 - side]), Color(1, 1, 1, sin(slide / tile * PI) * strong), 2.0)


func _draw_race(b: Rect2, cell: Vector2i) -> void:
	for i in 2:
		var x := b.position.x + 5.0 + i * 12.0 + (cell.y * 5) % 6
		var y := b.position.y + fposmod(age * 190.0 + cell.x * 31.0 + i * 13.0, tile)
		moving.draw_line(Vector2(x, y), Vector2(x, minf(b.end.y, y + 13.0)), Color(1, 1, 1, 0.6), 2.0)


func _draw_whirl(w: Array) -> void:
	Pictures.draw(moving, "whirlpool", w[0], int(age * 7.0) % 4, Color.WHITE, 0.0, w[1] * 1.05 / 48.0)


func _draw_spout(cells: Array, now: String) -> void:
	for cell in cells:
		var b := _box(cell.x, cell.y)
		var mid := b.get_center()
		var i: int = 1 + (int(age * 9.0) + cell.x + cell.y) % 4 if now == "blow" else 0
		Pictures.draw(moving, "water-spout", mid + Vector2(0, 9), i, Color.WHITE, 0.0, Vector2(1.0, 0.6) if now == "blow" else Vector2.ONE)
		if now == "warn":
			for n in 3:
				var up := fposmod(age * 3.0 + n / 3.0 + cell.x * 0.2, 1.0)
				moving.draw_circle(mid + Vector2(sin(n * 4.0 + cell.y) * 5.0, 4.0 - up * 16.0), 2.5 * (1.0 - up) + 0.5, Color(0.8, 0.95, 1, 0.9))


func _draw_walls() -> void:
	super._draw_walls()
	if not in_water(shown):
		return
	if shown.id == BASIN and wall_t >= 0.0:
		_draw_broken_wall(_box(shown.cells.position.x + 12, shown.cells.position.y))
	var m := walls
	for cell in _cells_in(shown):
		var c := look_at_cell(cell)
		var b := _box(cell.x, cell.y)
		if c == "#":
			if (cell.x * 5 + cell.y * 3) % 7 == 0:
				m.draw_line(b.position + Vector2(4, 5), b.position + Vector2(12, 5), TIDE["rock"].lightened(0.12), 2.0)
			continue
		if not (LINKS + ENDS).contains(c):
			continue
		var shut := tile_at(cell) == "#"
		var edge := cell.x == shown.cells.position.x or cell.y == shown.cells.position.y or cell.x == shown.cells.end.x - 1 or cell.y == shown.cells.end.y - 1
		if not edge:
			if not SUNK_DOORS.has(c) or not shown.id in SUNK_DOORS[c] or is_low(shown.id):
				_draw_stairs(m, b.grow(-2.0), shut)
		elif c == FISH_DOOR and shown.id == SLUICE:
			_draw_gate_of_waves(m, b, shut)
		elif cell.y == shown.cells.position.y:
			if shut and SUNK_DOORS.has(c):
				_draw_drowned_door(m, b)
			else:
				_draw_arch_w(m, b, shut)
		elif shut:
			m.draw_rect(b, TIDE["rock"].darkened(0.35))
			if SUNK_DOORS.has(c):
				_draw_drowned_door(m, b)
			else:
				_draw_mark(m, b, Color("e8506a"))


## Where Kelsira came in.
func _draw_broken_wall(b: Rect2) -> void:
	Pictures.draw(walls, "wall-breach", b.position + Vector2(12, 25))


func _draw_arch_w(m: Node2D, b: Rect2, shut: bool) -> void:
	Pictures.draw(m, "sluice-door", _foot(b) + Vector2(0, 2), 0 if shut else 1)


## Seen through the water.
func _draw_drowned_door(m: Node2D, b: Rect2) -> void:
	m.draw_rect(b, SEA.darkened(0.25))
	Pictures.draw(m, "sluice-door", _foot(b) + Vector2(0, 2), 0, Color(0.45, 0.65, 0.95, 0.6))


## The way to the Deep Basin: a tall door with a crown.
func _draw_gate_of_waves(m: Node2D, b: Rect2, shut: bool) -> void:
	var foot := _foot(b)
	Pictures.draw(m, "crown-boss-door", foot + Vector2(0, 2))
	if not shut:
		m.draw_circle(foot + Vector2(0, -16), 14.0, DARK)


func _draw_stairs(m: Node2D, b: Rect2, shut: bool) -> void:
	if not in_water(shown):
		super._draw_stairs(m, b, shut)
		return
	Pictures.draw(m, "stairs-down", b.get_center(), 0, Color.WHITE, 0.0, Vector2.ONE * 1.15)
	if shut:
		Pictures.draw(m, "iron-grate", b.get_center(), 0, Color.WHITE, 0.0, Vector2.ONE * 1.15)
