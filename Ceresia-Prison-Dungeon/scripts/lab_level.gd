extends "res://scripts/dark_level.gd"
## Stolzar's Labyrinth, read from data/levels/labyrinth.txt and added to the others.
## Its file has its own characters:
##
##   .  floor     :  a drop     >  <  strong currents     n  low arch, only a swimmer fits under it
##   /  steps out of the water     =  ledge, one step up     V  star stone, up while Star Volcano's call lasts
##   Z  wall of flame, Shatter Shot     I  wall of ice, Inferno     &  cracked wall, bombs     x  line of loose powder     u  a pot that holds bombs
##   T  root knot, Rose's Thorn     !  pole for the Latchline     *  hidden floor     f  false wall     B  brazier, Flame Arrows
##   -  storm floor     O  safe pad     w  live floor, Ice Prowler     R  ram gate, Springheels
##   k  key     s  the switch in the engine     v  hole down into the rings, once its wing is done
##   A  the gate both keys open     G H  the gates both seals open     M  the Trial Guardian
##   %  fountain of clarity     @  amulet     g  gold     p  pot     ?  sign
##   1 to 9, a (10), b (11)  doors     S  the way in from outside

const LAB_FILE := "res://data/levels/labyrinth.txt"
const LAB := "LAB"
const IRON := "LAB1"
const POWDER_ROOM := "LAB2"
const FLOOD := "LAB3"
const SHAFT := "LAB4"
const RINGS := "LAB5"
const RAPIDS := "LAB6"
const BLIND_WALK := "LAB7"
const ENGINE := "LAB8"
const TRIAL := "LAB9"
const BLACK_THRONE := "LAB10"
const TOMB := "LAB11"
const ABOVE := "LAB12"
const LAB_NAMES := {":": GAP_D, "*": HIDDEN_D, "f": FALSE_WALL, "-": STORM, "O": RUBBER, "w": LIVE, ">": "고", "<": "노", "n": "도", "/": "로", "=": "모", "&": "보",
	"x": "소", "u": "오", "k": "조", "T": "초", "!": "코", "B": "토", "v": "포", "R": "호", "s": "구", "V": "누", "A": "두", "G": "루", "H": "무", "@": "부", "g": "수", "p": "우", "M": "주"}
const LAB_DOORS := {
	IRON: {"S": "㋴", "5": "㋪"},
	RINGS: {"1": "㋪", "2": "㋫", "3": "㋬", "4": "㋭", "6": "㋮", "9": "㋯"},
	POWDER_ROOM: {"5": "㋫"},
	FLOOD: {"5": "㋬"},
	SHAFT: {"5": "㋭", "7": "㋰"},
	BLIND_WALK: {"4": "㋰", "b": "㋱"},
	TOMB: {"7": "㋱"},
	RAPIDS: {"5": "㋮", "8": "㋲"},
	ENGINE: {"6": "㋲"},
	TRIAL: {"5": "㋯", "a": "㋳"},
	BLACK_THRONE: {"9": "㋳"},
}
const LAB_OUT := "㋴"
const STAIR := "㋯"              # from the middle of the rings down to the Star Seal
const THRONE_DOOR := "㋳"
const EAST := "고"
const WEST := "노"
const ARCH := "도"
const STEPS_L := "로"
const LEDGE_L := "모"
const CRACKED_L := "보"
const POWDER_LINE := "소"
const KNOT_L := "초"
const POLE_L := "코"
const BRAZIER_L := "토"
const HOLE_L := "포"
const RAM_L := "호"
const SWITCH_L := "구"
const STAR_L := "누"
const GATE_KEYS := "두"
const GATE_SEALS := "루무"
## [way, room]: [where they arrive in tiles, which way they face]. The stairs lie in the middle of a room.
const ARRIVALS_L := {
	["㋯", RINGS]: [Vector2(15.5, 13.7), Vector2.DOWN],
	["㋯", TRIAL]: [Vector2(12.5, 13.1), Vector2.UP],
	["㋭", RINGS]: [Vector2(7.7, 18.5), Vector2.RIGHT],
	["㋮", RINGS]: [Vector2(23.3, 18.5), Vector2.LEFT],
}
const DROPS_L := {"lab_hole": [RINGS, Vector2(15.5, 18.5), Vector2.DOWN], "lab_out": [IRON, Vector2(10.5, 7.5), Vector2.DOWN]}
const WHIRL_AT := Vector2(17.5, 2.5)
const BREAKS_AWAY := 6           # rows 1 to 6 of the Black Throne fall, what is left is room 12
const VOID := {"ground": Color("9a93b4"), "rock": Color("3d3354"), "drop": Color("080a14"), "face": Color("2a2340"), "leaf": Color("6d5f9a")}
const ABYSS := Color("080a14")
const GOLD_L := Color("e8b04a")
const GLOW_L := Color("d868ff")
const ICE_L := Color("9fe8ff")

