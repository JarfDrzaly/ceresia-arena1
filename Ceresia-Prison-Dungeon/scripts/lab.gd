extends "res://scripts/dark.gd"
## Stolzar's Labyrinth: twelve rooms under the Prism Shrine, and everything the heroes learned
## has a place in them. The Throne Stair in the middle is three rings, one inside the other: two
## keys open the first gate, two seals the second, and the stair in the middle leads down to the
## Trial Guardian, to Stolzar, and to what he becomes when the floor falls.
## The other dungeons are still here too, behind the "Start at" slider.
## The rooms are data/levels/labyrinth.txt. The numbers are on the tuning panel's last four pages.

const LabLevel = preload("res://scripts/lab_level.gd")
const LabTools = preload("res://scripts/lab_tools.gd")
const LabThing = preload("res://scripts/lab_thing.gd")
const LabHazard = preload("res://scripts/lab_hazard.gd")
const Imp = preload("res://scripts/umbragen_imp.gd")
const Captain = preload("res://scripts/possessed_captain.gd")
const TrialGuardian = preload("res://scripts/trial_guardian.gd")
const Stolzar = preload("res://scripts/stolzar.gd")
const Wyvern = preload("res://scripts/wyvern.gd")
const LabSentinel = preload("res://scripts/sentinel.gd")
const LabChecks = preload("res://scripts/lab_checks.gd")
const LAB_PAGE_NAME := "Labyrinth"
const LAB_SONG_FILE := "stolzar-labyrinth"
const LAB_START := 108
const LAST_BEFORE_L := 107
## "Start over": the way in, the room, and how much is done by then, see skip_to_lab.
const LAB_STARTS := {109: ["㋪", "LAB5", 0], 110: ["㋫", "LAB2", 0], 111: ["㋬", "LAB3", 0], 112: ["㋫", "LAB5", 1], 113: ["㋭", "LAB4", 1],
	114: ["㋰", "LAB7", 1], 115: ["㋱", "LAB11", 2], 116: ["㋮", "LAB6", 2], 117: ["㋲", "LAB8", 2], 118: ["lab_hole", "LAB5", 3],
	119: ["㋯", "LAB9", 3], 120: ["㋳", "LAB9", 4], 121: ["㋳", "LAB10", 4], 122: ["㋳", "LAB10", 4], 123: ["㋳", "LAB10", 4], 124: ["", "LAB12", 5], 125: ["", "LAB12", 5]}
const LATE_STOLZAR := 122
const FALL_START := 123          # the scene right after Stolzar
const LATE_WYVERN := 125
const LAB_PRIZES := {"LAB6": "magic", "LAB11": "heart"}
## In tiles. The three of the rings stay beaten.
const LAB_FOES := {
	"LAB5": [["kilnback", 2.5, 9], ["cobalt captain", 28.5, 7], ["cobalt golem", 24, 12.5]],
	"LAB2": [["kilnback", 12, 6.5], ["imp", 19, 4], ["cobalt imp", 19.5, 9]],
	"LAB3": [["cobalt sentinel", 24, 2.5]],
	"LAB4": [["captain", 27, 14.5]],
	"LAB7": [["cobalt shade", 5, 13.5]],
	"LAB6": [["knight", 26, 10]],
	"LAB8": [["cobalt knight", 16, 8.5]],
}
const NEEDS := {"LAB2": ["angela", 2], "LAB3": ["dani", 2], "LAB4": ["angela", 1], "LAB7": ["dani", 1], "LAB8": ["angela", 4], "LAB9": ["dani", 4]}   # who has to pay how much there
const COBALT := Color(0.62, 0.85, 1.5)
const LEAN_L := 2.0              # tiles the view goes ahead of them while the Latchline is out
const UP_VIEW := Vector2(0, -60) # how far the view goes up for Stolzar and the wyvern
const LAMP_NEAR := 1.4           # tiles from the powder

var in_void := false             # the dungeon's song is on
var in_lab: bool:
	get: return level.in_lab(screen)
var lab_things: Array = []
var hazards: Array = []
var guard: Node2D = null
var stolzar: Node2D = null
var wyvern: Node2D = null
var lab_said := ""
var lab_song := 0
var lab_tune := ""               # which boss song is on
var lean := Vector2.ZERO
var stars_heard: Array = []
var imp_t := 0.0                 # until the next Imp may attack
var won_t := 0.0                 # after the wyvern, until they are back at the gate


