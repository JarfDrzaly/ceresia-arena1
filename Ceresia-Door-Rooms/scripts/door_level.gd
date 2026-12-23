extends "res://scripts/foundry_level.gd"
## The map of the door rooms. Adds these characters to the ones in foundry_level.gd:
##
##   0 to 9  a door (cells with the same number are one door)
##   p  pot     Q  pot with a floor plate hidden under it     b  stone     B  heavy stone
##   _  plate that needs a weight left on it                  e  an enemy appears here
##   T  the way into Tilly's workshop
##
## ROOM lines above the map say what opens each door:
##   ROOM name | left top width height | rules | in door | out door | words shown on entering
## Rules are foes (beat every enemy), step (find the plate) and weigh (leave a weight on it).

const DARK := Color("1d1a2b")
const SHUT := "X"
const OPEN := "d"
const EXTRA := "0123456789pQbB_eT"


class Room extends RefCounted:
	var id := ""
	var area := Rect2i()
	var rules := PackedStringArray()
	var way_in := -1
	var way_out := -1
	var title := ""
	var foes: Array = []          # the enemies of this room's fight
	var fighting := false
	var cleared := false
	var stepped := false
	var weighed := false
	var chimed := false           # the jingle has played for its door

	func solved() -> bool:
		for r in rules:
			if not {"foes": cleared, "step": stepped, "weigh": weighed}.get(r, false):
				return false
		return true

	func start_over() -> void:
		foes = []
		fighting = false
		cleared = false
		stepped = false
		weighed = false
		chimed = false


class Gate extends RefCounted:
	var id := 0
	var cells: Array[Vector2i] = []
	var open := true
	var slide := 1.0              # 0 shut, 1 open. Only for the picture.
	var icons := PackedStringArray()


class Plate extends RefCounted:
	var at := Vector2.ZERO
	var kind := "weigh"           # or "step"
	var down := false
	var hidden := false


var rooms: Array[Room] = []
var gates := {}                   # number: Gate
var plates: Array[Plate] = []
var props: Array = []             # [kind, spot] for everything that can be picked up
var foe_spots: Array[Vector2] = []
var workshop := Vector2.INF


func _init() -> void:
	super()
	path = "res://data/levels/door_rooms.txt"
	known = KNOWN + EXTRA
	needs = ["S", "T"]


func parse(text: String) -> void:
	rooms.clear()
	gates.clear()
	plates.clear()
	props.clear()
	foe_spots.clear()
	var map := PackedStringArray()
	for line in text.replace("\r", "").split("\n"):
		if line.begins_with("ROOM"):
			_read_room(line)
		else:
			map.append(line)
	super.parse("\n".join(map))
	for y in grid.y:
		for x in grid.x:
			_read_cell(Vector2i(x, y), rows[y][x])
	for r in rooms:
		for id in [r.way_in, r.way_out]:
			if not gates.has(id):
				problems.append("Room %s uses door %d, which is not on the map." % [r.id, id])
				push_warning(problems[-1])
		if gates.has(r.way_out):
			gates[r.way_out].icons = r.rules


func _read_room(line: String) -> void:
	var part := line.trim_prefix("ROOM").split("|")
	if part.size() < 6:
		push_warning("This ROOM line needs six parts: " + line)
		return
	var r := Room.new()
	r.id = part[0].strip_edges()
	var n := part[1].strip_edges().split(" ", false)
	r.area = Rect2i(int(n[0]), int(n[1]), int(n[2]), int(n[3]))
	r.rules = part[2].strip_edges().split(" ", false)
	r.way_in = int(part[3])
	r.way_out = int(part[4])
	r.title = part[5].strip_edges()
	rooms.append(r)


func _read_cell(cell: Vector2i, c: String) -> void:
	if not EXTRA.contains(c):
		return
	var spot := middle(cell)
	if c.is_valid_int():
		var id := int(c)
		if not gates.has(id):
			gates[id] = Gate.new()
			gates[id].id = id
		gates[id].cells.append(cell)
		_put(cell, OPEN)
		return
	match c:
		"p", "Q": props.append(["pot", spot])
		"b": props.append(["stone", spot])
		"B": props.append(["heavy", spot])
		"e": foe_spots.append(spot)
		"T":
			workshop = spot
			return
	if c == "Q" or c == "_":
		var p := Plate.new()
		p.at = spot
		p.kind = "step" if c == "Q" else "weigh"
		plates.append(p)
	_put(cell, ".")


func _put(cell: Vector2i, c: String) -> void:
	var line := rows[cell.y]
	rows[cell.y] = line.substr(0, cell.x) + c + line.substr(cell.x + 1)


func set_gate(g: Gate, open: bool) -> void:
	g.open = open
	for c in g.cells:
		_put(c, OPEN if open else SHUT)


# --- Asking about the map ---

func room_at(p: Vector2) -> Room:
	for r in rooms:
		if r.area.has_point(cell_of(p)):
			return r
	return null