var lab_in := Vector2.ZERO
var lab_keys := {}               # room: where its key lies
var lab_amulets := {}
var lab_gold := []               # middles
var lab_braziers := []           # middles, in the order of the map
var powder_line: Array[Vector2i] = []
var tomb_wall: Crack
var cell_wall: Crack
var engine_switch := Vector2.ZERO
var trial_home := Vector2.ZERO
var keys_got := {}
var gold_got := {}
var lit_l := {}                  # which braziers burn
var engine_off := false          # the east seal
var trial_won := false
var stolzar_met := false
var stolzar_down := false
var wyvern_down := false
var fight_on := false            # the door behind them, during a boss fight
var north_gone := false          # the north half of the throne room has fallen
var north_crack := 0.0
var powder_t := -1.0             # above 0 while the powder burns
var gone_l := {}                 # enemies of the rings that stay beaten


## These rooms come last.
func parse(text: String) -> void:
	super.parse(text + "\n" + _renamed(FileAccess.get_file_as_string(LAB_FILE), LAB_DOORS, LAB_NAMES))


func in_lab(s: Screen) -> bool:
	return s != null and s.id.begins_with(LAB)


func _read_things() -> void:
	super._read_things()
	for d in [lab_keys, lab_amulets, lab_gold, lab_braziers, powder_line]:
		d.clear()
	lab_in = ends.get(LAB_OUT, Vector2.ZERO)
	for s in screens:
		if not in_lab(s):
			continue
		rings_here[s.id] = []
		secret[s.id] = []
		live_cells[s.id] = []
		whirls[s.id] = []
		var seen_here := {}
		for cell in _cells_in(s):
			var spot := middle(cell)
			var c := look_at_cell(cell)
			match c:
				"%": springs[s.id] = spot
				"조": lab_keys[s.id] = spot
				"부": lab_amulets[s.id] = spot
				"수": lab_gold.append(spot)
				"우", "오": pots.append(["δ", spot])
				"주": trial_home = spot
				SWITCH_L: engine_switch = spot
				BRAZIER_L: lab_braziers.append(spot)
				POLE_L: rings_here[s.id].append([HIGH_RING, spot])
				HIDDEN_D, FALSE_WALL: secret[s.id].append(cell)
				LIVE: live_cells[s.id].append(cell)
				STORM: has_storm[s.id] = true
				RAM_L: gates[cell] = false
				POWDER_LINE: powder_line.append(cell)
			if _is_high_l(cell):
				high_cells[cell] = true
			if seen_here.has(cell):
				continue
			if c == KNOT_L:
				var k := Knot.new()
				k.cells = _group(cell, c, seen_here)
				knots.append(k)
			elif c == STAR_L:
				var b := Block.new()
				b.kind = "star"
				b.room = s.id
				b.cells = _group(cell, c, seen_here)
				b.box = _bounds(b.cells)
				risers.append(b)
			elif c == CRACKED_L:
				if s.id == POWDER_ROOM and seen_here.has(CRACKED_L):
					cell_wall.cells.append(cell)
					continue
				seen_here[CRACKED_L] = true
				var k := Crack.new()
				k.cells = [cell] as Array[Vector2i]
				cracks.append(k)
				if s.id == POWDER_ROOM:
					cell_wall = k
				else:
					tomb_wall = k
	whirls[FLOOD].append([lab_spot(FLOOD, WHIRL_AT), Vector2(tile, tile)])


## A spot in this room, given in tiles.
func lab_spot(id: String, at_tiles: Vector2) -> Vector2:
	return (Vector2(room(id).cells.position) + at_tiles) * tile


## Ledges, and what stands or opens on one.
func _is_high_l(cell: Vector2i) -> bool:
	var c := look_at_cell(cell)
	if c == LEDGE_L:
		return true
	if not ("조우부I" + LINKS).contains(c):
		return false
	return SIDES.any(func(side): return look_at_cell(cell + side) == LEDGE_L)


func start_over() -> void:
	super.start_over()
	for d in [keys_got, gold_got, lit_l, gone_l]:
		d.clear()
	for what in ["engine_off", "trial_won", "stolzar_met", "stolzar_down", "wyvern_down", "fight_on", "north_gone"]:
		set(what, false)
	north_crack = 0.0
	powder_t = -1.0
	lay_lab_floor()


func lay_lab_floor() -> void:
	for s in screens:
		if in_lab(s):
			for cell in _cells_in(s):
				_put(cell, _lab_floor(cell, s))
	for b in risers:
		if b.room == TRIAL:
			_lay_block(b)
	redraw()


