extends "res://scripts/dark_level.gd"
## Lady Aurora's secret manor and the shore of Mirror Lake where it rises, read from
## data/levels/secret_manor.txt and added to the others. Its file has its own characters:
##
##   .  floor     :  drop     k  a painting's key     G  gate     p  pot     g  gold     ?  sign     %  fountain
##   n  root knot, grows back     i  ice bridge     I  ice wall     b  brazier     !  pole     x  low wall
##   l  lava     c  cracked wall     z  powder line in the wall     w  water     W  whirlpool     R  cracked gold gate
##   -  storm floor     O  safe pad     =  live floor     T  star stone in the floor     t  the same over a drop
##   *  floor that only shows in the mirror     _  the mirror's edge     m } ;  what the mirror shows
##   L  rim lamp     1 to 9 and A to E  doors, A is 10     S  the way in, by the lake the road
##   By the lake: t tree     ~ water     K the stone crown     M the manor's wall     D its door
## Doors, gates, the crown, the lamps and the house are ChatGPT's pictures, the rooms are drawn by script.

const MANOR_FILE := "res://data/levels/secret_manor.txt"
const MANOR := "MANOR"
const LAKE := "MANOR0"
const FOYER := "MANOR1"
const ROOT_P := "MANOR2"
const FROST_P := "MANOR3"
const KILN_P := "MANOR4"
const GALLERY_M := "MANOR5"
const CHAIN_P := "MANOR6"
const TIDE_P := "MANOR7"
const CLOUD_P := "MANOR8"
const SOLAR_M := "MANOR9"
const STORM_P := "MANOR10"
const GOLEM_P := "MANOR11"
const LAMP_P := "MANOR12"
const ROOF := "MANOR13"
const BLANK := "MANOR14"
const HALLS_M := [FOYER, GALLERY_M, SOLAR_M, BLANK]
const PAINTINGS := {FOYER: [ROOT_P, FROST_P, KILN_P], GALLERY_M: [CHAIN_P, TIDE_P, CLOUD_P], SOLAR_M: [STORM_P, GOLEM_P, LAMP_P]}

const GAP_M := "고"
const KEY_M := "노"
const POT_M := "도"
const GOLD_M := "로"
const POLE_M := "모"
const GATE_M := "보"
const KNOT_M := "소"
const BRIDGE_M := "오"
const WALL_I := "조"
const BRAZIER_M := "초"
const LOW_M := "코"
const LAVA_M := "토"
const CRACK_M := "포"
const POWDER_M := "호"
const WATER_M := "구"
const WHIRL_M := "누"
const RAM_M := "두"
const PAD_M := "무"
const STAR_T := "우"
const STAR_O := "수"
const PATH_M := "주"
const GLASS_M := "추"
const SHOWN_M := "쿠"
const SHOWN_F := "투"
const SHOWN_D := "푸"
const RIM_M := "후"
const TREE_M := "드"
const CROWN_M := "느"
const HOUSE_M := "므"
const MANOR_NAMES := {":": GAP_M, "k": KEY_M, "p": POT_M, "g": GOLD_M, "!": POLE_M, "G": GATE_M, "n": KNOT_M, "i": BRIDGE_M, "I": WALL_I, "b": BRAZIER_M,
	"x": LOW_M, "l": LAVA_M, "c": CRACK_M, "z": POWDER_M, "w": WATER_M, "~": WATER_M, "W": WHIRL_M, "R": RAM_M, "-": STORM, "O": PAD_M, "=": LIVE,
	"T": STAR_T, "*": PATH_M, "_": GLASS_M, "m": SHOWN_M, "}": SHOWN_F, ";": SHOWN_D, "L": RIM_M, "K": CROWN_M, "M": HOUSE_M}
const LAKE_WAY := "㋵"
const STAIRS_1 := "㋹"
const STAIRS_2 := "㋽"
const BLANK_WAY := "㋾"
const ROOF_WAY := "㈣"
## The lake's trees and the Golem Painting's stones over a drop are the same character in the file.
const MANOR_DOORS := {
	LAKE: {"D": "㋵", "S": "㈤", "t": TREE_M},
	FOYER: {"S": "㋵", "2": "㋶", "3": "㋷", "4": "㋸", "5": "㋹"},
	ROOT_P: {"1": "㋶"}, FROST_P: {"1": "㋷"}, KILN_P: {"1": "㋸"},
	GALLERY_M: {"1": "㋹", "6": "㋺", "7": "㋻", "8": "㋼", "9": "㋽", "E": "㋾"},
	CHAIN_P: {"5": "㋺"}, TIDE_P: {"5": "㋻"}, CLOUD_P: {"5": "㋼"},
	BLANK: {"5": "㋾"},
	SOLAR_M: {"5": "㋽", "A": "㈠", "B": "㈡", "C": "㈢", "D": "㈣"},
	STORM_P: {"9": "㈠"}, GOLEM_P: {"9": "㈡", "t": STAR_O}, LAMP_P: {"9": "㈢"},
	ROOF: {"9": "㈣"},
}
const WAY_OF := {ROOT_P: "㋶", FROST_P: "㋷", KILN_P: "㋸", CHAIN_P: "㋺", TIDE_P: "㋻", CLOUD_P: "㋼", STORM_P: "㈠", GOLEM_P: "㈡", LAMP_P: "㈢"}
const AGAIN := "again "          # with a room's id: back to where they came in

