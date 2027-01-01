extends "res://scripts/light_level.gd"
## The Windom Dungeon, read from data/levels/windom_dungeon.txt and added to the others.
## Its file has its own characters:
##
##   .  floor     -  storm floor: calm, then it hums, then lightning strikes all of it     O  safe pad, also the boss platforms
##   =  live floor, on until the Ice Prowler freezes it     :  a drop     j  a spark arc over a drop, on and off
##   !  a pole for the Latchline     C  shock coil     G  gate that the frost post P opens
##   r  the lightning rod     s  its socket     X  the Ice Prowler     M  the Thunder Guardian     L  lift
##   %  fountain of clarity     @  amulet     p  pot     ?  sign
##   1 to 9, a (10)  doors     S  the way in from outside
##
## In `rows` live floor is z: it can be walked on, but it is no place to come back to.

const WINDOM_FILE := "res://data/levels/windom_dungeon.txt"
const WINDOM := "WINDOM"
const MILL := "WINDOM1"
const EYE := "WINDOM2"
const COILS := "WINDOM3"
const STORM_RUN := "WINDOM4"
const PROWLER_ROOM := "WINDOM5"
const CONDUITS := "WINDOM6"
const DYNAMO := "WINDOM7"
const FORGE_W := "WINDOM8"
const VAULT_W := "WINDOM9"
const ROD_WALK := "WINDOM10"

const WINDOM_NAMES := {"-": "ア", "O": "イ", "=": "ウ", ":": "エ", "j": "オ", "!": "カ", "C": "キ", "L": "ク", "G": "ケ", "r": "コ", "s": "サ",
	"P": "シ", "X": "ス", "M": "セ", "@": "ソ", "p": "タ"}
const WINDOM_DOORS := {
	MILL: {"S": "㋍", "2": "㋐", "4": "㋑"},
	EYE: {"1": "㋐", "3": "㋓", "6": "㋖", "a": "㋗", "7": "㋘"},
	COILS: {"4": "㋒", "2": "㋓", "5": "㋔"},
	STORM_RUN: {"1": "㋑", "3": "㋒"},
	PROWLER_ROOM: {"3": "㋔", "9": "㋕"},
	CONDUITS: {"2": "㋖"},
	DYNAMO: {"2": "㋘", "8": "㋙"},
	FORGE_W: {"7": "㋙"},
	VAULT_W: {"5": "㋕"},
	ROD_WALK: {"2": "㋗"},
}
const HUB_WAY := "㋐"            # opens for good once they stand in the hub
const PROWLER_WAY := "㋔"        # opens when the Coil Hall is won
const LIFT_DOOR := "㋘"          # opens when both cables carry power
const LIFT_WAY := "㋙"
const STORM := "ア"
const RUBBER := "イ"
const LIVE := "ウ"
const DROP_W := "エ"
const ARC := "オ"
const POLE_W := "カ"
const COIL := "キ"
const LIFT := "ク"
const GATE_W := "ケ"
const SOCKET := "サ"
const ARRIVALS_W := {
	["㋓", COILS]: [Vector2(0.8, 6.5), Vector2.RIGHT],   # on the sill, before the live floor
	["㋔", PROWLER_ROOM]: [Vector2(17.5, 9.45), Vector2.UP],
	["㋙", DYNAMO]: [Vector2(19.5, 2.3), Vector2.DOWN],
}
const ROD_SAFE := 1.6            # tiles around the rod that it keeps safe
const ZAP_TIME := 0.5            # seconds a strike shows
const HURTS := 0.22              # and how long of that it hurts
const NIGHT := {"ground": Color("9698b8"), "rock": Color("4a4a78"), "drop": Color("151a3a"), "face": Color("55557c"), "leaf": Color("a884f0")}
const SPARK := Color("c9a6ff")
const VOLT := Color("ffe36b")
## The cables on the hub's floor, cell by cell, to the lift's door.
const CABLE_ROD := [Vector2i(4, 1), Vector2i(15, 1)]
const CABLE_GUARD := [Vector2i(1, 6), Vector2i(1, 10), Vector2i(20, 10), Vector2i(20, 2), Vector2i(16, 2), Vector2i(16, 1)]