func _init() -> void:
	super()
	build = "Stolzar's Labyrinth 1"
	for i in SONGS.size():
		if SONGS[i][1] == LAB_SONG_FILE:
			lab_song = i


func _ready() -> void:
	super._ready()
	panel.page = F.PAGES.find(LAB_PAGE_NAME)
	if in_void:
		play_song(lab_song)   # the roads chose theirs after the first reset
	for info in _lab_list():
		var n: Node2D = LabThing.new()
		n.arena = self
		n.kind = info[0]
		n.position = info[1]
		n.room = info[2]
		n.number = info[3] if info.size() > 3 else 0
		world.add_child(n)
		lab_things.append(n)
	var args := OS.get_cmdline_user_args()
	if args.has("--lab-selftest") or args.has("--lab-shots"):
		var t := LabChecks.new()
		t.arena = self
		t.shots = args.has("--lab-shots")
		add_child(t)


## [kind, where it stands, its room, its number]
func _lab_list() -> Array:
	var out := [["switch", level.engine_switch, level.ENGINE]]
	for id in level.lab_keys:
		out.append(["key", level.lab_keys[id], id])
	for i in level.lab_braziers.size():
		out.append(["brazier", level.lab_braziers[i], level.BLIND_WALK, i])
	for id in level.lab_amulets:
		out.append([LAB_PRIZES[id], level.lab_amulets[id], id])
	for i in level.lab_gold.size():
		out.append(["gold", level.lab_gold[i], level.screen_at(level.lab_gold[i]).id, i])
	return out


func _make_level() -> Node2D:
	return LabLevel.new()


func _make_tools() -> Node2D:
	return LabTools.new()


func rebuild() -> void:
	super.rebuild()
	var list := _lab_list()
	for i in list.size():
		lab_things[i].position = list[i][1]


func has_line() -> bool:
	return super.has_line() or in_lab


func spell_open(who: String, i: int) -> bool:
	return true if in_lab else super.spell_open(who, i)


func control_list(rows: Array) -> Array:
	if not in_lab:
		return super.control_list(rows)
	var out := super.control_list(rows).filter(func(r): return r[0] != "RT" and r[0] != "LT")
	out.insert(2, ["RT", "R", "Use the tool: throw, run, light or bomb"])
	out.insert(3, ["LT", "F", "Latchline, Springheels, Lantern or Bombs"])
	return out


# --- Starting over, and going from room to room ---

func start_spot(from: int) -> Array:
	if from < LAB_START:
		return super.start_spot(mini(from, LAST_BEFORE_L))
	# By now they have everything.
	for what in ["arrows_taken", "thorn_taken", "heels_taken", "prowler_taken", "volcano_taken", "seal_open", "hole_open", "lantern_taken", "bombs_taken"]:
		level.set(what, true)
	if from == LAB_START:
		return [level.lab_in + Vector2(0, -level.tile), Vector2.UP]
	var to: Array = LAB_STARTS[from]
	level.skip_to_lab(to[2])
	if to[0] == "":
		return [level.lab_spot(level.ABOVE, Vector2(12.5, 6.0)), Vector2.UP]
	return level.arrival(to[0], Vector2.ZERO) if to[0] == "lab_hole" else level.into(to[0], to[1])


func reset() -> void:
	lab_said = ""
	won_t = 0.0
	stars_heard.clear()
	_clear_hazards()
	super.reset()
	if int(F.n("start_at")) >= LAB_START:
		for h in heroes:
			h.max_hp = mini(T.MAX_HP, h.max_hp + int(F.n("lab_slots")))
			h.max_mp = mini(T.MAX_MP, h.max_mp + int(F.n("lab_slots")))
			h.hp = h.max_hp
			h.mp = float(h.max_mp)


