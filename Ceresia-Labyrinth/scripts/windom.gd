extends "res://scripts/light.gd"
## The Windom Dungeon: ten rooms in a lightning storm. The heroes run from pad to pad, find
## the Ice Prowler, freeze live floor with it, power two cables, and ride a lift up to the
## Thunder Ram with Kelsira on its back. Then she fights once more, on foot.
## The other dungeons are still here too, behind the "Start at" slider.
## The rooms are data/levels/windom_dungeon.txt. The numbers are on the tuning panel's last four pages.

const WindomLevel = preload("res://scripts/windom_level.gd")
const WindomTools = preload("res://scripts/windom_tools.gd")
const WindomThing = preload("res://scripts/windom_thing.gd")
const Rod = preload("res://scripts/lightning_rod.gd")
const Mote = preload("res://scripts/spark_mote.gd")
const Hare = preload("res://scripts/volt_hare.gd")
const CoilKnight = preload("res://scripts/coil_knight.gd")
const ThunderGuardian = preload("res://scripts/thunder_guardian.gd")
const Ram = preload("res://scripts/thunder_ram.gd")
const Duelist = preload("res://scripts/kelsira_windom.gd")
const WindomChecks = preload("res://scripts/windom_checks.gd")

const WINDOM_PAGE := 29
const WINDOM_SONG := 12
const WINDOM_START := 76
const PROWLER := 2               # its place in Angela's list of spells
## "Start over": the way in, the room, and how much is done by then, see skip_to_windom.
const WINDOM_STARTS := {77: ["㋑", "WINDOM4", 0], 78: ["㋒", "WINDOM3", 0], 79: ["㋔", "WINDOM5", 1], 80: ["㋓", "WINDOM2", 3],
	81: ["㋗", "WINDOM10", 3], 82: ["㋖", "WINDOM6", 4], 83: ["㋘", "WINDOM7", 5], 84: ["㋙", "WINDOM8", 5], 85: ["㋙", "WINDOM8", 6], 86: ["㋕", "WINDOM9", 2]}
const PROWLER_PICTURE := "res://art/shine-gets/Angela-Ice-Prowler-Shine-Get-16x9.png"
const WINDOM_PRIZES := {"WINDOM4": "heart", "WINDOM9": "magic"}
## Who waits where, [kind, x, y] in tiles.
const WINDOM_FOES := {
	"WINDOM4": [["mote", 12.5, 12.9], ["mote", 20.5, 13.2], ["red mote", 20, 8.5]],
	"WINDOM3": [["hare", 16, 3], ["hare", 18, 9]],
	"WINDOM6": [["mote", 14, 4.8], ["mote", 14, 6.2]],
	"WINDOM7": [["cobalt knight", 9, 10.8]],
}
const HALL_WAVE := [["knight", 18, 6], ["red hare", 24, 3]]
const HELP_MOTES := [Vector2(14, 4.8), Vector2(14, 6.2)]
const COIL_REACH := 34.0
const SOCKET_REACH := 40.0
const ROD_BACK := 0.7            # before a rod that fell in a drop is home again

var in_gale := false             # the dungeon's song is on
var in_storm: bool:              # in one of these rooms right now
	get: return level.in_windom(screen)
var windom_things: Array = []
var thunder: Node2D = null       # the Thunder Guardian
var ram: Node2D = null
var hall_wave := 0
var struck := false              # this strike has hit already
var was_storm := "calm"
var coil_was := []
var coil_hit := {}               # who this coil has shocked in this beat
var lift_ready := false
var lift_t := 0.0
var windom_said := ""
var rod_told := false
var plates_told := false
var back_told := false
var mote_t := 0.0                # until another mote comes to help
var windom_t := 0.0              # above 0 while the crystal's big picture shows
var rod_back_t := -1.0


func _init() -> void:
	super()
	build = "Windom Dungeon 2.1"


func _ready() -> void:
	super._ready()
	panel.page = WINDOM_PAGE
	if in_gale:
		play_song(WINDOM_SONG)   # the roads chose theirs after the first reset
	for info in _windom_list():
		var n: Node2D = WindomThing.new()
		n.arena = self
		n.kind = info[0]
		n.position = info[1]
		n.room = info[2]
		n.number = info[3] if info.size() > 3 else 0
		world.add_child(n)
		windom_things.append(n)
	var args := OS.get_cmdline_user_args()
	if args.has("--windom-selftest") or args.has("--windom-shots"):
		var t := WindomChecks.new()
		t.arena = self
		t.shots = args.has("--windom-shots")
		add_child(t)


