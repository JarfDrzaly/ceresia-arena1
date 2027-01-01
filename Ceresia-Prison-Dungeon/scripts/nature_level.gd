extends "res://scripts/windom_level.gd"
## The Nature Dungeon, read from data/levels/nature_dungeon.txt and added to the others.
## Its file has its own characters:
##
##   .  floor     #  tall rock     =  ledge, one step up     :  sinkhole
##   A B  beat stones in the floor, two sets that take turns     u v  the same two sets over a sinkhole
##   *  star stone in the floor, up while Star Volcano's call lasts     t  the same over a sinkhole
##   O  the ground that breaks     U  the lift back up     o  the hole back to the maze's middle
##   D  the star seal     s  switch     X  Star Volcano     M  the Stone Colossus     V  Kaspien
##   %  fountain of clarity     @  amulet     p  pot     ?  sign
##   2 to 9  doors     S  the way in from outside
##
## Heights: a ledge and a raised stone are one step up. In `rows` that is △ and ▲. They are walls
## for whoever stands on the floor. Nobody can jump up, but anyone can hop down.

const NATURE_FILE := "res://data/levels/nature_dungeon.txt"
const NATURE := "NATURE"
const GATE_N := "NATURE1"
const MAZE := "NATURE2"
const YARD := "NATURE3"
const SHRINE_N := "NATURE4"
const LIFTS := "NATURE5"
const SLEEPERS := "NATURE6"
const THRONE := "NATURE8"
const STEPS_N := "NATURE9"

const LEDGE_N := "チ"
const HOLE_N := "ツ"
const BEAT_A := "テ"
const BEAT_B := "ト"
const OVER_A := "ナ"
const OVER_B := "ニ"
const STAR_FLOOR := "ヌ"
const STAR_OVER := "ネ"
const BREAKS := "ノ"
const LIFT_N := "ハ"
const HOLE_BACK := "ヒ"
const SEAL := "フ"
const SWITCH_N := "ヘ"
const NATURE_NAMES := {"=": LEDGE_N, ":": HOLE_N, "A": BEAT_A, "B": BEAT_B, "u": OVER_A, "v": OVER_B, "*": STAR_FLOOR, "t": STAR_OVER, "O": BREAKS,
	"U": LIFT_N, "o": HOLE_BACK, "D": SEAL, "s": SWITCH_N, "X": "ホ", "M": "マ", "V": "ミ", "@": "ム", "p": "メ"}
const NATURE_DOORS := {
	GATE_N: {"S": "㊊"},
	MAZE: {"4": "㊀", "3": "㊁"},
	SHRINE_N: {"2": "㊀"},
	YARD: {"2": "㊁", "5": "㊂"},
	LIFTS: {"3": "㊂", "6": "㊃"},
	SLEEPERS: {"5": "㊃", "9": "㊄"},
	STEPS_N: {"6": "㊄", "8": "㊅"},
	THRONE: {"9": "㊅"},
}
const SHRINE_WAY := "㊀"
const SEAL_WAY := "㊁"
const YARD_WAY := "㊂"           # opens when both golems are beaten
const LIFTS_WAY := "㊃"          # opens with the switch
const THRONE_WAY := "㊅"
## Ways without a door: [room, where they arrive in tiles, which way they face]
const DROPS_N := {"fall": [MAZE, Vector2(21.5, 14.6), Vector2.DOWN], "hole": [MAZE, Vector2(21.5, 14.6), Vector2.DOWN], "lift": [GATE_N, Vector2(7.4, 6.5), Vector2.LEFT]}

const RAISED := "▲"
const UP_LEDGE := "△"
const TALL := RAISED + UP_LEDGE
const LIFT_PX := 10.0            # how far up a ledge or a raised stone shows
const RISES := 5.0               # lifts per second, for the picture
const STONE_DUST := {"ground": Color("b79669"), "rock": Color("7a5a41"), "drop": Color("22140f"), "face": Color("5a3f2e"), "leaf": Color("b98a55")}
const TINTS := {"A": Color("e8863a"), "B": Color("3fa79a"), "star": Color("d8483f")}
const INK := Color("2a1a14")
const STAR_GLOW := Color("ffd76a")