func _enter_screen() -> void:
	var before := screen
	var next: RefCounted = level.screen_at(lead().position)
	if in_void and next != null and next != screen and not level.in_lab(next):
		in_void = false
		tool_display.take_lab_tools(false)
		world.modulate = Color.WHITE
		if song == lab_song:
			play_song(road_song)
	super._enter_screen()
	if screen == before:
		return
	lab_said = ""
	lean = Vector2.ZERO
	_clear_hazards()
	if not in_lab:
		return
	if not in_void:
		in_void = true
		road_song = song
		play_song(lab_song)
	if before == null or not level.in_lab(before):
		tool_display.take_lab_tools(true)
	rises.clear()
	level.star_up = 0.0
	level.storm_t = 0.0
	level.thaw_all()
	was_storm = "calm"
	struck = false
	level.powder_t = -1.0
	stars_heard = effects.duplicate()
	match screen.id:
		level.TRIAL:
			if not level.trial_won:
				level.fight_on = true
				guard = _put_lab(TrialGuardian.new(), level.trial_home)
		level.BLACK_THRONE:
			if not level.stolzar_down:
				level.fight_on = true
				stolzar = _put_lab(Stolzar.new(), _tiles(12.5, 4.2))
				if int(F.n("start_at")) == LATE_STOLZAR and not level.stolzar_met:
					stolzar.hp = stolzar.full / 2
				elif int(F.n("start_at")) == FALL_START and not level.stolzar_met:
					stolzar.hp = 1
		level.ABOVE:
			if not level.wyvern_down:
				level.fight_on = true
				wyvern = _put_lab(Wyvern.new(), _tiles(12.5, -0.5))
				if int(F.n("start_at")) == LATE_WYVERN:
					wyvern.hp = wyvern.full / 2
		_:
			for i in LAB_FOES.get(screen.id, []).size():
				if not level.gone_l.has(screen.id + str(i)):
					_add_lab_foe(LAB_FOES[screen.id][i], i)
	level.lay_lab_floor()
	high = level.tall(lead().position)
	world.modulate = Color(0.82, 0.84, 1.0) if screen.id == level.BLIND_WALK else Color.WHITE
	cam.zoom = Vector2.ONE * view_size()
	_limit_view()
	if screen.id in [level.BLACK_THRONE, level.ABOVE] and level.fight_on:
		lean = UP_VIEW
		cam.position = lead().position + lean
	cam.reset_smoothing()
	_shine(0.0)


func _clear_bosses() -> void:
	super._clear_bosses()
	guard = null     # these go with the other enemies
	stolzar = null
	wyvern = null
	level.fight_on = false


func _clear_hazards() -> void:
	for n in hazards:
		n.queue_free()
	hazards.clear()


func add_hazard(kind: String, more := {}) -> Node2D:
	var n: Node2D = LabHazard.new()
	n.arena = self
	n.kind = kind
	for k in more:
		n.set(k, more[k])
	level.add_sibling(n)
	n.begin()
	hazards.append(n)
	return n


func _put_lab(n: Node2D, at: Vector2) -> Node2D:
	n.arena = self
	n.position = at
	if "home" in n:
		n.home = at
	world.add_child(n)
	n.state_t += 0.5 * slimes.size()
	slimes.append(n)
	return n


func _add_lab_foe(info: Array, i := -1) -> Node2D:
	var kind: String = info[0]
	var red := kind.begins_with("cobalt ")
	var n: Node2D
	match kind.trim_prefix("cobalt "):
		"kilnback": n = Kilnback.new()
		"captain": n = Captain.new()
		"golem": n = StoneGolem.new()
		"sentinel":
			n = LabSentinel.new()
			n.ground = "_/~w."     # it never leaves its ledge
			n.modulate = COBALT
			red = false
		"shade": n = DarkShade.new()
		"knight": n = CoilKnight.new()
		_: n = Imp.new()
	if n.has_method("set_up"):
		n.set_up(red)
	_put_lab(n, _tiles(info[1], info[2]))
	if i >= 0:
		n.set_meta("lab", screen.id + str(i))
	return n


## Losing puts them back outside the door. Only the wyvern starts over on the spot.
func _after_defeat() -> void:
	super._after_defeat()
	_clear_hazards()
	match screen.id:
		level.TRIAL:
			if not level.trial_won:
				_put_outside(level.arrival(level.STAIR, lead().position))
		level.BLACK_THRONE:
			if not level.stolzar_down:
				_put_outside(level.into(level.THRONE_DOOR, level.TRIAL))
		level.ABOVE:
			if not level.wyvern_down:
				screen = level.room(level.IRON)   # so that it counts as coming in again
				_put_outside([level.lab_spot(level.ABOVE, Vector2(12.5, 6.0)), Vector2.UP])


# --- One tick ---

