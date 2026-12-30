extends "res://scripts/dark.gd"
## Lady Aurora's secret manor. It rises from the shore of Mirror Lake once the crown is whole.
## Three halls with three paintings each: every painting is a room that asks for something an
## earlier dungeon taught, and hands out a key. Three keys open the stairs. Lady Aurora waits on
## the roof and fights with all eight colors of the crystals.
## The other dungeons are still here too, behind the "Start at" slider.
## The rooms are data/levels/secret_manor.txt. The numbers are on the tuning panel's last pages.

const ManorLevel = preload("res://scripts/manor_level.gd")
const ManorTools = preload("res://scripts/manor_tools.gd")
const ManorThing = preload("res://scripts/manor_thing.gd")
const Captain = preload("res://scripts/manor_captain.gd")
const Cobalt = preload("res://scripts/cobalt_foes.gd")
const Aurora = preload("res://scripts/lady_aurora.gd")
const ManorChecks = preload("res://scripts/manor_checks.gd")

const MANOR_PAGE_NAME := "Secret Manor"
const MANOR_START := 130         # Mirror Lake, then 131 to 144 are rooms 1 to 14
const AURORA_LATE := 145         # her last stretch
const EAST_WOODS := 5            # the halls' and the lake's song
## Each painting plays the song of the dungeon it comes from.
const MANOR_SONGS := {"MANOR2": 8, "MANOR3": 6, "MANOR4": 7, "MANOR6": 9, "MANOR7": 10, "MANOR8": 11, "MANOR10": 12, "MANOR11": 13, "MANOR12": 15}
const KNOT_BACK := 6.0           # seconds until cut roots are back
const WHIRL_REACH := 1.4         # tiles
const WHIRL_TIME := 0.8          # seconds a swimmer has left beside one
const CREST := 30                # pieces of the crown
## Magic that a painting can't be done without: [who, how much].
const NEEDS := {"MANOR2": ["angela", 1], "MANOR3": ["dani", 1], "MANOR7": ["dani", 2], "MANOR10": ["angela", 4], "MANOR11": ["dani", 4]}
const KEY_FIGHTS := ["MANOR2", "MANOR3", "MANOR7", "MANOR8", "MANOR10", "MANOR12"]

var in_manor: bool:              # in one of these rooms right now
	get: return level.in_manor(screen)
var in_east_woods := false       # one of the manor's songs is on
var manor_things: Array = []
var captains: Array = []
var aurora: Node2D = null
var foes_here := false           # this painting's enemies came
var manor_said := ""
var gates_told := {}
var pans_shown := {}             # what the view showed from afar already
var whirl_t := 0.0
var portrait_seen := false
var manor_song := -1
var pan_from := Vector2.ZERO


func _init() -> void:
	super()
	build = "Secret Manor 1.1"


func _ready() -> void:
	super._ready()
	panel.page = F.PAGES.find(MANOR_PAGE_NAME)
	if in_east_woods:
		manor_song = -1
		_choose_manor_song()   # the roads chose theirs after the first reset
	for info in _manor_list():
		var n: Node2D = ManorThing.new()
		n.arena = self
		n.kind = info[0]
		n.position = info[1]
		n.room = info[2]
		n.number = info[3] if info.size() > 3 else 0
		world.add_child(n)
		manor_things.append(n)
	var args := OS.get_cmdline_user_args()
	if args.has("--manor-selftest") or args.has("--manor-shots"):
		var t := ManorChecks.new()
		t.arena = self
		t.shots = args.has("--manor-shots")
		add_child(t)


## [kind, where it stands, its room, its number]
func _manor_list() -> Array:
	var foot := Vector2(0, level.tile / 2.0 - 2.0)
	var out := [["brazier", level.brazier_m + foot, level.FROST_P], ["portrait", level.portrait, level.BLANK], ["mirror", Vector2.ZERO, level.LAMP_P, 0], ["mirror", Vector2.ZERO, level.LAMP_P, 1],
		["bows", roof_middle(), level.ROOF], ["spark", Vector2.ZERO, level.KILN_P]]
	for id in level.key_at:
		out.append(["key", level.key_at[id], id])
	for i in level.gold_m.size():
		out.append(["gold", level.gold_m[i], level.BLANK, i])
	return out