## Touching stones of one set. They go up and down together.
class Block extends RefCounted:
	var kind := "A"              # A, B or star
	var over := false            # hangs over a sinkhole
	var room := ""
	var cells: Array[Vector2i] = []
	var box := Rect2i()
	var up := false
	var lift := 0.0              # 0 down, 1 up. Only for the picture.


var nature_in := Vector2.ZERO    # the way in from outside
var risers: Array[Block] = []
var beat_t := 0.0
var star_up := 0.0               # seconds the star stones stay up
var break_box := Rect2()         # the ground that breaks
var break_cells: Array[Vector2i] = []
var lift_n := Vector2.ZERO
var hole_back := Vector2i.ZERO
var seal_cells: Array[Vector2i] = []
var switch_at := Vector2.ZERO
var volcano_at := Vector2.ZERO
var colossus_home := Vector2.ZERO
var kaspien_home := Vector2.ZERO
var maze_amulets := {}           # heart and magic
var high_cells := {}             # everything that is always one step up
var ground_open := false         # they fell through it once
var ground_crack := 0.0                 # how far the ground has cracked, for the scene
var colossus_beaten := false
var volcano_taken := false
var seal_open := false
var seal_gone := 0.0             # how far it has burned
var hole_open := false
var yard_won := false
var switch_on := false
var kaspien_met := false
var kaspien_beaten := false
var nature_crystal_out := false
var nature_crystal_taken := false
var boss_shut := false           # the door behind them, during a boss fight
var stones_rest := false         # nothing moves in the scene after the fight


func load_map() -> void:
	parse("\n".join([FileAccess.get_file_as_string(path), _renamed(FileAccess.get_file_as_string(ROOMS_FILE)),
		_renamed(FileAccess.get_file_as_string(FIRE_FILE), FIRE_DOORS, FIRE_NAMES),
		_renamed(FileAccess.get_file_as_string(EARTH_FILE), EARTH_DOORS, EARTH_NAMES),
		_renamed(FileAccess.get_file_as_string(HIDE_FILE), HIDE_DOORS, HIDE_NAMES),
		_renamed(FileAccess.get_file_as_string(WATER_FILE), WATER_DOORS, WATER_NAMES),
		_renamed(FileAccess.get_file_as_string(LIGHT_FILE), LIGHT_DOORS, LIGHT_NAMES),
		_renamed(FileAccess.get_file_as_string(WINDOM_FILE), WINDOM_DOORS, WINDOM_NAMES),
		_renamed(FileAccess.get_file_as_string(NATURE_FILE), NATURE_DOORS, NATURE_NAMES)]))


func in_nature(s: Screen) -> bool:
	return s != null and s.id.begins_with(NATURE)


func _read_things() -> void:
	super._read_things()
	risers.clear()
	maze_amulets.clear()
	high_cells.clear()
	seal_cells.clear()
	break_cells.clear()
	nature_in = ends.get("㊊", Vector2.ZERO)
	for s in screens:
		if not in_nature(s):
			continue
		rings_here[s.id] = []
		var seen_here := {}
		for cell in _cells_in(s):
			var c := look_at_cell(cell)
			var spot := middle(cell)
			match c:
				"%": springs[s.id] = spot
				"ム": maze_amulets["heart" if cell.y < s.cells.get_center().y else "magic"] = spot
				"メ": pots.append(["δ", spot])
				LIFT_N: lift_n = spot
				HOLE_BACK: hole_back = cell
				SEAL: seal_cells.append(cell)
				BREAKS: break_cells.append(cell)
				SWITCH_N: switch_at = spot
				"ホ": volcano_at = spot
				"マ": colossus_home = spot
				"ミ": kaspien_home = spot
			if _is_high(cell):
				high_cells[cell] = true
			if seen_here.has(cell) or not (BEAT_A + BEAT_B + OVER_A + OVER_B + STAR_FLOOR + STAR_OVER).contains(c):
				continue
			var b := Block.new()
			b.kind = "A" if c in [BEAT_A, OVER_A] else "B" if c in [BEAT_B, OVER_B] else "star"
			b.over = c in [OVER_A, OVER_B, STAR_OVER]
			b.room = s.id
			b.cells = _group(cell, c, seen_here)
			b.box = _bounds(b.cells)
			risers.append(b)
	var box := _bounds(break_cells)
	break_box = Rect2(Vector2(box.position) * tile, Vector2(box.size) * tile)