const SIDE := 5                  # tiles along a platform of the Sky Forge
const HALF := 60.0               # half of that in pixels
var forge_x := []                # where the columns and rows of the Sky Forge start, read from the map
var forge_y := []
var storm_in := Vector2.ZERO     # the way in from outside
var storm_t := 0.0               # where the storm is in its beat
var has_storm := {}              # rooms with storm floor
var live_cells := {}             # room: [cells]
var frozen := {}                 # cell: seconds left
var coils := []                  # each [middle, room]
var arcs := []                   # the cells of the spark arc
var stand_w := Vector2.ZERO      # the Ice Prowler
var post_w := Vector2.ZERO
var gate_w := Vector2i.ZERO
var rod_home := Vector2.ZERO
var socket_w := Vector2.ZERO
var guardian_w := Vector2.ZERO
var lift_box := Rect2()
var windom_amulets := {}
var rod_at := Vector2.INF        # where the rod stands, to keep the lightning off
var hall_won := false
var prowler_taken := false
var gate_w_open := false
var eye_seen := false
var rod_done := false
var conduit_done := false        # the Thunder Guardian is beaten
var ram_met := false
var ram_beaten := false
var ram_lies := Vector2.ZERO     # where the beaten ram rests
var kneels_at := Vector2.ZERO    # and where Kelsira stays, on one knee
var duel_met := false
var duel_won := false
var windom_crystal_taken := false
var forge_shut := false          # during the fights
var fans := [0.0, 0.0, 0.0, 0.0]   # how fast each wall's fan turns: north, east, south, west
var fan_turn := [0.0, 0.0, 0.0, 0.0]


func load_map() -> void:
	parse("\n".join([FileAccess.get_file_as_string(path), _renamed(FileAccess.get_file_as_string(ROOMS_FILE)),
		_renamed(FileAccess.get_file_as_string(FIRE_FILE), FIRE_DOORS, FIRE_NAMES),
		_renamed(FileAccess.get_file_as_string(EARTH_FILE), EARTH_DOORS, EARTH_NAMES),
		_renamed(FileAccess.get_file_as_string(HIDE_FILE), HIDE_DOORS, HIDE_NAMES),
		_renamed(FileAccess.get_file_as_string(WATER_FILE), WATER_DOORS, WATER_NAMES),
		_renamed(FileAccess.get_file_as_string(LIGHT_FILE), LIGHT_DOORS, LIGHT_NAMES),
		_renamed(FileAccess.get_file_as_string(WINDOM_FILE), WINDOM_DOORS, WINDOM_NAMES)]))


func in_windom(s: Screen) -> bool:
	return s != null and s.id.begins_with(WINDOM)


func _read_things() -> void:
	super._read_things()
	for d in [has_storm, live_cells, frozen, windom_amulets, coils, arcs]:
		d.clear()
	forge_x.clear()
	forge_y.clear()
	storm_in = ends.get("㋍", Vector2.ZERO)
	for s in screens:
		if not in_windom(s):
			continue
		rings_here[s.id] = []
		live_cells[s.id] = []
		var seen_here := {}
		for cell in _cells_in(s):
			var c := look_at_cell(cell)
			var spot := middle(cell)
			match c:
				"%": springs[s.id] = spot
				"ソ": windom_amulets[s.id] = spot
				"タ": pots.append(["δ", spot])
				"コ": rod_home = spot
				"シ": post_w = spot
				"ス": stand_w = spot
				"セ": guardian_w = spot
				STORM: has_storm[s.id] = true
				LIVE: live_cells[s.id].append(cell)
				ARC: arcs.append(cell)
				POLE_W:
					rings_here[s.id].append([HIGH_RING, spot])
					if s.id == FORGE_W and not forge_x.has(cell.x - SIDE / 2 - s.cells.position.x):
						forge_x.append(cell.x - SIDE / 2 - s.cells.position.x)
					if s.id == FORGE_W and not forge_y.has(cell.y - SIDE / 2 - s.cells.position.y):
						forge_y.append(cell.y - SIDE / 2 - s.cells.position.y)
				SOCKET: socket_w = spot
				GATE_W: gate_w = cell
			if seen_here.has(cell):
				continue
			if c == COIL:
				coils.append([_center(_group(cell, COIL, seen_here)), s.id])
			elif c == LIFT:
				var box := _bounds(_group(cell, LIFT, seen_here))
				lift_box = Rect2(Vector2(box.position) * tile, Vector2(box.size) * tile)