## [kind, where it stands, its room, its number]
func _windom_list() -> Array:
	var foot := Vector2(0, level.tile / 2.0 - 2.0)
	var out := [["prowler", level.stand_w + foot, level.PROWLER_ROOM], ["post", level.post_w + foot, level.PROWLER_ROOM], ["socket", level.socket_w + foot, level.ROD_WALK],
		["crystal", level.crystal_w(), level.FORGE_W], ["ram", level.platform_w(1), level.FORGE_W], ["kneels", level.platform_w(1), level.FORGE_W]]
	for i in level.coils.size():
		out.append(["coil", level.coils[i][0] + foot, level.coils[i][1], i])
	for id in level.windom_amulets:
		out.append([WINDOM_PRIZES[id], level.windom_amulets[id], id])
	var box: Rect2 = level.screen_box(level.room(level.FORGE_W))
	var mid := box.get_center()
	for f in [[Vector2(mid.x, box.position.y - 4.0), 0], [Vector2(box.end.x + 6.0, mid.y), 1], [Vector2(mid.x - 120.0, box.end.y + 8.0), 2], [Vector2(mid.x + 120.0, box.end.y + 8.0), 2], [Vector2(box.position.x - 6.0, mid.y), 3]]:
		out.append(["fan", f[0], level.FORGE_W, f[1]])
	return out


## In the Sky Forge the poles stand a little back, so the ram and the heroes hide them.
func _water_list() -> Array:
	var out := super._water_list()
	for info in out:
		if info[0] == "pole" and level.screen_at(info[1]).id == level.FORGE_W:
			info[1] += Vector2(0, -9)
	return out


func _make_level() -> Node2D:
	return WindomLevel.new()


func _make_tools() -> Node2D:
	return WindomTools.new()


func rebuild() -> void:
	super.rebuild()
	var list := _windom_list()
	for i in list.size():
		windom_things[i].position = list[i][1]


func has_line() -> bool:
	return super.has_line() or in_storm


func spell_open(who: String, i: int) -> bool:
	return who == "angela" and i == PROWLER and level.prowler_taken or super.spell_open(who, i)


func control_list(rows: Array) -> Array:
	if not in_storm:
		return super.control_list(rows)
	var out := []
	for r in rows if rows.size() > 0 else ROAD_ROWS:
		out.append(r)
	out = super.control_list(out).filter(func(r): return r[0] != "RT")
	out.insert(2, ["RT", "R", "Latchline, or hold to run with the Springheels"])
	out.insert(3, ["LT", "F", "Latchline or Springheels"])
	return out


# --- Starting over, and going from room to room ---

func start_spot(from: int) -> Array:
	if from < WINDOM_START:
		return super.start_spot(from)
	# By now they have Flame Arrows and Rose's Thorn too.
	level.arrows_taken = true
	level.thorn_taken = true
	if from == WINDOM_START:
		return _storm_door()
	var to: Array = WINDOM_STARTS[from]
	level.skip_to_windom(to[2])
	return level.into(to[0], to[1])


func _storm_door() -> Array:
	return [level.storm_in + Vector2(0, -level.tile), Vector2.UP]


func reset() -> void:
	super.reset()
	windom_said = ""
	rod_told = false
	plates_told = false
	back_told = false
	windom_t = 0.0
	if int(F.n("start_at")) >= WINDOM_START and level.prowler_taken:
		for h in heroes:
			if h.who == "angela":
				h.spell_i = PROWLER


