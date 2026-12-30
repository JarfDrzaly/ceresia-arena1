extends "res://scripts/water_level.gd"
## The Light Dungeon, read from data/levels/light_dungeon.txt and added to the others.
## Its file has its own characters:
##
##   .  floor     :  open sky     w  sky river: too strong to swim, but the Springheels run on it
##   Q-  a moving platform and its track
##   R  ram gate     B  bell. Both take a Springheels run.     s  sun plate, glows for a while once stepped on
##   X  the Springheels     M  the Choir Pair, the mini-boss
##   K  a bridge of light, there once both suns of the Bell Tower glow
##   %  fountain of clarity     @  amulet     p  pot     ?  sign
##   1 to 9, a (10)  doors     S  the way in from outside

const LIGHT_FILE := "res://data/levels/light_dungeon.txt"
const LIGHT := "LIGHT"
const CLOUD_STAIR := "LIGHT1"
const PILLARS := "LIGHT2"
const COURT_L := "LIGHT3"
const RIVER_ROOM := "LIGHT4"
const HEEL_SHRINE := "LIGHT5"
const RAM_HALL := "LIGHT6"
const CHOIR := "LIGHT7"
const HALO := "LIGHT8"
const TOWER := "LIGHT9"
const DIAL := "LIGHT10"

const LIGHT_NAMES := {":": "な", "w": "に", "R": "ぬ", "B": "ね", "s": "の", "X": "は", "M": "ひ", "K": "ふ", "@": "へ", "p": "ほ"}
const LIGHT_DOORS := {
	CLOUD_STAIR: {"S": "㋌", "3": "㋁", "9": "㋂"},
	PILLARS: {"3": "㋃", "5": "㋈"},
	COURT_L: {"1": "㋁", "2": "㋃", "7": "㋄", "4": "㋅", "6": "㋆", "8": "㋇"},
	RIVER_ROOM: {"3": "㋅", "a": "㋊"},
	HEEL_SHRINE: {"2": "㋈", "7": "㋉"},
	RAM_HALL: {"3": "㋆", "a": "㋋"},
	CHOIR: {"3": "㋄", "5": "㋉"},
	HALO: {"3": "㋇"},
	TOWER: {"1": "㋂"},
	DIAL: {"4": "㋊", "6": "㋋"},
}
const RIVER_DOOR := "㋅"         # opens when the Choir Pair is beaten
const CHOIR_DOOR := "㋄"         # and this one, from the loft back to the court
const DIAL_DOOR := "㋋"          # opens when all four sun plates of the Sun Dial glow
const BELL_DOOR := "㋆"          # these two when the bell has rung
const HALO_DOOR := "㋇"
const SHRINE_DOOR := "㋉"        # from the Heel Shrine to the Choir Loft
const SKY := "な"
const RIVER := "に"
const GATE_L := "ぬ"
const BELL := "ね"
const PLATE_L := "の"
const BEAMWAY := "ふ"
const PLATE_HALF := 18.0         # a tile and a half wide
const LANDINGS_X := [1, 10, 19]  # the Halo Ring's three, five tiles wide
const DAY := {"ground": Color("f0e6cf"), "rock": Color("d9caa6"), "drop": Color("79b9ee"), "face": Color("c0ac82"), "leaf": Color("fee861")}
const GOLD := Color("e9b93c")
const SUN := Color("fee861")
const STREAM := Color("4f9fe6")

var sun_in := Vector2.ZERO       # the way in from outside
var gates := {}                  # cell: broken or not
var gate_gone := {}              # cell: seconds since it broke
var bell := Vector2.ZERO
var bell_cell := Vector2i.ZERO
var bell_t := 0.0                # above 0 while it swings
var sun_plates := {}             # room: [middle, ...]
var glow := {}                   # room: [seconds left, ...]
var heels := Vector2.ZERO
var pair_home := Vector2.ZERO
var light_amulets := {}
var heels_taken := false
var pair_beaten := false
var dial_done := false
var tower_done := false          # the bridge of light in the Bell Tower
var bell_rung := false
var halo_shut := false           # during the fight
var solar_met := false
var solar_beaten := false
# where the Solar Guardian laid the crystal
var crystal_at := Vector2.ZERO
var light_crystal_taken := false