func start_over() -> void:
	super.start_over()
	storm_t = 0.0
	frozen.clear()
	rod_at = Vector2.INF
	for what in ["hall_won", "prowler_taken", "gate_w_open", "eye_seen", "rod_done", "conduit_done", "ram_met", "ram_beaten", "duel_met", "duel_won", "windom_crystal_taken", "forge_shut"]:
		set(what, false)
	still_fans()
	lay_windom_floor()


func lay_windom_floor() -> void:
	for s in screens:
		if in_windom(s):
			for cell in _cells_in(s):
				_put(cell, _windom_floor(cell, s))
	redraw()


func _windom_floor(cell: Vector2i, s: Screen) -> String:
	var c := look_at_cell(cell)
	match c:
		"#", "%", COIL, SOCKET: return "#"
		DROP_W, ARC: return "~"
		GATE_W: return "." if gate_w_open else "#"
		LIVE: return "z" if live_on(s.id) and not frozen.has(cell) else "."
	if (LINKS + ENDS).contains(c) and way_shut(c, s.id):
		return "#"
	return "."


func way_shut(way: String, id: String) -> bool:
	match way:
		HUB_WAY: return not eye_seen and id == MILL
		PROWLER_WAY: return not hall_won and id == COILS
		LIFT_DOOR: return not (rod_done and conduit_done)
		LIFT_WAY: return forge_shut and id == FORGE_W
	return super.way_shut(way, id)


## `far` counts what was done before this point: 1 the hall, 2 the Ice Prowler, 3 the hub,
## 4 the rod, 5 the Thunder Guardian, 6 the ram.
func skip_to_windom(far: int) -> void:
	hall_won = far >= 1
	prowler_taken = far >= 2
	eye_seen = far >= 3
	rod_done = far >= 4
	conduit_done = far >= 5
	ram_met = far >= 6
	ram_beaten = far >= 6
	ram_lies = platform_w(1)
	lay_windom_floor()


func arrival(way: String, from: Vector2) -> Array:
	var pair: Array = links[way]
	var to: Vector2 = pair[0] if pair[0].distance_to(from) > pair[1].distance_to(from) else pair[1]
	var s := screen_at(to)
	if s != null and s.id == FORGE_W:
		return [platform_w(7) + Vector2(0, 1.6 * tile), Vector2.UP]
	if in_windom(s) and ARRIVALS_W.has([way, s.id]):
		var spot: Array = ARRIVALS_W[[way, s.id]]
		return [(Vector2(s.cells.position) + spot[0]) * tile, spot[1]]
	return super.arrival(way, from)


## The sill between the hub and the live floor of the Coil Hall is a place to stand. Only
## its outer half leads back to the hub.
func way_out(p: Vector2) -> String:
	var way := super.way_out(p)
	if way == "㋓" and screen_at(p).id == COILS and p.x > (screen_at(p).cells.position.x + 0.4) * tile:
		return ""
	return way


## Nobody comes back to a spot that is live, or will be again.
func is_safe(p: Vector2) -> bool:
	return super.is_safe(p) and not (look_at_cell(cell_of(p)) == LIVE and live_on(screen_at(p).id))