func _lab_floor(cell: Vector2i, s: Screen) -> String:
	var c := look_at_cell(cell)
	if s.id == BLACK_THRONE and north_gone and cell.y - s.cells.position.y in range(1, BREAKS_AWAY + 1):
		return "~"
	match c:
		"#", "%": return "#"
		"I", "Z": return "#" if not ice_cells_w[cell].open else UP_LEDGE if high_cells.has(cell) else "."
		GAP_D: return "~"
		EAST: return "~" if s.id == FLOOD and cell == cell_of(lab_spot(FLOOD, WHIRL_AT)) else "w"
		WEST, ARCH: return "w"
		CRACKED_L: return "." if crack_of(cell).open else "#"
		KNOT_L: return "." if knot_of(cell).cut else "#"
		RAM_L: return "." if gates.get(cell, false) else "#"
		GATE_KEYS: return "." if both_keys() else "#"
		HIDDEN_D: return "." if lit_at(middle(cell)) else "~"
		FALSE_WALL: return "." if lit_at(middle(cell)) else "#"
		LIVE: return "." if frozen.has(cell) else "z"
		BRAZIER_L: return "~" if look_at_cell(cell + Vector2i.LEFT) == GAP_D else "#"
		HOLE_L: return "~" if hole_free(s.id) else "."
	if GATE_SEALS.contains(c):
		return "." if both_seals() else "#"
	if (LINKS + ENDS).contains(c) and way_shut(c, s.id):
		return "#"
	return UP_LEDGE if high_cells.has(cell) else "."


func both_keys() -> bool:
	return keys_got.size() == 2


func west_seal() -> bool:
	return lit_l.size() >= 3


func both_seals() -> bool:
	return west_seal() and engine_off


func hole_free(id: String) -> bool:
	return engine_off if id == ENGINE else west_seal()


func way_shut(way: String, id: String) -> bool:
	match way:
		STAIR: return fight_on and id == TRIAL
		THRONE_DOOR: return not trial_won or fight_on or wyvern_down
	return super.way_shut(way, id)


## `far` counts what was done before this point: 1 both keys, 2 the west seal, 3 both seals,
## 4 the Trial Guardian, 5 Stolzar.
func skip_to_lab(far: int) -> void:
	if far >= 1:
		keys_got = {POWDER_ROOM: true, FLOOD: true}
		cell_wall.open = true
	if far >= 2:
		tomb_wall.open = true
		for i in 3:
			lit_l[i] = true
	engine_off = far >= 3
	trial_won = far >= 4
	stolzar_met = far >= 5
	stolzar_down = far >= 5
	lay_lab_floor()


func break_wall(c: Crack) -> void:
	super.break_wall(c)
	lay_lab_floor()


## The two cell walls only go with the powder, see burn() in lab.gd.
var hold_powder := false


func cracks_near(p: Vector2, reach: float) -> Array:
	var out: Array = super.cracks_near(p, reach)
	return out.filter(func(c): return c != cell_wall) if hold_powder else out


func cut_knot(k: Knot) -> void:
	super.cut_knot(k)
	lay_lab_floor()


func clear_barrier(b: Barrier) -> void:
	super.clear_barrier(b)
	if in_lab(screen_at(middle(b.cells[0]))):
		lay_lab_floor()


func arrival(way: String, from: Vector2) -> Array:
	if DROPS_L.has(way):
		return [lab_spot(DROPS_L[way][0], DROPS_L[way][1]), DROPS_L[way][2]]
	if links.has(way):
		var pair: Array = links[way]
		var to: Vector2 = pair[0] if pair[0].distance_to(from) > pair[1].distance_to(from) else pair[1]
		var key := [way, screen_at(to).id]
		if ARRIVALS_L.has(key):
			return [lab_spot(key[1], ARRIVALS_L[key][0]), ARRIVALS_L[key][1]]
	return super.arrival(way, from)


func is_safe(p: Vector2) -> bool:
	if not super.is_safe(p):
		return false
	if not in_lab(screen_at(p)):
		return true
	return not (LIVE + STAR_L + HOLE_L + STEPS_L + STORM).contains(look_at_cell(cell_of(p)))


func on_secret(p: Vector2) -> bool:
	return super.on_secret(p) or in_lab(screen_at(p)) and look_at_cell(cell_of(p)) == HIDDEN_D


## The steps out of the water lead onto the ledge, so whoever stands there counts as up.
func tall(p: Vector2) -> bool:
	return super.tall(p) or look_at_cell(cell_of(p)) == STEPS_L


func rise_at(p: Vector2) -> float:
	return LIFT_PX / 2.0 if look_at_cell(cell_of(p)) == STEPS_L else super.rise_at(p)


func pole_free(r: Array, id: String) -> bool:
	return true if id.begins_with(LAB) else super.pole_free(r, id)


func platform_at(cell: Vector2i) -> int:
	return -1 if in_lab(screen_at(middle(cell))) else super.platform_at(cell)


## The two rivers of the Frozen Flood, and the whirlpool's pull.
func flow_at(p: Vector2) -> Vector2:
	var s := screen_at(p)
	if not in_lab(s):
		return super.flow_at(p)
	var push := Vector2.ZERO
	match look_at_cell(cell_of(p)):
		EAST, ARCH: push.x = F.n("lab_current")
		WEST: push.x = -F.n("lab_current")
	for w in whirls.get(s.id, []):
		push += p.direction_to(w[0]) * F.n("lab_whirl") * whirl_near(w, p)
	return push