const HALL_LOOK := {"ground": Color("8f7fc0"), "rock": Color("33264f"), "drop": Color("0d0920"), "face": Color("5a4690"), "leaf": Color("8ff0e2")}
const LOOKS := {
	LAKE: {"ground": Color("7fb069"), "rock": Color("2b5a3a"), "drop": Color("16303a"), "face": Color("6f5138"), "leaf": Color("3f7341")},
	ROOT_P: {"ground": Color("8f9f5c"), "rock": Color("4c3f2a"), "drop": Color("1a2114"), "face": Color("6b5538"), "leaf": Color("5f8a3c")},
	FROST_P: {"ground": Color("cfdbe6"), "rock": Color("4f8fb0"), "drop": Color("0c2a48"), "face": Color("3c6d8a"), "leaf": Color("a9c9d6")},
	KILN_P: {"ground": Color("b27a58"), "rock": Color("5c2a28"), "drop": Color("d8481c"), "face": Color("7a3424"), "leaf": Color("e8863a")},
	CHAIN_P: {"ground": Color("9a8a78"), "rock": Color("453a3c"), "drop": Color("120d12"), "face": Color("5d4d47"), "leaf": Color("b9a184")},
	TIDE_P: {"ground": Color("90b4c4"), "rock": Color("3c5f8c"), "drop": Color("1f58a6"), "face": Color("2d4a6b"), "leaf": Color("7fd0c8")},
	CLOUD_P: {"ground": Color("e6ddc4"), "rock": Color("9b8bb4"), "drop": Color("8fb8e0"), "face": Color("c0a878"), "leaf": Color("e9b93c")},
	STORM_P: {"ground": Color("9698b8"), "rock": Color("4a4a78"), "drop": Color("151a3a"), "face": Color("55557c"), "leaf": Color("a884f0")},
	GOLEM_P: {"ground": Color("b79669"), "rock": Color("7a5a41"), "drop": Color("22140f"), "face": Color("5a3f2e"), "leaf": Color("b98a55")},
	LAMP_P: {"ground": Color("565c8c"), "rock": Color("232849"), "drop": Color("090b1a"), "face": Color("1a1e3c"), "leaf": Color("5a62a0")},
	ROOF: {"ground": Color("7466ac"), "rock": Color("33264f"), "drop": Color("141034"), "face": Color("43346e"), "leaf": Color("8ff0e2")},
}
const GILT := Color("e8c46a")
const TURQUOISE := Color("8ff0e2")
## The eight crystals in the order of the dungeons: earth, ice, fire, water, light, windom, nature, dark.
const CROWN_COLORS := [Color("4fbf5a"), Color("57e6f2"), Color("f0483a"), Color("3f7cf0"), Color("fee861"), Color("a06af0"), Color("d8a868"), Color("3a4aa0")]

const SOCKETS := [[11, 32], [21, 32], [31, 32], [41, 32], [51, 32], [61, 32], [11, 38], [21, 38], [31, 38], [41, 38], [51, 38], [61, 38], [11, 44], [21, 44], [31, 44], [41, 44], [51, 44], [61, 44], [11, 50], [21, 50], [31, 50], [41, 50], [51, 50], [61, 50], [11, 56], [21, 56], [31, 56], [41, 56], [51, 56], [61, 56]]
## The pictures in the frames, in the order of the sheet.
const FRAMED := [ROOT_P, FROST_P, KILN_P, CHAIN_P, TIDE_P, CLOUD_P, STORM_P, GOLEM_P, LAMP_P, BLANK]

var road_m := Vector2.ZERO
var crown_stone := Vector2.ZERO
var manor_door := Vector2.ZERO
var manor_up := false
var rise_k := 0.0                # how far the manor has risen, 0 to 1
var crown_lit := 0               # sockets that shine in the stone crown
var keys_m := {}                 # painting: its key was taken
var key_ready := {}                # painting: its key can be taken now
var key_at := {}
var gold_m := []
var gold_m_taken := {}
var gates_m := {}                # room: its gate's cells
var knot_cells: Array[Vector2i] = []
var knot_left := 0.0             # seconds until the roots are back
var brazier_m := Vector2.ZERO
var bridge_cells: Array[Vector2i] = []
var frost_wall: Array[Vector2i] = []
var melt_left := 0.0             # seconds until the Frost Painting freezes again
var ice_m_gone := false          # the Tide Painting's wall of ice
var tide_wall: Array[Vector2i] = []
var whirls_m := []               # middles
var low_walls: Array[Vector2i] = []
var crack_m := Vector2i.ZERO
var powder: Array[Vector2] = []  # the spark's way, the crack first
var kiln_down := false
var spark_t := -1.0              # seconds since the powder caught, or -1
var golems_down := false
var portrait := Vector2.ZERO
var rim_lamps: Array[Vector2] = []
var rims_lit := 0
var roof_shut := false           # during the fight
var aurora_beaten := false
var aurora_met := false
var pole_m := Vector2.ZERO       # rises on the roof in her blue turn
var pole_up := false
var murk := 0.0                  # how dark it is in here, 0 to 1
var slick := false               # the roof is ice, in Lady Aurora's second color
var ring_on := false             # a ring of water around the middle of the roof, in her fourth


func parse(text: String) -> void:
	super.parse(text + "\n" + _renamed(FileAccess.get_file_as_string(MANOR_FILE), MANOR_DOORS, MANOR_NAMES))


func in_manor(s: Screen) -> bool:
	return s != null and s.id.begins_with(MANOR)


func _read_things() -> void:
	super._read_things()
	for d in [key_at, gold_m, gates_m, knot_cells, bridge_cells, frost_wall, tide_wall, whirls_m, low_walls, powder, rim_lamps]:
		d.clear()
	road_m = ends.get("㈤", Vector2.ZERO)
	for s in screens:
		if not in_manor(s):
			continue
		rings_here[s.id] = []
		live_cells[s.id] = []
		secret[s.id] = []
		gates_m[s.id] = []
		var seen_here := {}
		for cell in _cells_in(s):
			var c := look_at_cell(cell)
			var spot := middle(cell)
			match c:
				"%": springs[s.id] = spot
				KEY_M: key_at[s.id] = spot
				POT_M: pots.append(["δ", spot])
				GOLD_M: gold_m.append(spot)
				POLE_M: rings_here[s.id].append([HIGH_RING, spot])
				GATE_M: gates_m[s.id].append(cell)
				KNOT_M: knot_cells.append(cell)
				BRIDGE_M: bridge_cells.append(cell)
				WALL_I: (frost_wall if s.id == FROST_P else tide_wall).append(cell)
				BRAZIER_M: brazier_m = spot
				LOW_M: low_walls.append(cell)
				CRACK_M: crack_m = cell
				RAM_M: gates[cell] = false
				STORM: has_storm[s.id] = true
				LIVE: live_cells[s.id].append(cell)
				CROWN_M: crown_stone = spot
			if seen_here.has(cell):
				continue
			if c == WHIRL_M:
				whirls_m.append(_center(_group(cell, c, seen_here)))
			elif c in [STAR_T, STAR_O]:
				var b := Block.new()
				b.kind = "star"
				b.over = c == STAR_O
				b.room = s.id
				b.cells = _group(cell, c, seen_here)
				b.box = _bounds(b.cells)
				risers.append(b)
	manor_door = door_at(LAKE_WAY, LAKE)
	portrait = (Vector2(room(BLANK).cells.position) + Vector2(5.5, 0.6)) * tile
	var kiln := room(KILN_P).cells.position
	powder.append(middle(crack_m))
	for at in range(2, 9):
		powder.append(middle(kiln + Vector2i(at, 7)))
	powder.append(middle(kiln + Vector2i(8, 6)))
	for at in range(8, 1, -1):
		powder.append(middle(kiln + Vector2i(at, 5)))
	# The rim lamps go round from the north, in the order of the crystals.
	var roof := room(ROOF).cells.position
	for at in [[10, 0], [16, 1], [20, 4], [19, 8], [14, 10], [7, 10], [2, 8], [1, 4]]:
		rim_lamps.append(middle(roof + Vector2i(at[0], at[1])))
	pole_m = (Vector2(roof) + Vector2(12.5, 5.0)) * tile
	rings_here[ROOF].append([HIGH_RING, pole_m])