func _tick_world(dt: float) -> void:
	if in_lab:
		_shine(dt)
	super._tick_world(dt)
	for n in lab_things:
		n.tick(dt)
	if not in_lab:
		return
	_show_heights(dt)
	for n in hazards.duplicate():
		n.tick(dt)
		if n.dead:
			hazards.erase(n)
			n.queue_free()
	if fade_t > 0.0 or not scene.is_empty():
		return
	imp_t -= dt
	_freeze_ahead()
	_strike_storm()
	_touch_live()
	_hear_stones()
	_burn_powder(dt)
	if won_t > 0.0:
		won_t -= dt
		if won_t <= 0.0:
			_go("lab_out")
		return
	var h := lead()
	if landing and h.z <= 0.0:
		landed_once = true
		_land(h)
		return
	if stolzar and not level.stolzar_met:
		level.stolzar_met = true
		h.cancel()
		dialogue.open("stolzar_meets", h.who)
		return
	if h.z > 0.0 or h.fall_t > 0.0 or h.down_t > 0.0 or tool_display.hooking():
		return
	_talk_of_lab(h)
	if level.springs.has(screen.id) and h.position.distance_to(level.springs[screen.id]) < FOUNTAIN_REACH:
		_drink()
	_pick_up(h)


func _pick_up(h: Node2D) -> void:
	var id: String = screen.id
	if level.lab_keys.has(id) and not level.keys_got.has(id) and h.position.distance_to(level.lab_keys[id]) < TAKE:
		level.keys_got[id] = true
		level.lay_lab_floor()
		add_fx("upgrade", h.position)
		sfx.play("upgrade")
		tool_display.report("A key of the first ring. One more opens the gate." if level.keys_got.size() < 2 else "Both keys! The first gate on the Throne Stair opens.")
	for i in level.lab_gold.size():
		if not level.gold_got.has(i) and level.screen_at(level.lab_gold[i]) == screen and h.position.distance_to(level.lab_gold[i]) < TAKE:
			level.gold_got[i] = true
			collect_drop("gold", int(F.n("lab_gold")))
	if gift == "" and level.lab_amulets.has(id) and not level.amulets_taken.has(id) and h.position.distance_to(level.lab_amulets[id]) < TAKE:
		gift = LAB_PRIZES[id]
		gift_t = 0.0
		h.cancel()
		partner().cancel()
		sfx.play("tick")
	if id == level.ENGINE and not level.engine_off and h.position.distance_to(level.engine_switch) < TAKE:
		level.engine_off = true
		level.lay_lab_floor()
		shake = maxf(shake, 4.0)
		sfx.play("knock")
		sfx.play("solved")
		tool_display.report("The engine stops. The east seal is broken!" + _seals_left())


func _seals_left() -> String:
	return " The inner ring is open." if level.both_seals() else " One seal is left. A hole opens, it leads back to the rings."


## Arrows that are on their way land on it, see lab_thing.gd.
func light_lab(i: int) -> void:
	if level.lit_l.has(i):
		return
	level.lit_l[i] = true
	sfx.play("fire")
	add_fx("upgrade", level.lab_braziers[i] + Vector2(0, -12))
	if level.west_seal():
		level.lay_lab_floor()
		sfx.play("solved")
		shake = maxf(shake, 4.0)
		tool_display.report("Three fires burn. The west seal is broken!" + _seals_left())
	else:
		var left: int = 3 - level.lit_l.size()
		tool_display.report("A flame that sticks. %d more brazier%s." % [left, "" if left == 1 else "s"])


func arrow_targets() -> Array:
	var out: Array = super.arrow_targets()
	if not in_lab:
		return out
	out = out.filter(func(s): return not ("away" in s and s.away == true))
	if screen.id == level.BLIND_WALK:
		out += lab_things.filter(func(n): return n.kind == "brazier" and not n.lit() and level.clear_shot(lead().position, n.position))
	return out


# --- Bombs and powder ---

func blast(at: Vector2) -> void:
	level.hold_powder = in_lab
	super.blast(at)
	level.hold_powder = false
	if not in_lab or screen.id != level.POWDER_ROOM or level.cell_wall.open or level.powder_t >= 0.0:
		return
	if level.powder_line.any(func(cell): return level.middle(cell).distance_to(at) < LAMP_NEAR * level.tile):
		level.powder_t = 0.0
		sfx.play("fire")


func _burn_powder(dt: float) -> void:
	if level.powder_t < 0.0 or screen.id != level.POWDER_ROOM or level.cell_wall.open:
		return
	level.powder_t += dt
	if randf() < 0.5:
		add_fx("spark", level.middle(level.powder_line.pick_random()))
	if level.powder_t < 0.6:
		return
	level.powder_t = -1.0
	level.break_wall(level.cell_wall)
	shake = maxf(shake, 7.0)
	sfx.play("slam")
	sfx.play("crack")
	sfx.play("solved")
	for cell in level.cell_wall.cells:
		add_fx("blast", level.middle(cell), {"size": 30.0})
	tool_display.report("The powder runs both ways, and both cells burst open!")