func _enter_screen() -> void:
	var before := screen
	var next: RefCounted = level.screen_at(lead().position)
	if in_gale and next != null and next != screen and not level.in_windom(next):
		in_gale = false
		tool_display.take_windom_tools(false)
		if song == WINDOM_SONG:
			play_song(road_song)
	super._enter_screen()
	if screen == before:
		return
	windom_said = ""
	level.rod_at = Vector2.INF
	level.still_fans()
	if not in_storm:
		return
	if not in_gale:
		in_gale = true
		road_song = song
		play_song(WINDOM_SONG)
	if before == null or not level.in_windom(before):
		tool_display.take_windom_tools(true)
	level.storm_t = 0.0
	level.thaw_all()
	was_storm = "calm"
	struck = false
	coil_was = level.coils.map(func(_c): return "calm")
	coil_hit.clear()
	lift_ready = false
	lift_t = 0.0
	rod_back_t = -1.0
	mote_t = 0.0
	hall_wave = 0
	match screen.id:
		level.EYE:
			if not level.eye_seen:
				level.eye_seen = true
				level.lay_windom_floor()
				tool_display.report("The eye of the storm. The door south opens back to the entrance.")
		level.COILS:
			if not level.hall_won:
				hall_wave = 1
				_add_windom_foes()
		level.ROD_WALK:
			if not level.rod_done:
				_lay_rod()
		level.CONDUITS:
			if not level.conduit_done:
				thunder = _put_foe(ThunderGuardian.new(), level.guardian_w)
				_add_windom_foes()
		level.FORGE_W:
			_look_at_basin()
			_start_forge()
		_:
			_add_windom_foes()


func _clear_bosses() -> void:
	super._clear_bosses()
	thunder = null   # these go with the other enemies
	ram = null
	level.forge_shut = false


func _add_windom_foes() -> void:
	for info in WINDOM_FOES.get(screen.id, []):
		_add_windom_foe(info[0], _tiles(info[1], info[2]))


func _add_windom_foe(kind: String, at: Vector2) -> Node2D:
	var n: Node2D
	match kind.get_slice(" ", kind.get_slice_count(" ") - 1):
		"mote": n = Mote.new()
		"hare": n = Hare.new()
		_: n = CoilKnight.new()
	n.set_up(kind.get_slice_count(" ") > 1)
	return _put_foe(n, at)


func _lay_rod() -> void:
	var r: Node2D = Rod.new()
	r.arena = self
	r.home = level.rod_home
	r.position = level.rod_home
	world.add_child(r)
	stones.append(r)


## The ram first, then Kelsira on foot, then the crystal.
func _start_forge() -> void:
	if level.duel_won:
		return
	level.forge_shut = true
	level.lay_windom_floor()
	if not level.ram_beaten:
		ram = _put_foe(Ram.new(), level.platform_w(1))
	else:
		_bring_duelist(4)


func _bring_duelist(i: int) -> void:
	kelsira = Duelist.new()
	kelsira.origin = _tiles(0, 0)
	_put_foe(kelsira, level.platform_w(i))


## Losing to the Thunder Guardian puts them back outside its door. Losing in the Sky Forge
## puts them at the way into the dungeon, and a beaten ram stays beaten.
func _after_defeat() -> void:
	super._after_defeat()
	if screen.id == level.CONDUITS and not level.conduit_done:
		_put_outside(level.into("㋖", level.EYE))
	elif screen.id == level.FORGE_W and not level.duel_won:
		_put_outside(_storm_door())


# --- One tick ---

func _tick_world(dt: float) -> void:
	super._tick_world(dt)
	windom_t = maxf(0.0, windom_t - dt)
	for n in windom_things:
		n.tick(dt)
	if not in_storm or fade_t > 0.0:
		return
	_carry_look(dt)
	_keep_hold(dt)
	_tick_rod(dt)
	_freeze_ahead()
	_strike_storm()
	_shock_coils()
	_touch_live()
	_watch_hall(dt)
	_help_guardian(dt)
	if screen.id == level.FORGE_W and _talk_forge():
		return
	var h := lead()
	if h.z > 0.0 or h.fall_t > 0.0 or h.down_t > 0.0 or tool_display.hooking():
		return
	_talk_of_storm(h)
	_ride_lift(h, dt)
	if level.springs.has(screen.id) and h.position.distance_to(level.springs[screen.id]) < FOUNTAIN_REACH:
		_drink()
	if screen.id == level.PROWLER_ROOM and not level.prowler_taken and h.position.distance_to(level.stand_w) < TAKE:
		_find_prowler()
	if level.windom_amulets.has(screen.id) and not level.amulets_taken.has(screen.id) and h.position.distance_to(level.windom_amulets[screen.id]) < TAKE:
		gift = WINDOM_PRIZES[screen.id]
		gift_t = 0.0
		h.cancel()
		partner().cancel()
		sfx.play("tick")
	if screen.id == level.FORGE_W and level.duel_won and not level.windom_crystal_taken and h.position.distance_to(level.crystal_w()) < TAKE:
		_take_windom_crystal(h)