func start_over() -> void:
	super.start_over()
	for what in ["slick", "ring_on", "manor_up", "ice_m_gone", "golems_down", "roof_shut", "aurora_beaten", "aurora_met", "pole_up"]:
		set(what, false)
	keys_m.clear()
	gold_m_taken.clear()
	rise_k = 0.0
	crown_lit = 0
	rims_lit = 0
	for id in WAY_OF:
		set_room(id)
	lay_manor()


## This painting as it was before anyone came in.
func set_room(id: String) -> void:
	key_ready.erase(id)
	match id:
		ROOT_P: knot_left = 0.0
		FROST_P: melt_left = 0.0
		KILN_P:
			kiln_down = false
			spark_t = -1.0
		CHAIN_P: key_ready[id] = true
		TIDE_P: ice_m_gone = false
		CLOUD_P:
			for cell in gates:
				if look_at_cell(cell) == RAM_M:
					gates[cell] = false
		STORM_P:
			storm_t = 0.0
			thaw_all()
		GOLEM_P:
			golems_down = false
			star_up = 0.0
			for b in risers:
				if b.room == GOLEM_P:
					b.up = false
					b.lift = 0.0
	if id == KILN_P:
		key_ready[id] = true


## Everything before this room is done.
func skip_to_manor(n: int) -> void:
	manor_up = n >= 1
	rise_k = float(manor_up)
	crown_lit = 30 if manor_up else 0
	for floor_i in [[5, FOYER], [9, GALLERY_M], [13, SOLAR_M]]:
		if n >= floor_i[0] and n != 14 or floor_i[0] == 5 and n == 14:
			for id in PAINTINGS[floor_i[1]]:
				keys_m[id] = true
	lay_manor()


func keys_of(hall: String) -> int:
	return PAINTINGS.get(hall, []).filter(func(id): return keys_m.has(id)).size()


func gate_open_m(id: String) -> bool:
	match id:
		KILN_P: return spark_t >= 0.0
		GOLEM_P: return golems_down
	return keys_of(id) >= 3


func lay_manor(only := "") -> void:
	for s in screens:
		if in_manor(s) and (only == "" or s.id == only):
			for cell in _cells_in(s):
				_put(cell, _manor_floor(cell, s))
	redraw()


func _manor_floor(cell: Vector2i, s: Screen) -> String:
	var c := look_at_cell(cell)
	match c:
		"#", "%", TREE_M, CROWN_M, BRAZIER_M, LOW_M, CRACK_M, POWDER_M, GLASS_M, SHOWN_M, SHOWN_F, SHOWN_D: return "#"
		GAP_M, LAVA_M: return "~"
		WATER_M, WHIRL_M: return "w"
		HOUSE_M: return "#" if manor_up else "."
		KNOT_M: return "." if knot_left > 0.0 else "#"
		BRIDGE_M: return "~" if melt_left > 0.0 else "."
		WALL_I: return "." if (melt_left > 0.0 if s.id == FROST_P else ice_m_gone) else "#"
		GATE_M: return "." if gate_open_m(s.id) else "#"
		RAM_M: return "." if gates.get(cell, false) else "#"
		LIVE: return "." if frozen.has(cell) else "z"
		STAR_T: return RAISED if star_up > 0.0 and shown == s else "."
		STAR_O: return "." if star_up > 0.0 and shown == s else "~"
	if (LINKS + ENDS).contains(c) and way_shut(c, s.id):
		return "#"
	if s.id == ROOF and ring_on and _in_ring(cell):
		return "w"
	return "=" if s.id == ROOF and slick else "."


## Between a small island and the rest of the roof.
func _in_ring(cell: Vector2i) -> bool:
	var far := middle(cell).distance_to((Vector2(room(ROOF).cells.position) + Vector2(11.0, 5.0)) * tile) / tile
	return far > 2.0 and far < 3.8


func way_shut(way: String, id: String) -> bool:
	match way:
		LAKE_WAY: return not manor_up and id == LAKE
		ROOF_WAY: return roof_shut and id == ROOF
	return super.way_shut(way, id)


## Before the manor stands, its door is grass like the rest.
func way_out(p: Vector2) -> String:
	var way := super.way_out(p)
	return "" if way == LAKE_WAY and not manor_up and screen_at(p).id == LAKE else way


func arrival(way: String, from: Vector2) -> Array:
	if way.begins_with(AGAIN):
		var id := way.trim_prefix(AGAIN)
		return into(WAY_OF[id], id)
	return super.arrival(way, from)


## No place to come back to: whatever melts, sinks, sparks or only shows in the mirror.
func is_safe(p: Vector2) -> bool:
	if not super.is_safe(p):
		return false
	return not (BRIDGE_M + WALL_I + STORM + LIVE + STAR_T + STAR_O + PATH_M + KNOT_M + GATE_M).contains(look_at_cell(cell_of(p))) or not in_manor(screen_at(p))