func roof_middle() -> Vector2:
	return (Vector2(level.room(level.ROOF).cells.position) + Vector2(11.0, 5.0)) * level.tile


func _make_level() -> Node2D:
	return ManorLevel.new()


func _make_tools() -> Node2D:
	return ManorTools.new()


func rebuild() -> void:
	super.rebuild()
	var list := _manor_list()
	for i in list.size():
		manor_things[i].position = list[i][1]


func has_line() -> bool:
	return super.has_line() or in_manor


func spell_open(who: String, i: int) -> bool:
	return in_manor or super.spell_open(who, i)


func control_list(rows: Array) -> Array:
	if not in_manor:
		return super.control_list(rows)
	var out: Array = super.control_list(ROAD_ROWS.duplicate()).filter(func(r): return r[0] != "RT")
	out.insert(2, ["RT", "R", "Use the tool: hold to run, throw the line, set a bomb"])
	out.insert(3, ["LT", "F", "Springheels, Latchline, bombs or lantern"])
	return out


# --- Starting over, and going from room to room ---

func start_spot(from: int) -> Array:
	if from < MANOR_START:
		return super.start_spot(mini(from, 107))
	# By now they have everything there is.
	for what in ["arrows_taken", "thorn_taken", "heels_taken", "bombs_taken", "prowler_taken", "volcano_taken", "lantern_taken"]:
		level.set(what, true)
	if from == MANOR_START:
		return [level.road_m + Vector2(0, level.tile * 1.5), Vector2.DOWN]
	var n := mini(from - MANOR_START, 13 if from == AURORA_LATE else 14)
	level.skip_to_manor(n)
	var id: String = level.MANOR + str(n)
	return level.into(level.LAKE_WAY if n == 1 else level.STAIRS_1 if n == 5 else level.STAIRS_2 if n == 9 else level.ROOF_WAY if n == 13 else level.BLANK_WAY if n == 14 else level.WAY_OF[id], id)


func reset() -> void:
	manor_said = ""
	gates_told.clear()
	pans_shown.clear()
	portrait_seen = false
	whirl_t = 0.0
	manor_song = -1
	super.reset()
	if int(F.n("start_at")) < MANOR_START:
		return
	for h in heroes:
		h.max_hp = int(F.n("manor_slots"))
		h.hp = h.max_hp
		h.max_mp = h.max_hp
		h.mp = float(h.max_mp)
	tool_display.bombs = tool_display.capacity()
	if in_manor:
		_ready_spell()


func _enter_screen() -> void:
	var before := screen
	var next: RefCounted = level.screen_at(lead().position)
	if in_east_woods and next != null and next != screen and not level.in_manor(next):
		in_east_woods = false
		tool_display.take_manor_tools(false)
		world.modulate = Color.WHITE
		play_song(road_song)
	super._enter_screen()
	if screen == before:
		return
	for c in captains:
		c.queue_free()
	captains.clear()
	foes_here = false
	manor_said = ""
	whirl_t = 0.0
	if not in_manor:
		return
	if not in_east_woods:
		in_east_woods = true
		road_song = song
		manor_song = -1
	if before == null or not level.in_manor(before):
		tool_display.take_manor_tools(true)
	if level.WAY_OF.has(screen.id):
		level.set_room(screen.id)
	was_storm = "calm"
	struck = false
	level.rod_at = Vector2.INF
	level.star_up = 0.0
	answered.clear()
	rises.clear()
	high = false
	golem_told.clear()
	for r in remains:
		r.queue_free()
	remains.clear()
	world.modulate = Color(0.72, 0.75, 1.0) if screen.id == level.LAMP_P else Color.WHITE
	if screen.id == level.LAKE:
		level.crown_lit = CREST if level.manor_up else mini(CREST, int(F.n("manor_crown")))
	_ready_spell()
	_bring_manor_foes()
	level.lay_manor(screen.id)
	cam.zoom = Vector2.ONE * view_size()
	_fit_camera()
	cam.position = lead().position
	cam.reset_smoothing()
	_shine(0.0)
	_choose_manor_song()


