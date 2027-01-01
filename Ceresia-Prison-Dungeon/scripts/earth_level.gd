extends "res://scripts/fire_level.gd"
## The Earth Dungeon, read from data/levels/earth_dungeon.txt and added to the others.
## Its file has its own characters:
##
##   :  a pit     .  floor     oo  a falling leaf, two tiles by two     ?  sign
##   T  root knot. Touching ones are one tangle, and one Rose's Thorn cuts all of it.
##   p  pot with magic     X  Rose's Thorn     @  an amulet     %  fountain of clarity
##   M  Moss Slime     B  Barkback Beetle     C  Sporecap
##   b  rooted bud     U  bud in a pot, to carry     LL  a leaf raft, moving along its track of -
##   R  where the Giant Tree stands     *  its crystal     t  trees
##   1 to 9  doors, numbered by the room they lead to     S  the way in from outside

const EARTH_FILE := "res://data/levels/earth_dungeon.txt"
const ROOT_GATE := "EARTH"
const HUB := "EARTH2"
const LEAVES := "EARTH3"
const ROSE := "EARTH4"
const DEN := "EARTH5"
const STONES := "EARTH6"
const CANOPY := "EARTH7"
const TREE := "EARTH8"
const HEARTWOOD := "EARTH9"
const GROVE := "EARTH0"          # outside. Part of the valley, but it follows the dungeon's rules.

## What this file's characters are called once they are in the grid with the others.
const EARTH_NAMES := {"o": "Л", "T": "Ж", "p": "δ", "X": "Р", "@": "Ф", "M": "Ю", "B": "Б",
	"C": "Э", "b": "И", "U": "П", "L": "Q", "R": "Г", "*": "Ё"}
const EARTH_DOORS := {
	GROVE: {"S": "Я", "2": "Ц", "1": "㉗"},
	ROOT_GATE: {"S": "㉗", "2": "⑱"},
	HUB: {"1": "⑱", "3": "⑲", "4": "㉑", "5": "㉒"},
	LEAVES: {"2": "⑲", "4": "⑳"},
	ROSE: {"3": "⑳", "2": "㉑"},
	DEN: {"2": "㉒", "6": "㉔"},
	STONES: {"5": "㉔", "7": "㉕"},
	CANOPY: {"6": "㉕", "8": "㉖", "9": "㉓"},
	TREE: {"7": "㉖"},
	HEARTWOOD: {"7": "㉓"},
}
const LEAF := "Л"
const KNOT := "Ж"
const DEN_DOOR := "㉔"           # shut on the den's side until both beetles are beaten
const BUD_DOOR := "㉕"           # shut on the Stones side until all three buds are open
const TREE_DOOR := "㉖"          # shut inside during the fight
const SOIL := {"ground": Color("86905c"), "rock": Color("5d4733"), "drop": Color("141d18"), "face": Color("473524"), "leaf": Color("4f7a3a")}
const DEEP_GROVE := {"ground": Color("4c7c38"), "rock": Color("4b4a2c"), "drop": Color("16302a"), "face": Color("3a3320"), "leaf": Color("1f5c30")}
const HIGH := {"ground": Color("7d6a45"), "rock": Color("2f5a34"), "drop": Color("17352a"), "face": Color("4a3522"), "leaf": Color("4f8a3e")}   # up in the branches


## Holds someone for a moment after they land, shaking, then drops and grows back.
class Leaf extends Flower:
	const HALF := 24.0

	func _init() -> void:
		kind_of = "F"

	func size() -> float:
		return HALF * 2.0

	func is_open() -> bool:
		return landed_t < F.n("leaf_hold")

	func trembling() -> bool:
		return landed_t >= 0.0 and is_open()

	func opens_in() -> float:
		return 0.0 if is_open() else F.n("leaf_hold") + F.n("leaf_back") - landed_t

	func step(dt: float) -> void:
		last_at = at
		if landed_t >= 0.0:
			landed_t += dt
			if landed_t >= F.n("leaf_hold") + F.n("leaf_back"):
				landed_t = -1.0

	func holds(p: Vector2) -> bool:
		var q := (p - at).abs()
		return is_open() and q.x <= HALF and q.y <= HALF


class Knot extends RefCounted:
	var cells: Array[Vector2i] = []
	var cut := false
	var gone := 0.0              # 0 standing, 1 withered. Only for the picture.