## Ledges, and what stands or opens on one.
func _is_high(cell: Vector2i) -> bool:
	var c := look_at_cell(cell)
	if c == LEDGE_N:
		return true
	if not (SWITCH_N + "メ" + LINKS).contains(c):
		return false
	return SIDES.any(func(side): return look_at_cell(cell + side) == LEDGE_N)


func start_over() -> void:
	super.start_over()
	beat_t = 0.0
	star_up = 0.0
	ground_crack = 0.0
	seal_gone = 0.0
	for what in ["ground_open", "colossus_beaten", "volcano_taken", "seal_open", "hole_open", "yard_won", "switch_on", "kaspien_met", "kaspien_beaten", "nature_crystal_out", "nature_crystal_taken", "boss_shut", "stones_rest"]:
		set(what, false)
	for b in risers:
		b.up = _should_be_up(b)
		b.lift = float(b.up)
	lay_nature_floor()


func lay_nature_floor() -> void:
	for s in screens:
		if in_nature(s):
			for cell in _cells_in(s):
				_put(cell, _nature_floor(cell, s))
	for b in risers:
		_lay_block(b)
	redraw()


func _nature_floor(cell: Vector2i, s: Screen) -> String:
	var c := look_at_cell(cell)
	match c:
		"#": return "#"
		"%": return "#" if fountain_runs(s.id) else "."
		HOLE_N: return "~"
		BREAKS: return "~" if ground_open else "."
		HOLE_BACK: return "~" if hole_open else "."
		SEAL: return "." if seal_open else "#"
	if (LINKS + ENDS).contains(c) and way_shut(c, s.id):
		return "#"
	return UP_LEDGE if high_cells.has(cell) else "."


## The one in the shrine only runs once the Colossus is beaten.
func fountain_runs(id: String) -> bool:
	return id != SHRINE_N or colossus_beaten


func _lay_block(b: Block) -> void:
	var c := "."
	if b.kind == "star" and b.over:
		c = "." if b.up else "~"     # these come up level with the floor
	elif b.up:
		c = RAISED
	elif b.over:
		c = "~"
	for cell in b.cells:
		_put(cell, c)


func way_shut(way: String, id: String) -> bool:
	match way:
		SHRINE_WAY: return boss_shut and id == SHRINE_N
		YARD_WAY: return not yard_won and id == YARD
		LIFTS_WAY: return not switch_on and id == LIFTS
		THRONE_WAY: return boss_shut and id == THRONE
	return super.way_shut(way, id)


## `far` counts what was done before this point: 1 the fall, 2 the Colossus, Star Volcano and the
## seal, 3 the golems in the yard, 4 the switch, 5 Kaspien.
func skip_to_nature(far: int) -> void:
	ground_open = far >= 1
	for what in ["colossus_beaten", "volcano_taken", "seal_open", "hole_open"]:
		set(what, far >= 2)
	yard_won = far >= 3
	switch_on = far >= 4
	kaspien_met = far >= 5
	lay_nature_floor()


## Where one of the ways without a door leads.
func drop_to(way: String) -> Array:
	var to: Array = DROPS_N[way]
	return [(Vector2(room(to[0]).cells.position) + to[1]) * tile, to[2]]


func arrival(way: String, from: Vector2) -> Array:
	return drop_to(way) if DROPS_N.has(way) else super.arrival(way, from)


## Stones that sink again are no place to come back to, neither is the ground that breaks.
func is_safe(p: Vector2) -> bool:
	return super.is_safe(p) and at(p) != RAISED and not (OVER_A + OVER_B + STAR_OVER + STAR_FLOOR + BREAKS + HOLE_BACK).contains(look_at_cell(cell_of(p)))