# --- Live floor ---

## The floor of the shrine is off until the Ice Prowler is taken. The Thunder Guardian's
## wires die with it.
func live_on(id: String) -> bool:
	match id:
		PROWLER_ROOM: return prowler_taken
		CONDUITS: return not conduit_done
	return true


func freeze(cell: Vector2i) -> void:
	if not frozen.has(cell):
		_put(cell, ".")
	frozen[cell] = F.n("live_frozen")


func thaw_all() -> void:
	for cell in frozen.keys():
		frozen[cell] = 0.0
	_thaw(0.0)


func _thaw(dt: float) -> void:
	for cell in frozen.keys():
		frozen[cell] -= dt
		if frozen[cell] <= 0.0:
			frozen.erase(cell)
			_put(cell, "z" if live_on(screen_at(middle(cell)).id) else ".")


## How much of this room's live floor is frozen now, 0 to 1.
func frozen_part(id: String) -> float:
	var all: Array = live_cells.get(id, [])
	return 0.0 if all.is_empty() else all.filter(func(c): return frozen.has(c)).size() / float(all.size())


# --- The storm ---

## "calm", "hum" or "strike", and how far through it from 0 to 1.
func storm_now() -> Array:
	var calm := F.n("storm_calm")
	var hum := F.n("storm_hum")
	if storm_t < calm:
		return ["calm", storm_t / calm]
	if storm_t < calm + hum:
		return ["hum", (storm_t - calm) / hum]
	return ["strike", (storm_t - calm - hum) / ZAP_TIME]


func storm_hurts() -> bool:
	var left := storm_t - F.n("storm_calm") - F.n("storm_hum")
	return left >= 0.0 and left < HURTS


## Storm floor that the rod doesn't keep safe.
func struck_here(p: Vector2) -> bool:
	return look_at_cell(cell_of(p)) == STORM and not by_rod(p)


func by_rod(p: Vector2) -> bool:
	return rod_at != Vector2.INF and rod_at.distance_to(p) <= ROD_SAFE * tile


## The arc over the drop: "calm", "warn" or "on".
func arc_state() -> String:
	var t := fposmod(age, F.n("arc_calm") + 0.6 + F.n("arc_on"))
	return "calm" if t < F.n("arc_calm") else "warn" if t < F.n("arc_calm") + 0.6 else "on"


## Coils take turns, half of them on each beat.
func coil_state(i: int) -> String:
	var beat := F.n("coil_calm") + 0.7 + 0.45
	var t := fposmod(age + (i % 2) * beat / 2.0, beat)
	return "calm" if t < F.n("coil_calm") else "warn" if t < F.n("coil_calm") + 0.7 else "shock"


func still_fans() -> void:
	fans = [0.0, 0.0, 0.0, 0.0]


func step(dt: float) -> void:
	super.step(dt)
	if not in_windom(shown):
		return
	if has_storm.has(shown.id):
		storm_t = fmod(storm_t + dt, F.n("storm_calm") + F.n("storm_hum") + ZAP_TIME)
	if not frozen.is_empty():
		_thaw(dt)
	for i in 4:
		fan_turn[i] += dt * fans[i]


# --- The nine platforms of the Sky Forge ---

func platform_at(cell: Vector2i) -> int:
	if not in_windom(screen_at(middle(cell))):
		return super.platform_at(cell)
	var here := cell - room(FORGE_W).cells.position
	for r in 3:
		for c in 3:
			if Rect2i(forge_x[c], forge_y[r], SIDE, SIDE).has_point(here):
				return r * 3 + c
	return -1


## The Windom crystal floats beside the pole of the middle platform, so the Latchline still finds it.
func crystal_w() -> Vector2:
	return platform_w(4) + Vector2(24, 8)