func under_arch(p: Vector2) -> bool:
	return look_at_cell(cell_of(p)) == ARCH


## Nothing but a wall in between. For arrows at the braziers.
func clear_shot(from: Vector2, to: Vector2) -> bool:
	var steps := int(from.distance_to(to) / 6.0)
	var last := cell_of(to)
	for i in range(1, steps):
		var cell := cell_of(from.lerp(to, i / float(steps)))
		if cell != last and tile_at(cell) == "#":
			return false
	return true


func step(dt: float) -> void:
	super.step(dt)
	if not in_lab(shown):
		return
	if has_storm.has(shown.id):
		storm_t = fmod(storm_t + dt, F.n("storm_calm") + F.n("storm_hum") + ZAP_TIME)
	if not frozen.is_empty():
		_thaw(dt)
	star_up = maxf(0.0, star_up - dt)
	for b in risers:
		if b.room != shown.id:
			continue
		var want := _should_be_up(b)
		if want != b.up:
			b.up = want
			_lay_block(b)
		b.lift = move_toward(b.lift, float(b.up), dt * RISES)
	if shown.id == BLIND_WALK:
		shine.queue_redraw()


# --- Pictures ---

func _colors(cell: Vector2i) -> Dictionary:
	return VOID if in_lab(shown) else super._colors(cell)


func show_screen(s: Screen) -> void:
	super.show_screen(s)
	if in_lab(s):
		shine.visible = s.id == BLIND_WALK
		modulate = Color.WHITE * F.n("lab_bright")
		modulate.a = 1.0


## Open sky or drop under this cell.
func _empty_l(cell: Vector2i) -> bool:
	var c := look_at_cell(cell)
	if c == GAP_D or c == HIDDEN_D:
		return true
	if c == BRAZIER_L:
		return look_at_cell(cell + Vector2i.LEFT) == GAP_D
	if c == HOLE_L:
		return hole_free(shown.id)
	return shown.id == BLACK_THRONE and north_gone and cell.y - shown.cells.position.y in range(1, BREAKS_AWAY + 1)


func _wet_l(cell: Vector2i) -> bool:
	return (EAST + WEST + ARCH).contains(look_at_cell(cell))


func _draw() -> void:
	super._draw()
	if not in_lab(shown):
		return
	_fill_outside(VOID["rock"])
	var box := screen_box(shown)
	draw_rect(Rect2(box.end.x, box.position.y - 200, 200, box.size.y + 400), VOID["rock"])
	draw_rect(Rect2(box.position.x - 200, box.end.y, box.size.x + 400, 200), VOID["rock"])
	for cell in _cells_in(shown):
		var c := look_at_cell(cell)
		if c == "#":
			continue
		var b := _box(cell.x, cell.y)
		var odd := (cell.x + cell.y) % 2 == 0
		if _empty_l(cell):
			_draw_drop_l(cell, b, odd)
		elif _wet_l(cell):
			draw_rect(b, Color("27507a") if odd else Color("254b73"))
			if not _wet_l(cell + Vector2i.UP):
				draw_rect(Rect2(b.position, Vector2(tile, 7)), VOID["face"])
				draw_rect(Rect2(b.position + Vector2(0, 7), Vector2(tile, 1.5)), Color("5f8fb8"))
		else:
			_tile_l(cell, b, odd)
	for cell in high_cells:
		if shown.cells.has_point(cell):
			_ledge_l(cell)
	match shown.id:
		RINGS: _draw_mosaic(lab_spot(RINGS, Vector2(15.5, 12.5)), 58.0)
		TRIAL: _draw_mosaic(trial_home, 86.0)
		BLACK_THRONE, ABOVE: _draw_carpet()


func _draw_drop_l(cell: Vector2i, b: Rect2, odd: bool) -> void:
	draw_rect(b, ABYSS.lightened(0.0 if odd else 0.012))
	var above := cell + Vector2i.UP
	if look_at_cell(above) != "" and not _empty_l(above):
		draw_rect(Rect2(b.position, Vector2(tile, 9)), VOID["face"].lightened(0.06))
		draw_rect(Rect2(b.position + Vector2(0, 9), Vector2(tile, 2)), VOID["face"].darkened(0.4))
	elif (cell.x * 7 + cell.y * 13) % 11 == 0:
		draw_circle(b.get_center(), 1.0, Color(0.85, 0.5, 1, 0.16))