# --- Roots, stones, storm floor ---

func _hit_barriers() -> void:
	super._hit_barriers()
	if not in_lab:
		return
	for e in effects:
		if e.kind == "thorn" and not e.dead and e.t > 0.08:
			for k in level.knots_near(e.origin, T.THORN_RADIUS):
				_cut(k)


func _hear_stones() -> void:
	if screen.id != level.TRIAL:
		return
	stars_heard = stars_heard.filter(func(e): return is_instance_valid(e))
	for e in effects:
		if e.kind != "volcano" or e.t < T.STAR_START or stars_heard.has(e):
			continue
		stars_heard.append(e)
		if level.trial_won:
			level.call_stars()
			sfx.play("crack")
			shake = maxf(shake, 3.0)


# --- Heights and water ---

func _feel(h: Node2D) -> void:
	if in_lab:
		_note_height(h)
	super._feel(h)


func _settle(h: Node2D, dt: float) -> void:
	if in_lab:
		_note_height(h)
	super._settle(h, dt)
	if not in_lab or not h.swimming or h.fall_t > 0.0 or h.down_t > 0.0 or tool_display.hooking():
		return
	var push: Vector2 = level.flow_at(h.position)
	if push != Vector2.ZERO:
		h.position = collide(h.position + push * dt, h.RADIUS)


func collide(p: Vector2, r: float) -> Vector2:
	p = super.collide(p, r)
	if not in_lab:
		return p
	if screen.id == level.FLOOD and not lead().swimming:
		# The arch is too low for anyone who isn't down in the water.
		var x: float = _tiles(12, 0).x
		if p.y < _tiles(0, 4).y and p.x > x - r and p.x < x + level.tile + r:
			p.x = x - r if p.x < x + level.tile / 2.0 else x + level.tile + r
	if guard and not guard.away:
		p = _out_of(guard.position, 13.0, p)
	if wyvern and wyvern.open():
		p = _out_of(wyvern.position, 24.0, p)
	return level.push_out(p, r, "" if high else level.TALL)


func collide_enemy(p: Vector2, r: float) -> Vector2:
	return keep_big(p, "~wz" + level.TALL, r) if in_lab else super.collide_enemy(p, r)


func partner_follow(h: Node2D, dt: float) -> bool:
	while in_lab and trail.size() > 1 and trail[0]["rest"] and level.is_pit(_place(trail[0])):
		trail.pop_front()
	return super.partner_follow(h, dt)


## A hole one tile wide would hardly let anyone in if they could hold on at its rim.
func _hold_on(h: Node2D) -> bool:
	if in_lab and level.look_at_cell(level.cell_of(h.position)) == level.HOLE_L:
		return false
	return super._hold_on(h)


func start_fall(h: Node2D) -> void:
	super.start_fall(h)
	if in_lab and h == lead():
		falling = "lab_hole" if level.look_at_cell(level.cell_of(h.position)) == level.HOLE_L else ""


func _step_fade(dt: float) -> void:
	var before := fade_t
	super._step_fade(dt)
	if before > FADE and fade_t <= FADE and fade_way == "lab_hole":
		lead().modulate.a = 1.0
		lead().z = DROP_FROM
		lead().vz = 0.0
		partner().modulate.a = 0.0
		landing = true


## Says why a way is shut, once each time they come near.
func _talk_of_lab(h: Node2D) -> void:
	var near := ""
	if screen.id == level.RINGS:
		if not level.both_keys() and h.position.distance_to(_tiles(15.5, 4.0)) < DOOR_NEAR:
			near = "keys"
		elif not level.both_seals() and (h.position.distance_to(_tiles(15.5, 17.0)) < DOOR_NEAR or h.position.distance_to(_tiles(15.5, 20.0)) < DOOR_NEAR):
			near = "seals"
	if screen.id == level.TRIAL and level.trial_won and not high and h.position.distance_to(_tiles(13, 6)) < DOOR_NEAR:
		near = "stones"
	if screen.id == level.RAPIDS and not level.gates.values().is_empty() and level.tile_at(level.cell_of(_tiles(28.5, 7.5))) == "#" and h.position.distance_to(_tiles(28, 7.5)) < DOOR_NEAR:
		near = "ram"
	if near == lab_said:
		return
	lab_said = near
	match near:
		"keys": tool_display.report("Two locks. One key lies behind the west door, one behind the east door.")
		"seals": tool_display.report("Two seals, west and east. The stairs in the two corners below lead to them.")
		"stones": tool_display.report("Star stones. They rise when Star Volcano calls.")
		"ram": tool_display.report("Cracked gold. A run with the Springheels breaks it.")