func platform_w(i: int) -> Vector2:
	return (Vector2(room(FORGE_W).cells.position) + Vector2(forge_x[i % 3] + SIDE / 2.0, forge_y[i / 3] + SIDE / 2.0)) * tile


## Kelsira's leaps use this in both arenas.
func platform_mid(i: int) -> Vector2:
	return platform_w(i) if shown != null and shown.id == FORGE_W else super.platform_mid(i)


## The nearest platform to this spot.
func platform_by(p: Vector2) -> int:
	var best := 0
	for i in 9:
		if platform_w(i).distance_to(p) < platform_w(best).distance_to(p):
			best = i
	return best


# --- Pictures ---

func _colors(cell: Vector2i) -> Dictionary:
	return NIGHT if in_windom(shown) else super._colors(cell)


func _is_drop(cell: Vector2i) -> bool:
	return (DROP_W + ARC).contains(look_at_cell(cell))


func _draw() -> void:
	super._draw()
	if not in_windom(shown):
		return
	var rock: Color = NIGHT["rock"]
	if shown.id == FORGE_W:
		# High in the sky. The camera sees more than the room here.
		var sky := screen_box(shown).grow(tile * 11.0)
		for i in 24:
			var part := Rect2(sky.position + Vector2(0, sky.size.y * i / 24.0), Vector2(sky.size.x, sky.size.y / 24.0 + 1.0))
			draw_rect(part, Color("10122c").lerp(Color("3a3f78"), i / 23.0))
		for i in 46:
			var at_spot := sky.get_center() + Vector2.from_angle(i * 2.4) * Vector2(1.4, 1.1) * (60.0 + (i * 53) % 330)
			_storm_cloud(at_spot, 26.0 + (i * 7) % 24, Color(0.33, 0.34, 0.58, 0.35))
		return
	_fill_outside(rock)
	for cell in _cells_in(shown):
		var c := look_at_cell(cell)
		if c == "#":
			continue
		var b := _box(cell.x, cell.y)
		var odd := (cell.x + cell.y) % 2 == 0
		if _is_drop(cell):
			draw_rect(b, NIGHT["drop"].lightened(0.0 if odd else 0.02))
			var above := cell + Vector2i.UP
			if look_at_cell(above) != "" and not _is_drop(above):
				draw_rect(Rect2(b.position, Vector2(tile, 9)), NIGHT["face"].darkened(0.0 if look_at_cell(above) != "#" else 0.25))
				draw_rect(Rect2(b.position + Vector2(0, 9), Vector2(tile, 2)), NIGHT["face"].darkened(0.4))
			continue
		_iron(cell, b, odd)
	if shown.id == EYE:
		draw_circle(springs[EYE] + Vector2(0, 4), 62.0, NIGHT["ground"].lightened(0.12))
		draw_arc(springs[EYE] + Vector2(0, 4), 62.0, 0, TAU, 48, SPARK.darkened(0.25), 3.0)
		draw_arc(springs[EYE] + Vector2(0, 4), 50.0, 0, TAU, 48, SPARK.darkened(0.1), 1.5)


func _storm_cloud(at_spot: Vector2, big: float, tint: Color) -> void:
	for k in [[-0.8, 0.15, 0.6], [0.0, -0.1, 0.85], [0.8, 0.12, 0.65], [0.2, 0.25, 0.7]]:
		draw_circle(at_spot + Vector2(k[0], k[1]) * big, big * k[2], tint)


## Riveted plates.
func _iron(cell: Vector2i, b: Rect2, odd: bool) -> void:
	var plate: Color = NIGHT["ground"]
	draw_rect(b, plate.darkened(0.22))
	draw_rect(b.grow(-0.75), plate.lightened(0.05 if odd else 0.0))
	if (cell.x + cell.y * 3) % 4 == 0:
		for corner in [Vector2(4, 4), Vector2(20, 4), Vector2(4, 20), Vector2(20, 20)]:
			draw_circle(b.position + corner, 1.2, plate.darkened(0.3))
	elif (cell.x * 7 + cell.y * 5) % 17 == 0:
		draw_line(b.position + Vector2(5, 8), b.position + Vector2(12, 16), plate.darkened(0.2), 1.0)