func on_secret(p: Vector2) -> bool:
	return super.on_secret(p) or look_at_cell(cell_of(p)) == PATH_M


func pole_free(r: Array, id: String) -> bool:
	return pole_up if id == ROOF else super.pole_free(r, id)


## The stubs of wall that a beetle can run into.
func is_pillar(p: Vector2) -> bool:
	var s := screen_at(p)
	if not in_manor(s):
		return super.is_pillar(p)
	return tall(p) or look_at_cell(cell_of(p)) == "#" and s.cells.grow(-1).has_point(cell_of(p))


# --- The storm, faster than Windom's ---

func _calm() -> float:
	return F.n("mstorm_calm") if shown != null and shown.id == STORM_P else F.n("storm_calm")


func _hum() -> float:
	return F.n("mstorm_hum") if shown != null and shown.id == STORM_P else F.n("storm_hum")


func storm_now() -> Array:
	if storm_t < _calm():
		return ["calm", storm_t / _calm()]
	if storm_t < _calm() + _hum():
		return ["hum", (storm_t - _calm()) / _hum()]
	return ["strike", (storm_t - _calm() - _hum()) / ZAP_TIME]


func storm_hurts() -> bool:
	var left := storm_t - _calm() - _hum()
	return left >= 0.0 and left < HURTS


# --- One tick ---

func step(dt: float) -> void:
	super.step(dt)
	if not in_manor(shown):
		return
	shine.queue_redraw()
	match shown.id:
		CLOUD_P:
			for cell in gate_gone:
				gate_gone[cell] = minf(1.0, gate_gone[cell] + dt * 3.0)
		STORM_P:
			storm_t = fmod(storm_t + dt, _calm() + _hum() + ZAP_TIME)
			if not frozen.is_empty():
				_thaw(dt)
		GOLEM_P:
			star_up = maxf(0.0, star_up - dt)
			for b in risers:
				if b.room != GOLEM_P:
					continue
				var want := star_up > 0.0
				if want != b.up:
					b.up = want
					_lay_block(b)
				b.lift = move_toward(b.lift, float(b.up), dt * RISES)


## The Frost Painting's ice, seen from below and above: true while someone stands where it would grow.
func anyone_in(cells: Array, who: Array) -> bool:
	return who.any(func(p): return cells.any(func(c): return Rect2(Vector2(c) * tile, Vector2.ONE * tile).grow(8.0).has_point(p)))


## Where the spark is now, and how far along from 0 to 1.
func spark_at() -> Vector2:
	var k := clampf(spark_t / F.n("kiln_race"), 0.0, 1.0) * (powder.size() - 1)
	var i := mini(int(k), powder.size() - 2)
	return powder[i].lerp(powder[i + 1], k - i)


## Hidden behind a low wall: right below it.
func behind_low_wall(p: Vector2) -> bool:
	for cell in low_walls:
		var to := p - middle(cell)
		if absf(to.x) < tile * 0.8 and to.y > 0.0 and to.y < tile * 1.55:
			return true
	return false


# --- Pictures ---

func _palette() -> Dictionary:
	return LOOKS.get(shown.id, HALL_LOOK)


func _colors(cell: Vector2i) -> Dictionary:
	return _palette() if in_manor(shown) else super._colors(cell)


func show_screen(s: Screen) -> void:
	super.show_screen(s)
	murk = 0.0
	if in_manor(s):
		shine.visible = true
		murk = 1.0 if s.id == LAMP_P else 0.0


func _sinks(cell: Vector2i) -> bool:
	return "~w".contains(tile_at(cell)) and shown.cells.has_point(cell) or (STAR_O + PATH_M).contains(look_at_cell(cell))


func _draw() -> void:
	super._draw()
	if not in_manor(shown):
		return
	var pal := _palette()
	var box := screen_box(shown)
	if shown.id == ROOF:
		_draw_night(box.grow(tile * 12.0))
	else:
		draw_rect(box.grow(tile * 12.0), pal["rock"])
	for cell in _cells_in(shown):
		var c := look_at_cell(cell)
		var b := _box(cell.x, cell.y)
		var odd := (cell.x + cell.y) % 2 == 0
		if shown.id == ROOF and c == GAP_M:
			if look_at_cell(cell + Vector2i.UP) != GAP_M and cell.y > shown.cells.position.y:
				draw_rect(Rect2(b.position, Vector2(tile, 15)), pal["face"])
				draw_rect(Rect2(b.position + Vector2(0, 15), Vector2(tile, 2)), pal["face"].darkened(0.4))
			continue
		if _sinks(cell):
			draw_rect(b, pal["drop"].lightened(0.0 if odd else 0.02))
			if not _sinks(cell + Vector2i.UP):
				draw_rect(Rect2(b.position, Vector2(tile, 8)), pal["face"].darkened(0.0 if look_at_cell(cell + Vector2i.UP) != "#" else 0.25))
				draw_rect(Rect2(b.position + Vector2(0, 8), Vector2(tile, 2)), pal["face"].darkened(0.4))
			continue
		if c == "#" and shown.id != LAKE:
			continue
		_tile_m(cell, b, odd, pal["ground"])
	if shown.id in HALLS_M:
		_draw_carpet()


func _tile_m(cell: Vector2i, b: Rect2, odd: bool, stone: Color) -> void:
	if shown.id == LAKE:
		draw_rect(b, stone.lightened(0.04 if odd else 0.0))
		if (cell.x * 7 + cell.y * 5) % 9 == 0:
			draw_line(b.position + Vector2(8, 14), b.position + Vector2(10, 9), stone.darkened(0.18), 1.5)
			draw_line(b.position + Vector2(12, 14), b.position + Vector2(13, 8), stone.darkened(0.18), 1.5)
		return
	draw_rect(b, stone.darkened(0.2))
	draw_rect(b.grow(-0.75), stone.lightened(0.06 if odd else 0.0))
	if shown.id in HALLS_M:
		# Polished: every other tile catches the light.
		draw_line(b.position + Vector2(4, 17), b.position + Vector2(13, 6), Color(1, 1, 1, 0.10 if odd else 0.04), 2.0)
	elif (cell.x * 7 + cell.y * 5) % 13 == 0:
		draw_polyline(PackedVector2Array([b.position + Vector2(4, 6), b.position + Vector2(10, 11), b.position + Vector2(9, 18)]), stone.darkened(0.25), 1.0)