# --- Pots ---

func _mp_short() -> bool:
	if not NEEDS.has(screen.id):
		return false
	var need: Array = NEEDS[screen.id]
	return heroes.any(func(h): return h.who == need[0] and h.mp < need[1])


func _bombs_short() -> bool:
	var wall: bool = screen.id == level.POWDER_ROOM and not level.cell_wall.open or screen.id == level.BLIND_WALK and not level.tomb_wall.open
	return wall and tool_display.bombs <= 0 and tool_display.bomb_left <= 0.0 and _bombs_about() == 0


func _hp_short() -> bool:
	return level.fight_on and heroes.all(func(h): return h.hp * 2 <= h.max_hp) and not drops.any(func(d): return d.kind == "health" and not d.dead)


func break_pot(p: Node2D) -> void:
	if not in_lab:
		super.break_pot(p)
		return
	p.smash()
	if _bombs_short():
		spawn_drop("bomb", p.position)
	elif level.fight_on and lead().hp * 2 <= lead().max_hp:
		spawn_drop("health", p.position)
	elif heroes.any(func(h): return h.mp < h.max_mp):
		spawn_drop("magic", p.position)
	else:
		roll_drop(p.position)


func _pots_needed() -> bool:
	if not in_lab:
		return super._pots_needed()
	return _bombs_short() or _mp_short() and not _magic_about() or _hp_short()


# --- Enemies ---

func slime_beaten(s: Node2D) -> void:
	if s != null and s == guard:
		_guard_down()
		return
	if s != null and s == stolzar:
		_stolzar_down()
		return
	if s != null and s == wyvern:
		_wyvern_down()
		return
	if in_lab and s.has_meta("lab") and screen.id == level.RINGS:
		level.gone_l[s.get_meta("lab")] = true
	var at := s.position
	super.slime_beaten(s)
	if in_lab and s is StoneGolem:
		s.fall_apart()
		for i in 5:
			add_fx("puff", at + Vector2.from_angle(i * TAU / 5.0) * 11.0, {"tint": Color(0.7, 0.68, 0.85)})


## The Trial Guardian's helpers, once.
func call_imps() -> void:
	for i in 6:
		var at := _tiles(12.5, 9.5) + Vector2.from_angle(i * TAU / 6.0) * 92.0
		var n := _add_lab_foe(["imp", 0, 0])
		n.position = at
		n.home = at
		n.state_t = 1.0 + i * 0.5
		add_fx("puff", at, {"tint": Color(0.8, 0.5, 1)})
	sfx.play("gust")
	tool_display.report("Six Imps! The Guardian hides until they are gone.")


## Whoever is left when the Guardian comes back goes.
func send_imps_off() -> void:
	for s in slimes.duplicate():
		if s is Imp:
			add_fx("puff", s.position + Vector2(0, -12), {"tint": Color(0.8, 0.5, 1)})
			slimes.erase(s)
			s.queue_free()


func imps_left() -> int:
	return slimes.filter(func(s): return s is Imp).size()


func _guard_down() -> void:
	var at: Vector2 = guard.position
	slimes.erase(guard)
	var n: Node2D = WaterFallen.new()
	n.look = guard.fallen_look()
	n.position = at
	world.add_child(n)
	fallen.append(n)
	guard.queue_free()
	guard = null
	_clear_hazards()
	for s in slimes.duplicate():
		add_fx("puff", s.position)
		slimes.erase(s)
		s.queue_free()
	level.trial_won = true
	level.fight_on = false
	level.lay_lab_floor()
	shake = 7.0
	sfx.play("slam")
	sfx.play("solved")
	for i in 3:
		spawn_drop("magic" if i < 2 else "health", at + Vector2.from_angle(i * TAU / 3.0) * 20.0)
	tool_display.report("The trial is over. Two star stones wait below the throne door.")


# --- Stolzar falls, and so does half the floor ---