func _draw_moving() -> void:
	super._draw_moving()
	if not in_windom(shown):
		return
	if shown.id == FORGE_W:
		_draw_frame()
		for i in 9:
			Pictures.draw(moving, "storm-cloud-platform-5x5", platform_w(i), (int(age * 4.0) + i) % 4, Color.WHITE, 0.0, Vector2.ONE * 1.06)
		return
	var storm: Array = storm_now()
	var calm: bool = storm[0] == "calm"
	for cell in _cells_in(shown):
		var mid := middle(cell)
		match look_at_cell(cell):
			STORM:
				var f := 0
				if storm[0] == "hum":
					f = 1 + (int(age * 10.0) + cell.x + cell.y) % 3
				elif not calm:
					f = 4 + int(age * 16.0 + cell.x) % 2
				if f > 0 and by_rod(mid):
					f = 0
				Pictures.draw(moving, "storm-floor", mid, f)
			LIVE:
				_draw_live(cell, mid)
	if rod_at != Vector2.INF and has_storm.has(shown.id):
		moving.draw_arc(rod_at, ROD_SAFE * tile, 0, TAU, 40, Color(VOLT, 0.35 if calm else 0.8), 2.0)
	for s in _pads():
		Pictures.draw(moving, "safe-pad", s)
	if shown.id == EYE:
		_draw_cable(CABLE_ROD, rod_done)
		_draw_cable(CABLE_GUARD, conduit_done)
	if shown.id == DYNAMO:
		Pictures.draw(moving, "windom-lift", lift_box.get_center(), 1 + int(age * 7.0) % 3)
		var state := arc_state()
		if state != "calm" and not arcs.is_empty():
			var f := int(age * 9.0) % 2 if state == "warn" else 2 + int(age * 14.0) % 3
			Pictures.draw(moving, "spark-arc", (middle(arcs[0]) + middle(arcs[-1])) / 2.0, f)


## An iron frame in the sky holds the five fans. There is nothing else up here.
func _draw_frame() -> void:
	var box := screen_box(shown).grow(-tile * 0.35)
	for side in [[box.position, Vector2(box.end.x, box.position.y)], [Vector2(box.end.x, box.position.y), box.end], [box.end, Vector2(box.position.x, box.end.y)], [Vector2(box.position.x, box.end.y), box.position]]:
		moving.draw_line(side[0], side[1], DARK, 13.0)
		moving.draw_line(side[0], side[1], NIGHT["rock"].lightened(0.12), 9.0)
		moving.draw_line(side[0], side[1], NIGHT["rock"].lightened(0.3), 2.0)
		var long: float = side[0].distance_to(side[1])
		for i in range(1, int(long / 40.0) + 1):
			moving.draw_circle(side[0].lerp(side[1], i * 40.0 / long), 2.5, SPARK.darkened(0.3))
	var way := door_at(LIFT_WAY, FORGE_W)
	Pictures.draw(moving, "windom-lift", way + Vector2(0, 10), 0 if forge_shut else 1 + int(age * 7.0) % 3, Color.WHITE, 0.0, Vector2.ONE * 0.75)


func _draw_live(cell: Vector2i, mid: Vector2) -> void:
	if not live_on(shown.id):
		Pictures.draw(moving, "live-floor", mid, 0, Color(0.55, 0.55, 0.62))
	elif frozen.has(cell):
		# It flickers before it is live again.
		var soon: bool = frozen[cell] < 1.0 and int(age * 10.0) % 2 == 0
		Pictures.draw(moving, "live-floor", mid, 4, Color(1.0, 0.75, 0.9) if soon else Color.WHITE)
	else:
		Pictures.draw(moving, "live-floor", mid, (int(age * 9.0) + cell.x + cell.y * 2) % 4)


