extends "res://scripts/nature_level.gd"
## The Dark Dungeon, read from data/levels/dark_dungeon.txt and added to the others.
## Its file has its own characters:
##
##   .  floor     :  a drop     *  hidden floor, there only while light is on it
##   d  floor that falls away when the lantern is lifted     f  false wall, light opens it
##   ~  water, puts the lantern out     L  mothlamp     !  a pole that only catches in a mothlamp's light
##   X  the Mothlight Lantern     M  the Dark Guardian     e  painted eye
##   c  rat run     P  plate in the run     n  its fence     G  the gate that both plates open
##   %  fountain of clarity     @  amulet     g  gold     p  pot     ?  sign
##   1 to 9  doors     S  the way in from outside

const DARK_FILE := "res://data/levels/dark_dungeon.txt"
const GLOOM := "DARK"
const BLIND := "DARK1"
const SUMP := "DARK2"
const LAMP_HALL := "DARK3"
const BRIDGE_D := "DARK4"
const LANTERN_ROOM := "DARK5"
const RAT_ROOM := "DARK6"
const GALLERY := "DARK7"
const NAVE := "DARK8"
const MOTH_WELL := "DARK9"
const DARK_NAMES := {":": "가", "*": "나", "d": "다", "f": "라", "~": "마", "L": "바", "!": "사", "X": "아", "M": "자", "c": "차",
	"P": "카", "n": "타", "G": "파", "e": "하", "@": "거", "g": "너", "p": "더"}
const DARK_DOORS := {
	BLIND: {"S": "㋩", "3": "㋠"},
	SUMP: {"3": "㋡", "5": "㋥"},
	LAMP_HALL: {"1": "㋠", "2": "㋡", "4": "㋢", "6": "㋣", "7": "㋤"},
	BRIDGE_D: {"3": "㋢", "9": "㋦"},
	LANTERN_ROOM: {"2": "㋥"},
	RAT_ROOM: {"3": "㋣"},
	GALLERY: {"3": "㋤", "9": "㋧", "8": "㋨"},
	NAVE: {"7": "㋨"},
	MOTH_WELL: {"4": "㋦", "7": "㋧"},
}
const DARK_SHRINE_WAY := "㋥"         # opens when the Sump Row is won
const SHORT_WAY := "㋤"          # opens once they stand in the Eye Gallery
const EYE_WAY := "㋨"            # behind the painted eye that blinks
const GAP_D := "가"
const HIDDEN_D := "나"
const GIVES_WAY := "다"
const FALSE_WALL := "라"
const LAMP := "바"
const POLE_D := "사"
const RUN_D := "차"
const PLATE_D := "카"
const FENCE_D := "타"
const GATE_D := "파"
const EYE_D := "하"
const DIM := {"ground": Color("3b4168"), "rock": Color("232849"), "drop": Color("090b1a"), "face": Color("1a1e3c"), "leaf": Color("5a62a0")}
const WARM := Color("ffd27a")
const MOTHLIGHT := Color("a7a7fb")
const ISLANDS := [Rect2i(1, 1, 5, 5), Rect2i(23, 1, 5, 5), Rect2i(1, 13, 5, 5), Rect2i(23, 13, 5, 5)]   # the nave's corners
const MIDDLE := Rect2i(11, 7, 7, 11)

## A mothlamp on its post. It wakes near the lantern, burns for a while, and can be eaten.
class Mothlamp extends RefCounted:
	var spot := Vector2.ZERO
	var room := ""
	var left := 0.0              # seconds it still burns
	var dead := 0.0              # seconds until it can wake again
	var flicker := 0.0           # about to be eaten
	func lit() -> bool:
		return left > 0.0 and dead <= 0.0