func _stolzar_down() -> void:
	slimes.erase(stolzar)
	for s in slimes.duplicate():
		slimes.erase(s)
		s.queue_free()
	_clear_hazards()
	level.stolzar_down = true
	_hold_heroes()
	stolzar.kneel()
	shake = 6.0
	sfx.play("slam")
	var from: Vector2 = stolzar.position
	scene = [["for", 0.9, _face_him.bind(from, lead().position, partner().position)], ["for", 0.4], ["say", "stolzar_falls"], ["for", 1.4, _crack_floor], ["do", _drop_floor],
		["for", 1.1, _sink_him], ["for", 1.0, _rumble], ["do", _switch_rooms], ["for", 1.8, _raise_wyvern], ["say", "wyvern_rises"], ["do", _begin_wyvern]]


func _face_him(k: float, from: Vector2, a: Vector2, b: Vector2) -> void:
	stolzar.position = from.lerp(_tiles(12.5, 4.5), smoothstep(0.0, 1.0, k))
	lead().position = a.lerp(_tiles(11.8, 10.5), k)
	partner().position = b.lerp(_tiles(13.2, 10.5), k)
	for h in heroes:
		h.z = 0.0
		h.facing = Vector2.UP
	lean = lean.move_toward(UP_VIEW, 2.0)
	cam.position = lead().position + lean


func _crack_floor(k: float) -> void:
	if level.north_crack <= 0.0:
		sfx.play("crack")
	level.north_crack = maxf(k, 0.01)
	shake = maxf(shake, 3.0)


func _drop_floor() -> void:
	level.north_gone = true
	level.lay_lab_floor()
	sfx.play("slam")
	sfx.play("crack")
	shake = 10.0
	for p in pots.duplicate():
		if p.position.y < _tiles(0, 7).y:
			pots.erase(p)
			p.queue_free()
	for x in range(1, 25):
		for y in [2, 4, 6]:
			if (x + y) % 3 == 0:
				add_fx("puff", _tiles(x + 0.5, y + 0.5), {"tint": Color(0.7, 0.62, 0.85)})


func _sink_him(k: float) -> void:
	stolzar.sink = k
	shake = maxf(shake, 4.0 * (1.0 - k))


func _rumble(k: float) -> void:
	shake = maxf(shake, 1.0 + 4.0 * k)
	if k > 0.5 and lab_tune != "rumble":
		lab_tune = "rumble"
		sfx.play("gust")


## Room 12 is what is left of this one, so nobody sees the change.
func _switch_rooms() -> void:
	var off: Vector2 = level.lab_spot(level.ABOVE, Vector2.ZERO) - level.lab_spot(level.BLACK_THRONE, Vector2(0, level.BREAKS_AWAY))
	stolzar.queue_free()
	stolzar = null
	var keep := scene
	scene = []
	for h in heroes:
		h.position += off
		h.clear_ground()
	safe_spot = lead().position
	var seen := title_t
	var leaned := lean
	lab_tune = "boss-stolzar"
	_enter_screen()
	title_t = seen
	lean = leaned
	_rejoin()
	partner().modulate.a = 1.0
	partner().position = lead().position + Vector2(33, 0)
	for h in heroes:
		h.facing = Vector2.UP
	cam.position = lead().position + lean
	_limit_view()
	cam.reset_smoothing()
	wyvern.rise = 0.0
	scene = keep


func _raise_wyvern(k: float) -> void:
	if wyvern.rise <= 0.0:
		sfx.play("crack")
		sfx.play("gust")
	wyvern.rise = maxf(0.01, k)
	shake = maxf(shake, 5.0 * (1.0 - k))
	cam.position = lead().position + lean


func _begin_wyvern() -> void:
	wyvern.rise = 1.0
	wyvern.begin()
	safe_spot = lead().position


func _wyvern_down() -> void:
	slimes.erase(wyvern)
	_clear_hazards()
	level.wyvern_down = true
	level.fight_on = false
	_hold_heroes()
	wyvern.beaten()
	shake = 10.0
	sfx.play("slam")
	scene = [["for", 2.6, _wyvern_falls], ["do", _wyvern_gone], ["say", "wyvern_beaten"], ["do", _finish_lab]]


func _wyvern_falls(k: float) -> void:
	wyvern.rise = 1.0 - k * k
	shake = maxf(shake, 6.0 * (1.0 - k))
	if randf() < 0.3:
		add_fx("blast", wyvern.position + Vector2(randf_range(-60, 60), randf_range(-70, 20)), {"size": 18.0})
		sfx.play("crack")