## The spell this painting is about is already chosen, so nobody has to turn through them first.
func _ready_spell() -> void:
	var want: Dictionary = {level.ROOT_P: {"angela": THORN}, level.FROST_P: {"dani": ARROWS}, level.TIDE_P: {"dani": INFERNO}, level.STORM_P: {"angela": PROWLER},
		level.GOLEM_P: {"dani": VOLCANO}}.get(screen.id, {})
	for h in heroes:
		if want.has(h.who):
			h.spell_i = want[h.who]


func _bring_manor_foes() -> void:
	match screen.id:
		level.ROOT_P: _add_nature_foe("cobalt beetle", _tiles(19.5, 6.5))
		level.FROST_P: _put_foe(Cobalt.Frost.new(), _tiles(21.5, 6.5))
		level.KILN_P: _put_foe(Cobalt.Kiln.new(), _tiles(15.5, 10.5))
		level.TIDE_P: _put_foe(Cobalt.Shell.new(), _tiles(24.5, 6.5))
		level.CLOUD_P: _put_foe(Cobalt.Choir.new(), _tiles(21.5, 6.5))
		level.STORM_P: _add_windom_foe("cobalt knight", _tiles(24.5, 6.5))
		level.GOLEM_P:
			_add_nature_foe("cobalt golem", _tiles(5.5, 7.5))
			_add_nature_foe("cobalt golem", _tiles(16.5, 7.5))
		level.CHAIN_P: _post_captains()
		level.ROOF: _start_aurora()
	foes_here = not slimes.is_empty()


func _post_captains() -> void:
	for c in captains:
		c.queue_free()
	captains.clear()
	for info in [[1.6, 13.0, 9.0, 1.0], [14.0, 26.4, 24.0, -1.0]]:
		var c: Node2D = Captain.new()
		c.arena = self
		c.from_x = _tiles(info[0], 0).x
		c.to_x = _tiles(info[1], 0).x
		c.position = _tiles(info[2], 2.3)
		c.side = info[3]
		world.add_child(c)
		captains.append(c)


func _start_aurora() -> void:
	level.rims_lit = 0
	level.slick = false
	level.ring_on = false
	level.pole_up = false
	if level.aurora_beaten:
		level.rims_lit = 8
		return
	level.roof_shut = true
	aurora = _put_foe(Aurora.new(), roof_middle())
	if int(F.n("start_at")) == AURORA_LATE:
		aurora.to_last()


func _clear_bosses() -> void:
	super._clear_bosses()
	if aurora:
		aurora.clear()
	aurora = null                # she goes with the other enemies
	level.roof_shut = false


## Losing to Lady Aurora puts them back in the Solar, with the stairs still open.
func _after_defeat() -> void:
	super._after_defeat()
	if screen.id == level.ROOF and not level.aurora_beaten:
		_put_outside(level.into(level.ROOF_WAY, level.SOLAR_M))


func _step_fade(dt: float) -> void:
	var before := fade_t
	super._step_fade(dt)
	if before > FADE and fade_t <= FADE and fade_way.begins_with(level.AGAIN):
		_post_captains()


func _choose_manor_song() -> void:
	var want: int = BOSS_SONG if aurora else MANOR_SONGS.get(screen.id, EAST_WOODS)
	if want != manor_song:
		manor_song = want
		play_song(want)


# --- One tick ---