var dark_in := Vector2.ZERO      # the way in from outside
var lamps: Array[Mothlamp] = []
var secret := {}                 # room: the cells that light changes
var shows := {}                  # cell: how clearly it shows, 0 to 1. Only for the picture.
var lights := []                 # each [middle, reach], what shines right now
var rat_run := Rect2i()
var rat_plates := []             # middles, west first
var stand_d := Vector2.ZERO      # the lantern
var guardian_d := Vector2.ZERO
var gate_d := Vector2i.ZERO
var eyes := []                   # middles of the painted eyes, the real one last
var dark_amulets := {}
var dark_gold := {}
var gold_taken := {}
var sump_won := false
var lantern_taken := false
var gate_d_open := false
var gallery_seen := false        # opens the short way back to the fountain
var guardian_down := false
var eye_open := false
var blink_t := 0.0               # while the real eye blinks
var nave_met := false
var nave_shut := false           # during the fight
var nave_fallen := false         # the floor between the islands is gone
var nave_cracks := 0.0           # above 0 while it is about to go
var moth_beaten := false
var dark_crystal_taken := false
var shine: Node2D
var shine_art: GradientTexture2D


func _init() -> void:
	super()
	shine = Node2D.new()
	var how := CanvasItemMaterial.new()
	how.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	shine.material = how
	shine.draw.connect(_draw_shine)
	add_child(shine)
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.55, 0.88, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0.62), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.2), Color(1, 1, 1, 0.0)])
	shine_art = GradientTexture2D.new()
	shine_art.gradient = ramp
	shine_art.fill = GradientTexture2D.FILL_RADIAL
	shine_art.fill_from = Vector2(0.5, 0.5)
	shine_art.fill_to = Vector2(1.0, 0.5)
	shine_art.width = 192
	shine_art.height = 192


## The rooms of this dungeon come after whatever the level below this one reads.
func parse(text: String) -> void:
	super.parse(text + "\n" + _renamed(FileAccess.get_file_as_string(DARK_FILE), DARK_DOORS, DARK_NAMES))


func in_dark(s: Screen) -> bool:
	return s != null and s.id.begins_with(GLOOM)


func _read_things() -> void:
	super._read_things()
	for d in [lamps, secret, shows, rat_plates, eyes, dark_amulets, dark_gold]:
		d.clear()
	dark_in = ends.get("㋩", Vector2.ZERO)
	for s in screens:
		if not in_dark(s):
			continue
		rings_here[s.id] = []
		secret[s.id] = []
		for cell in _cells_in(s):
			var spot := middle(cell)
			match look_at_cell(cell):
				"%": springs[s.id] = spot
				"거": dark_amulets[s.id] = spot
				"너": dark_gold[s.id] = spot
				"더": pots.append(["δ", spot])
				"아": stand_d = spot
				"자": guardian_d = spot
				GATE_D: gate_d = cell
				EYE_D: eyes.append(spot)
				POLE_D: rings_here[s.id].append([HIGH_RING, spot])
				HIDDEN_D, FALSE_WALL: secret[s.id].append(cell)
				PLATE_D: rat_plates.append(spot)
				LAMP:
					var l := Mothlamp.new()
					l.spot = spot
					l.room = s.id
					lamps.append(l)
		if s.id == RAT_ROOM:
			rat_run = Rect2i(s.cells.position + Vector2i(2, 2), Vector2i(18, 1))
	eyes.append(door_at(EYE_WAY, GALLERY))


func start_over() -> void:
	super.start_over()
	for what in ["sump_won", "lantern_taken", "gate_d_open", "gallery_seen", "guardian_down", "eye_open", "nave_met", "nave_shut", "nave_fallen", "moth_beaten", "dark_crystal_taken"]:
		set(what, false)
	gold_taken.clear()
	blink_t = 0.0
	nave_cracks = 0.0
	lights = []
	put_out()
	lay_dark_floor()


func put_out() -> void:
	for l in lamps:
		l.left = 0.0
		l.dead = 0.0
		l.flicker = 0.0


func lay_dark_floor() -> void:
	for s in screens:
		if in_dark(s):
			for cell in _cells_in(s):
				_put(cell, _dark_floor(cell, s))
	redraw()


