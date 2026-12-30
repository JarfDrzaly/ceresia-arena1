extends "res://scripts/earth_level.gd"
## The Bandit Hideout, read from data/levels/bandit_hideout.txt and added to the others.
## Its file has its own characters:
##
##   .  floor     :  a drop     o  what is left of the rope bridge     ?  sign     D  straw dummy
##   h  hay     *  hay with the floor plate under it     u  a crate to carry     H  the gate the plate opens
##   @  an amulet     p  pot     b  bunk bed     t  table     %  fountain of clarity     k  where the key drops
##   A  the giant heap with the Aurora Crystal on top     C  an empty cage
##   L  Lookout     M  Mound Mole     V  Cave Bat     S  Slinger     K  Clubber
##   G  a heap of gold     g  loose coins to pick up
##   1 to 9  doors, numbered by the room they lead to     S in the first room  the way in from outside

const HIDE_FILE := "res://data/levels/bandit_hideout.txt"
const HIDE := "HIDE"
const CAVE_MOUTH := "HIDE1"
const HALL := "HIDE2"
const STORE := "HIDE3"
const ROPES := "HIDE4"
const BUNKS := "HIDE5"
const NOOK := "HIDE6"
const VAULT := "HIDE7"
const PASSAGE := "HIDE8"
const HOARD := "HIDE9"

## What this file's characters are called once they are in the grid with the others.
const HIDE_NAMES := {"o": "ⓧ", "D": "ⓓ", "h": "ⓗ", "*": "ⓟ", "u": "ⓤ", "H": "ⓖ", "@": "ⓐ", "p": "ⓞ", "b": "ⓑ", "t": "ⓣ",
	"k": "ⓚ", "C": "ⓒ", "A": "ⓠ", "L": "ⓛ", "M": "ⓜ", "V": "ⓥ", "S": "ⓢ", "K": "ⓦ", "G": "ⓨ", "g": "ⓩ"}
const HIDE_DOORS := {
	CAVE_MOUTH: {"S": "㉟", "2": "㉘", "3": "㉙", "4": "㉚"},
	HALL: {"1": "㉘", "5": "㉜", "6": "㉝", "7": "㉞"},
	STORE: {"1": "㉙"},
	ROPES: {"1": "㉚", "5": "㉛"},
	BUNKS: {"4": "㉛", "2": "㉜"},
	NOOK: {"2": "㉝"},
	VAULT: {"2": "㉞", "8": "㊱"},
	PASSAGE: {"7": "㊱", "9": "㊲"},
	HOARD: {"8": "㊲"},
}
const BRIDGE_DOOR := "㉚"        # shut in the first room until the Guard Hall is won
const BUNK_DOOR := "㉛"          # both shut inside the Bunkhouse during the fight
const HALL_DOOR := "㉜"          # and this one also from the hall's side until then
const BANNER_DOOR := "㉝"        # always open, but a banner hangs over it
const VAULT_DOOR := "㉞"         # needs the key, and shut inside during the last stand
const SECRET_DOOR := "㊱"         # looks like bare rock in the vault until the last stand is won
const HIDE_FOES := "ⓛⓜⓥⓢⓦ"
const CAVE := {"ground": Color("8c7a63"), "rock": Color("5a4a41"), "drop": Color("14110f"), "face": Color("463830"), "leaf": Color("6f5d45")}
const DUGOUT := {"ground": Color("8f7450"), "rock": Color("4f4038"), "drop": Color("14110f"), "face": Color("463830"), "leaf": Color("a58447")}
const WOOD := Color("9a7148")

var hide_foes: Array = []        # [kind, spot]
var hide_amulets := {}           # room: where its amulet is
var hay: Array[Vector2] = []
var crates: Array[Vector2] = []
var plate := Vector2.ZERO        # hay lies on it at first
var hide_gate := Vector2.ZERO
var dummy := Vector2.ZERO
var bunk_beds: Array[Rect2] = []
var tables: Array[Rect2] = []
var key_spot := Vector2.ZERO
var cages: Array[Rect2] = []
var hoard := Rect2()             # the giant heap
var old_bridge := Vector2.ZERO
var way_in := Vector2.ZERO
var heaps: Array[Vector2] = []
var coins: Array[Vector2] = []

var cleared := {}                # room: true once its enemies are beaten
var gate_up := false
var plate_down := false
var plate_bare := false          # the hay on it is gone
var has_key := false
var key_out := false             # it lies in the Bunkhouse
var vault_open := false
var vault_shut := false          # during the last stand
var aurora_taken := false
var coins_taken := {}            # spot: true