func load_map() -> void:
	parse("\n".join([FileAccess.get_file_as_string(path), _renamed(FileAccess.get_file_as_string(ROOMS_FILE)),
		_renamed(FileAccess.get_file_as_string(FIRE_FILE), FIRE_DOORS, FIRE_NAMES),
		_renamed(FileAccess.get_file_as_string(EARTH_FILE), EARTH_DOORS, EARTH_NAMES),
		_renamed(FileAccess.get_file_as_string(HIDE_FILE), HIDE_DOORS, HIDE_NAMES),
		_renamed(FileAccess.get_file_as_string(WATER_FILE), WATER_DOORS, WATER_NAMES),
		_renamed(FileAccess.get_file_as_string(LIGHT_FILE), LIGHT_DOORS, LIGHT_NAMES)]))


func in_light(s: Screen) -> bool:
	return s != null and s.id.begins_with(LIGHT)


func _read_things() -> void:
	super._read_things()
	for d in [gates, gate_gone, sun_plates, glow, light_amulets]:
		d.clear()
	sun_in = ends.get("㋌", Vector2.ZERO)
	for s in screens:
		if not in_light(s):
			continue
		sun_plates[s.id] = []
		glow[s.id] = []
		for cell in _cells_in(s):
			var spot := middle(cell)
			match look_at_cell(cell):
				"%": springs[s.id] = spot
				"へ": light_amulets[s.id] = spot
				"ほ": pots.append(["δ", spot])
				"は": heels = spot
				"ひ": pair_home = spot
				GATE_L: gates[cell] = false
				BELL:
					bell = spot
					bell_cell = cell
				PLATE_L:
					sun_plates[s.id].append(spot)
					glow[s.id].append(0.0)


func start_over() -> void:
	super.start_over()
	for cell in gates:
		gates[cell] = false
	gate_gone.clear()
	bell_t = 0.0
	dim_plates()
	heels_taken = false
	pair_beaten = false
	dial_done = false
	tower_done = false
	bell_rung = false
	halo_shut = false
	solar_met = false
	solar_beaten = false
	crystal_at = Vector2.ZERO
	light_crystal_taken = false
	lay_light_floor()


func lay_light_floor() -> void:
	for s in screens:
		if in_light(s):
			for cell in _cells_in(s):
				_put(cell, _light_floor(cell, s))
	redraw()


func _light_floor(cell: Vector2i, s: Screen) -> String:
	var c := look_at_cell(cell)
	match c:
		"#", "%", BELL: return "#"
		SKY, "Q", "-": return "~"
		RIVER: return "w"
		BEAMWAY: return "." if tower_done else "~"
		GATE_L: return "." if gates.get(cell, false) else "#"
	if (LINKS + ENDS).contains(c) and way_shut(c, s.id):
		return "#"
	return "."


func way_shut(way: String, id: String) -> bool:
	match way:
		RIVER_DOOR, CHOIR_DOOR: return not pair_beaten
		DIAL_DOOR: return not dial_done
		BELL_DOOR: return not bell_rung
		HALO_DOOR: return not bell_rung or halo_shut and id == HALO
	return super.way_shut(way, id)


## What was done before this point.
func skip_to_light(with_heels: bool, pair: bool, dial: bool, rung: bool) -> void:
	heels_taken = with_heels
	pair_beaten = pair
	dial_done = dial
	bell_rung = rung
	for cell in gates:
		var id := screen_at(middle(cell)).id
		gates[cell] = id == HEEL_SHRINE and pair or id == RAM_HALL and rung
	lay_light_floor()


## In front of the Solar Guardian, on the middle landing.
func lay_crystal() -> void:
	crystal_at = landing_mid(1) - Vector2(0, 48)


func shut_halo(on: bool) -> void:
	halo_shut = on
	lay_light_floor()


# --- Gates, the bell and the sun plates ---

## The unbroken gate or bell right ahead of someone who runs this way, or a cell far off.
func ram_ahead(p: Vector2, dir: Vector2, reach: float) -> Vector2i:
	var all := gates.keys().filter(func(c): return not gates[c])
	all.append(bell_cell)
	for cell in all:
		var to := middle(cell) - p
		var on := to.dot(dir)
		if on > 0.0 and on < tile / 2.0 + reach and absf(to.cross(dir)) < 15.0:
			return cell
	return Vector2i(-1, -1)


func break_gate(cell: Vector2i) -> void:
	gates[cell] = true
	gate_gone[cell] = 0.0
	_put(cell, ".")
	redraw()


func ring_bell() -> void:
	bell_t = 2.4
	bell_rung = true
	lay_light_floor()


## The plate under this spot, or -1.
func plate_at(id: String, p: Vector2) -> int:
	var list: Array = sun_plates.get(id, [])
	for i in list.size():
		var off: Vector2 = (p - list[i]).abs()
		if off.x <= PLATE_HALF and off.y <= PLATE_HALF:
			return i
	return -1