func _draw_night(sky: Rect2) -> void:
	for i in 24:
		draw_rect(Rect2(sky.position + Vector2(0, sky.size.y * i / 24.0), Vector2(sky.size.x, sky.size.y / 24.0 + 1.0)), Color("0a0a26").lerp(Color("2c2358"), i / 23.0))
	for i in 90:
		var at_spot := sky.position + Vector2(fposmod(i * 137.5, sky.size.x), fposmod(i * 71.3, sky.size.y))
		draw_circle(at_spot, 0.7 + (i % 3) * 0.4, Color(1, 1, 1, 0.25 + 0.12 * (i % 4)))


func _draw_carpet() -> void:
	var box := screen_box(shown).grow(-tile * 2.0)
	if shown.id == BLANK:
		return
	draw_rect(Rect2(box.position.x, box.get_center().y - tile * 1.2, box.size.x, tile * 2.4), Color("5b2f7a", 0.55))
	for up in [-1.2, 1.2]:
		var y: float = box.get_center().y + up * tile
		draw_line(Vector2(box.position.x, y), Vector2(box.end.x, y), Color(GILT, 0.6), 2.0)


func _draw_moving() -> void:
	super._draw_moving()
	if not in_manor(shown):
		return
	var m := moving
	for cell in _cells_in(shown):
		var c := look_at_cell(cell)
		var b := _box(cell.x, cell.y)
		var mid := b.get_center()
		match c:
			WATER_M, WHIRL_M:
				var s := sin(age * 1.2 + cell.x * 1.7 + cell.y * 2.3)
				m.draw_line(mid + Vector2(-5 + s * 2, s * 3), mid + Vector2(4 + s * 2, s * 3), Color(0.8, 0.95, 1, 0.22), 1.5)
			LAVA_M:
				m.draw_circle(mid + Vector2(sin(age + cell.x) * 5, cos(age * 1.3 + cell.y) * 5), 4.0, Color(1, 0.75, 0.3, 0.45))
			BRIDGE_M:
				if melt_left <= 0.0:
					m.draw_rect(b.grow(-0.5), Color("bfe9f7"))
					m.draw_line(b.position + Vector2(5, 17), b.position + Vector2(14, 6), Color(1, 1, 1, 0.7), 2.0)
				elif melt_left < 2.0:
					m.draw_rect(b.grow(-3.0), Color(0.75, 0.93, 1, 0.25 + 0.25 * absf(sin(age * 9.0))))
			STORM:
				_draw_storm(m, cell, b)
			PAD_M:
				m.draw_rect(b.grow(-1.0), Color("4a5a7a"))
				m.draw_rect(b.grow(-4.0), Color("7fd0c8", 0.5))
			LIVE:
				if frozen.has(cell):
					m.draw_rect(b, Color(0.8, 0.95, 1, 0.75 if frozen[cell] > 0.8 or int(age * 10.0) % 2 == 0 else 0.35))
				else:
					m.draw_rect(b, Color("2b2358"))
					for i in 2:
						var a := fposmod(sin(cell.x * 12.9 + cell.y * 78.2 + int(age * 12.0) + i) * 4375.0, 1.0)
						m.draw_line(b.position + Vector2(a * tile, 2), b.position + Vector2(tile - a * tile, tile - 2), Color(0.8, 0.65, 1, 0.65), 1.5)
			STAR_T, STAR_O: pass
			PATH_M: pass
	match shown.id:
		LAKE: _draw_lake(m)
		TIDE_P:
			for w in whirls_m:
				for i in 4:
					m.draw_arc(w, 10.0 + i * 8.0, age * 3.0 - i * 0.6, age * 3.0 - i * 0.6 + 4.4, 26, Color(1, 1, 1, 0.55 - i * 0.11), 2.0)
				m.draw_circle(w, 7.0, Color("0c2a5c"))
		GOLEM_P: _draw_stars(m)
		GALLERY_M: _draw_floor_mirror(m)
		LAMP_P: _draw_mirror(m)
		CHAIN_P:
			for cell in low_walls:
				var b := _box(cell.x, cell.y + 1)
				m.draw_rect(Rect2(b.position + Vector2(-4, 0), Vector2(tile + 8, tile + 2)), Color(0.05, 0.03, 0.12, 0.35))
	if shown.id == ROOF:
		if slick or ring_on:
			for cell in _cells_in(shown):
				var b := _box(cell.x, cell.y)
				if tile_at(cell) == "=":
					m.draw_rect(b, Color(0.72, 0.93, 1, 0.5))
					if (cell.x + cell.y) % 3 == 0:
						m.draw_line(b.position + Vector2(5, 17), b.position + Vector2(14, 6), Color(1, 1, 1, 0.6), 2.0)
				elif tile_at(cell) == "w":
					m.draw_rect(b, Color("2f64c4"))
					var s := sin(age * 2.2 + cell.x * 1.7 + cell.y * 2.3)
					m.draw_line(b.get_center() + Vector2(-6 + s * 2, s * 3), b.get_center() + Vector2(5 + s * 2, s * 3), Color(0.8, 0.95, 1, 0.45), 1.5)
		_draw_roof(m)


func _draw_storm(m: Node2D, cell: Vector2i, b: Rect2) -> void:
	var now := storm_now()
	var look_of := Color("7a6aa8", 0.35)
	if now[0] == "hum":
		look_of = Color(0.85, 0.65, 1, 0.2 + 0.4 * now[1])
	elif now[0] == "strike":
		look_of = Color(1, 1, 1, 0.85 * (1.0 - now[1]))
	m.draw_rect(b.grow(-1.0), look_of)
	if (cell.x + cell.y) % 2 == 0:
		m.draw_line(b.position + Vector2(14, 4), b.position + Vector2(9, 12), Color(1, 0.9, 1, 0.3), 1.5)
		m.draw_line(b.position + Vector2(9, 12), b.position + Vector2(14, 12), Color(1, 0.9, 1, 0.3), 1.5)
		m.draw_line(b.position + Vector2(14, 12), b.position + Vector2(9, 20), Color(1, 0.9, 1, 0.3), 1.5)


