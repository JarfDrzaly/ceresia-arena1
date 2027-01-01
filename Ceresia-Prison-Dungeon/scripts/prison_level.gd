extends "res://scripts/lab_level.gd"
## Prison rooms are copied verbatim from Jared's Dec 27 draft 7 ASCII layout.
## Consecutive digits name one doorway. Separate room instances preserve both visits.
const PRISON_FILE := "res://data/levels/prison-draft7-source.txt"
const PRI_DOORS := {
	"PRI11":{"2":"Ⓐ"}, "PRI12":{"1":"Ⓐ","3":"Ⓑ"},
	"PRI13":{"2":"Ⓑ","4":"Ⓒ","5":"Ⓓ"}, "PRI14":{"3":"Ⓒ"},
	"PRI15":{"3":"Ⓓ","6":"Ⓔ"}, "PRI16":{"5":"Ⓔ"},
	"PRI21":{"2":"Ⓕ","7":"Ⓖ"}, "PRI22":{"1":"Ⓕ"},
	"PRI27":{"1":"Ⓖ","8":"Ⓗ"}, "PRI28":{"7":"Ⓗ","9":"Ⓘ"},
	"PRI29":{"8":"Ⓘ","10":"Ⓙ"}, "PRI210":{"9":"Ⓙ","11":"Ⓚ","12":"Ⓛ"},
	"PRI211":{"10":"Ⓚ","5":"Ⓜ"}, "PRI25":{"11":"Ⓜ"},
	"PRI212":{"10":"Ⓛ","13":"Ⓝ"}, "PRI213":{"12":"Ⓝ"},
}
# Fourteen unique way signs not shared with the labyrinth or manor.
const PRI_MARKS := {"S":"囚","G":"巡","$":"敵","B":"王","H":"柵","k":"鍵","!":"鉤","@":"宝","X":"鎖","¥":"跳","€":"危","£":"柄","u":"壺","?":"札","%":"泉"}
const PRI_PALETTE := {"ground":Color("747482"),"rock":Color("484552"),"drop":Color("181526"),"face":Color("32313b"),"leaf":Color("5b5660")}
var pri_patrols := {}
var pri_points := {}
var pri_foes_done := {}
var pri_key := false
var pri_gear := false
var pri_line := false
var pri_lever := false
var pri_works := false
var pri_fight := false
var pri_first_won := false
var pri_second_won := false

func parse(text: String) -> void:
	var own := PackedStringArray()
	var id := ""
	var rx := RegEx.new()
	rx.compile("[0-9]+|.")
	for line in FileAccess.get_file_as_string(PRISON_FILE).split("\n"):
		if line.begins_with("SCREEN"):
			id = line.trim_prefix("SCREEN").split("|")[0].strip_edges()
			own.append(line)
		elif not line.strip_edges().is_empty():
			var row := ""
			for m in rx.search_all(line):
				var c := m.get_string()
				row += PRI_DOORS[id].get(c, PRI_MARKS.get(c,c))
			own.append(row)
	super.parse(text + "\n" + "\n".join(own))

func in_prison(s: Screen) -> bool:
	return s != null and s.id.begins_with("PRI")

func pri_spot(id: String, p: Vector2) -> Vector2:
	return (Vector2(room(id).cells.position) + p) * tile

func _read_things() -> void:
	super._read_things()
	pri_patrols.clear()
	pri_points.clear()
	for s in screens:
		if not in_prison(s):
			continue
		pri_patrols[s.id] = []
		pri_points[s.id] = {}
		rings_here[s.id] = []
		for cell in _cells_in(s):
			var c := look_at_cell(cell)
			var at := middle(cell)
			match c:
				"巡": pri_patrols[s.id].append(at)
				"鉤": rings_here[s.id].append([HIGH_RING,at])
				"泉": springs[s.id] = at
				"壺": pots.append(["δ",at])
				"囚","敵","王","鍵","宝","鎖","柄","札","柵": pri_points[s.id][c] = at

func start_over() -> void:
	super.start_over()
	pri_foes_done.clear()
	pri_key = false
	pri_gear = false
	pri_line = false
	pri_lever = false
	pri_works = false
	pri_fight = false
	pri_first_won = false
	pri_second_won = false
	pri_lay()

func pri_lay() -> void:
	for s in screens:
		if not in_prison(s):
			continue
		for cell in _cells_in(s):
			var c := look_at_cell(cell)
			var ground := "."
			if c == "#" or c == "泉" or (c == "柵" and (s.id == "PRI12" or not pri_lever)):
				ground = "#"
			elif c == ":":
				ground = "~"
			elif PRI_DOORS[s.id].values().has(c) and way_shut(c,s.id):
				ground = "#"
			_put(cell,ground)
	redraw()