## The middles of this room's pads, two by two tiles each.
func _pads() -> Array:
	var out := []
	var seen := {}
	for cell in _cells_in(shown):
		if look_at_cell(cell) == RUBBER and not seen.has(cell):
			var box := Rect2i(cell, Vector2i.ONE)
			for x in 2:
				for y in 2:
					seen[cell + Vector2i(x, y)] = true
			box.size = Vector2i(2, 2)
			out.append((Vector2(box.position) + Vector2.ONE) * tile)
	return out


func _draw_cable(corners: Array, lit: bool) -> void:
	var cells := [corners[0]]
	for i in range(1, corners.size()):
		var way: Vector2i = (corners[i] - corners[i - 1]).sign()
		while cells[-1] != corners[i]:
			cells.append(cells[-1] + way)
	var f := 1 + int(age * 8.0) % 3 if lit else 0
	for i in cells.size():
		var mid := middle(shown.cells.position + cells[i])
		var before: Vector2i = cells[i - 1] - cells[i] if i > 0 else cells[i] - cells[i + 1]
		var after: Vector2i = cells[i + 1] - cells[i] if i < cells.size() - 1 else -before
		if before == -after:
			Pictures.draw(moving, "power-cable-straight", mid, f, Color.WHITE, 0.0 if before.x == 0 else PI / 2.0)
		else:
			# The picture joins its top and right sides. Turned by quarters it joins the others.
			var turn := 0.0
			for q in 4:
				var a := Vector2i(Vector2.UP.rotated(q * PI / 2.0).round())
				var b := Vector2i(Vector2.RIGHT.rotated(q * PI / 2.0).round())
				if [a, b] in [[before, after], [after, before]]:
					turn = q * PI / 2.0
			Pictures.draw(moving, "power-cable-corner", mid, f, Color.WHITE, turn)


func _draw_walls() -> void:
	if shown != null and shown.id == FORGE_W:
		return   # open sky all around
	super._draw_walls()
	if not in_windom(shown):
		return
	var m := walls
	for cell in _cells_in(shown):
		var c := look_at_cell(cell)
		var b := _box(cell.x, cell.y)
		if c == "#":
			if look_at_cell(cell + Vector2i.DOWN) != "#":
				m.draw_rect(Rect2(b.position + Vector2(0, 12), Vector2(tile, 2)), SPARK.darkened(0.35))
			elif (cell.x * 5 + cell.y * 3) % 7 == 0:
				m.draw_line(b.position + Vector2(4, 5), b.position + Vector2(12, 5), NIGHT["rock"].lightened(0.2), 2.0)
			continue
		if c == GATE_W:
			if not gate_w_open:
				for i in 5:
					m.draw_line(b.position + Vector2(2 + i * 5, 0), b.position + Vector2(2 + i * 5, tile), DARK, 4.0)
					m.draw_line(b.position + Vector2(2 + i * 5, 0), b.position + Vector2(2 + i * 5, tile), Color("8a8fb8"), 2.0)
				m.draw_circle(b.get_center(), 5.0, DARK)
				m.draw_circle(b.get_center(), 3.5, Color("8fe3ff"))
			continue
		if not (LINKS + ENDS).contains(c) or c == "㋍":
			continue
		var shut := tile_at(cell) == "#"
		if c == LIFT_WAY:
			if shown.id == DYNAMO:
				Pictures.draw(m, "windom-boss-door", _foot(b) + Vector2(0, 2), 0, Color.WHITE, 0.0, Vector2.ONE * 0.8)
			continue
		if cell.y == shown.cells.position.y or shown.id == STORM_RUN and c == "㋒":
			Pictures.draw(m, "windom-door", _foot(b) + Vector2(0, 2), 0 if shut else 1)
		elif shut:
			m.draw_rect(b, NIGHT["rock"].darkened(0.35))
			_draw_mark(m, b, Color("e8506a"))