## A Barkback Beetle knocks itself out on a raised stone.
func is_pillar(p: Vector2) -> bool:
	return tall(p) if in_nature(screen_at(p)) else super.is_pillar(p)


func tall(p: Vector2) -> bool:
	return TALL.contains(at(p))


# --- The stones ---

func cycle() -> float:
	return F.n("stone_up") + F.n("stone_down")


## Seconds since this set last came up. The second one runs half a cycle behind.
func since_up(kind: String) -> float:
	return fposmod(beat_t - (cycle() / 2.0 if kind == "B" else 0.0), cycle())


## Seconds until it sinks, 0 when it is down.
func stays(kind: String) -> float:
	return star_up if kind == "star" else maxf(0.0, F.n("stone_up") - since_up(kind))


func _should_be_up(b: Block) -> bool:
	if stones_rest and b.room == THRONE:
		return false
	return stone_held(b) or stays(b.kind) > 0.0


## The switch keeps the bridge in the Lifts up for good. The stone up to the first ledge goes on.
func stone_held(b: Block) -> bool:
	return switch_on and b.over and b.room == LIFTS


func trembling(b: Block) -> bool:
	return b.up and not stone_held(b) and stays(b.kind) < F.n("stone_warn") * (2.0 if b.kind == "star" else 1.0)


## Every star stone in the room answers the call.
func call_stars() -> void:
	star_up = F.n("star_time")


func riser_at(p: Vector2) -> Block:
	var cell := cell_of(p)
	for b in risers:
		if b.box.has_point(cell) and b.cells.has(cell):
			return b
	return null


func step(dt: float) -> void:
	super.step(dt)
	if not in_nature(shown):
		return
	beat_t = fmod(beat_t + dt, cycle())
	star_up = maxf(0.0, star_up - dt)
	for b in risers:
		if b.room != shown.id:
			continue
		var want := _should_be_up(b)
		if want != b.up:
			b.up = want
			_lay_block(b)
		b.lift = move_toward(b.lift, float(b.up), dt * RISES)


## How high whoever stands here shows, in pixels.
func rise_at(p: Vector2) -> float:
	var c := at(p)
	if c == UP_LEDGE:
		return LIFT_PX
	var b := riser_at(p)
	return b.lift * LIFT_PX if b != null and not (b.kind == "star" and b.over) else 0.0


# --- What can be seen in the maze ---

## Tall rock stops the eye, so does the seal. Raised stones don't.
func _blocks_sight(cell: Vector2i) -> bool:
	return look_at_cell(cell) == "#" or look_at_cell(cell) == SEAL and not seal_open


func sees_cell(from: Vector2, cell: Vector2i) -> bool:
	for off in [Vector2(0.5, 0.5), Vector2(0.12, 0.12), Vector2(0.88, 0.12), Vector2(0.12, 0.88), Vector2(0.88, 0.88)]:
		if sees_spot(from, (Vector2(cell) + off) * tile):
			return true
	return false


func sees_spot(from: Vector2, to: Vector2) -> bool:
	var steps := int(from.distance_to(to) / 7.0) + 1
	for i in range(1, steps):
		if _blocks_sight(cell_of(from.lerp(to, i / float(steps)))):
			return false
	return not _blocks_sight(cell_of(to))


## {cell: true} for all that shows from here, the walls beside it too.
func seen_from(from: Vector2) -> Dictionary:
	var out := {}
	var mid := cell_of(from)
	var open := []
	for y in range(mid.y - 8, mid.y + 9):
		for x in range(mid.x - 12, mid.x + 13):
			var cell := Vector2i(x, y)
			if shown.cells.has_point(cell) and not _blocks_sight(cell) and sees_cell(from, cell):
				open.append(cell)
	open.append(mid)
	for cell in open:
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				out[cell + Vector2i(dx, dy)] = true
	return out


## 0 upper left, 1 upper right, 2 lower left, 3 lower right
func quarter(cell: Vector2i) -> int:
	var here := cell - room(MAZE).cells.position
	return int(here.x > 22) + 2 * int(here.y > 14)


# --- Pictures ---