var leaves: Array[Leaf] = []
var knots: Array[Knot] = []
var thorn := Vector2.ZERO
var thorn_taken := false
var earth_amulets := {}          # room: where its amulet is
var earth_foes: Array = []       # [kind, spot]
var springs := {}                # room: its fountain
var den_done := false
var heart_out := false           # its amulet shows once the beetle there is beaten
var buds: Array[Vector2] = []    # the rooted ones
var potted := Vector2.ZERO       # where the bud in the pot starts
var pot_rest := Vector2.INF      # and where it opened
var buds_done := false
var tree := Vector2.ZERO         # the foot of its trunk
var tree_shut := false           # during the fight
var tree_beaten := false
var crystal := Vector2.ZERO
var earth_crystal_taken := false
var stumps: Array[Rect2i] = []   # in cells


func load_map() -> void:
	parse("\n".join([FileAccess.get_file_as_string(path), _renamed(FileAccess.get_file_as_string(ROOMS_FILE)),
		_renamed(FileAccess.get_file_as_string(FIRE_FILE), FIRE_DOORS, FIRE_NAMES),
		_renamed(FileAccess.get_file_as_string(EARTH_FILE), EARTH_DOORS, EARTH_NAMES)]))


func in_earth(s: Screen) -> bool:
	return s != null and s.id.begins_with(ROOT_GATE)


func _read_things() -> void:
	super._read_things()
	for list in [leaves, knots, earth_foes, stumps, buds]:
		list.clear()
	var seen := {}
	for s in screens:
		if not in_earth(s):
			continue
		for cell in _cells_in(s):
			var c := look_at_cell(cell)
			match c:
				"δ": pots.append([c, middle(cell)])
				"Р": thorn = middle(cell)
				"Ф": earth_amulets[s.id] = middle(cell)
				"%": springs[s.id] = middle(cell)
				"И": buds.append(middle(cell))
				"П": potted = middle(cell)
				"Ё": crystal = Vector2(tree.x, middle(cell).y)   # the tree is found first, further up
				"Ю", "Б", "Э": earth_foes.append([c, middle(cell)])
			if seen.has(cell):
				continue
			if c == "Г":
				tree = _foot(Rect2(_center(_group(cell, c, seen)) - Vector2.ONE * tile / 2.0, Vector2.ONE * tile))
			elif c == LEAF:
				_add_leaf(cell, seen)
			elif c == KNOT:
				var k := Knot.new()
				k.cells = _group(cell, c, seen)
				knots.append(k)
		_find_stumps(s)


## Rock inside a room that doesn't hang together with the outer wall.
func _find_stumps(s: Screen) -> void:
	var inner := s.cells.grow(-1)
	var seen := {}
	for cell in _cells_in(s):
		if seen.has(cell) or look_at_cell(cell) != "#" or not inner.has_point(cell):
			continue
		var group: Array[Vector2i] = [cell]
		seen[cell] = true
		var free := true
		var i := 0
		while i < group.size():
			for side in SIDES:
				var next: Vector2i = group[i] + side
				if look_at_cell(next) != "#" or seen.has(next):
					continue
				if inner.has_point(next):
					seen[next] = true
					group.append(next)
				else:
					free = false
			i += 1
		if free:
			stumps.append(_bounds(group))


## Always two tiles by two, so leaves can also lie side by side.
func _add_leaf(first: Vector2i, seen: Dictionary) -> void:
	var f := Leaf.new()
	for add in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
		seen[first + add] = true
		if look_at_cell(first + add) != LEAF:
			problems.append("The leaf at %s isn't two tiles by two." % first)
			push_warning(problems[-1])
	f.home = Vector2(first + Vector2i.ONE) * tile
	leaves.append(f)
	_add_deck(f)


func start_over() -> void:
	super.start_over()
	for k in knots:
		k.cut = false
		k.gone = 0.0
	thorn_taken = false
	den_done = false
	heart_out = false
	buds_done = false
	pot_rest = Vector2.INF
	tree_shut = false
	tree_beaten = false
	earth_crystal_taken = false
	reset_leaves()
	_lay_earth_floor()


func reset_leaves() -> void:
	for f in leaves:
		f.landed_t = -1.0


func _lay_earth_floor() -> void:
	for s in screens:
		if in_earth(s):
			for cell in _cells_in(s):
				_put(cell, _earth_floor(cell))
	redraw()


func _earth_floor(cell: Vector2i) -> String:
	var c := look_at_cell(cell)
	if c == ":" or c == LEAF or RAFT.contains(c):
		return "~"
	if c == KNOT:
		return "." if knot_of(cell).cut else "#"
	if c == DEN_DOOR and room(DEN).cells.has_point(cell):
		return "." if den_done else "#"
	if c == BUD_DOOR and room(STONES).cells.has_point(cell):
		return "." if buds_done else "#"
	if c == TREE_DOOR and room(TREE).cells.has_point(cell):
		return "#" if tree_shut else "."
	return "#" if "#%tГ".contains(c) else "."