func _dark_floor(cell: Vector2i, s: Screen) -> String:
	var c := look_at_cell(cell)
	match c:
		"#", "%", RUN_D, PLATE_D, FENCE_D, EYE_D: return "#"
		"마": return "w"
		GATE_D: return "." if gate_d_open else "#"
		GIVES_WAY: return "~" if lantern_taken else "."
		FALSE_WALL: return "." if lit_at(middle(cell)) else "#"
		GAP_D: return "." if s.id == NAVE and not nave_gone() else "~"
		HIDDEN_D: return "." if s.id == NAVE and not nave_gone() or s.id == LANTERN_ROOM and not lantern_taken or lit_at(middle(cell)) else "~"
		LAMP: return "." if s.id == NAVE else "~"
	if (LINKS + ENDS).contains(c) and way_shut(c, s.id):
		return "#"
	return "."


func nave_gone() -> bool:
	return nave_fallen and not moth_beaten


func way_shut(way: String, id: String) -> bool:
	match way:
		DARK_SHRINE_WAY: return not sump_won
		SHORT_WAY: return not gallery_seen
		EYE_WAY: return not eye_open or nave_shut and id == NAVE
	return super.way_shut(way, id)


## `far` counts what was done before this point: 1 the Sump Row, 2 the lantern, 3 the Eye
## Gallery seen, 4 the Dark Guardian and the painted eye.
func skip_to_dark(far: int) -> void:
	sump_won = far >= 1
	lantern_taken = far >= 2
	gallery_seen = far >= 3
	guardian_down = far >= 4
	eye_open = far >= 4
	lay_dark_floor()


## No place to come back to: whatever needs light, and in the nave everything but its islands.
func is_safe(p: Vector2) -> bool:
	if not super.is_safe(p):
		return false
	var c := look_at_cell(cell_of(p))
	if c in [HIDDEN_D, FALSE_WALL, GIVES_WAY]:
		return false
	return c != GAP_D


## Over hidden floor a blow doesn't push anyone. That would only be mean.
func on_secret(p: Vector2) -> bool:
	var s := screen_at(p)
	return in_dark(s) and (look_at_cell(cell_of(p)) == HIDDEN_D and (s.id != LANTERN_ROOM or lantern_taken) or s.id == NAVE and nave_gone())


## Where the crystal appears, in the middle of the middle island.
func nave_middle() -> Vector2:
	return (Vector2(room(NAVE).cells.position) + Vector2(14.5, 9.5)) * tile


## Which of the nave's islands this is: the corners 0 to 3, the middle 4, or -1.
func island_of(p: Vector2) -> int:
	var cell := cell_of(p) - room(NAVE).cells.position
	for i in 4:
		if ISLANDS[i].has_point(cell):
			return i
	return 4 if MIDDLE.has_point(cell) else -1


func island_cells(i: int) -> Array:
	var box: Rect2i = MIDDLE if i == 4 else ISLANDS[i]
	var out := []
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			out.append(room(NAVE).cells.position + Vector2i(x, y))
	return out


## Poles here only catch in a mothlamp's light.
func pole_free(r: Array, id: String) -> bool:
	if not id.begins_with(GLOOM):
		return super.pole_free(r, id)
	return lamp_light(r[1])


func platform_at(cell: Vector2i) -> int:
	return -1 if in_dark(screen_at(middle(cell))) else super.platform_at(cell)


# --- Light ---

func lamp_reach() -> float:
	return F.n("lamp_reach") * tile + 1.0


## Whether a burning mothlamp lights this spot.
func lamp_light(p: Vector2) -> bool:
	return lamps.any(func(l): return l.lit() and l.spot.distance_to(p) <= lamp_reach())


func lit_at(p: Vector2) -> bool:
	return lights.any(func(one): return p.distance_to(one[0]) <= one[1])


## The light closest to here, or INF.
func light_near(p: Vector2) -> Vector2:
	var best := Vector2.INF
	for one in lights:
		if one[0].distance_to(p) < best.distance_to(p):
			best = one[0]
	return best


func lamps_in(id: String) -> Array:
	return lamps.filter(func(l): return l.room == id)