func _tick_world(dt: float) -> void:
	if in_manor:
		_shine(dt)
	super._tick_world(dt)
	for n in manor_things:
		n.tick(dt)
	for n in water_things:
		if n.kind == "pole" and n.room == level.ROOF:
			n.visible = level.pole_up and screen.id == level.ROOF
	if not in_manor:
		return
	_show_manor_heights(dt)
	if fade_t > 0.0:
		return
	_count_down(dt)
	_watch_spells()
	var h := lead()
	match screen.id:
		level.CHAIN_P:
			for c in captains:
				c.tick(dt)
				if c.caught:
					_seen()
					return
		level.TIDE_P: _pull(h, dt)
		level.STORM_P:
			_freeze_ahead()
			_strike_storm()
			_touch_live()
		level.GOLEM_P: _hear_star()
		level.LAMP_P:
			if not foes_here and h.position.x > _tiles(23.0, 0).x and h.z <= 0.0:
				foes_here = true
				_add_dark_foe("cobalt shade", _tiles(26.5, 5.4))
				_add_dark_foe("cobalt shade", _tiles(25.0, 7.4))
				sfx.play("swap")
				tool_display.report("Eyes open in the dark. The mirror shows them too.")
		level.ROOF:
			if aurora and not level.aurora_met:
				level.aurora_met = true
				h.cancel()
				dialogue.open("aurora_meets", h.who)
				return
	_watch_keys()
	h = lead()
	if h.z > 0.0 or h.fall_t > 0.0 or h.down_t > 0.0 or tool_display.hooking():
		return
	if level.springs.has(screen.id) and h.position.distance_to(level.springs[screen.id]) < FOUNTAIN_REACH:
		_drink()
	_talk_of_manor(h)
	if screen.id == level.LAKE:
		_at_crown(h)
	elif screen.id == level.BLANK:
		_in_blank(h)
	elif key_free(screen.id) and h.position.distance_to(level.key_at[screen.id]) < TAKE:
		_take_manor_key(screen.id)


func key_free(id: String) -> bool:
	return level.key_ready.has(id) and not level.keys_m.has(id)


func _watch_keys() -> void:
	var id: String = screen.id
	if not foes_here or not slimes.is_empty():
		return
	foes_here = false
	if id == level.GOLEM_P and not level.golems_down:
		level.golems_down = true
		level.key_ready[id] = true
		level.lay_manor(id)
		sfx.play("solved")
		tool_display.report("Both golems are rubble, and the gate opens. Stars shine over the drop behind it.")
	elif id in KEY_FIGHTS and not level.key_ready.has(id):
		level.key_ready[id] = true
		add_fx("upgrade", level.key_at[id])
		sfx.play("solved")
		tool_display.report("A key appears!" if not level.keys_m.has(id) else "It is quiet in the painting now.")
	if id == level.LAMP_P:
		foes_here = true   # they don't come twice


func _take_manor_key(id: String) -> void:
	level.keys_m[id] = true
	var hall: String = level.screen_at(level.arrival(level.WAY_OF[id], lead().position)[0]).id
	var n: int = level.keys_of(hall)
	add_fx("upgrade", lead().position)
	sfx.play("upgrade")
	lead().facing = Vector2.DOWN
	_go(level.WAY_OF[id])
	tool_display.report("A key of the manor! %d of 3 for this floor." % n if n < 3 else "The third key! The gate in this hall opens.")


## What runs out by itself. None of it goes on while a scene plays.
func _count_down(dt: float) -> void:
	var who := [lead().position, partner().position]
	if level.knot_left > 0.0:
		level.knot_left -= dt
		if level.knot_left <= 0.0:
			if level.anyone_in(level.knot_cells, who):
				level.knot_left = 0.1
			else:
				level.lay_manor(level.ROOT_P)
				sfx.play("knock")
	if level.melt_left > 0.0:
		level.melt_left -= dt
		if level.melt_left <= 0.0:
			if level.anyone_in(level.frost_wall, who) or tool_display.hooking():
				level.melt_left = 0.1
			else:
				level.lay_manor(level.FROST_P)
				sfx.play("ice")
				tool_display.report("Everything freezes again.")
	if level.spark_t >= 0.0:
		level.spark_t += dt
		if level.spark_t >= F.n("kiln_race"):
			if level.anyone_in(level.gates_m[level.KILN_P], who):
				level.spark_t = F.n("kiln_race") - 0.05
				return
			level.spark_t = -1.0
			level.kiln_down = false
			level.lay_manor(level.KILN_P)
			shake = maxf(shake, 3.0)
			sfx.play("slam")
			if lead().position.x > _tiles(5.0, 0).x:
				tool_display.report("The spark is there, and the gate falls shut. The powder pours back into the wall.")