## Pale marble with worn joints. Here and there a rune.
func _tile_l(cell: Vector2i, b: Rect2, odd: bool) -> void:
	var stone: Color = VOID["ground"].darkened(0.1 + 0.05 * _speck(cell, 0))
	draw_rect(b, stone.darkened(0.17))
	draw_rect(b.grow(-0.75), stone.lightened(0.05 if odd else 0.0))
	draw_rect(Rect2(b.position + Vector2(1, 1), Vector2(tile - 2, 1.5)), stone.lightened(0.16))
	var pick := _speck(cell, 3)
	if pick < 0.08:
		draw_polyline(PackedVector2Array([b.position + Vector2(4, 6), b.position + Vector2(10, 11), b.position + Vector2(9, 18)]), stone.darkened(0.28), 1.0)
	elif pick > 0.95:
		var mid := b.get_center()
		draw_polyline(PackedVector2Array([mid + Vector2(0, -6), mid + Vector2(5, 0), mid + Vector2(0, 6), mid + Vector2(-5, 0), mid + Vector2(0, -6)]), Color(GLOW_L, 0.4), 1.0)
	var c := look_at_cell(cell)
	if c == STEPS_L:
		for i in 4:
			draw_rect(Rect2(b.position + Vector2(i * 6, 0), Vector2(5, tile)), stone.lightened(0.06 + 0.07 * i))
			draw_rect(Rect2(b.position + Vector2(i * 6 + 5, 0), Vector2(1, tile)), stone.darkened(0.4))


func _ledge_l(cell: Vector2i) -> void:
	var b := _box(cell.x, cell.y)
	b.position.y -= LIFT_PX
	var pale: Color = VOID["ground"].lightened(0.14 - 0.05 * _speck(cell, 2))
	draw_rect(b, pale.darkened(0.22))
	draw_rect(b.grow(-0.75), pale)
	if not high_cells.has(cell + Vector2i.DOWN):
		var low := Rect2(b.position + Vector2(0, tile), Vector2(tile, LIFT_PX))
		draw_rect(low, VOID["face"].lightened(0.18))
		draw_rect(Rect2(low.position, Vector2(tile, 2)), GOLD_L)
	for side in [[Vector2i.LEFT, 0.0], [Vector2i.RIGHT, tile - 2.0]]:
		if not high_cells.has(cell + side[0]) and look_at_cell(cell + side[0]) != "#":
			draw_rect(Rect2(b.position + Vector2(side[1], 0), Vector2(2, tile)), GOLD_L)


func _draw_mosaic(mid: Vector2, big: float) -> void:
	for i in 3:
		draw_arc(mid, big - i * 9.0, 0, TAU, 64, Color(GOLD_L if i != 1 else GLOW_L, 0.3), 2.0)
	for i in 8:
		var a := i * TAU / 8.0
		var at_spot := mid + Vector2.from_angle(a) * (big - 9.0)
		var crystal: Color = [Color("8fdcff"), Color("ff7a45"), Color("7fc96a"), Color("4f90e8"), Color("fff0a0"), Color("c9a6ff"), Color("c98a4f"), Color("6a5ac0")][i]
		draw_colored_polygon(PackedVector2Array([at_spot + Vector2(0, -7), at_spot + Vector2(5, 0), at_spot + Vector2(0, 7), at_spot + Vector2(-5, 0)]), Color(crystal, 0.75))


## A long carpet from the door to the throne.
func _draw_carpet() -> void:
	for cell in _cells_in(shown):
		var x := cell.x - shown.cells.position.x
		if not x in [11, 12, 13] or look_at_cell(cell) == "#" or _empty_l(cell):
			continue
		var b := _box(cell.x, cell.y)
		draw_rect(b, Color("4a1f5c"))
		if x != 12:
			draw_rect(Rect2(b.position + Vector2(1 if x == 11 else 20, 0), Vector2(3, tile)), GOLD_L.darkened(0.15))
		elif (cell.y - shown.cells.position.y) % 3 == (1 if shown.id == ABOVE else 1):
			var mid := b.get_center()
			draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -7), mid + Vector2(6, 0), mid + Vector2(0, 7), mid + Vector2(-6, 0)]), Color("7c3a94"))