## `lantern` is where it shines from, or INF. `near` are the heroes: a false wall never closes on them.
## Returns the lamps that woke up.
func shine_on(id: String, lantern: Vector2, near: Array, dt: float) -> Array:
	var woke := []
	lights = []
	if lantern != Vector2.INF:
		lights.append([lantern, F.n("lantern_reach") * tile])
	for l in lamps:
		if l.room != id:
			continue
		if moth_beaten and id == NAVE:
			l.left = 1.0
			l.dead = 0.0
			l.flicker = 0.0
		l.dead = maxf(0.0, l.dead - dt)
		l.left = maxf(0.0, l.left - dt)
		if l.dead <= 0.0 and lantern != Vector2.INF and lantern.distance_to(l.spot) <= F.n("lamp_wake") * tile + 1.0:
			if l.left <= 0.0:
				woke.append(l)
			l.left = F.n("lamp_burn")
		if l.lit():
			lights.append([l.spot, lamp_reach()])
	for cell in secret.get(id, []):
		var mid := middle(cell)
		var on := lit_at(mid)
		var wall := look_at_cell(cell) == FALSE_WALL
		if wall and near.any(func(p): return p.distance_to(mid) < tile * 0.95):
			on = true
		if id == LANTERN_ROOM and not lantern_taken:
			on = true
		shows[cell] = move_toward(shows.get(cell, 0.0), 1.0 if on else 0.0, dt * 7.0)
		if id == NAVE and not nave_gone():
			continue
		var want := "." if on else "#" if wall else "~"
		if tile_at(cell) != want:
			_put(cell, want)
	return woke


# --- Pictures ---

func _colors(cell: Vector2i) -> Dictionary:
	return DIM if in_dark(shown) else super._colors(cell)


func show_screen(s: Screen) -> void:
	super.show_screen(s)
	shine.visible = in_dark(s)
	modulate = Color.WHITE * F.n("dark_bright") if in_dark(s) else Color.WHITE
	modulate.a = 1.0


func step(dt: float) -> void:
	super.step(dt)
	if in_dark(shown):
		blink_t = maxf(0.0, blink_t - dt)
		shine.queue_redraw()


func _hollow(cell: Vector2i) -> bool:
	var c := look_at_cell(cell)
	if not [GAP_D, HIDDEN_D, GIVES_WAY, LAMP].has(c):
		return false
	if shown.id == NAVE:
		return c != LAMP and nave_gone()
	return shown.id != LANTERN_ROOM or lantern_taken


func _draw() -> void:
	super._draw()
	if not in_dark(shown):
		return
	_fill_outside(DIM["rock"])
	# In the nave the view shows more than the room.
	var box := screen_box(shown)
	draw_rect(Rect2(box.end.x, box.position.y - 160, 160, box.size.y + 320), DIM["rock"])
	draw_rect(Rect2(box.position.x - 160, box.end.y, box.size.x + 320, 160), DIM["rock"])
	for cell in _cells_in(shown):
		var c := look_at_cell(cell)
		if c == "#":
			continue
		var b := _box(cell.x, cell.y)
		var odd := (cell.x + cell.y) % 2 == 0
		if _hollow(cell):
			draw_rect(b, DIM["drop"].lightened(0.0 if odd else 0.012))
			var above := cell + Vector2i.UP
			if look_at_cell(above) != "" and not _hollow(above):
				draw_rect(Rect2(b.position, Vector2(tile, 9)), DIM["face"].lightened(0.06))
				draw_rect(Rect2(b.position + Vector2(0, 9), Vector2(tile, 2)), DIM["face"].darkened(0.4))
			elif (cell.x * 7 + cell.y * 13) % 11 == 0:
				draw_circle(b.get_center(), 1.0, Color(0.65, 0.65, 1, 0.12))
			continue
		if c == "마":
			draw_rect(b, Color("1a2740") if odd else Color("182338"))
			if look_at_cell(cell + Vector2i.UP) != "마":
				draw_rect(Rect2(b.position, Vector2(tile, 6)), DIM["face"].darkened(0.15))
			continue
		_slab(cell, b, odd)