func _draw_stars(m: Node2D) -> void:
	for b in risers:
		if b.room != GOLEM_P:
			continue
		var box := Rect2(Vector2(b.box.position) * tile, Vector2(b.box.size) * tile).grow(-1.0)
		var up := Vector2(0, -LIFT_PX * b.lift)
		var shake := Vector2(sin(age * 60.0), 0) if b.up and star_up < F.n("stone_warn") * 2.0 else Vector2.ZERO
		if b.over:
			m.draw_rect(box, Color(TINTS["star"], 0.12 + 0.88 * b.lift))
			m.draw_rect(box, Color(STAR_GLOW, 0.3), false, 1.5)
			for x in range(b.box.position.x, b.box.end.x):
				_star_m(m, middle(Vector2i(x, b.box.position.y)) + shake, 7.0, Color(STAR_GLOW, 0.35 + 0.65 * b.lift))
			continue
		if b.lift > 0.02:
			m.draw_rect(Rect2(box.position + Vector2(0, box.size.y) + up, Vector2(box.size.x, -up.y)), Color("5a3f2e"))
		m.draw_rect(Rect2(box.position + up + shake, box.size), Color("c9a675") if b.lift > 0.02 else Color("a5845a"))
		m.draw_rect(Rect2(box.position + up + shake, box.size), INK, false, 1.5)
		_star_m(m, box.get_center() + up + shake, 14.0, STAR_GLOW if b.up else TINTS["star"])