## Rose's Thorn on the knot, Inferno on the ice.
func _watch_spells() -> void:
	for e in effects:
		if e.dead:
			continue
		if e.kind == "thorn" and screen.id == level.ROOT_P and level.knot_left <= 0.0 and e.t > 0.08:
			if level.knot_cells.any(func(c): return level.middle(c).distance_to(e.origin) < T.THORN_RADIUS + 12.0):
				level.knot_left = KNOT_BACK
				level.lay_manor(level.ROOT_P)
				sfx.play("crack")
				for c in level.knot_cells:
					add_fx("puff", level.middle(c), {"tint": Color(0.5, 0.75, 0.4)})
				tool_display.report("The knot falls apart, but it grows back fast.")
		elif e.kind == "inferno" and screen.id == level.TIDE_P and not level.ice_m_gone:
			if level.tide_wall.any(func(c): return _burns(e, level.middle(c))):
				level.ice_m_gone = true
				level.lay_manor(level.TIDE_P)
				sfx.play("fire")
				sfx.play("solved")
				for c in level.tide_wall:
					add_fx("puff", level.middle(c), {"tint": Color(0.85, 0.97, 1)})
				tool_display.report("The ice melts. The water behind it is too strong to swim.")


## A Flame Arrow lit the brazier in the Frost Painting.
func light_manor_brazier() -> void:
	if level.melt_left > 0.0:
		return
	level.melt_left = F.n("manor_melt")
	level.lay_manor(level.FROST_P)
	shake = 2.0
	sfx.play("fire")
	add_fx("upgrade", level.brazier_m)
	tool_display.report("The ice melts, the bridge too, but not for long.")
	_show_far("frost", _tiles(15.0, 6.5))


## The view goes there and back, the first time something far away changes.
func _show_far(what: String, at: Vector2) -> void:
	if pans_shown.has(what):
		return
	pans_shown[what] = true
	_hold_heroes()
	pan_from = cam.position
	scene = [["for", 0.5, _pan.bind(at)], ["for", 0.7], ["for", 0.45, _pan_back.bind(at)]]


func _pan(k: float, at: Vector2) -> void:
	cam.position = pan_from.lerp(at, smoothstep(0.0, 1.0, k))


func _pan_back(k: float, at: Vector2) -> void:
	cam.position = at.lerp(pan_from, smoothstep(0.0, 1.0, k))


func blast(at: Vector2) -> void:
	super.blast(at)
	if screen.id == level.KILN_P and not level.kiln_down and _in_blast(level.middle(level.crack_m), at):
		level.kiln_down = true
		level.spark_t = 0.0
		level.lay_manor(level.KILN_P)
		sfx.play("crack")
		sfx.play("fire")
		tool_display.report("The powder catches! The gate stays up until the spark is there.")
		_show_far("kiln", _tiles(6.5, 5.0))


func arrow_targets() -> Array:
	if not in_manor:
		return super.arrow_targets()
	if screen.id == level.FROST_P:
		var cold: Array = manor_things.filter(func(n): return n.kind == "brazier" and level.melt_left <= 0.0)
		return cold if level.melt_left <= 0.0 and lead().position.x < _tiles(17, 0).x else slimes
	return slimes.filter(func(s): return not s.under() if s.has_method("under") else true)


# --- The Chain Painting ---

func _seen() -> void:
	if tool_display.hooking():
		tool_display.let_go_for_jump(lead())
		tool_display.hook_phase = ""
	lead().z = 0.0
	sfx.play("lost")
	_go(level.AGAIN + level.CHAIN_P)
	tool_display.report("A captain saw you! Back to the start.")


# --- The Tide Painting ---

func whirl_near(p: Vector2) -> Vector2:
	var best := Vector2.INF
	for w in level.whirls_m:
		if w.distance_to(p) < best.distance_to(p):
			best = w
	return best