func _colors(cell: Vector2i) -> Dictionary:
	return STONE_DUST if in_nature(shown) else super._colors(cell)


func _is_drop(cell: Vector2i) -> bool:
	return super._is_drop(cell) or _over_drop(cell)


func _over_drop(cell: Vector2i) -> bool:
	var c := look_at_cell(cell)
	return (HOLE_N + OVER_A + OVER_B + STAR_OVER).contains(c) or c == BREAKS and ground_open or c == HOLE_BACK and hole_open


func _speck(cell: Vector2i, k: int) -> float:
	return fposmod(sin(cell.x * 12.9898 + cell.y * 78.233 + k * 37.719) * 43758.5453, 1.0)


func _draw() -> void:
	super._draw()
	if not in_nature(shown):
		return
	_rock_around(self)
	for cell in _cells_in(shown):
		var c := look_at_cell(cell)
		if c == "#":
			continue
		var b := _box(cell.x, cell.y)
		if _over_drop(cell) and not (BREAKS + HOLE_BACK).contains(c):
			_draw_sinkhole(cell, b)
		else:
			_draw_ground(cell, b)
	for cell in high_cells:
		if shown.cells.has_point(cell):
			_draw_ledge(cell)


## Plain rock past the walls, on whichever layer asks.
func _rock_around(m: CanvasItem) -> void:
	var all := screen_box(shown)
	for side in [Rect2(all.position - Vector2(400, 400), Vector2(all.size.x + 800, 400)), Rect2(Vector2(all.position.x - 400, all.end.y), Vector2(all.size.x + 800, 400)),
			Rect2(all.position - Vector2(400, 0), Vector2(400, all.size.y)), Rect2(Vector2(all.end.x, all.position.y), Vector2(400, all.size.y))]:
		m.draw_rect(side, STONE_DUST["rock"])


func _draw_sinkhole(cell: Vector2i, b: Rect2) -> void:
	draw_rect(b, STONE_DUST["drop"].lightened(0.03 * _speck(cell, 1)))
	if not _over_drop(cell + Vector2i.UP):
		var face: Color = STONE_DUST["face"]
		draw_rect(Rect2(b.position, Vector2(tile, 11)), face)
		for i in 3:
			draw_rect(Rect2(b.position + Vector2(1 + i * 8, 1 + 3 * _speck(cell, i)), Vector2(6, 5)), face.lightened(0.12))
		draw_rect(Rect2(b.position + Vector2(0, 11), Vector2(tile, 2)), face.darkened(0.45))


## Packed earth and flagstones.
func _draw_ground(cell: Vector2i, b: Rect2) -> void:
	var tan_of: Color = STONE_DUST["ground"].lightened(0.05 * _speck(cell, 0))
	draw_rect(b, tan_of)
	if _speck(cell, 3) < 0.3:
		var r := b.grow(-2.0 - 2.0 * _speck(cell, 4))
		draw_rect(r, tan_of.darkened(0.1))
		draw_rect(r.grow(-1.0), tan_of.lightened(0.07))
	elif _speck(cell, 3) > 0.72:
		for i in 3:
			draw_circle(b.position + Vector2(3 + 18 * _speck(cell, 5 + i), 3 + 18 * _speck(cell, 9 + i)), 1.0 + _speck(cell, i), tan_of.darkened(0.16))


## One step up: the top shows higher, with its face below.
func _draw_ledge(cell: Vector2i) -> void:
	var b := _box(cell.x, cell.y)
	b.position.y -= LIFT_PX
	var pale: Color = Color("dcbc8a").darkened(0.05 * _speck(cell, 2))
	draw_rect(b, pale)
	if _speck(cell, 3) < 0.35:
		draw_rect(b.grow(-3.0), pale.darkened(0.06))
	if not high_cells.has(cell + Vector2i.DOWN):
		var low := Rect2(b.position + Vector2(0, tile), Vector2(tile, LIFT_PX))
		draw_rect(low, STONE_DUST["face"].lightened(0.1))
		draw_rect(Rect2(low.position, Vector2(tile, 2)), Color("fff0d2"))
		draw_line(low.position + Vector2(5 + 12 * _speck(cell, 7), 3), low.position + Vector2(5 + 12 * _speck(cell, 7), 9), STONE_DUST["face"].darkened(0.2), 1.5)
	for side in [[Vector2i.LEFT, 0.0], [Vector2i.RIGHT, tile - 2.0]]:
		if not high_cells.has(cell + side[0]) and look_at_cell(cell + side[0]) != "#":
			draw_rect(Rect2(b.position + Vector2(side[1], 0), Vector2(2, tile)), Color("fff0d2"))