func _draw_moving() -> void:
	super._draw_moving()
	if not in_lab(shown):
		return
	var m := moving
	var storm: Array = storm_now()
	for cell in _cells_in(shown):
		var c := look_at_cell(cell)
		var b := _box(cell.x, cell.y)
		var mid := b.get_center()
		match c:
			EAST, WEST, ARCH:
				var way := -1.0 if c == WEST else 1.0
				for i in 2:
					var x := fposmod(age * F.n("lab_current") * way * 0.9 + i * 13.0 + cell.y * 7.0, tile)
					m.draw_line(b.position + Vector2(x, 7 + i * 10), b.position + Vector2(minf(x + 8.0, tile), 7 + i * 10), Color(0.75, 0.92, 1, 0.4), 1.5)
			STORM:
				var f := 0
				if storm[0] == "hum":
					f = 1 + (int(age * 10.0) + cell.x + cell.y) % 3
				elif storm[0] == "strike":
					f = 4 + int(age * 16.0 + cell.x) % 2
				Pictures.draw(m, "storm-floor", mid, f)
			LIVE: _draw_live(cell, mid)
			HIDDEN_D: _draw_hidden(cell, b, shows.get(cell, 0.0))
			FALSE_WALL: _draw_false_l(cell, b, shows.get(cell, 0.0))
			KNOT_L:
				if knot_of(cell).gone < 1.0:
					_draw_knot(cell, knot_of(cell).gone)
			POWDER_LINE:
				if not cell_wall.open:
					var burnt := powder_t >= 0.0 and absf(cell.y - powder_line[powder_line.size() / 2].y) <= powder_t * 10.0
					for i in 5:
						var at_spot := mid + Vector2(-4 + _speck(cell, i) * 8.0, -10 + i * 5)
						m.draw_circle(at_spot, 3.0, Color("ff9a3c") if burnt else Color("2b2024"))
						m.draw_circle(at_spot + Vector2(1, -1), 1.2, Color("fff0a0") if burnt else Color("6d5560"))
			HOLE_L:
				if not hole_free(shown.id):
					m.draw_arc(mid, 10.0, 0, TAU, 24, Color(GLOW_L, 0.4 + 0.2 * sin(age * 2.0)), 1.5)
					m.draw_line(mid + Vector2(-7, -7), mid + Vector2(7, 7), Color(0, 0, 0, 0.35), 2.0)
				else:
					m.draw_arc(mid, 12.0, 0, TAU, 24, Color(GLOW_L, 0.8), 2.0)
					for i in 3:
						var up := fposmod(age * 0.7 + i / 3.0, 1.0)
						m.draw_colored_polygon(PackedVector2Array([mid + Vector2(-4, -26 + up * 14), mid + Vector2(4, -26 + up * 14), mid + Vector2(0, -20 + up * 14)]), Color(1, 0.9, 1, 1.0 - up))
	for pad in _pads():
		Pictures.draw(m, "safe-pad", pad)
	for w in whirls.get(shown.id, []):
		_draw_whirl(w)
	if shown.id == FLOOD:
		_draw_low_arch()
	for b in risers:
		if b.room == shown.id:
			_draw_block(b)
	if shown.id == BLACK_THRONE and north_crack > 0.0 and not north_gone:
		_draw_north_crack()


func _draw_low_arch() -> void:
	var top := lab_spot(FLOOD, Vector2(12, 1))
	var m := moving
	m.draw_rect(Rect2(top + Vector2(-2, 0), Vector2(tile + 4, tile * 3.0)), Color(0.05, 0.05, 0.12, 0.45))
	for y in 4:
		m.draw_rect(Rect2(top + Vector2(-3, y * 24.0 - 5.0), Vector2(tile + 6, 10)), DARK)
		m.draw_rect(Rect2(top + Vector2(-2, y * 24.0 - 4.0), Vector2(tile + 4, 8)), VOID["rock"].lightened(0.22))
	m.draw_rect(Rect2(top + Vector2(-3, 0), Vector2(5, tile * 3.0)), VOID["rock"].lightened(0.3))
	m.draw_rect(Rect2(top + Vector2(tile - 2, 0), Vector2(5, tile * 3.0)), VOID["rock"].lightened(0.1))


func _draw_north_crack() -> void:
	var box := screen_box(shown)
	var y := box.position.y + (BREAKS_AWAY + 1) * tile
	var pts := PackedVector2Array()
	for i in 53:
		pts.append(Vector2(box.position.x + tile + i * 11.1, y + (_speck(Vector2i(i, 3), 1) - 0.5) * 14.0))
	var shows_to := maxi(2, int(pts.size() * north_crack))
	moving.draw_polyline(pts.slice(0, shows_to), Color(0, 0, 0.05), 5.0)
	moving.draw_polyline(pts.slice(0, shows_to), GLOW_L, 1.5)
	for i in shows_to / 6:
		var at_spot := pts[i * 6]
		moving.draw_polyline(PackedVector2Array([at_spot, at_spot + Vector2(8, -22), at_spot + Vector2(-3, -44) * north_crack, at_spot + Vector2(9, -80) * north_crack]), Color(0, 0, 0.05, 0.9), 2.5)


## In the dark it can't be told from the wall around it.
func _draw_false_l(cell: Vector2i, b: Rect2, k: float) -> void:
	if k < 0.3:
		_wall_l(moving, cell, b)
	else:
		moving.draw_rect(b, VOID["ground"].darkened(0.1))
		Pictures.draw(moving, "false-wall", b.get_center(), clampi(int(k * 4.0), 0, 3))


func _wall_l(m: CanvasItem, cell: Vector2i, b: Rect2) -> void:
	var rock: Color = VOID["rock"].lightened(0.04 * _speck(cell, 0))
	m.draw_rect(b, rock.darkened(0.1))
	m.draw_rect(b.grow(-1.0), rock)
	var below := look_at_cell(cell + Vector2i.DOWN)
	if below != "#" and below != FALSE_WALL:
		m.draw_rect(Rect2(b.position + Vector2(0, 11), Vector2(tile, 13)), VOID["face"])
		m.draw_rect(Rect2(b.position + Vector2(0, 11), Vector2(tile, 2)), GOLD_L.darkened(0.25))
		m.draw_line(b.position + Vector2(12, 14), b.position + Vector2(12, 24), VOID["face"].darkened(0.35), 1.0)
	elif _speck(cell, 1) < 0.25:
		m.draw_line(b.position + Vector2(4, 5), b.position + Vector2(12, 5), rock.lightened(0.14), 2.0)