func way_shut(way: String, id: String) -> bool:
	if not id.begins_with("PRI"):
		return super.way_shut(way,id)
	match way:
		"Ⓓ": return not pri_key
		"Ⓔ": return pri_fight and id == "PRI16"
		"Ⓘ": return not pri_foes_done.has("PRI28")
		"Ⓙ": return not pri_line
		"Ⓜ": return not pri_foes_done.has("PRI211")
		"Ⓝ": return not pri_works or (pri_fight and id == "PRI213")
	return false

func way_out(p: Vector2) -> String:
	var way := super.way_out(p)
	var s := screen_at(p)
	if in_prison(s) and way_shut(way,s.id):
		return ""
	return way

func open_rings(id: String) -> Array:
	if not id.begins_with("PRI"):
		return super.open_rings(id)
	return rings_here.get(id,[]).map(func(r):return r[1])

# The ASCII labels the north bank of Ringway as stairs/elevated; the path
# stays exactly the authored floor cells. Only the ground-picture offset rises.
func rise_at(p: Vector2) -> float:
	var s:=screen_at(p)
	if s and s.id=="PRI210":
		var c:=cell_of(p)-s.cells.position
		if c.y<=1 and c.x<=8:
			return 9.0
	return super.rise_at(p)

func _colors(cell: Vector2i) -> Dictionary:
	return PRI_PALETTE if in_prison(shown) else super._colors(cell)

func _draw() -> void:
	super._draw()
	if not in_prison(shown):
		return
	_fill_outside(PRI_PALETTE["rock"])
	for cell in _cells_in(shown):
		var c := look_at_cell(cell)
		var b := _box(cell.x,cell.y)
		var at := b.get_center()
		var local:=cell-shown.cells.position
		if shown.id=="PRI210" and local.y==1 and local.x in range(1,9):
			draw_rect(b,Color("8b8493"))
			draw_rect(Rect2(b.position+Vector2(0,tile-5),Vector2(tile,5)),Color("4a4659"))
			if local.x==6:
				for step in 3:
					draw_line(b.position+Vector2(0,step*6+4),b.position+Vector2(tile,step*6+4),Color("b2a3b4"),2)
		match c:
			"鉤":
				# Existing water_things draws the approved latchline pole.
				pass
			"鍵":
				if not pri_key:
					Pictures.draw(self,"vault-key",at+Vector2(0,-8))
			"鎖":
				if not pri_line:
					draw_circle(at,8,Color("4b394d"))
					draw_arc(at,6,0,TAU,16,Color("d9ba87"),2)
			"宝":
				if not amulets_taken.has(shown.id):
					Pictures.draw(self,"heart-amulet" if shown.id=="PRI22" else "magic-amulet",at+Vector2(0,-12))
			"柄":
				draw_rect(Rect2(at-Vector2(6,4),Vector2(12,8)),Color("33343c"))
				draw_line(at,at+Vector2(6,-8) if (pri_lever if shown.id=="PRI22" else pri_works) else at+Vector2(-6,-8),Color("c4aa70"),3)
			"札":
				draw_rect(Rect2(at-Vector2(6,6),Vector2(12,9)),Color("a58b63"))
			"泉":
				draw_circle(at,10,Color("333d50"))
				draw_circle(at,8,Color("7bbed9"))
				draw_circle(at-Vector2(2,3),3,Color("ccecf2"))
			"柵":
				if solid(at):
					draw_rect(b,Color("27252d"))
					for x in range(3,24,5):
						draw_line(b.position+Vector2(x,0),b.position+Vector2(x,tile),Color("a9a1aa"),2)
			_:
				if PRI_DOORS[shown.id].values().has(c) and way_shut(c,shown.id):
					draw_rect(b,Color("241e28"))
					for x in range(3,24,5):
						draw_line(b.position+Vector2(x,0),b.position+Vector2(x,tile),Color("827784"),2)


func _draw_walls() -> void:
	super._draw_walls()
	if not shown or shown.id!="PRI213":
		return
	# The authored internal obstacles of the Paper Maze are parchment panels.
	for cell in _cells_in(shown):
		var local:=cell-shown.cells.position
		if look_at_cell(cell)!="#" or local.x in [0,shown.cells.size.x-1] or local.y in [0,shown.cells.size.y-1]:
			continue
		var b:=_box(cell.x,cell.y)
		walls.draw_rect(b,Color("514252"))
		walls.draw_rect(b.grow(-2),Color("b39ba5"))
		walls.draw_line(b.position+Vector2(3,4),b.position+Vector2(tile-3,4),Color("ddc6c2"),2)
		walls.draw_line(b.position+Vector2(tile*0.5,4),b.position+Vector2(tile*0.5,tile-3),Color("8c717c"))