func _draw_moving() -> void:
	super._draw_moving()
	if not in_nature(shown):
		return
	var m := moving
	match shown.id:
		GATE_N: _draw_cracks()
		MAZE:
			var pulse := 0.5 + 0.5 * sin(age * 2.5)
			m.draw_rect(Rect2(lift_n - Vector2(12, 12), Vector2(24, 24)), INK)
			m.draw_rect(Rect2(lift_n - Vector2(11, 11), Vector2(22, 22)), Color("cdb79a"))
			m.draw_colored_polygon(PackedVector2Array([lift_n + Vector2(0, -8 - pulse), lift_n + Vector2(7, 1), lift_n + Vector2(3, 1), lift_n + Vector2(3, 8), lift_n + Vector2(-3, 8), lift_n + Vector2(-3, 1), lift_n + Vector2(-7, 1)]), Color("7a4c30"))
		LIFTS:
			var at_spot := switch_at - Vector2(0, LIFT_PX)
			Pictures.draw(m, "hand-switch", at_spot, int(switch_on))
		SHRINE_N:
			if hole_open:
				Pictures.draw(m, "breaking-ground", middle(hole_back), 5, Color.WHITE, 0.0, Vector2.ONE * 0.45)
	for b in risers:
		if b.room == shown.id:
			_draw_block(b)


func _draw_cracks() -> void:
	if ground_open or ground_crack > 0.0:
		Pictures.draw(moving, "breaking-ground", break_box.get_center(), 5 if ground_open else mini(3, int(ground_crack * 3.6)))


func _draw_block(b: Block) -> void:
	if b.kind == "star" and b.over:
		for cell in b.cells:
			_draw_star_step(cell, b)
		return
	var box := Rect2(Vector2(b.box.position) * tile, Vector2(b.box.size) * tile)
	var shakes := trembling(b)
	if b.kind == "star":
		var look := 6 + int(age * 12.0) % 2 if shakes else 4 + int(age * 4.0) % 2 if b.lift >= 1.0 else ceili(b.lift * 3.0)
		Pictures.draw(moving, "star-stone-2x2", box.get_center(), look)
		return
	var sheet := "beat-stone-%s-%s" % ["orange" if b.kind == "A" else "teal", "3x3" if b.box.size.x == 3 else "2x2"]
	var foot := Vector2(box.get_center().x, box.end.y)
	var frame := 5 + int(age * 14.0) % 2 if shakes else 4 if b.lift >= 1.0 else ceili(b.lift * 3.0)
	if b.over and b.lift < 0.5:
		# Down in the hole, small and dark.
		Pictures.draw(moving, sheet, foot + Vector2(0, -2.0 - 6.0 * b.lift), 0, Color(0.36, 0.33, 0.34), 0.0, Vector2.ONE * 0.86)
		return
	Pictures.draw(moving, sheet, foot, frame)


func _draw_star_step(cell: Vector2i, b: Block) -> void:
	var mid := _box(cell.x, cell.y).get_center()
	if b.lift < 0.5:
		Pictures.draw(moving, "star-stone-1x1", mid + Vector2(0, 5.0 - 8.0 * b.lift), 0, Color(0.42, 0.36, 0.36), 0.0, Vector2.ONE * 0.62)
		return
	Pictures.draw(moving, "star-stone-1x1", mid, 6 + int(age * 12.0) % 2 if trembling(b) else 4 + int(age * 4.0) % 2)
	if not b.cells.has(cell + Vector2i.DOWN) and _over_drop(cell + Vector2i.DOWN):
		moving.draw_rect(Rect2(mid + Vector2(-12, 12), Vector2(tile, 5)), STONE_DUST["face"])