## Everything done that comes before this room, for starting in the middle.
func skip_to_earth(id: String) -> void:
	var later := [DEN, STONES, CANOPY, HEARTWOOD, TREE].find(id)
	if later < 0:
		return
	thorn_taken = true
	den_done = later >= 1
	buds_done = later >= 2
	if buds_done:
		pot_rest = (buds[0] + buds[1]) / 2.0 + Vector2(0, tile)
	for k in knots:
		k.cut = true
		k.gone = 1.0
	_lay_earth_floor()


func win_den() -> void:
	den_done = true
	_lay_earth_floor()


func open_buds(pot: Vector2) -> void:
	buds_done = true
	pot_rest = pot
	_lay_earth_floor()


func shut_tree(on: bool) -> void:
	tree_shut = on
	_lay_earth_floor()


# --- Root knots ---

func knot_of(cell: Vector2i) -> Knot:
	for k in knots:
		if k.cells.has(cell):
			return k
	return null


## The tangles on this screen with a cell this close.
func knots_near(p: Vector2, reach: float) -> Array:
	return knots.filter(func(k): return not k.cut and k.cells.any(func(cell):
		var b := _box(cell.x, cell.y)
		return screen_at(p) == screen_at(b.get_center()) and p.distance_to(p.clamp(b.position, b.end)) <= reach))


func cut_knot(k: Knot) -> void:
	k.cut = true
	_lay_earth_floor()


## A stump standing free in a room, not part of its outer wall.
func is_pillar(p: Vector2) -> bool:
	return stumps.any(func(box): return box.has_point(cell_of(p)))


func step(dt: float) -> void:
	super.step(dt)
	for k in knots:
		if k.cut:
			k.gone = minf(1.0, k.gone + dt / 0.5)


# --- Placeholder pictures ---

func _colors(cell: Vector2i) -> Dictionary:
	if not in_earth(shown):
		return super._colors(cell)
	if shown.id != GROVE:
		return HIGH if shown.id == CANOPY else SOIL
	# Greener and darker toward the door.
	var out := {}
	for key in VALLEY:
		out[key] = VALLEY[key].lerp(DEEP_GROVE[key], dungeon_tint(cell))
	return out


func _draw() -> void:
	super._draw()
	if not in_earth(shown):
		return
	_fill_outside(VALLEY["rock"] if shown.id == GROVE else HIGH["rock"] if shown.id == CANOPY else SOIL["rock"])
	for cell in _cells_in(shown):
		var b := _box(cell.x, cell.y)
		var leaf: Color = _colors(cell)["leaf"]
		if shown.id == CANOPY and tile_at(cell) == "~":
			# The crowns of smaller trees, far below.
			if (cell.x * 3 + cell.y * 7) % 5 == 0:
				draw_circle(b.get_center() + Vector2(cell.y % 3 * 4, cell.x % 3 * 4), 11.0 + cell.x % 4, Color(leaf, 0.13))
			continue
		if shown.id == GROVE and tile_at(cell) == "." and dungeon_tint(cell) * 10.0 > (cell.x * 11 + cell.y * 17) % 13:
			for i in 4:
				draw_circle(b.position + Vector2((i * 13 + cell.x * 5) % 22 + 1, (i * 9 + cell.y * 7) % 22 + 1), 3.2, Color(leaf.lightened(0.12 * (i % 2)), 0.6))
		if tile_at(cell) == "." and (cell.x * 7 + cell.y * 5) % 9 == 0:
			for i in 3:
				var foot := b.position + Vector2(6 + i * 5, 16 + (i * 5 + cell.x) % 5)
				draw_line(foot, foot + Vector2(i - 1, -5), leaf, 1.5)
		elif tile_at(cell) == "." and (cell.x * 5 + cell.y * 11) % 23 == 0:
			draw_circle(b.get_center() + Vector2(3, 2), 5.0, Color(leaf, 0.35))