func glow_time(id: String) -> float:
	return F.n({DIAL: "glow_dial", TOWER: "glow_tower"}.get(id, "glow_loft"))


func all_lit(id: String) -> bool:
	return not glow[id].is_empty() and glow[id].all(func(t): return t > 0.0)


func dim_plates() -> void:
	for id in glow:
		for i in glow[id].size():
			glow[id][i] = 0.0


func step(dt: float) -> void:
	super.step(dt)
	bell_t = maxf(0.0, bell_t - dt)
	for cell in gate_gone:
		gate_gone[cell] += dt
	for id in glow:
		for i in glow[id].size():
			glow[id][i] = maxf(0.0, glow[id][i] - dt)


# --- The Halo Ring's three landings ---

## 0, 1 or 2 from west to east, or -1 on the walkways and over the gaps.
func landing_at(p: Vector2) -> int:
	var x := cell_of(p).x - room(HALO).cells.position.x
	for i in 3:
		if x >= LANDINGS_X[i] and x < LANDINGS_X[i] + 5:
			return i
	return -1


## The Solar Guardian rises behind the north edge of the floor: the middle of its lower edge.
func solar_home() -> Vector2:
	return (Vector2(room(HALO).cells.position) + Vector2(12.5, 3.0)) * tile


func landing_mid(i: int) -> Vector2:
	return (Vector2(room(HALO).cells.position) + Vector2(LANDINGS_X[i] + 2.5, 7.5)) * tile


# --- Placeholder pictures ---

func _colors(cell: Vector2i) -> Dictionary:
	return DAY if in_light(shown) else super._colors(cell)


func _draw() -> void:
	super._draw()
	if not in_light(shown):
		return
	_fill_outside(DAY["rock"])
	if shown.id == HALO:
		# The camera sees more than the room here: open sky all around it.
		var box := screen_box(shown)
		draw_rect(box.grow(tile * 9.0), DAY["drop"])
		for i in 26:
			var at_spot := box.get_center() + Vector2.from_angle(i * 2.4) * Vector2(1.5, 1.0) * (200.0 + (i * 37) % 160)
			_cloud(self, at_spot, 16.0 + (i * 7) % 14, 0.5)
	for cell in _cells_in(shown):
		var c := look_at_cell(cell)
		if c == "#":
			continue
		var b := _box(cell.x, cell.y)
		var odd := (cell.x + cell.y) % 2 == 0
		match tile_at(cell):
			"~":
				draw_rect(b, DAY["drop"].lerp(Color("a9d6fa"), (cell.y - shown.cells.position.y) / float(shown.cells.size.y)))
				_sky_face(cell, b)
			"w":
				draw_rect(b, STREAM.lightened(0.05 if odd else 0.0))
				if tile_at(cell + Vector2i.UP) == "#":
					draw_rect(Rect2(b.position, Vector2(tile, 5)), Color(1, 1, 1, 0.5))
			_:
				if look_at_cell(cell) == BEAMWAY:
					_light_slab(cell, b)
				else:
					_marble(cell, b, odd)
	for at_spot in sun_plates[shown.id]:
		_plate(at_spot)


## A slab of the bridge of light.
func _light_slab(cell: Vector2i, b: Rect2) -> void:
	draw_rect(b, DAY["drop"])
	draw_rect(b.grow_individual(-1.0, 0, -1.0, 0), Color(1, 0.95, 0.6, 0.9))
	draw_rect(b.grow(-5.0), Color(1, 1, 0.9))
	for side in [Vector2i.UP, Vector2i.DOWN]:
		if look_at_cell(cell + side) != BEAMWAY:
			draw_rect(Rect2(b.position + Vector2(0, 0 if side == Vector2i.UP else tile - 3.0), Vector2(tile, 3)), GOLD)


## Pale slabs with a thin gold inlay here and there.
func _marble(cell: Vector2i, b: Rect2, odd: bool) -> void:
	var stone: Color = DAY["ground"]
	draw_rect(b, stone.darkened(0.12))
	draw_rect(b.grow(-0.75), stone.lightened(0.25 if odd else 0.0))
	if (cell.x * 5 + cell.y * 3) % 13 == 0:
		var m := b.get_center()
		draw_colored_polygon(PackedVector2Array([m + Vector2(0, -5), m + Vector2(5, 0), m + Vector2(0, 5), m + Vector2(-5, 0)]), GOLD.lerp(stone, 0.35))
	elif (cell.x * 7 + cell.y * 11) % 17 == 0:
		draw_line(b.position + Vector2(4, 17), b.position + Vector2(17, 8), stone.darkened(0.1), 1.0)
	# A gold rim where the floor ends.
	for side in SIDES:
		if "~w".contains(tile_at(cell + side)) and look_at_cell(cell + side) != "":
			var from := b.position if side.x <= 0 and side.y <= 0 else b.end - Vector2(2 if side.x else tile, 2 if side.y else tile)
			draw_rect(Rect2(from, Vector2(2, tile) if side.x else Vector2(tile, 2)), GOLD)