func _star_m(m: Node2D, at_spot: Vector2, big: float, tint: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(at_spot + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * (big if i % 2 == 0 else big * 0.45))
	m.draw_colored_polygon(pts, tint)


## The floor of the Gallery shows what hangs on the wall, and one frame more than hangs there.
func _draw_floor_mirror(m: Node2D) -> void:
	for way in ["㋺", "㋻", "㋼", BLANK_WAY]:
		var at_spot := door_at(way, GALLERY_M) + Vector2(0, 18.0 + sin(age * 1.4 + at_x(way)) * 0.8)
		Pictures.draw(m, "manor-picture-doors", at_spot, FRAMED.find(_painting(way)), Color(0.8, 0.85, 1.2, 0.42), 0.0, Vector2(1, -0.9))


func at_x(way: String) -> float:
	return door_at(way, GALLERY_M).x * 0.05


func _painting(way: String) -> String:
	for id in WAY_OF:
		if WAY_OF[id] == way:
			return id
	return BLANK


## The tall mirror. What light the lantern throws on the hidden floor only comes back from there.
func _draw_mirror(m: Node2D) -> void:
	var box := screen_box(shown)
	var top := box.position.y + tile
	m.draw_rect(Rect2(box.position.x + tile, top, box.size.x - tile * 2.0, tile * 3.0), Color("1c2650"))
	for cell in _cells_in(shown):
		var b := _box(cell.x, cell.y)
		var c := look_at_cell(cell)
		if c == SHOWN_F:
			m.draw_rect(b.grow(-0.75), LOOKS[LAMP_P]["ground"].darkened(0.25))
		elif c == SHOWN_M:
			var real := middle(Vector2i(cell.x, 2 * shown.cells.position.y + 8 - cell.y))
			var k: float = shows.get(cell, 0.0)
			k = move_toward(k, 1.0 if lights.size() > 0 and real.distance_to(lights[0][0]) <= lights[0][1] + 6.0 else 0.0, 0.12)
			shows[cell] = k
			if k > 0.0:
				m.draw_rect(b.grow(-0.75), Color(MOTHLIGHT.lightened(0.15), 0.9 * k))
				m.draw_rect(b.grow(-0.75), Color(1, 1, 1, 0.6 * k), false, 1.0)
	for i in 9:
		var x := box.position.x + tile * (2.0 + i * 3.3)
		m.draw_line(Vector2(x, top + tile * 2.8), Vector2(x + 22, top + 4), Color(1, 1, 1, 0.05), 6.0)
	m.draw_rect(Rect2(box.position.x + tile, top, box.size.x - tile * 2.0, tile * 3.0), GILT.darkened(0.15), false, 3.0)
	for x in [box.position.x + tile * 1.0, box.end.x - tile * 1.0]:
		for i in 3:
			Pictures.draw(m, "manor-mirror-wall", Vector2(x, top + tile * (i + 0.5)))
	m.draw_rect(Rect2(box.position.x + tile, top + tile * 3.0, box.size.x - tile * 2.0, tile), Color("3a3060"))
	m.draw_line(Vector2(box.position.x + tile, top + tile * 4.0 - 2.0), Vector2(box.end.x - tile, top + tile * 4.0 - 2.0), GILT.darkened(0.3), 2.0)


## Where the mirror shows someone who stands here.
func mirrored(p: Vector2) -> Vector2:
	var glass := (shown.cells.position.y + 4.5) * tile
	return Vector2(p.x, 2.0 * glass - p.y)


func _draw_roof(m: Node2D) -> void:
	for i in rim_lamps.size():
		var at_spot := rim_lamps[i]
		var on := i < rims_lit
		m.draw_circle(at_spot + Vector2(0, 8), 9.0, Color(0, 0, 0, 0.3))
		Pictures.draw(m, "manor-roof-lamp", at_spot + Vector2(0, 10), int(on), Color.WHITE, 0.0, Vector2.ONE * 1.3)
		if on:
			m.draw_circle(at_spot + Vector2(0, -3), 5.0, Color(CROWN_COLORS[i].lightened(0.2), 0.85))
			m.draw_circle(at_spot + Vector2(0, -3), 14.0 + sin(age * 4.0 + i) * 1.5, Color(CROWN_COLORS[i], 0.3))


## The house that only its reflection shows, until it stands on the shore.
func _draw_lake(m: Node2D) -> void:
	var foot := manor_door + Vector2(0, tile / 2.0)
	var shore := (shown.cells.position.y + 8) * tile
	_house(m, Vector2(foot.x, shore + 9.0), -1.0, 0.6 - 0.1 * rise_k)


## `way` 1 stands, -1 hangs upside down in the water, a bit off with every wave.
func _house(m: Node2D, foot: Vector2, way: float, clear: float) -> void:
	var it: Array = Pictures.ALL["manor-manor-front"]
	var cell: Vector2 = it[1]
	var water := (shown.cells.position.x + 8) * tile
	m.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if way > 0.0:
		m.draw_texture_rect_region(it[0], Rect2(foot - it[2] * Pictures.SCALE, cell * Pictures.SCALE), Rect2(Vector2.ZERO, cell), Color(1, 1, 1, clear))
		return
	for k in range(0, 144, 4):
		var from: float = it[2].y - (k + 4) * 1.5   # up the front, so down in the water
		if from < 0.0:
			break
		var left := foot.x - cell.x * Pictures.SCALE / 2.0 + sin(age * 1.6 + k * 0.13) * 2.2
		var off := maxf(0.0, water - left)
		m.draw_set_transform(Vector2(left + off, foot.y + k), 0.0, Vector2(1, -1))
		m.draw_texture_rect_region(it[0], Rect2(0, -4, cell.x * Pictures.SCALE - off, 4), Rect2(off * 1.5, from, cell.x - off * 1.5, 6), Color(0.62, 0.82, 1.0, clear))
	m.draw_set_transform(Vector2.ZERO)


func _draw_walls() -> void:
	super._draw_walls()
	if not in_manor(shown):
		return
	var m := walls
	var pal := _palette()
	var rock: Color = pal["rock"]
	var late := []
	for cell in _cells_in(shown):
		var c := look_at_cell(cell)
		var b := _box(cell.x, cell.y)
		if shown.id == LAKE:
			if c == TREE_M:
				_tree(m, b, cell)
			elif c == "#":
				m.draw_rect(b, Color("5c5148"))
			continue
		match c:
			"#": _wall_m(m, cell, b, rock)
			LOW_M:
				m.draw_rect(Rect2(b.position + Vector2(-3, 2), Vector2(tile + 6, 22)), DARK)
				m.draw_rect(Rect2(b.position + Vector2(-2, 3), Vector2(tile + 4, 9)), pal["ground"].lightened(0.1))
				m.draw_rect(Rect2(b.position + Vector2(-2, 12), Vector2(tile + 4, 11)), pal["face"])
			POWDER_M:
				m.draw_rect(b, rock)
				m.draw_circle(b.get_center(), 3.5, Color("1a1014"))
				m.draw_circle(b.get_center() + Vector2(8 if cell.y % 2 else -8, 1), 2.6, Color("1a1014"))
			CRACK_M:
				m.draw_rect(b, rock.lightened(0.12) if not kiln_down else Color("1a1014"))
				if not kiln_down:
					m.draw_polyline(PackedVector2Array([b.position + Vector2(5, 2), b.position + Vector2(12, 9), b.position + Vector2(8, 15), b.position + Vector2(16, 23)]), DARK, 2.5)
					m.draw_line(b.position + Vector2(12, 9), b.position + Vector2(20, 6), DARK, 2.0)
			KNOT_M:
				late.append([cell, b])
			WALL_I:
				if tile_at(cell) == "#":
					m.draw_rect(b, Color("a9e2f5"))
					m.draw_rect(Rect2(b.position + Vector2(0, 13), Vector2(tile, 11)), Color("6fb6d6"))
					m.draw_line(b.position + Vector2(5, 10), b.position + Vector2(13, 3), Color.WHITE, 2.0)
				else:
					m.draw_circle(b.get_center() + Vector2(0, 6), 7.0, Color(0.6, 0.85, 1, 0.35))
			GATE_M:
				if shown.id in PAINTINGS:
					late.append([cell, b])
				elif tile_at(cell) == "#":
					m.draw_rect(b, Color(rock.darkened(0.3), 0.6))
					for i in 4:
						m.draw_line(b.position + Vector2(3 + i * 6, 0), b.position + Vector2(3 + i * 6, tile), DARK, 4.0)
						m.draw_line(b.position + Vector2(3 + i * 6, 0), b.position + Vector2(3 + i * 6, tile), GILT, 2.0)
			RAM_M:
				if not gates[cell]:
					m.draw_rect(b, GILT.darkened(0.35))
					m.draw_rect(b.grow(-3.0), GILT)
					m.draw_polyline(PackedVector2Array([b.position + Vector2(6, 3), b.position + Vector2(13, 11), b.position + Vector2(8, 21)]), DARK, 2.0)
	for info in late:   # over the walls beside them
		if shown.id in PAINTINGS:
			_stair_gate(m, info[0], info[1])
		elif info[0] == knot_cells[0]:
			_knot_m(m, info[1].get_center() + Vector2(0, tile * 0.5))
	if shown.id == LAKE:
		if rise_k > 0.0:
			_rising(m)
		_draw_crown_stone(m)
		return
	for way in LINKS:
		var at_spot := door_at(way, shown.id) if links.has(way) else Vector2.INF
		if at_spot != Vector2.INF:
			_door_m(m, way, at_spot)


func _wall_m(m: Node2D, cell: Vector2i, b: Rect2, rock: Color) -> void:
	m.draw_rect(b, rock)
	if not "#".contains(look_at_cell(cell + Vector2i.DOWN)) and shown.cells.has_point(cell + Vector2i.DOWN):
		m.draw_rect(Rect2(b.position + Vector2(0, 9), Vector2(tile, 15)), rock.lightened(0.12))
		m.draw_rect(Rect2(b.position + Vector2(0, 9), Vector2(tile, 2)), GILT if shown.id in HALLS_M else rock.lightened(0.35))
		if shown.id in HALLS_M and cell.x % 2 == 0:
			m.draw_line(b.position + Vector2(12, 13), b.position + Vector2(12, 22), rock.lightened(0.2), 2.0)
	elif (cell.x * 5 + cell.y * 3) % 7 == 0:
		m.draw_line(b.position + Vector2(4, 5), b.position + Vector2(12, 5), rock.lightened(0.12), 2.0)


func _knot_m(m: Node2D, at_spot: Vector2) -> void:
	var frame := 0
	if knot_left > 5.85:
		frame = 1
	elif knot_left > 5.7:
		frame = 2
	elif knot_left > 0.0:
		frame = 1 if knot_left < 0.35 else 2 if knot_left < 0.8 else 3
	Pictures.draw(m, "aur-green-root-knot", at_spot, frame, Color.WHITE, 0.0, Vector2(0.62, 0.78))


## Three locks, and a lock less for each key. In a side wall it is seen from the side, so narrower.
func _stair_gate(m: Node2D, cell: Vector2i, b: Rect2) -> void:
	var n := keys_of(shown.id)
	var side := cell.x - shown.cells.position.x
	var narrow := side < 3 or side > shown.cells.size.x - 4
	var at_spot := b.get_center() + Vector2(0, 36)
	if narrow:
		at_spot.x += -12.0 if side < 3 else 12.0
	else:
		at_spot.y = b.end.y + 2.0
	Pictures.draw(m, "manor-stair-gate", at_spot, 3 if n >= 3 else mini(n, 1), Color.WHITE, 0.0, Vector2(0.72, 1) if narrow else Vector2.ONE)


func _tree(m: Node2D, b: Rect2, cell: Vector2i) -> void:
	var mid := b.get_center() + Vector2((cell.x * 7 + cell.y * 3) % 5 - 2, (cell.x * 3 + cell.y * 5) % 5 - 2)
	m.draw_circle(mid + Vector2(0, 3), 16.0, Color("1c4029"))
	m.draw_circle(mid + Vector2(0, -1), 13.5, Color("2e6b42"))
	m.draw_circle(mid + Vector2(-4, -5), 6.0, Color("3f8a55"))


## Comes up behind the shore, so only what is over the ground shows.
func _rising(m: Node2D) -> void:
	var foot := manor_door + Vector2(0, tile / 2.0)
	_house(m, foot + Vector2(0, (1.0 - rise_k) * 40.0), 1.0, rise_k)
	if rise_k >= 1.0:
		m.draw_rect(Rect2(foot + Vector2(-13, -34), Vector2(26, 34)), Color(TURQUOISE, 0.10 + 0.06 * sin(age * 2.0)))   # it is open


## Thirty sockets, one for each piece of the crown.
func _draw_crown_stone(m: Node2D) -> void:
	var at_spot := crown_stone + Vector2(0, 8)
	Pictures.draw(m, "manor-stone-crown", at_spot)
	var pivot: Vector2 = Pictures.ALL["manor-stone-crown"][2]
	for i in 30:
		if i < crown_lit:
			var spot := at_spot + (Vector2(SOCKETS[i][0], SOCKETS[i][1]) + Vector2(0.5, 0.5) - pivot) * Pictures.SCALE
			m.draw_circle(spot, 1.9, CROWN_COLORS[i % 8] if crown_lit >= 30 else GILT)
			m.draw_circle(spot, 0.8, Color.WHITE)
	if crown_lit >= 30:
		m.draw_arc(at_spot + Vector2(0, -20), 24.0, 0, TAU, 32, Color(TURQUOISE, 0.5), 2.0)


func _door_m(m: Node2D, way: String, at_spot: Vector2) -> void:
	var box := screen_box(shown)
	var here := shown.id
	if way == BLANK_WAY and here == GALLERY_M:
		var cell := cell_of(at_spot)
		m.draw_rect(_box(cell.x, cell.y - 1), _palette()["rock"])   # no lintel over it either
		_wall_m(m, cell, _box(cell.x, cell.y), _palette()["rock"])
		return
	if here in WAY_OF or here == BLANK:
		# The way out of a painting is its own frame.
		var b := Rect2(at_spot - Vector2(17, 14), Vector2(34, 28))
		m.draw_rect(b, Color("8f8bb0"))
		m.draw_rect(b.grow(-3.0), DARK)
		m.draw_rect(b.grow(-4.0), HALL_LOOK["ground"].lightened(0.25))
		return
	if here == ROOF:
		m.draw_rect(Rect2(at_spot - Vector2(12, 12), Vector2(24, 24)), HALL_LOOK["ground"].darkened(0.2))
		for i in 4:
			m.draw_line(at_spot + Vector2(-11, -8 + i * 6), at_spot + Vector2(11, -8 + i * 6), HALL_LOOK["ground"].lightened(0.2), 2.0)
		if way_shut(way, here):
			for i in 4:
				m.draw_line(at_spot + Vector2(-9 + i * 6, -12), at_spot + Vector2(-9 + i * 6, 12), Color("e8506a"), 2.0)
		return
	var to_painting := ""
	for id in WAY_OF:
		if WAY_OF[id] == way:
			to_painting = id
	if to_painting != "":
		Pictures.draw(m, "manor-picture-doors", at_spot + Vector2(0, 14), FRAMED.find(to_painting))
		if keys_m.has(to_painting):
			m.draw_circle(at_spot + Vector2(17, -26), 7.0, DARK)
			Pictures.draw(m, "manor-silver-crystal-key", at_spot + Vector2(17, -26))
		return
	if way == {FOYER: STAIRS_1, GALLERY_M: STAIRS_2, SOLAR_M: ROOF_WAY}.get(here, ""):
		return   # behind the gate
	# Stairs, and the door to the lake.
	var b := Rect2(at_spot - Vector2(12, 12), Vector2(24, 24))
	m.draw_rect(b, HALL_LOOK["ground"].darkened(0.35))
	var flat := absf(at_spot.y - box.position.y) < tile or absf(at_spot.y - box.end.y) < tile
	for i in 4:
		if flat:
			m.draw_line(at_spot + Vector2(-11, -9 + i * 6), at_spot + Vector2(11, -9 + i * 6), GILT.darkened(0.1 + i * 0.12), 2.0)
		else:
			m.draw_line(at_spot + Vector2(-9 + i * 6, -11), at_spot + Vector2(-9 + i * 6, 11), GILT.darkened(0.1 + i * 0.12), 2.0)


func _draw_shine() -> void:
	if not in_manor(shown):
		super._draw_shine()
		return
	for one in lights:
		var wide: float = one[1] * 1.06
		shine.draw_texture_rect(shine_art, Rect2(one[0] - Vector2.ONE * wide, Vector2.ONE * wide * 2.0), false, Color(WARM, 0.3 + 0.25 * murk))