func _find_prowler() -> void:
	level.prowler_taken = true
	lead_with("angela")
	var h := lead()
	h.spell_i = PROWLER
	h.mp = float(h.max_mp)
	h.cancel()
	partner().cancel()
	h.facing = Vector2.DOWN
	level.lay_windom_floor()
	sfx.play("gust")
	challenges.show_find("prowler", PROWLER_PICTURE)


# --- Freezing ---

## The Ice Prowler freezes what its front runs over: live floor and the frost post.
func _freeze_ahead() -> void:
	for e in effects:
		if e.kind != "prowler" or e.dead or e.delay > 0.0:
			continue
		var front: float = (e.position - e.origin).dot(e.dir) + 14.0
		var new_ice := false
		for cell in level.live_cells[screen.id]:
			if not level.live_on(screen.id):
				break
			var along: float = (level.middle(cell) - e.origin).dot(e.dir)
			# Every cast freezes a cell once, so the time runs from when the front was there.
			if along > -12.0 and along <= front and not e.struck.has(cell) and screen_rect().has_point(level.middle(cell)):
				e.struck.append(cell)
				level.freeze(cell)
				new_ice = true
		if new_ice and int(e.t * 60.0) % 6 == 0:
			sfx.play("ice")
		if screen.id == level.PROWLER_ROOM and not level.gate_w_open:
			var to: float = (level.post_w - e.origin).dot(e.dir)
			if to > -12.0 and to <= front and screen_rect().has_point(level.post_w):
				_open_vault_gate()


func _open_vault_gate() -> void:
	level.gate_w_open = true
	level.lay_windom_floor()
	shake = maxf(shake, 2.0)
	sfx.play("ice")
	sfx.play("solved")
	add_fx("puff", level.middle(level.gate_w), {"tint": Color(0.8, 0.97, 1)})
	tool_display.report("The post freezes over, and the gate to the north rises.")


func _touch_live() -> void:
	var h := lead()
	if h.z > 0.0 or h.fall_t > 0.0 or h.down_t > 0.0 or tool_display.hooking() or level.at(h.position) != "z":
		return
	add_fx("spark", h.position + Vector2(0, -8))
	sfx.play("fire")
	if tool_display.running():
		tool_display.stop_run(h)
	if carried:
		_send_home()
	h.hurt(int(F.n("live_damage")), Vector2.ZERO)
	h = lead()
	h.clear_ground()
	h.position = safe_spot
	h.vel = Vector2.ZERO
	h.safe_t = maxf(h.safe_t, 0.8)
	_rejoin()
	tool_display.report("The floor is live!" if not level.prowler_taken else "The floor is live! The Ice Prowler can freeze it.")


# --- Lightning ---

func _strike_storm() -> void:
	if not level.has_storm.has(screen.id):
		return
	var now: String = level.storm_now()[0]
	if now != was_storm:
		was_storm = now
		if now == "hum":
			sfx.play("ready")
		elif now == "strike":
			struck = false
			sfx.play("crack")
			sfx.play("slam")
			shake = maxf(shake, 3.0)
			_throw_bolts()
	var h := lead()
	if level.storm_hurts() and not struck and h.fall_t <= 0.0 and h.down_t <= 0.0 and h.safe_t <= 0.0 and not tool_display.hooking() and level.struck_here(h.position):
		struck = true
		h.hurt(int(F.n("storm_damage")), Vector2.ZERO)


## Some bolts to look at, where the storm floor shows. One of them hits the rod.
func _throw_bolts() -> void:
	var cells := []
	for y in range(screen.cells.position.y, screen.cells.end.y):
		for x in range(screen.cells.position.x, screen.cells.end.x):
			var mid: Vector2 = level.middle(Vector2i(x, y))
			if screen_rect().has_point(mid) and level.struck_here(mid):
				cells.append(mid)
	cells.shuffle()
	for at in cells.slice(0, 7):
		add_fx("bolt", at)
	if level.rod_at != Vector2.INF:
		add_fx("bolt", level.rod_at + Vector2(0, -44))
	var h := lead()
	if level.struck_here(h.position) and h.safe_t <= 0.0:
		add_fx("bolt", h.position)