## Runs end at a whirlpool, and whoever swims is drawn into one.
func _pull(h: Node2D, dt: float) -> void:
	if h.fall_t > 0.0 or h.down_t > 0.0 or tool_display.hooking() or not level.is_deep(h.position):
		whirl_t = 0.0
		return
	var at := whirl_near(h.position)
	var near: bool = at.distance_to(h.position) < WHIRL_REACH * level.tile
	if h.z <= 0.0 and near and tool_display.running():
		tool_display.stop_run(h)
		tool_display.report("The whirlpool has you!")
	if tool_display.running() or h.z > 0.0:
		return
	h.position = collide(h.position + h.position.direction_to(at) * F.n("tide_pull") * dt, h.RADIUS)
	whirl_t += dt * (1.0 if near else 0.45)
	if whirl_t > WHIRL_TIME:
		whirl_t = 0.0
		h.position = at
		start_fall(h)


## On that water a swimmer hardly moves by themselves.
func steer(h: Node2D, dir: Vector2, speed: float, dt: float) -> Vector2:
	var v: Vector2 = super.steer(h, dir, speed, dt)
	return v.limit_length(40.0) if h.swimming and in_manor else v


# --- The Golem Painting: standing on stones as they come up ---

func _note_manor(h: Node2D) -> void:
	if h != lead() or h.fall_t > 0.0:
		return
	var tall: bool = level.tall(h.position)
	if h.z <= 0.0 or tall:
		high = tall


func _feel(h: Node2D) -> void:
	if in_manor:
		_note_manor(h)
	super._feel(h)


func _settle(h: Node2D, dt: float) -> void:
	if in_manor:
		_note_manor(h)
	super._settle(h, dt)


func collide(p: Vector2, r: float) -> Vector2:
	p = super.collide(p, r)
	return level.push_out(p, r, "" if high else level.TALL) if in_manor else p


func collide_enemy(p: Vector2, r: float) -> Vector2:
	return keep_big(p, "~wz" + level.TALL, r) if in_manor else super.collide_enemy(p, r)


func _show_manor_heights(dt: float) -> void:
	if screen.id == level.GOLEM_P:
		_show_heights(dt)


## Bark is as good on these walls as on a stump.
func slime_beaten(s: Node2D) -> void:
	if s != null and s == aurora:
		_aurora_down()
		return
	super.slime_beaten(s)
	if in_manor and is_instance_valid(s) and s.has_method("fall_apart"):
		s.fall_apart()


# --- Pots: whatever is missing ---

func break_pot(p: Node2D) -> void:
	if not in_manor:
		super.break_pot(p)
		return
	p.smash()
	if tool_display.bombs + _bombs_about() <= 0 or screen.id == level.KILN_P and tool_display.bombs + _bombs_about() < tool_display.capacity():
		spawn_drop("bomb", p.position)
	elif heroes.any(func(h): return h.mp < h.max_mp):
		spawn_drop("magic", p.position)
	else:
		roll_drop(p.position)


func _pots_needed() -> bool:
	if not in_manor:
		return super._pots_needed()
	if tool_display.bombs <= 0 and tool_display.bomb_left <= 0.0 and _bombs_about() == 0:
		return true
	if _magic_about():
		return false
	if screen.id == level.ROOF:
		return heroes.any(func(h): return h.mp < 4.0)
	var need: Array = NEEDS.get(screen.id, [])
	return need.size() > 0 and heroes.any(func(h): return h.who == need[0] and h.mp < need[1])


# --- Halls, the lake and the Blank Canvas ---

func _talk_of_manor(h: Node2D) -> void:
	var near := ""
	var gate: Array = level.gates_m.get(screen.id, [])
	if screen.id in level.PAINTINGS and gate.size() > 0:
		var at: Vector2 = level.middle(gate[0])
		if level.gate_open_m(screen.id):
			if not gates_told.has(screen.id):
				gates_told[screen.id] = true
				add_fx("upgrade", at)
				sfx.play("solved")
		elif at.distance_to(h.position) < DOOR_NEAR:
			near = "gate"
	elif screen.id == level.KILN_P and gate.any(func(c): return level.middle(c).distance_to(h.position) < DOOR_NEAR) and level.spark_t < 0.0:
		near = "kiln"
	elif screen.id == level.GOLEM_P and not level.golems_down and gate.any(func(c): return level.middle(c).distance_to(h.position) < DOOR_NEAR):
		near = "golem"
	if near == manor_said:
		return
	manor_said = near
	match near:
		"gate": tool_display.report("Three locks. You have %d of the 3 keys from the paintings here." % level.keys_of(screen.id))
		"kiln": tool_display.report("Shut. A line of powder runs from here into the wall.")
		"golem": tool_display.report("Shut while a golem stands.")