func _star(m: CanvasItem, at_spot: Vector2, big: float, tint: Color, turn := 0.0) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(at_spot + Vector2.from_angle(-PI / 2.0 + turn + i * PI / 5.0) * big * (1.0 if i % 2 == 0 else 0.45))
	m.draw_colored_polygon(pts, tint)


func _draw_walls() -> void:
	super._draw_walls()
	if not in_nature(shown):
		return
	var m := walls
	_rock_around(m)
	for cell in _cells_in(shown):
		var c := look_at_cell(cell)
		var b := _box(cell.x, cell.y)
		if c == "#":
			_draw_rock(cell, b)
			continue
		if c == SEAL:
			_draw_seal(b, cell)
			continue
		if not (LINKS + ENDS).contains(c):
			continue
		var shut := tile_at(cell) == "#"
		var top := cell.y == shown.cells.position.y
		if top or shut:
			var boss := c in [THRONE_WAY, SHRINE_WAY]
			Pictures.draw(m, "tan-boss-door" if boss else "tan-door", Vector2(b.get_center().x, b.end.y), int(not shut), Color.WHITE, 0.0, Vector2.ONE * 0.72)


func _draw_rock(cell: Vector2i, b: Rect2) -> void:
	var rock: Color = STONE_DUST["rock"].lightened(0.05 * _speck(cell, 0))
	var open_below := look_at_cell(cell + Vector2i.DOWN) != "#"
	walls.draw_rect(b, rock)
	if _speck(cell, 1) < 0.5:
		walls.draw_line(b.position + Vector2(3 + 10 * _speck(cell, 2), 4), b.position + Vector2(9 + 10 * _speck(cell, 2), 6), rock.lightened(0.15), 2.0)
	if not open_below:
		return
	var face := Rect2(b.position + Vector2(0, 9), Vector2(tile, 15))
	walls.draw_rect(face, STONE_DUST["face"])
	walls.draw_rect(Rect2(face.position, Vector2(tile, 2)), rock.lightened(0.25))
	walls.draw_rect(Rect2(face.position + Vector2(0, 13), Vector2(tile, 2)), STONE_DUST["face"].darkened(0.35))
	if shown.id == MAZE and (cell.x * 3 + cell.y * 2) % 7 == 0:
		_carving(quarter(cell), face.get_center())


## Every quarter of the maze has its own mark: a heart, a star, a way out, a drop.
func _carving(i: int, at_spot: Vector2) -> void:
	var glow := Color("f3cf9c")
	match i:
		0:
			for x in [-2.0, 2.0]:
				walls.draw_circle(at_spot + Vector2(x, -1), 2.6, glow)
			walls.draw_colored_polygon(PackedVector2Array([at_spot + Vector2(-4.4, 0), at_spot + Vector2(4.4, 0), at_spot + Vector2(0, 5)]), glow)
		1: _star(walls, at_spot, 5.5, glow)
		2:
			walls.draw_rect(Rect2(at_spot + Vector2(-4, -4), Vector2(8, 9)), glow)
			walls.draw_rect(Rect2(at_spot + Vector2(-2, -2), Vector2(4, 7)), STONE_DUST["face"].darkened(0.3))
		3:
			walls.draw_circle(at_spot + Vector2(0, 2), 3.4, glow)
			walls.draw_colored_polygon(PackedVector2Array([at_spot + Vector2(-3, 1), at_spot + Vector2(0, -5.5), at_spot + Vector2(3, 1)]), glow)


func _draw_seal(b: Rect2, _cell: Vector2i) -> void:
	if seal_open and seal_gone <= 0.0 or seal_gone >= 1.0:
		return
	var glow := 0.75 + 0.25 * sin(age * 3.0)
	Pictures.draw(walls, "star-seal", b.get_center(), 0 if seal_gone <= 0.0 else 1 + mini(3, int(seal_gone * 4.0)), Color.WHITE)
	if seal_gone <= 0.0:
		_star(walls, b.get_center(), 7.0, Color(STAR_GLOW, 0.35 * glow))