func load_map() -> void:
	parse("\n".join([FileAccess.get_file_as_string(path), _renamed(FileAccess.get_file_as_string(ROOMS_FILE)),
		_renamed(FileAccess.get_file_as_string(FIRE_FILE), FIRE_DOORS, FIRE_NAMES),
		_renamed(FileAccess.get_file_as_string(EARTH_FILE), EARTH_DOORS, EARTH_NAMES),
		_renamed(FileAccess.get_file_as_string(HIDE_FILE), HIDE_DOORS, HIDE_NAMES)]))


func in_hideout(s: Screen) -> bool:
	return s != null and s.id.begins_with(HIDE)


func _read_things() -> void:
	super._read_things()
	for list in [hide_foes, hay, crates, bunk_beds, tables, heaps, coins, cages]:
		list.clear()
	hide_amulets.clear()
	way_in = ends.get("㉟", Vector2.ZERO)
	var seen := {}
	for s in screens:
		if not in_hideout(s):
			continue
		for cell in _cells_in(s):
			var c := look_at_cell(cell)
			var at_spot := middle(cell)
			match c:
				"%": springs[s.id] = at_spot
				"ⓐ": hide_amulets[s.id] = at_spot
				"ⓗ": hay.append(at_spot)
				"ⓨ": heaps.append(at_spot)
				"ⓩ": coins.append(at_spot)
				"ⓤ": crates.append(at_spot)
				"ⓖ": hide_gate = at_spot
				"ⓓ": dummy = at_spot
				"ⓚ": key_spot = at_spot
				"ⓞ": pots.append([c, at_spot])
				"ⓟ":
					plate = at_spot
					hay.append(at_spot)
			if HIDE_FOES.contains(c):
				hide_foes.append([c, at_spot])
			if seen.has(cell) or not "ⓑⓣⓒⓧⓠ".contains(c):
				continue
			var box := _bounds(_group(cell, c, seen))
			var room_box := Rect2(Vector2(box.position) * tile, Vector2(box.size) * tile)
			match c:
				"ⓑ": bunk_beds.append(room_box)
				"ⓣ": tables.append(room_box)
				"ⓒ": cages.append(room_box)
				"ⓠ": hoard = room_box
				"ⓧ": old_bridge = room_box.get_center()


func start_over() -> void:
	super.start_over()
	cleared.clear()
	gate_up = false
	plate_down = false
	plate_bare = false
	has_key = false
	key_out = false
	vault_open = false
	vault_shut = false
	aurora_taken = false
	coins_taken.clear()
	lay_hideout_floor()


func lay_hideout_floor() -> void:
	for s in screens:
		if in_hideout(s):
			for cell in _cells_in(s):
				_put(cell, _hide_floor(cell, s.id))
	redraw()


func _hide_floor(cell: Vector2i, id: String) -> String:
	var c := look_at_cell(cell)
	match c:
		":": return "~"
		"#", "%", "ⓑ", "ⓣ", "ⓓ", "ⓨ", "ⓒ", "ⓠ": return "#"
		"ⓖ": return "." if gate_up else "#"
	return "#" if door_shut(c, id) else "."


## Whether this door is shut as seen from this room.
func door_shut(c: String, id: String) -> bool:
	match [c, id]:
		[BRIDGE_DOOR, CAVE_MOUTH]: return not cleared.has(HALL)
		[BUNK_DOOR, BUNKS], [HALL_DOOR, BUNKS], [HALL_DOOR, HALL]: return not cleared.has(BUNKS)
		[VAULT_DOOR, HALL]: return not vault_open
		[VAULT_DOOR, VAULT]: return vault_shut
		[SECRET_DOOR, VAULT]: return not cleared.has(VAULT)
	return false


## Where this way out is in this room.
func door_at(way: String, id: String) -> Vector2:
	for at_spot in links[way]:
		if screen_at(at_spot).id == id:
			return at_spot
	return Vector2.INF


## Everything done that comes before this room, for starting in the middle.
func skip_to_hide(id: String) -> void:
	var order := [CAVE_MOUTH, HALL, STORE, ROPES, BUNKS, NOOK, VAULT, PASSAGE, HOARD]
	if order.find(id) >= 3:
		cleared[HALL] = true
	if order.find(id) >= 5:
		cleared[ROPES] = true
		cleared[BUNKS] = true
		vault_open = true
	if id in [PASSAGE, HOARD]:
		cleared[VAULT] = true
	lay_hideout_floor()


func win_room(id: String) -> void:
	cleared[id] = true
	if id == BUNKS:
		key_out = true
	elif id == VAULT:
		vault_shut = false
	lay_hideout_floor()


func set_gate(up: bool) -> void:
	gate_up = up
	lay_hideout_floor()


func open_vault() -> void:
	vault_open = true
	lay_hideout_floor()


func shut_vault(on: bool) -> void:
	vault_shut = on
	lay_hideout_floor()