## Coils shock whoever is close, enemies too.
func _shock_coils() -> void:
	for i in level.coils.size():
		if level.coils[i][1] != screen.id:
			continue
		var now: String = level.coil_state(i)
		if now != coil_was[i]:
			coil_was[i] = now
			coil_hit[i] = []
			if now == "shock" and level.coils[i][0].distance_to(lead().position) < level.tile * 9.0:
				sfx.play("fire")
		if now != "shock":
			continue
		var at: Vector2 = level.coils[i][0]
		var h := lead()
		if not coil_hit[i].has(h) and h.z < T.DODGE_HEIGHT and h.fall_t <= 0.0 and h.down_t <= 0.0 and h.safe_t <= 0.0 and h.position.distance_to(at) < COIL_REACH:
			coil_hit[i].append(h)
			h.hurt(int(F.n("coil_damage")), at.direction_to(h.position) * 190.0)
		for s in slimes.duplicate():
			if not coil_hit[i].has(s) and s.position.distance_to(at) < COIL_REACH + 4.0:
				coil_hit[i].append(s)
				if s.has_method("shocked"):
					s.shocked()
				s.take_hit(int(F.n("coil_foes")), at.direction_to(s.position) * 150.0)


# --- The rod ---

func _tick_rod(dt: float) -> void:
	level.rod_at = Vector2.INF
	for s in stones:
		s.tick(dt)
		if s.state == "rest":
			level.rod_at = s.position
			if screen.id == level.ROD_WALK and not level.rod_done and s.position.distance_to(level.socket_w) < 30.0:
				_fit_rod(s)
				return
	if rod_back_t > 0.0:
		rod_back_t -= dt
		if rod_back_t <= 0.0:
			for s in stones:
				s.go_home()
			tool_display.report("The rod is back where you found it.")


## It fell into the drop.
func stone_in_slag(at: Vector2) -> void:
	if not in_storm:
		super.stone_in_slag(at)
		return
	add_fx("puff", at)
	sfx.play("lost")
	rod_back_t = ROD_BACK


## In front of the socket, X fits it in.
func _use_carried(h: Node2D) -> void:
	if in_storm and screen.id == level.ROD_WALK and h.z <= 0.0 and h.position.distance_to(level.socket_w) < SOCKET_REACH:
		var r := carried
		carried = null
		h.carry = ""
		_fit_rod(r)
		return
	super._use_carried(h)


## A drop is no place to set the rod down.
func _put_spot(h: Node2D, s: Node2D) -> Vector2:
	if not in_storm:
		return super._put_spot(h, s)
	for turn in [0.0, PI / 4.0, -PI / 4.0, PI / 2.0, -PI / 2.0, PI]:
		var q: Vector2 = h.position + h.facing.rotated(turn) * 17.0
		if _clear_for(q, s):
			return q
	return Vector2.INF


func _fit_rod(r: Node2D) -> void:
	stones.erase(r)
	r.queue_free()
	level.rod_at = Vector2.INF
	level.rod_done = true
	level.lay_windom_floor()
	add_fx("bolt", level.socket_w + Vector2(0, -40))
	add_fx("upgrade", level.socket_w)
	shake = maxf(shake, 4.0)
	sfx.play("crack")
	sfx.play("solved")
	tool_display.report("The rod feeds the first cable!" if not level.conduit_done else "Both cables carry power! The lift runs, north of the hub.")


# --- Rooms ---

func _watch_hall(dt: float) -> void:
	if hall_wave == 0 or not slimes.is_empty():
		return
	if hall_wave == 1:
		hall_wave = 2
		wave_t = NEXT_WAVE
	elif wave_t > 0.0:
		wave_t -= dt
		if wave_t <= 0.0:
			for info in HALL_WAVE:
				var s := _add_windom_foe(info[0], _tiles(info[1], info[2]))
				add_fx("bolt", s.position)
			sfx.play("crack")
			shake = maxf(shake, 3.0)
	else:
		hall_wave = 0
		level.hall_won = true
		level.lay_windom_floor()
		sfx.play("solved")
		tool_display.report("The hall is quiet. The door to the north opens.")