func _wyvern_gone() -> void:
	wyvern.queue_free()
	wyvern = null
	sfx.play("solved")


func _finish_lab() -> void:
	play_jingle()
	end_words = ["Stolzar's Labyrinth is done!", "What happens next is still to be told."]
	end_t = 9.0
	won_t = 6.0


func _step_scene(dt: float) -> void:
	super._step_scene(dt)
	if not in_lab:
		return
	for n in lab_things:
		n.tick(dt)
	for n in [stolzar, wyvern]:
		if n:
			n.still(dt)


# --- Display ---

func _watch_song() -> void:
	if not in_lab:
		if lab_tune != "":
			lab_tune = ""
		super._watch_song()
		return
	var want := ""
	if guard:
		want = "boss-battle"
	elif stolzar or wyvern:
		want = "boss-stolzar"
	if want == lab_tune:
		return
	lab_tune = want
	if want != "":
		play_file(want)
	elif jingle_t <= 0.0:
		play_song(song)


## The bars fade while a hero or a boss is behind them.
func _under_hud() -> bool:
	if not in_lab:
		return super._under_hud()
	for n in [lead(), guard, stolzar, wyvern]:
		if n and (UNDER_BARS.has_point(on_screen(n.position)) or n != lead() and UNDER_BARS.has_point(on_screen(n.position + Vector2(0, -50)))):
			return true
	return false


func view_size() -> float:
	if not in_lab:
		return super.view_size()
	if screen.id in [level.TRIAL, level.BLACK_THRONE, level.ABOVE]:
		return 1.0 - F.n("view_boss") / 100.0
	return 1.0 + F.n("view_in") / 100.0


func _fit_camera() -> void:
	super._fit_camera()
	if in_lab:
		cam.zoom = Vector2.ONE * view_size()
		_limit_view()


## In the last room the view goes up past the broken edge, to the wyvern.
func _limit_view() -> void:
	if screen.id != level.ABOVE:
		return
	var box: Rect2 = level.screen_box(screen)
	cam.limit_top = int(box.position.y - 170)
	cam.limit_bottom = int(box.end.y)


func _tick_camera(dt: float) -> void:
	super._tick_camera(dt)
	if not in_lab:
		return
	var want := Vector2.ZERO
	if screen.id == level.SHAFT and tool_display.selected.x == tool_display.LATCH:
		want = lead().facing.normalized() * LEAN_L * level.tile
	elif screen.id == level.ABOVE:
		want = UP_VIEW
	elif stolzar or guard:
		# A little toward the boss, so it stays in the picture.
		want = ((stolzar if stolzar else guard).position + Vector2(0, -40) - lead().position) * 0.4
		want = want.clamp(Vector2(-60, -58), Vector2(60, 58))
	lean = lean.move_toward(want, dt * 110.0)
	cam.position += lean


func hud_extra(h: Control) -> void:
	super.hud_extra(h)
	if not in_lab:
		return
	if not tool_display.has_bombs():
		tool_display.draw_slot(h, Vector2(77, 55))
	if guard:
		_boss_bar(h, "Trial Guardian", guard)
	if stolzar and level.stolzar_met and stolzar.hp > 0:
		_boss_bar(h, "Stolzar", stolzar)
	if wyvern and wyvern.awake and scene.is_empty():
		_boss_bar(h, "Stolzar, the Wyvern", wyvern)
	if wyvern and wyvern.open():
		_point_at_head(h)


## An arrow at the edge of the picture while the head rests out of view.
func _point_at_head(h: Control) -> void:
	var view := Rect2(Vector2.ZERO, get_viewport_rect().size)
	var at := on_screen(wyvern.position + Vector2(0, -20))
	if view.grow(-10.0).has_point(at):
		return
	var spot := Vector2(14.0 if at.x < view.get_center().x else view.end.x - 14.0, clampf(at.y, 90.0, view.end.y - 30.0))
	var dir := Vector2(signf(at.x - view.get_center().x), 0)
	h.draw_circle(spot, 9.0, Color(0.05, 0.05, 0.12, 0.85))
	h.draw_colored_polygon(PackedVector2Array([spot + dir * 13.0, spot + Vector2(-dir.x * 3.0, -7), spot + Vector2(-dir.x * 3.0, 7)]), Color("ffd27a"))