func _draw_moving() -> void:
	super._draw_moving()
	if not in_earth(shown):
		return
	for f in leaves:
		if screen_at(f.home) == shown:
			_draw_leaf(f)
	for k in knots:
		if k.gone < 1.0 and shown.cells.has_point(k.cells[0]):
			for cell in k.cells:
				_draw_knot(cell, k.gone)
	if tree_shut and shown.id == TREE:
		for at_spot in links[TREE_DOOR]:
			if screen_at(at_spot) == shown:
				moving.draw_rect(Rect2(at_spot - Vector2.ONE * tile / 2.0, Vector2.ONE * tile), DARK)
				_draw_knot(cell_of(at_spot), 0.0)


## The raft is one great leaf, with a curled rim to show that it holds.
func _draw_mover(d: Mover) -> void:
	if not in_earth(shown):
		super._draw_mover(d)
		return
	Pictures.draw(moving, "leaf-raft", d.at + Vector2(0, 7), 0, Color(0, 0, 0, 0.4))
	Pictures.draw(moving, "leaf-raft", d.at)


## Whole and still, shaking and paler under someone, then small and falling, then a sprout.
func _draw_leaf(f: Leaf) -> void:
	var at_spot := f.at
	var frame := 0
	moving.draw_circle(f.at, 3.0, Color("2f4a2a"))
	if f.trembling():
		at_spot += Vector2(sin(age * 55.0), cos(age * 43.0)) * 1.5
		frame = 1 if f.landed_t < F.n("leaf_hold") * 0.5 else 2
	elif not f.is_open():
		var fallen := (f.landed_t - F.n("leaf_hold")) / 0.4
		frame = 3 + int(fallen * 3.0) if fallen < 1.0 else 6 if f.opens_in() > 0.35 else 7
	if frame < 3:
		Pictures.draw(moving, "falling-leaf", at_spot + Vector2(0, 5), frame, Color(0, 0, 0, 0.4))
	Pictures.draw(moving, "falling-leaf", at_spot, frame, Color.WHITE if frame < 3 or frame > 5 else Color.WHITE.darkened(0.15 * (frame - 2)))


## Thick roots wound around each other, with a few thorns. They shrink away when cut.
func _draw_knot(cell: Vector2i, gone: float) -> void:
	Pictures.draw(moving, "root-knot", _box(cell.x, cell.y).get_center(), 0 if gone <= 0.0 else mini(4, 1 + int(gone * 4.0)))


func _draw_walls() -> void:
	super._draw_walls()
	if not in_earth(shown):
		return
	var m := walls
	for cell in _cells_in(shown):
		var b := _box(cell.x, cell.y)
		if look_at_cell(cell) == "#" and shown.id != GROVE:
			if not is_pillar(b.get_center()) and (cell.x * 5 + cell.y * 3) % 4 == 0:
				var x := b.position.x + 5 + (cell.x * 7) % 12
				m.draw_line(Vector2(x, b.position.y + 2), Vector2(x + 3, b.end.y - 3), SOIL["rock"].darkened(0.25), 2.5)
		elif shown.id == GROVE:
			if way_out(b.get_center()) == "㉗":
				_draw_root_gate(m, b)
		elif (LINKS + ENDS).contains(look_at_cell(cell)) and not shown.cells.has_point(cell + Vector2i.UP):
			_draw_arch(m, b, tile_at(cell) == "#")
	if shown.id == TREE:
		# The Giant Tree stands here. Its picture leaves the corners of these cells free.
		for cell in _cells_in(shown):
			if cell.y > shown.cells.position.y and cell.x > shown.cells.position.x and cell.x < shown.cells.end.x - 1 and cell.y < shown.cells.position.y + 4 and tile_at(cell) != ".":
				m.draw_rect(_box(cell.x, cell.y), SOIL["ground"])
	for box in stumps:
		if shown.cells.encloses(box):
			_draw_stump(m, box)


## The way into the dungeon: an old stump as wide as a house, with roots on both sides.
func _draw_root_gate(m: Node2D, b: Rect2) -> void:
	Pictures.draw(m, "rootbound-entrance", _foot(b))


## A sawn off tree, darker than the walls, so what stuns the beetles stands out.
func _draw_stump(m: Node2D, box: Rect2i) -> void:
	var b := Rect2(Vector2(box.position) * tile, Vector2(box.size) * tile)
	m.draw_rect(b, SOIL["ground"])
	Pictures.draw(m, "tree-stump-large" if box.size.x > 1 else "tree-stump-small", Vector2(b.get_center().x, b.end.y))


## Two roots leaning together over a doorway in the wall behind the room.
func _draw_arch(m: Node2D, b: Rect2, shut: bool) -> void:
	Pictures.draw(m, "root-arch", _foot(b), 1 if shut else 0)
	if shut:
		_draw_mark(m, b, Color("e8506a"))