func _slab(cell: Vector2i, b: Rect2, odd: bool) -> void:
	var stone: Color = DIM["ground"]
	draw_rect(b, stone.darkened(0.3))
	draw_rect(b.grow(-0.75), stone.lightened(0.04 if odd else 0.0))
	var pick := (cell.x * 7 + cell.y * 5) % 13
	if pick == 0:
		draw_polyline(PackedVector2Array([b.position + Vector2(4, 6), b.position + Vector2(10, 11), b.position + Vector2(9, 18)]), stone.darkened(0.28), 1.0)
	elif pick == 6:
		draw_circle(b.position + Vector2(16, 8), 1.3, stone.lightened(0.18))
	if shown.id == NAVE and not nave_gone() and [GAP_D, HIDDEN_D].has(look_at_cell(cell)):
		draw_rect(b.grow(-0.75), Color(0, 0, 0.1, 0.13))


func _draw_moving() -> void:
	super._draw_moving()
	if not in_dark(shown):
		return
	for cell in _cells_in(shown):
		var c := look_at_cell(cell)
		var b := _box(cell.x, cell.y)
		match c:
			HIDDEN_D:
				if shown.id not in [NAVE, LANTERN_ROOM] or shown.id == NAVE and nave_gone() or shown.id == LANTERN_ROOM and lantern_taken:
					_draw_hidden(cell, b, shows.get(cell, 0.0))
			FALSE_WALL: _draw_false_wall(cell, b, shows.get(cell, 0.0))
			"마":
				var s := sin(age * 1.2 + cell.x * 1.7 + cell.y * 2.3)
				moving.draw_line(b.get_center() + Vector2(-5 + s * 2, s * 3), b.get_center() + Vector2(4 + s * 2, s * 3), Color(0.6, 0.75, 0.9, 0.16), 1.5)
	if shown.id == NAVE and nave_cracks > 0.0:
		for cell in _cells_in(shown):
			if [GAP_D, HIDDEN_D].has(look_at_cell(cell)):
				var b := _box(cell.x, cell.y)
				var shake := Vector2(sin(age * 50.0 + cell.x), cos(age * 43.0 + cell.y)) * 1.2
				moving.draw_rect(b.grow(-1.0), Color(1, 0.3, 0.3, 0.10 + 0.10 * absf(sin(age * 9.0))))
				moving.draw_polyline(PackedVector2Array([b.position + shake + Vector2(3, 2), b.position + shake + Vector2(12, 11), b.position + shake + Vector2(8, 22)]), Color(0, 0, 0.05, 0.8), 2.0)


## Pale boards of moonlight, there only while light is on them.
func _draw_hidden(cell: Vector2i, b: Rect2, k: float) -> void:
	if k <= 0.0:
		return
	Pictures.draw(moving, "hidden-floor", b.get_center(), 3 if k >= 1.0 else clampi(int(k * 3.0), 0, 2), Color(1.55, 1.5, 1.7))
	if look_at_cell(cell + Vector2i.DOWN) == GAP_D:
		moving.draw_rect(Rect2(b.position + Vector2(0, tile), Vector2(tile, 4)), Color(0.24, 0.25, 0.46, 0.9 * k))


## In the dark it can't be told from the wall around it.
func _draw_false_wall(cell: Vector2i, b: Rect2, k: float) -> void:
	var rock: Color = DIM["rock"]
	if k > 0.0:
		var odd := (cell.x + cell.y) % 2 == 0
		moving.draw_rect(b, DIM["ground"].lightened(0.04 if odd else 0.0))
	if k < 0.3:
		moving.draw_rect(b, rock.darkened(0.12))
		moving.draw_rect(b.grow(-1.0), rock)
		if look_at_cell(cell + Vector2i.DOWN) != "#":
			moving.draw_rect(Rect2(b.position + Vector2(0, 12), Vector2(tile, 12)), rock.darkened(0.4))
			moving.draw_rect(Rect2(b.position + Vector2(0, 12), Vector2(tile, 2)), MOTHLIGHT.darkened(0.55))
	else:
		Pictures.draw(moving, "false-wall", b.get_center(), clampi(int(k * 4.0), 0, 3))
	if k > 0.2:
		for i in 3:
			var up := fposmod(age * 14.0 + i * 8.0, 24.0)
			moving.draw_circle(b.position + Vector2(5 + i * 7, 24.0 - up), 1.2, Color(MOTHLIGHT, 0.7 * k * (1.0 - up / 24.0)))