func _at_crown(h: Node2D) -> void:
	var near: bool = h.position.distance_to(level.crown_stone) < 42.0
	if near and manor_said != "crown":
		manor_said = "crown"
		if level.crown_lit < CREST:
			sfx.play("tick")
			tool_display.report("A crown of stone with 30 sockets. %d of them shine." % level.crown_lit)
		elif not level.manor_up:
			_play_rise_scene()
	elif not near and manor_said == "crown":
		manor_said = ""


func _play_rise_scene() -> void:
	_hold_heroes()
	pan_from = cam.position
	var at: Vector2 = level.manor_door + Vector2(24, 30)
	scene = [["for", 0.5, _pan.bind(at)], ["for", 1.4, _light_crown], ["for", 3.0, _rise], ["do", _stand_manor], ["for", 1.0], ["for", 0.5, _pan_back.bind(at)]]


func _light_crown(k: float) -> void:
	if int(k * 10.0) != int((k - 0.012) * 10.0):
		sfx.play("tick")
		add_fx("spark", level.crown_stone + Vector2(randf_range(-14, 14), randf_range(-26, -4)))
	level.redraw()


func _rise(k: float) -> void:
	if level.rise_k <= 0.0:
		sfx.play("slam")
	level.rise_k = maxf(0.01, k)
	level.redraw()
	shake = maxf(shake, 2.5)
	if randf() < 0.3:
		add_fx("ripple", level.manor_door + Vector2(randf_range(-60, 110), randf_range(60, 110)), {"size": 16.0})


func _stand_manor() -> void:
	level.manor_up = true
	level.rise_k = 1.0
	level.lay_manor(level.LAKE)
	lead().position = collide(lead().position, lead().RADIUS)
	shake = 5.0
	sfx.play("slam")
	sfx.play("solved")
	tool_display.report("The house from the water stands on the shore, and its door is open.")


func _in_blank(h: Node2D) -> void:
	for i in level.gold_m.size():
		if not level.gold_m_taken.has(i) and h.position.distance_to(level.gold_m[i]) < TAKE:
			level.gold_m_taken[i] = true
			collect_drop("gold", int(F.n("manor_gold")))
	if not portrait_seen and absf(h.position.x - level.portrait.x) < 18.0 and h.position.distance_to(level.portrait) < 58.0:
		portrait_seen = true
		h.cancel()
		partner().cancel()
		h.facing = Vector2.UP
		dialogue.open("blank_portrait", h.who)


# --- Lady Aurora ---

## One more color is spent: its lamp on the rim burns, and it leaves a magic gem.
func color_down(i: int, at: Vector2) -> void:
	level.rims_lit = i + 1
	add_fx("upgrade", level.rim_lamps[i])
	add_fx("upgrade", at)
	shake = maxf(shake, 4.0)
	sfx.play("solved")
	spawn_drop("magic", at + at.direction_to(lead().position) * 26.0)


func _aurora_down() -> void:
	slimes.erase(aurora)
	aurora.clear()
	aurora.queue_free()
	aurora = null
	level.aurora_beaten = true
	level.roof_shut = false
	level.rims_lit = 8
	level.lay_manor(level.ROOF)
	world.modulate = Color.WHITE
	shake = 6.0
	sfx.play("slam")
	_hold_heroes()
	scene = [["for", 1.6, _aurora_bows.bind(lead().position, partner().position)], ["say", "aurora_beaten"], ["do", _give_blessing]]
	_choose_manor_song()


func _aurora_bows(k: float, a: Vector2, b: Vector2) -> void:
	var to := roof_middle() + Vector2(0, 52)
	lead().position = a.lerp(to + Vector2(-14, 0), minf(1.0, k * 1.5))
	partner().position = b.lerp(to + Vector2(14, 0), minf(1.0, k * 1.5))
	for h in heroes:
		h.z = 0.0
		h.fall_t = 0.0
		h.clear_ground()
		h.facing = Vector2.UP