func _draw_walls() -> void:
	super._draw_walls()
	if not in_lab(shown):
		return
	var m := walls
	for cell in _cells_in(shown):
		var c := look_at_cell(cell)
		var b := _box(cell.x, cell.y)
		match c:
			"#": _wall_l(m, cell, b)
			"%": pass
			CRACKED_L:
				if not crack_of(cell).open:
					_wall_l(m, cell, b)
					for way in [[Vector2(4, 3), Vector2(11, 10), Vector2(8, 16), Vector2(15, 22)], [Vector2(11, 10), Vector2(19, 7)], [Vector2(8, 16), Vector2(3, 20)]]:
						var pts := PackedVector2Array()
						for p in way:
							pts.append(b.position + p)
						m.draw_polyline(pts, Color("0c0a14"), 2.5)
						m.draw_polyline(pts, Color("e0906a"), 0.8)
			RAM_L: _draw_ram_l(m, cell, b)
			GATE_KEYS:
				if not both_keys():
					_bars_l(m, b, Color("8fb0e8"))
			"루", "무":
				if not both_seals():
					_bars_l(m, b, GLOW_L)
		if not (LINKS + ENDS).contains(c):
			continue
		var shut := tile_at(cell) == "#"
		if (c == STAIR or c in ["㋭", "㋮"] and shown.id == RINGS):
			_stairs_l(m, b, shut)
		elif c in ["㋱"] and shown.id == BLIND_WALK and not tomb_wall.open:
			Pictures.draw(m, "dark-door", _foot(b) + Vector2(0, 2), 1, Color.WHITE, 0.0, Vector2.ONE * 0.75)
		elif cell.y == shown.cells.position.y:
			Pictures.draw(m, "dark-boss-door" if c == THRONE_DOOR else "dark-door", _foot(b) + Vector2(0, 2), 0 if shut else 1, Color.WHITE, 0.0, Vector2.ONE * 0.75)
		else:
			_side_door(m, cell, b, shut)
	match shown.id:
		RINGS: _draw_locks(m)
		BLACK_THRONE:
			if not north_gone:
				_draw_throne(m, screen_box(shown).position + Vector2(12.5, 1.75) * tile)
			else:
				_cover_with_abyss(m, screen_box(shown).position.y + (BREAKS_AWAY + 1) * tile)
		ABOVE: _cover_with_abyss(m, screen_box(shown).position.y + tile)


## Everything north of the broken edge, past the walls too.
func _cover_with_abyss(m: CanvasItem, edge: float) -> void:
	var box := screen_box(shown)
	m.draw_rect(Rect2(box.position.x - 220, edge - 520, box.size.x + 440, 520), ABYSS)
	for i in 60:
		var at_spot := Vector2(box.position.x - 100 + (i * 127) % int(box.size.x + 200), edge - 12 - (i * 71) % 200)
		m.draw_circle(at_spot, 0.8 + (i % 3) * 0.4, Color(0.85, 0.55, 1, 0.12 + 0.05 * (i % 4)))
	var pts := PackedVector2Array([Vector2(box.position.x - 220, edge - 2)])
	var low := PackedVector2Array()
	for i in 70:
		var x := box.position.x - 40.0 + i * 10.4
		pts.append(Vector2(x, edge - 1.0 + 7.0 * _speck(Vector2i(i, 9), 2)))
		low.append(pts[-1])
	pts.append(Vector2(box.end.x + 220, edge - 2))
	pts.append(Vector2(box.end.x + 220, edge - 30))
	pts.append(Vector2(box.position.x - 220, edge - 30))
	m.draw_colored_polygon(pts, ABYSS)
	m.draw_polyline(low, GOLD_L.darkened(0.3), 1.5)


func _draw_throne(m: CanvasItem, foot: Vector2) -> void:
	m.draw_colored_polygon(PackedVector2Array([foot + Vector2(-30, 0), foot + Vector2(-22, -14), foot + Vector2(22, -14), foot + Vector2(30, 0)]), Color("1b1428"))
	m.draw_colored_polygon(PackedVector2Array([foot + Vector2(-19, -8), foot + Vector2(-23, -58), foot + Vector2(-9, -48), foot + Vector2(0, -72), foot + Vector2(9, -48), foot + Vector2(23, -58), foot + Vector2(19, -8)]), DARK)
	m.draw_colored_polygon(PackedVector2Array([foot + Vector2(-16, -10), foot + Vector2(-19, -50), foot + Vector2(-8, -43), foot + Vector2(0, -62), foot + Vector2(8, -43), foot + Vector2(19, -50), foot + Vector2(16, -10)]), Color("33264e"))
	m.draw_rect(Rect2(foot + Vector2(-9, -36), Vector2(18, 20)), Color("5a2470"))
	m.draw_rect(Rect2(foot + Vector2(-13, -18), Vector2(26, 9)), Color("241a38"))
	m.draw_rect(Rect2(foot + Vector2(-13, -18), Vector2(26, 2)), GOLD_L)
	for at_spot in [Vector2(0, -52), Vector2(-15, -40), Vector2(15, -40)]:
		m.draw_colored_polygon(PackedVector2Array([foot + at_spot + Vector2(0, -5), foot + at_spot + Vector2(3.5, 0), foot + at_spot + Vector2(0, 5), foot + at_spot + Vector2(-3.5, 0)]), GLOW_L)