# --- Pictures ---

func _colors(cell: Vector2i) -> Dictionary:
	if not in_hideout(shown):
		return super._colors(cell)
	return DUGOUT if shown.id in [HALL, STORE, BUNKS] else CAVE


func _draw() -> void:
	super._draw()
	if not in_hideout(shown):
		return
	_fill_outside(CAVE["rock"])
	for cell in _cells_in(shown):
		var b := _box(cell.x, cell.y)
		var c := look_at_cell(cell)
		var colors := _colors(cell)
		var odd := (cell.x + cell.y) % 2 == 0
		if tile_at(cell) == "~" or c == "#" or (c == SECRET_DOOR and tile_at(cell) == "#"):
			continue
		if shown.id == BUNKS:
			_draw_boards(cell)
			continue
		if tile_at(cell) == "#" or c == "ⓧ":
			draw_rect(b, colors["drop"].lightened(0.0 if odd else 0.02) if c == "ⓧ" else colors["ground"].lightened(0.05 if odd else 0.0))
			continue
		if shown.id == HOARD:
			_draw_glint(cell)
			continue
		# Pebbles and scratches, so the floor isn't bare.
		if (cell.x * 7 + cell.y * 5) % 9 == 0:
			for i in 3:
				draw_circle(b.position + Vector2(5 + (i * 7 + cell.x * 3) % 14, 6 + (i * 5 + cell.y * 7) % 13), 1.6 - 0.3 * i, colors["face"].lightened(0.15))
		elif (cell.x * 5 + cell.y * 11) % 13 == 0:
			draw_line(b.position + Vector2(5, 15), b.position + Vector2(14, 12), colors["ground"].darkened(0.14), 1.0)
		elif shown.id == STORE and (cell.x * 3 + cell.y * 7) % 8 == 0:
			for i in 3:
				var foot := b.position + Vector2(4 + i * 6, 14 + (i * 5) % 6)
				draw_line(foot, foot + Vector2(5, -2 + i), colors["leaf"].lightened(0.2), 1.0)
	if shown.id == ROPES:
		Pictures.draw(self, "rope-bridge", old_bridge)
	if shown.id == STORE and plate_bare:
		Pictures.draw(self, "floor-plate", plate, 1 if plate_down else 0)


## Coins that rolled away from the heaps.
func _draw_glint(cell: Vector2i) -> void:
	var b := _box(cell.x, cell.y)
	for i in 1 + (cell.x * 5 + cell.y * 3) % 3:
		var spot := b.position + Vector2(4 + (i * 9 + cell.x * 7 + cell.y * 3) % 17, 5 + (i * 7 + cell.y * 11 + cell.x) % 15)
		draw_rect(Rect2(spot + Vector2(-1.5, -0.5), Vector2(3, 2)), Color("7a4a1c"))
		draw_rect(Rect2(spot + Vector2(-1.5, -1), Vector2(3, 1.5)), Color("f2c14a"))


## Floor boards, so that it is clear why no mole comes up here.
func _draw_boards(cell: Vector2i) -> void:
	var b := _box(cell.x, cell.y)
	draw_rect(b, WOOD.darkened(0.35))
	for k in 3:
		draw_rect(Rect2(b.position + Vector2(0, k * 8.0 + 0.5), Vector2(tile, 7.0)), WOOD.darkened(0.05 * ((k + cell.y * 3) % 2)))
		if (cell.x + k) % 3 == 0:
			var x := b.position.x + (k * 7 + cell.y * 5) % 20 + 2.0
			draw_line(Vector2(x, b.position.y + k * 8.0 + 0.5), Vector2(x, b.position.y + k * 8.0 + 7.5), WOOD.darkened(0.35), 1.0)


func _draw_walls() -> void:
	super._draw_walls()
	if not in_hideout(shown):
		return
	var m := walls
	for cell in _cells_in(shown):
		var c := look_at_cell(cell)
		var way := (LINKS + ENDS).contains(c)
		if not way:
			continue
		var b := _box(cell.x, cell.y)
		var shut := tile_at(cell) == "#"
		if shut and c == SECRET_DOOR:
			continue
		var north := not shown.cells.has_point(cell + Vector2i.UP)
		if c == SECRET_DOOR and shown.id == VAULT:
			_draw_way_in(m, b, 11.0, 30.0)
		elif c == VAULT_DOOR and shown.id == HALL:
			if vault_open:
				_draw_way_in(m, b, 12.0, 30.0)
			else:
				Pictures.draw(m, "vault-door", _foot(b))
		elif north or shut:
			if shut and not north:
				m.draw_rect(b, _colors(cell)["rock"].darkened(0.35))
			Pictures.draw(m, "plank-door", _foot(b), 0 if shut else 1)