func _draw_walls() -> void:
	super._draw_walls()
	if not in_dark(shown):
		return
	var m := walls
	var rock: Color = DIM["rock"]
	for cell in _cells_in(shown):
		var c := look_at_cell(cell)
		var b := _box(cell.x, cell.y)
		match c:
			"#":
				if look_at_cell(cell + Vector2i.DOWN) != "#":
					m.draw_rect(Rect2(b.position + Vector2(0, 12), Vector2(tile, 2)), MOTHLIGHT.darkened(0.55))
				elif (cell.x * 5 + cell.y * 3) % 7 == 0:
					m.draw_line(b.position + Vector2(4, 5), b.position + Vector2(12, 5), rock.lightened(0.12), 2.0)
				continue
			EYE_D:
				_wall_face(m, b)
				continue
			RUN_D, PLATE_D:
				m.draw_rect(b, Color("2c2f4c"))
				if c == PLATE_D:
					Pictures.draw(m, "crumb-plate", b.get_center(), 1 if gate_d_open else 0)
				continue
			FENCE_D:
				m.draw_rect(b, DIM["face"])
				Pictures.draw(m, "rat-fence", b.get_center() + Vector2(0, 10), 0)
				continue
			GATE_D:
				if not gate_d_open:
					for i in 5:
						m.draw_line(b.position + Vector2(2 + i * 5, 0), b.position + Vector2(2 + i * 5, tile), DARK, 4.0)
						m.draw_line(b.position + Vector2(2 + i * 5, 0), b.position + Vector2(2 + i * 5, tile), Color("8a8fb8"), 2.0)
					_draw_mark(m, b, Color("8a7fb0"))
				continue
		if not (LINKS + ENDS).contains(c) or c == "㋩":
			continue
		var shut := tile_at(cell) == "#"
		if c == EYE_WAY and shown.id == GALLERY and shut:
			_wall_face(m, b)
			continue
		if cell.y == shown.cells.position.y:
			_dark_door(m, b, shut, c == EYE_WAY)
		elif shut:
			m.draw_rect(b, rock.darkened(0.35))
			_draw_mark(m, b, Color("e8506a"))


func _wall_face(m: Node2D, b: Rect2) -> void:
	var rock: Color = DIM["rock"]
	m.draw_rect(b, rock)
	m.draw_rect(Rect2(b.position + Vector2(0, 12), Vector2(tile, 12)), rock.darkened(0.4))
	m.draw_rect(Rect2(b.position + Vector2(0, 12), Vector2(tile, 2)), MOTHLIGHT.darkened(0.55))


func _dark_door(m: Node2D, b: Rect2, shut: bool, great: bool) -> void:
	Pictures.draw(m, "dark-boss-door" if great else "dark-door", _foot(b) + Vector2(0, 2), 0 if shut else 1, Color.WHITE, 0.0, Vector2.ONE * 0.75)


## Warm light over floor and walls. Heroes and enemies stand on top of it.
func _draw_shine() -> void:
	for i in lights.size():
		var reach: float = lights[i][1]
		var beat := 1.0 + 0.012 * sin(age * 5.0 + i * 2.0)
		var strong := 0.62
		for l in lamps_in(shown.id):
			if l.spot == lights[i][0]:
				# Unsteady before it goes out.
				strong = 0.5 if l.left > 2.5 else 0.25 + 0.25 * absf(sin(age * 9.0))
				if l.flicker > 0.0:
					strong = 0.15 + 0.45 * float(int(age * 14.0) % 2)
		if i == 0 and lantern_shakes and lights[0][1] < lamp_reach():
			strong = 0.2 + 0.5 * float(int(age * 14.0) % 2)
		var wide := reach * 1.06 * beat
		shine.draw_texture_rect(shine_art, Rect2(lights[i][0] - Vector2.ONE * wide, Vector2.ONE * wide * 2.0), false, Color(WARM, strong))
		shine.draw_arc(lights[i][0], reach, 0, TAU, 56, Color(WARM, 0.13 * strong), 1.0)


var lantern_shakes := false      # the Lamp Eater comes for it