## A new Spark Mote comes for each one that is gone, after a while.
func _help_guardian(dt: float) -> void:
	if not thunder:
		return
	var motes := slimes.filter(func(s): return s is Mote)
	if motes.size() >= 2:
		mote_t = F.n("guard_motes")
		return
	mote_t -= dt
	if mote_t <= 0.0:
		mote_t = F.n("guard_motes")
		var at := _tiles(HELP_MOTES[0].x, HELP_MOTES[0].y)
		for v in HELP_MOTES:
			if _tiles(v.x, v.y).distance_to(lead().position) > at.distance_to(lead().position):
				at = _tiles(v.x, v.y)
		_add_windom_foe("mote", at)
		add_fx("spark", at)


## They have to step off before it takes them again.
func _ride_lift(h: Node2D, dt: float) -> void:
	if screen.id != level.DYNAMO:
		return
	if not level.lift_box.grow(-6.0).has_point(h.position):
		if not level.lift_box.has_point(h.position):
			lift_ready = true
		lift_t = 0.0
		return
	if not lift_ready:
		return
	if lift_t == 0.0:
		sfx.play("ready")
	lift_t += dt
	if lift_t > 0.7:
		sfx.play("gust")
		_go(level.LIFT_WAY)


## The boss door in the lift's wall only marks it. Standing on the lift is what counts.
func _talk_of_storm(h: Node2D) -> void:
	var near := ""
	for way in [level.HUB_WAY, level.PROWLER_WAY, level.LIFT_DOOR]:
		var at: Vector2 = level.door_at(way, screen.id)
		if at != Vector2.INF and level.way_shut(way, screen.id) and at.distance_to(h.position) < DOOR_NEAR:
			near = way
	if screen.id == level.PROWLER_ROOM and not level.gate_w_open and level.middle(level.gate_w).distance_to(h.position) < DOOR_NEAR:
		near = "gate"
	if screen.id == level.ROD_WALK and not level.rod_done and not carried and level.socket_w.distance_to(h.position) < SOCKET_REACH:
		near = "socket"
	if near == windom_said:
		return
	windom_said = near
	match near:
		"": return
		"gate": tool_display.report("A frosty gate. A post with the same mark sparks far to the west.")
		"socket": tool_display.report("A socket for a lightning rod.")
		level.HUB_WAY: tool_display.report("Barred from the other side.")
		level.PROWLER_WAY: tool_display.report("Shut while the hall is not quiet.")
		level.LIFT_DOOR:
			var left := int(not level.rod_done) + int(not level.conduit_done)
			tool_display.report("The lift is behind this door. %s no power yet." % ("Its two cables carry" if left == 2 else "One of its cables carries"))


# --- Pots with magic ---

func break_pot(p: Node2D) -> void:
	if not in_storm or not heroes.any(func(h): return h.mp < h.max_mp):
		super.break_pot(p)
		return
	p.smash()
	spawn_drop("magic", p.position)


## Angela can't pay for the Ice Prowler.
func _pots_needed() -> bool:
	if not in_storm:
		return super._pots_needed()
	return level.prowler_taken and not _magic_about() and heroes.any(func(h): return h.who == "angela" and h.mp < T.SPELLS["angela"][PROWLER]["cost"])


# --- Enemies ---

func coil_guarded() -> void:
	if not plates_told:
		plates_told = true
		tool_display.report("The plates turn the blow. The coil on its back is bare.")


func slime_beaten(s: Node2D) -> void:
	if s != thunder or thunder == null:
		super.slime_beaten(s)
		return
	slimes.erase(s)
	thunder = null
	var n: Node2D = WaterFallen.new()
	n.look = s.fallen_look()
	n.position = s.position
	world.add_child(n)
	fallen.append(n)
	s.queue_free()
	for other in slimes.duplicate():
		add_fx("spark", other.position)
		slimes.erase(other)
		other.queue_free()
	level.conduit_done = true
	level.lay_windom_floor()
	shake = 6.0
	sfx.play("slam")
	sfx.play("solved")
	tool_display.report("The Thunder Guardian falls. The second cable is live!" if not level.rod_done else "Both cables carry power! The lift runs, north of the hub.")


# --- The Sky Forge ---