func gate_middle(g: Gate) -> Vector2:
	var sum := Vector2.ZERO
	for c in g.cells:
		sum += middle(c)
	return sum / g.cells.size()


## How far a point is from the nearest edge of a door.
func gate_gap(g: Gate, p: Vector2) -> float:
	var best := INF
	for c in g.cells:
		var box := Rect2(Vector2(c) * tile, Vector2(tile, tile))
		best = minf(best, p.distance_to(p.clamp(box.position, box.end)))
	return best


## Doorways are not a place to come back to after a fall, since they can shut.
func is_safe(p: Vector2) -> bool:
	return super.is_safe(p) and not (OPEN + "T").contains(at(p))


func step(dt: float) -> void:
	for g in gates.values():
		g.slide = move_toward(g.slide, 1.0 if g.open else 0.0, dt * 6.0)
	super.step(dt)


# --- Placeholder pictures ---

func _draw_moving() -> void:
	super._draw_moving()
	for p in plates:
		if not p.hidden:
			_draw_plate(p)
	for g in gates.values():
		_draw_gate(g)


func _draw_walls() -> void:
	super._draw_walls()
	if workshop != Vector2.INF:
		_draw_workshop_door()


func _draw_plate(p: Plate) -> void:
	var m := moving
	var sunk := 2.0 if p.down else 0.0
	var tint := Color("e0b33f") if p.kind == "step" else Color("7f9fd0")
	m.draw_rect(Rect2(p.at - Vector2(11, 9), Vector2(22, 20)), DARK)
	m.draw_rect(Rect2(p.at - Vector2(10, 8 - sunk), Vector2(20, 17 - sunk)), tint.darkened(0.35))
	m.draw_rect(Rect2(p.at - Vector2(10, 8 - sunk), Vector2(20, 14)), tint.lightened(0.35) if p.down else tint)
	var c := p.at + Vector2(0, -1 + sunk)
	if p.kind == "step":
		m.draw_arc(c, 4.0, 0, TAU, 16, DARK, 1.5)
	else:
		_draw_icon("weigh", c)


func _draw_gate(g: Gate) -> void:
	var m := moving
	for i in g.cells.size():
		var b := _box(g.cells[i].x, g.cells[i].y)
		if g.slide < 1.0:
			# The slab sinks into the floor as it opens.
			var tall := tile * (1.0 - g.slide)
			var slab := Rect2(b.position + Vector2(0, tile - tall), Vector2(tile, tall))
			m.draw_rect(slab, DARK)
			m.draw_rect(slab.grow(-1.0) if tall > 3.0 else slab, Color("8a6a4a"))
			if g.slide < 0.1:
				for x in [5.0, tile - 7.0]:
					m.draw_rect(Rect2(b.position + Vector2(x, 2), Vector2(2, tile - 4)), Color("5d4430"))
				var icon := g.icons[i % g.icons.size()] if not g.icons.is_empty() else "foes"
				m.draw_circle(b.get_center(), 7.5, DARK)
				_draw_icon(icon, b.get_center(), Color("f3e6c8"))
		else:
			m.draw_rect(b, Color("8a6a4a"), false, 2.0)


## What a door waits for: a slime face, a round floor plate, or a weight.
func _draw_icon(kind: String, at: Vector2, tint := DARK) -> void:
	var m := moving
	match kind:
		"foes":
			m.draw_circle(at, 5.0, Color("4aa8e8"))
			for x in [-2.0, 2.0]:
				m.draw_circle(at + Vector2(x, -0.5), 1.1, DARK)
		"step":
			m.draw_circle(at, 5.0, Color("e0b33f"))
			m.draw_arc(at, 2.8, 0, TAU, 14, DARK, 1.2)
		_:
			m.draw_colored_polygon(PackedVector2Array([at + Vector2(-5, 4), at + Vector2(-3, -2), at + Vector2(3, -2), at + Vector2(5, 4)]), tint)
			m.draw_arc(at + Vector2(0, -3), 1.8, 0, TAU, 10, tint, 1.2)


func _draw_workshop_door() -> void:
	var m := walls
	var b := Rect2(workshop - Vector2(tile, tile) / 2.0, Vector2(tile, tile))
	m.draw_rect(b.grow(1.0), Color("7a4f2c"))
	m.draw_rect(b.grow(-2.0), Color("ffb35a"))
	m.draw_rect(Rect2(b.position + Vector2(5, 5), Vector2(tile - 10, tile - 5)), Color("ffd98a"))
	var font := ThemeDB.fallback_font
	var at := workshop + Vector2(-40, -tile * 0.5 - 5.0)
	m.draw_string_outline(font, at, "Tilly's Workshop", HORIZONTAL_ALIGNMENT_CENTER, 80, 8, 3, DARK)
	m.draw_string(font, at, "Tilly's Workshop", HORIZONTAL_ALIGNMENT_CENTER, 80, 8, Color("ffe9a8"))