func _give_blessing() -> void:
	safe_spot = lead().position
	_rejoin()
	partner().modulate.a = 1.0
	for h in heroes:
		h.down_t = 0.0
		h.hp = h.max_hp
		h.mp = float(h.max_mp)
		add_fx("upgrade", h.position)
	play_jingle()
	end_words = ["Lady Aurora's blessing!", "Hard mode is open. What it changes comes later. That was the secret manor."]
	end_t = 9.0


## While she is dark, so is the roof.
func set_night(k: float) -> void:
	level.murk = k
	world.modulate = Color.WHITE.lerp(Color(0.55, 0.57, 0.85), k)
	level.modulate = Color.WHITE.lerp(Color(0.45, 0.47, 0.72), k)


## The whole of her roof is slick in her ice turn, and ringed with water in her blue one.
func set_roof(slick: bool, ring: bool) -> void:
	if level.slick == slick and level.ring_on == ring:
		return
	level.slick = slick
	level.ring_on = ring
	level.pole_up = ring
	level.lay_manor(level.ROOF)


# --- Display ---

func _under_hud() -> bool:
	return super._under_hud() or in_manor and screen.id == level.ROOF and UNDER_BARS.has_point(on_screen(lead().position))


func view_size() -> float:
	if not in_manor:
		return super.view_size()
	return 1.0 - F.n("view_boss") / 100.0 if screen.id == level.ROOF else 1.0 + F.n("view_in") / 100.0


## Rooms smaller than the picture stand in its middle.
func _fit_camera() -> void:
	super._fit_camera()
	if not in_manor:
		return
	var zoom := view_size()
	cam.zoom = Vector2.ONE * zoom
	var view: Vector2 = get_viewport_rect().size / zoom
	var box: Rect2 = level.screen_box(screen)
	if screen.id in level.HALLS_M:
		box = box.grow_individual(14, 26, 14, 0)   # the paintings stand higher than their wall
		cam.limit_left = int(box.position.x)
		cam.limit_right = int(box.end.x)
		cam.limit_top = int(box.position.y)
	if box.size.x <= view.x:
		cam.limit_left = int(box.get_center().x - view.x / 2.0)
		cam.limit_right = int(box.get_center().x + view.x / 2.0)
	if box.size.y <= view.y:
		cam.limit_top = int(box.get_center().y - view.y / 2.0)
		cam.limit_bottom = int(box.get_center().y + view.y / 2.0)


func hud_extra(h: Control) -> void:
	super.hud_extra(h)
	if not in_manor:
		return
	tool_display.draw_slot(h, Vector2(77, 55))
	if aurora:
		_boss_bar(h, "Lady Aurora", aurora)
		for i in range(1, 9):
			var x: float = 140.0 + 200.0 * (1.0 - 9.0 * i / aurora.full)
			h.draw_line(Vector2(x, 250), Vector2(x, 256), Color("1d1a2b"), 1.0)
	if screen.id in level.PAINTINGS:
		for i in 3:
			var at := Vector2(452.0 - i * 16.0, 34)
			var got: bool = i < level.keys_of(screen.id)
			ManorThing.key_shape(h, at, got)
	if level.spark_t >= 0.0 and scene.is_empty():
		_draw_clock(h, 1.0 - level.spark_t / F.n("kiln_race"), Color("ffb347"))
	elif level.melt_left > 0.0 and scene.is_empty():
		_draw_clock(h, level.melt_left / F.n("manor_melt"), Color("8fe6ff"))
	elif screen.id == level.GOLEM_P and level.star_up > 0.0:
		_draw_clock(h, level.star_up / F.n("star_time"), Color("ffd76a"))


func _draw_clock(h: Control, share: float, tint: Color) -> void:
	h.draw_circle(Vector2(240, 26), 10.0, Color(0.1, 0.08, 0.08, 0.6))
	h.draw_arc(Vector2(240, 26), 8.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(share, 0.0, 1.0), 28, tint if share > 0.25 or int(level.age * 8.0) % 2 == 0 else Color("e8506a"), 3.0)