## The barred gates show what is still missing: two keys, or the two seals.
func _draw_locks(m: CanvasItem) -> void:
	if not both_keys():
		var at_spot := lab_spot(RINGS, Vector2(15.5, 4.4))
		for i in 2:
			var got: bool = keys_got.has([POWDER_ROOM, FLOOD][i])
			_socket(m, at_spot + Vector2(-9 + i * 18, 0), got, Color("8fb0e8"))
	if not both_seals():
		for y in [16.4, 20.4]:
			for i in 2:
				_socket(m, lab_spot(RINGS, Vector2(15.5, y)) + Vector2(-9 + i * 18, 0), [west_seal(), engine_off][i], GLOW_L)


func _socket(m: CanvasItem, at_spot: Vector2, full: bool, tint: Color) -> void:
	m.draw_circle(at_spot, 7.0, DARK)
	m.draw_circle(at_spot, 5.5, tint if full else Color("2a2340"))
	m.draw_arc(at_spot, 6.2, 0, TAU, 18, GOLD_L, 1.2)


func _bars_l(m: CanvasItem, b: Rect2, tint: Color) -> void:
	m.draw_rect(b, Color(0.03, 0.02, 0.07, 0.55))
	for i in 4:
		var x := 3.0 + i * 6.0
		m.draw_line(b.position + Vector2(x, 0), b.position + Vector2(x, tile), DARK, 4.5)
		m.draw_line(b.position + Vector2(x, 0), b.position + Vector2(x, tile), tint.darkened(0.25), 2.0)
	m.draw_line(b.position + Vector2(0, 12), b.position + Vector2(tile, 12), DARK, 5.0)
	m.draw_line(b.position + Vector2(0, 12), b.position + Vector2(tile, 12), GOLD_L.darkened(0.2), 2.5)


func _draw_ram_l(m: CanvasItem, cell: Vector2i, b: Rect2) -> void:
	if gates[cell]:
		return
	m.draw_rect(b, DARK)
	m.draw_rect(b.grow(-1.5), GOLD_L)
	for i in 3:
		m.draw_line(b.position + Vector2(3, 5 + i * 7), b.position + Vector2(tile - 3, 5 + i * 7), GOLD_L.darkened(0.35), 2.0)
	m.draw_polyline(PackedVector2Array([b.position + Vector2(5, 2), b.position + Vector2(13, 9), b.position + Vector2(8, 14), b.position + Vector2(17, 22)]), DARK, 1.5)


## A way out to the south or to a side: the floor goes on into the dark between two gold posts.
func _side_door(m: CanvasItem, cell: Vector2i, b: Rect2, shut: bool) -> void:
	var out := Vector2.ZERO
	for side in SIDES:
		if not shown.cells.has_point(cell + side):
			out = Vector2(side)
	for i in 6:
		var k := i / 6.0
		var strip := Rect2(b.position + Vector2(0, tile * k), Vector2(tile, tile / 6.0 + 0.5)) if out.y != 0.0 else Rect2(b.position + Vector2(tile * k, 0), Vector2(tile / 6.0 + 0.5, tile))
		var deep := k if out.x + out.y > 0.0 else 1.0 - k
		m.draw_rect(strip, VOID["ground"].lerp(ABYSS, 0.15 + 0.8 * deep))
	for s in [0.0, tile - 3.0]:
		var post := Rect2(b.position + Vector2(s, 0), Vector2(3, tile)) if out.y != 0.0 else Rect2(b.position + Vector2(0, s), Vector2(tile, 3))
		m.draw_rect(post, GOLD_L.darkened(0.2))
	if shut:
		_bars_l(m, b, GLOW_L)


## A stair down through the floor.
func _stairs_l(m: CanvasItem, b: Rect2, shut: bool) -> void:
	var r := b.grow(5.0)
	m.draw_rect(r, GOLD_L.darkened(0.2))
	m.draw_rect(r.grow(-2.0), DARK)
	for i in 5:
		m.draw_rect(Rect2(r.position + Vector2(3, 3 + i * 5.6), Vector2(r.size.x - 6, 4.2)), VOID["ground"].darkened(0.15 + 0.16 * i))
	if shut:
		m.draw_rect(r.grow(-3.0), Color("241a38"))
		m.draw_arc(r.get_center(), 8.0, 0, TAU, 20, GLOW_L, 2.0)