## The side of a floating floor, seen under its south edge.
func _sky_face(cell: Vector2i, b: Rect2) -> void:
	var above := tile_at(cell + Vector2i.UP)
	if above == "." and look_at_cell(cell + Vector2i.UP) != "":
		draw_rect(Rect2(b.position, Vector2(tile, 11)), DAY["face"])
		draw_rect(Rect2(b.position + Vector2(0, 8), Vector2(tile, 3)), DAY["face"].darkened(0.25))
		draw_circle(b.position + Vector2(tile / 2.0, 12), 7.0, Color(1, 1, 1, 0.35))
	elif above == "w":
		draw_rect(Rect2(b.position, Vector2(tile, 14)), Color(STREAM, 0.75))
	elif above == "#":
		draw_rect(Rect2(b.position, Vector2(tile, 6)), DAY["face"].darkened(0.1))


func _plate(at_spot: Vector2) -> void:
	var box := Rect2(at_spot - Vector2.ONE * PLATE_HALF, Vector2.ONE * PLATE_HALF * 2.0)
	draw_rect(box, DARK)
	draw_rect(box.grow(-1.5), GOLD.darkened(0.15))
	draw_rect(box.grow(-4.0), Color("8d7a55"))
	draw_circle(at_spot, 8.0, Color("6f5f42"))


func _cloud(m: CanvasItem, at_spot: Vector2, big: float, clear: float) -> void:
	for k in [[-0.8, 0.15, 0.6], [0.0, -0.1, 0.85], [0.8, 0.12, 0.65], [0.2, 0.25, 0.7]]:
		m.draw_circle(at_spot + Vector2(k[0], k[1]) * big, big * k[2], Color(1, 1, 1, clear))


func _draw_moving() -> void:
	super._draw_moving()
	if not in_light(shown):
		return
	var m := moving
	for cell in _cells_in(shown):
		var b := _box(cell.x, cell.y)
		match look_at_cell(cell):
			SKY:
				# Small clouds drift by below, only where all around is sky.
				if (cell.x * 7 + cell.y * 13) % 19 == 0 and SIDES.all(func(s): return look_at_cell(cell + s) == SKY):
					_cloud(m, b.get_center() + Vector2(sin(age * 0.35 + cell.x) * 7.0, 0), 9.0, 0.5)
			RIVER:
				_draw_race(b, cell)
	for i in sun_plates[shown.id].size():
		_plate_light(sun_plates[shown.id][i], glow[shown.id][i], glow_time(shown.id))
	for d in movers:
		if screen_at(d.home) == shown:
			var box := Rect2(d.at - Mover.HALF, Mover.HALF * 2.0)
			m.draw_rect(Rect2(box.position + Vector2(3, box.size.y - 2), Vector2(box.size.x - 6, 10)), DAY["face"].darkened(0.2))
			m.draw_rect(box, DARK)
			m.draw_rect(box.grow(-1.5), GOLD)
			m.draw_rect(box.grow(-4.0), DAY["ground"].lightened(0.3))
			m.draw_arc(d.at, 9.0, 0, TAU, 20, GOLD, 2.0)


## It counts down as a ring of light that gets shorter.
func _plate_light(at_spot: Vector2, left: float, full: float) -> void:
	if left <= 0.0:
		return
	var k := left / full
	if left < 0.8 and int(age * 12.0) % 2 == 0:
		return
	moving.draw_rect(Rect2(at_spot - Vector2.ONE * (PLATE_HALF - 4.0), Vector2.ONE * (PLATE_HALF - 4.0) * 2.0), SUN)
	moving.draw_circle(at_spot, 6.0, Color.WHITE)
	moving.draw_arc(at_spot, 11.0, -PI / 2.0, -PI / 2.0 + TAU * k, 28, Color("e08a1c"), 3.0)
	moving.draw_circle(at_spot, 28.0 + sin(age * 6.0) * 2.0, Color(1, 0.95, 0.5, 0.18))