## True while someone talks.
func _talk_forge() -> bool:
	if ram and not level.ram_met:
		level.ram_met = true
		lead().cancel()
		dialogue.open("kelsira_ram", lead().who)
		return true
	if kelsira and not level.duel_met and kelsira.ready_to_talk():
		level.duel_met = true
		lead().cancel()
		dialogue.open("kelsira_duel", lead().who)
		return true
	return false


func ram_guarded() -> void:
	if not shield_told:
		shield_told = true
		tool_display.report("Kelsira's shield covers the front. Strike from the side or behind!")


func ram_falls() -> void:
	shake = 7.0
	sfx.play("slam")
	sfx.play("solved")
	level.still_fans()
	tool_display.report("The Thunder Ram goes down!")


## The ram lies still, and Kelsira gets up where she landed.
func ram_gone(at: Vector2, she_at: int) -> void:
	level.ram_beaten = true
	level.ram_lies = at
	slimes.erase(ram)
	ram.queue_free()
	ram = null
	_bring_duelist(she_at)


func shield_struck() -> void:
	if not in_storm:
		super.shield_struck()
	elif not shield_told or ram == null and not back_told:
		shield_told = true
		back_told = true
		tool_display.report("Her shield turns it away. Wait until she throws it!")


## Called by Kelsira once she has knelt for a moment. She stays where she is.
func kelsira_yields() -> void:
	var mid: Vector2 = level.platform_w(level.platform_by(kelsira.position))
	level.kneels_at = kelsira.position if mid != level.platform_w(4) else mid + Vector2(26, -22)
	slimes.erase(kelsira)
	kelsira.queue_free()
	kelsira = null
	level.duel_won = true
	level.forge_shut = false
	level.lay_windom_floor()
	add_fx("upgrade", level.platform_w(4))
	sfx.play("solved")
	tool_display.report("The storm is over. Something shines on the middle platform.")


func _take_windom_crystal(h: Node2D) -> void:
	level.windom_crystal_taken = true
	add_fx("upgrade", h.position)
	play_jingle()
	h.cancel()
	partner().cancel()
	h.facing = Vector2.DOWN
	windom_t = SHOWS
	end_words = ["You got the Windom crystal!", "The Windom Dungeon is done, and so is this test."]
	end_t = 8.0


## The wind of the fans carries everyone in the arena, in the air too.
func _settle(h: Node2D, dt: float) -> void:
	super._settle(h, dt)
	if not ram or h.fall_t > 0.0 or h.down_t > 0.0 or tool_display.hooking():
		return
	var push: Vector2 = ram.wind()
	if push != Vector2.ZERO:
		h.position = collide(h.position + push * dt, h.RADIUS)


# --- Display ---

func _fit_camera() -> void:
	super._fit_camera()
	if in_storm and screen.id == level.FORGE_W and cam.zoom.x < 1.0:
		_look_at_basin()


## The Sky Forge is taller than the screen, so there the view goes up and down with them.
func _look_at_basin() -> void:
	super._look_at_basin()
	if in_storm and screen.id == level.FORGE_W:
		var box: Rect2 = level.screen_box(screen)
		cam.limit_top = int(box.position.y - 62.0)
		cam.limit_bottom = int(box.end.y + 46.0)
		cam.reset_smoothing()


func hud_extra(h: Control) -> void:
	super.hud_extra(h)
	if not in_storm:
		return
	tool_display.draw_slot(h, Vector2(77, 55))
	if thunder:
		_boss_bar(h, "Thunder Guardian", thunder)
	if ram:
		_boss_bar(h, "Thunder Ram", ram)
	if kelsira and not level.duel_won:
		_boss_bar(h, "Kelsira", kelsira)
	if windom_t > 0.0:
		var clear := clampf(minf(windom_t, SHOWS - windom_t) / 0.4, 0.0, 1.0)
		var mid := Vector2(240, 86)
		h.draw_circle(mid, 44.0, Color(0.1, 0.1, 0.2, 0.55 * clear))
		h.draw_circle(mid, 40.0, Color(0.85, 0.7, 1, 0.25 * clear))
		Pictures.draw(h, "windom-detail", mid + Vector2(0, 36), int(windom_t * 6.0) % 4, Color(1, 1, 1, clear), 0.0, Vector2.ONE * 1.5)