func _draw_walls() -> void:
	super._draw_walls()
	if not in_light(shown):
		return
	var m := walls
	for cell in _cells_in(shown):
		var c := look_at_cell(cell)
		var b := _box(cell.x, cell.y)
		if c == "#":
			if look_at_cell(cell + Vector2i.DOWN) != "#":
				m.draw_rect(Rect2(b.position + Vector2(0, 12), Vector2(tile, 3)), GOLD)
			elif (cell.x * 5 + cell.y * 3) % 7 == 0:
				m.draw_line(b.position + Vector2(4, 5), b.position + Vector2(12, 5), DAY["rock"].lightened(0.35), 2.0)
			continue
		if c == GATE_L:
			_draw_gate(m, cell, b)
			continue
		if not (LINKS + ENDS).contains(c) or c == "㋌":
			continue
		var shut := tile_at(cell) == "#"
		if c == HALO_DOOR and shown.id == COURT_L:
			_draw_great_door(m, b, shut)
		elif cell.y == shown.cells.position.y:
			_draw_arch_l(m, b, shut)
		elif shut:
			m.draw_rect(b, DAY["rock"].darkened(0.3))
			m.draw_rect(b.grow(-3.0), GOLD.darkened(0.25))
			_draw_mark(m, b, Color("e8506a"))


func _draw_arch_l(m: Node2D, b: Rect2, shut: bool) -> void:
	var foot := _foot(b)
	m.draw_circle(foot + Vector2(0, -20), 14.5, GOLD.darkened(0.2))
	m.draw_rect(Rect2(foot + Vector2(-14.5, -20), Vector2(29, 20)), GOLD.darkened(0.2))
	m.draw_circle(foot + Vector2(0, -19), 10.5, Color("4d5f86"))
	m.draw_rect(Rect2(foot + Vector2(-10.5, -19), Vector2(21, 19)), Color("4d5f86"))
	if shut:
		m.draw_rect(Rect2(foot + Vector2(-10.5, -19), Vector2(21, 19)), DAY["rock"].darkened(0.2))
		_draw_mark(m, b, Color("e8506a"))


## The way to the Halo Ring: tall, with a sun over it.
func _draw_great_door(m: Node2D, b: Rect2, shut: bool) -> void:
	var foot := _foot(b)
	for i in 9:
		var a := PI + i * PI / 8.0
		m.draw_line(foot + Vector2(0, -30), foot + Vector2(0, -30) + Vector2.from_angle(a) * 27.0, GOLD, 3.0)
	m.draw_rect(Rect2(foot + Vector2(-24, -34), Vector2(48, 34)), DARK)
	m.draw_rect(Rect2(foot + Vector2(-22, -32), Vector2(44, 32)), DAY["ground"])
	m.draw_circle(foot + Vector2(0, -32), 9.0, DARK)
	m.draw_circle(foot + Vector2(0, -32), 7.5, SUN if not shut else GOLD.darkened(0.3))
	m.draw_rect(Rect2(foot + Vector2(-14, -23), Vector2(28, 23)), Color("4d5f86"))
	if shut:
		m.draw_rect(Rect2(foot + Vector2(-14, -23), Vector2(28, 23)), GOLD.darkened(0.1))
		m.draw_line(foot + Vector2(0, -23), foot, DARK, 1.5)
		m.draw_circle(foot + Vector2(0, -11), 5.0, DARK)
		m.draw_circle(foot + Vector2(0, -11), 3.5, Color("e8506a"))


## Cracked gold bars. The marks point the way of the run.
func _draw_gate(m: Node2D, cell: Vector2i, b: Rect2) -> void:
	if gates[cell]:
		for i in 6:
			m.draw_circle(b.position + Vector2((i * 11) % 22 + 1, (i * 7) % 20 + 2), 1.8, GOLD.darkened(0.2))
		return
	m.draw_rect(b, DARK)
	m.draw_rect(b.grow(-1.5), GOLD)
	var across := tile_at(cell + Vector2i.UP) == "#"   # the run goes from west to east
	for i in 3:
		var o := 5.0 + i * 7.0
		if across:
			m.draw_line(b.position + Vector2(3, o), b.position + Vector2(tile - 3, o), GOLD.darkened(0.35), 2.0)
		else:
			m.draw_line(b.position + Vector2(o, 3), b.position + Vector2(o, tile - 3), GOLD.darkened(0.35), 2.0)
	m.draw_polyline(PackedVector2Array([b.position + Vector2(5, 2), b.position + Vector2(13, 9), b.position + Vector2(8, 14), b.position + Vector2(17, 22)]), DARK, 1.5)
