extends "res://scripts/windom.gd"
## The Nature Dungeon: the heroes ask where it is and fall through the ground into a dark maze.
## In its corners wait two amulets, Star Volcano with the Stone Colossus, and the way on. Behind
## that come golems, stones that rise and sink, and Kaspien, who digs under the floor.
## The other dungeons are still here too, behind the "Start at" slider.
## The rooms are data/levels/nature_dungeon.txt. The numbers are on the tuning panel's last four pages.

const NatureLevel = preload("res://scripts/nature_level.gd")
const NatureTools = preload("res://scripts/nature_tools.gd")
const NatureThing = preload("res://scripts/nature_thing.gd")
const MazeDark = preload("res://scripts/maze_dark.gd")
const PebbleGolem = preload("res://scripts/pebble_golem.gd")
const NatureBeetle = preload("res://scripts/nature_beetle.gd")
const StoneGolem = preload("res://scripts/stone_golem.gd")
const Colossus = preload("res://scripts/stone_colossus.gd")
const Kaspien = preload("res://scripts/kaspien.gd")
const Rubble = preload("res://scripts/nature_rubble.gd")
const NatureChecks = preload("res://scripts/nature_checks.gd")

const NATURE_PAGE := 33
const NATURE_SONG := 13
const BOSS_SONG := 14
const NATURE_START := 87
const AFTER_START := 96          # right after the fight, for the scene
const VOLCANO := 2               # its place in Dani's list of spells
## "Start over": the way in, the room, and how much is done by then, see skip_to_nature.
const NATURE_STARTS := {89: ["㊀", "NATURE4", 1], 91: ["㊁", "NATURE3", 2], 92: ["㊂", "NATURE5", 3], 93: ["㊃", "NATURE6", 4],
	94: ["㊄", "NATURE9", 4], 95: ["㊅", "NATURE8", 4], 96: ["㊅", "NATURE8", 5]}
const VOLCANO_PICTURE := "res://art/shine-gets/Dani-Star-Volcano-Shine-Get-16x9.png"
## Who waits where, [kind, x, y] in tiles.
const NATURE_FOES := {
	"NATURE2": [["pebble", 22.5, 25.5], ["pebble", 10.5, 10.5], ["cobalt pebble", 14.5, 2.5], ["cobalt beetle", 36.5, 12.5], ["red beetle", 16.5, 21.5]],
	"NATURE6": [["pebble", 6.5, 6.5], ["pebble", 17.5, 6.5], ["pebble", 6.5, 10.5], ["cobalt pebble", 17.5, 10.5]],
}
const HELPERS_N := [Vector2(3.5, 8.5), Vector2(24.5, 8.5)]
const VIEWS := {"NATURE4": 0.7, "NATURE8": 0.66}   # both boss rooms show whole during the fight
const DROP_FROM := 96.0          # how high up they show as they land in the maze
const LAND_STEP := 0.7           # seconds on the lift before it goes

var in_grotto := false           # the dungeon's song is on
var in_stone: bool:              # in one of these rooms right now
	get: return level.in_nature(screen)
var high := false                # the lead stands one step up
var rises := {}                  # how high each one shows
var nature_things: Array = []
var remains: Array = []          # golems in pieces, dust, see leave()
var dark: Node2D
var colossus: Node2D = null
var kaspien: Node2D = null
var yard_wave := 0
var yard_t := 0.0
var falling := ""                # the way at the bottom of the hole they fall into
var landing := false
var landed_once := false
var up_ready := false            # they stepped off the lift since they came
var up_t := 0.0
var nature_said := ""
var golem_told := {}
var kaspien_told := false
var colossus_told := false
var answered: Array = []         # Star Volcanoes the stones have heard
var nature_t := 0.0              # above 0 while the crystal's big picture shows

var scene: Array = []            # what is still to come in a scene, see _step_scene
var scene_t := 0.0
var veil := 0.0                  # black over everything
var vision := 0.0                # the picture of Kaspien calling to Stolzar


func _init() -> void:
	super()
	build = "Nature Dungeon 1.2"


func _ready() -> void:
	dark = MazeDark.new()
	dark.arena = self
	super._ready()
	add_child(dark)
	panel.page = NATURE_PAGE
	if in_grotto:
		play_song(BOSS_SONG if level.boss_shut else NATURE_SONG)   # the roads chose theirs after the first reset
	for info in _nature_list():
		var n: Node2D = NatureThing.new()
		n.arena = self
		n.kind = info[0]
		n.position = info[1]
		n.room = info[2]
		world.add_child(n)
		nature_things.append(n)
	var args := OS.get_cmdline_user_args()
	if args.has("--nature-selftest") or args.has("--nature-shots"):
		var t := NatureChecks.new()
		t.arena = self
		t.shots = args.has("--nature-shots")
		add_child(t)


## [kind, where it stands, its room]
func _nature_list() -> Array:
	var foot := Vector2(0, level.tile / 2.0 - 2.0)
	return [["volcano", level.volcano_at + foot, level.SHRINE_N], ["heart", level.maze_amulets["heart"], level.MAZE], ["magic", level.maze_amulets["magic"], level.MAZE],
		["crystal", crystal_spot(), level.THRONE]]


func crystal_spot() -> Vector2:
	return level.screen_box(level.room(level.THRONE)).get_center()


func _make_level() -> Node2D:
	return NatureLevel.new()


func _make_tools() -> Node2D:
	return NatureTools.new()


func rebuild() -> void:
	super.rebuild()
	var list := _nature_list()
	for i in list.size():
		nature_things[i].position = list[i][1]


func has_line() -> bool:
	return super.has_line() or in_stone


func spell_open(who: String, i: int) -> bool:
	return who == "dani" and i == VOLCANO and level.volcano_taken or super.spell_open(who, i)


func control_list(rows: Array) -> Array:
	if not in_stone:
		return super.control_list(rows)
	var out: Array = super.control_list(ROAD_ROWS.duplicate()).filter(func(r): return r[0] != "RT")
	out.insert(2, ["RT", "R", "Hold to run with the Springheels, or the Latchline"])
	out.insert(3, ["LT", "F", "Latchline or Springheels"])
	return out


# --- Starting over, and going from room to room ---

func start_spot(from: int) -> Array:
	if from < NATURE_START:
		return super.start_spot(from)
	# By now they have what the other dungeons gave them.
	level.arrows_taken = true
	level.thorn_taken = true
	level.heels_taken = true
	level.prowler_taken = true
	match from:
		NATURE_START: return [level.nature_in + Vector2(0, -level.tile), Vector2.UP]
		88:
			level.skip_to_nature(1)
			return level.drop_to("fall")
		90:
			level.skip_to_nature(2)
			return level.drop_to("hole")
	var to: Array = NATURE_STARTS[from]
	level.skip_to_nature(to[2])
	return level.into(to[0], to[1])


func reset() -> void:
	scene.clear()
	veil = 0.0
	vision = 0.0
	falling = ""
	landing = false
	landed_once = int(F.n("start_at")) > NATURE_START
	high = false
	super.reset()
	nature_said = ""
	golem_told.clear()
	kaspien_told = false
	colossus_told = false
	answered.clear()
	nature_t = 0.0
	if dark:
		dark.eyes = Vector2.INF
	for h in heroes:
		if h.who == "dani" and level.volcano_taken:
			h.spell_i = VOLCANO


func _enter_screen() -> void:
	var before := screen
	var next: RefCounted = level.screen_at(lead().position)
	if in_grotto and next != null and next != screen and not level.in_nature(next):
		in_grotto = false
		tool_display.take_nature_tools(false)
		if song in [NATURE_SONG, BOSS_SONG]:
			play_song(road_song)
	super._enter_screen()
	if screen == before:
		return
	nature_said = ""
	for r in remains:
		r.queue_free()
	remains.clear()
	rises.clear()
	high = false
	if not in_stone:
		return
	if not in_grotto:
		in_grotto = true
		road_song = song
		play_song(NATURE_SONG)
	if before == null or not level.in_nature(before):
		tool_display.take_nature_tools(true)
	dark.forget()
	if VIEWS.has(screen.id) and not (screen.id == level.SHRINE_N and level.colossus_beaten):
		_look_at_room()
	level.beat_t = 0.0
	level.star_up = 0.0
	up_ready = false
	up_t = 0.0
	yard_wave = 0
	match screen.id:
		level.YARD:
			if not level.yard_won:
				yard_wave = 1
				_add_nature_foe("golem", _tiles(12.5, 6.5))
		level.LIFTS:
			if not level.switch_on:
				_add_nature_foe("golem", _tiles(29.5, 7.5)).stays_up = true
		level.SHRINE_N:
			if not level.colossus_beaten:
				level.boss_shut = true
				colossus = _put_foe(Colossus.new(), level.colossus_home)
		level.THRONE:
			_start_throne()
		_:
			for info in NATURE_FOES.get(screen.id, []):
				_add_nature_foe(info[0], _tiles(info[1], info[2]))
	level.lay_nature_floor()
	high = level.tall(lead().position)
	_choose_song()


## The boss song during both boss fights, the dungeon's own everywhere else.
func _choose_song() -> void:
	var want := BOSS_SONG if level.boss_shut else NATURE_SONG
	if song != want:
		play_song(want)


## A picture that stays for a moment after something broke.
func leave(what: String, at: Vector2, first: int, last: int, more := {}) -> void:
	var r := Rubble.new()
	r.what = what
	r.position = at - Vector2(0, level.rise_at(at))
	r.first = first
	r.last = last
	for k in more:
		r.set(k, more[k])
	world.add_child(r)
	remains.append(r)


func _tick_remains(dt: float) -> void:
	for r in remains.duplicate():
		if not r.tick(dt):
			remains.erase(r)
			r.queue_free()


func _start_throne() -> void:
	if level.kaspien_beaten:
		return
	level.boss_shut = true
	kaspien = _put_foe(Kaspien.new(), level.kaspien_home)
	if int(F.n("start_at")) == AFTER_START and level.kaspien_met:
		kaspien.position = _tiles(14, 7.5)
		kaspien.hp = 1
		kaspien._enter("dazed", 600.0)


func _clear_bosses() -> void:
	super._clear_bosses()
	colossus = null              # these go with the other enemies
	if kaspien and kaspien.gone:
		kaspien.queue_free()
	kaspien = null
	level.boss_shut = false
	level.stones_rest = false


func _add_nature_foe(kind: String, at: Vector2) -> Node2D:
	var n: Node2D
	match kind.get_slice(" ", kind.get_slice_count(" ") - 1):
		"pebble": n = PebbleGolem.new()
		"beetle": n = NatureBeetle.new()
		_: n = StoneGolem.new()
	n.set_up(kind.begins_with("red ") if kind.ends_with("beetle") else kind.begins_with("cobalt "))
	return _put_foe(n, at)


## Losing to a boss puts them back outside its door.
func _after_defeat() -> void:
	super._after_defeat()
	if screen.id == level.SHRINE_N and not level.colossus_beaten:
		_put_outside(level.into(level.SHRINE_WAY, level.MAZE))
	elif screen.id == level.THRONE and not level.kaspien_beaten:
		_put_outside(level.into(level.THRONE_WAY, level.STEPS_N))


# --- One tick ---

func _physics_process(dt: float) -> void:
	if not scene.is_empty() and not (panel.active or dialogue.active or challenges.holds() or fade_t > 0.0):
		_step_scene(dt)
		hud.queue_redraw()
		return
	super._physics_process(dt)
	if dialogue.active or challenges.holds() or fade_t > 0.0:
		dark.tick(dt)


func _tick_world(dt: float) -> void:
	super._tick_world(dt)
	nature_t = maxf(0.0, nature_t - dt)
	for n in nature_things:
		n.tick(dt)
	_tick_remains(dt)
	dark.tick(dt)
	if not in_stone:
		return
	_show_heights(dt)
	if fade_t > 0.0:
		return
	_hear_star()
	_watch_yard(dt)
	var h := lead()
	if landing and h.z <= 0.0:
		_land(h)
		return
	if level.volcano_taken and not level.seal_open and not challenges.holds():
		_play_seal_scene()
		return
	if screen.id == level.THRONE and kaspien and not level.kaspien_met:
		level.kaspien_met = true
		h.cancel()
		dialogue.open("kaspien_meets", h.who)
		return
	if h.z > 0.0 or h.fall_t > 0.0 or h.down_t > 0.0 or tool_display.hooking():
		return
	_talk_of_doors_n(h)
	_ride_up(h, dt)
	if level.springs.has(screen.id) and level.fountain_runs(screen.id) and h.position.distance_to(level.springs[screen.id]) < FOUNTAIN_REACH:
		_drink()
	match screen.id:
		level.GATE_N:
			if not level.ground_open and level.break_box.grow(-6.0).has_point(h.position):
				_play_fall_scene()
		level.MAZE:
			for kind in level.maze_amulets:
				if gift == "" and not level.amulets_taken.has(level.MAZE + kind) and h.position.distance_to(level.maze_amulets[kind]) < TAKE:
					gift = kind
					gift_t = 0.0
					h.cancel()
					partner().cancel()
					sfx.play("tick")
		level.SHRINE_N:
			if level.colossus_beaten and not level.volcano_taken and h.position.distance_to(level.volcano_at + Vector2(0, 10)) < TAKE + 4.0:
				_find_volcano()
		level.LIFTS:
			if not level.switch_on and high and h.position.distance_to(level.switch_at) < 13.0:
				level.switch_on = true
				level.lay_nature_floor()
				sfx.play("knock")
				sfx.play("solved")
				shake = maxf(shake, 3.0)
				tool_display.report("The stones over the hole stay up now, and the door to the east opens.")
		level.THRONE:
			if level.nature_crystal_out and not level.nature_crystal_taken and h.position.distance_to(crystal_spot()) < TAKE:
				_take_nature_crystal(h)


## The maze has two amulets, so each is remembered by its kind.
func give_amulet(who: String) -> void:
	var kind := gift
	super.give_amulet(who)
	if in_stone and gift == "":
		level.amulets_taken.erase(level.MAZE)
		level.amulets_taken[level.MAZE + kind] = true


func _find_volcano() -> void:
	level.volcano_taken = true
	lead_with("dani")
	var h := lead()
	h.spell_i = VOLCANO
	h.mp = float(h.max_mp)
	h.cancel()
	partner().cancel()
	h.facing = Vector2.DOWN
	challenges.show_find("volcano", VOLCANO_PICTURE)


func _take_nature_crystal(h: Node2D) -> void:
	level.nature_crystal_taken = true
	add_fx("upgrade", h.position)
	play_jingle()
	h.cancel()
	partner().cancel()
	h.facing = Vector2.DOWN
	nature_t = SHOWS
	end_words = ["You got the Nature crystal!", "The Nature Dungeon is done, and so is this test."]
	end_t = 8.0


## Golem after golem.
func _watch_yard(dt: float) -> void:
	if yard_wave == 0 or not slimes.is_empty():
		return
	if yard_wave == 1:
		yard_wave = 2
		yard_t = 1.2
	elif yard_t > 0.0:
		yard_t -= dt
		if yard_t <= 0.0:
			var at := _tiles(18.5, 6.5) if lead().position.x < _tiles(12, 0).x else _tiles(4.5, 6.5)
			_add_nature_foe("cobalt golem", at)
			for i in 6:
				add_fx("puff", at + Vector2.from_angle(i * TAU / 6.0) * 18.0, {"tint": Color(0.86, 0.66, 0.46)})
			sfx.play("slam")
			shake = maxf(shake, 5.0)
	else:
		yard_wave = 0
		level.yard_won = true
		level.lay_nature_floor()
		sfx.play("solved")
		tool_display.report("The yard is still. The door to the east opens.")


# --- Heights ---

## Standing on a stone as it comes up lifts them. So does any ledge they come in on.
func _note_height(h: Node2D) -> void:
	if h != lead() or h.fall_t > 0.0:
		return
	var tall: bool = level.tall(h.position)
	if h.z <= 0.0 or tall:
		high = tall


func _feel(h: Node2D) -> void:
	if in_stone:
		_note_height(h)
	super._feel(h)


func _settle(h: Node2D, dt: float) -> void:
	if in_stone:
		_note_height(h)
	super._settle(h, dt)


## From the floor, ledges and raised stones are walls.
func collide(p: Vector2, r: float) -> Vector2:
	p = super.collide(p, r)
	if not in_stone:
		return p
	if colossus:
		p = _out_of(colossus.position, colossus.BODY - 6.0, p)
	return level.push_out(p, r, "" if high else level.TALL)


func collide_enemy(p: Vector2, r: float) -> Vector2:
	return keep_big(p, "~" + level.TALL, r) if in_stone else super.collide_enemy(p, r)


func keep_big(p: Vector2, ground: String, r: float) -> Vector2:
	var box: Rect2 = level.screen_box(screen).grow(-level.tile - r)
	return level.push_out(p, r, ground).clamp(box.position, box.end)


## Nothing in the game's rules changes with this, only where the picture is drawn.
func _show_heights(dt: float) -> void:
	for list in [heroes, slimes, pots, drops, nature_things]:
		for n in list:
			var want: float = level.rise_at(n.position)
			if n == lead() and n.z > 0.0:
				want = level.LIFT_PX if high else 0.0
			elif n == partner() and n.z > 0.0:
				want = rises.get(n, want)
			elif n.has_method("under") and n.under() and n == kaspien:
				want = 0.0
			var now := move_toward(rises.get(n, want), want, dt * 60.0)
			rises[n] = now
			RenderingServer.canvas_item_set_transform(n.get_canvas_item(), Transform2D(0.0, n.position - Vector2(0, now)))
	for n in rises.keys():
		if not is_instance_valid(n):
			rises.erase(n)


## The partner doesn't wait where a stone sank away.
func partner_follow(h: Node2D, dt: float) -> bool:
	while in_stone and trail.size() > 1 and trail[0]["rest"] and level.is_pit(_place(trail[0])):
		trail.pop_front()
	return super.partner_follow(h, dt)


# --- Star Volcano and the stones ---

func _hear_star() -> void:
	answered = answered.filter(func(e): return is_instance_valid(e))
	for e in effects:
		if e.kind == "volcano" and e.t >= T.STAR_START and not answered.has(e):
			answered.append(e)
			if level.risers.any(func(b): return b.room == screen.id and b.kind == "star"):
				level.call_stars()
				sfx.play("crack")
				shake = maxf(shake, 3.0)


func arrow_targets() -> Array:
	var out: Array = super.arrow_targets()
	if not in_stone:
		return out
	return out.filter(func(s): return not (s.has_method("under") and s.under()) and dark.shows(s.position))


func break_pot(p: Node2D) -> void:
	if not in_stone or not heroes.any(func(h): return h.mp < h.max_mp):
		super.break_pot(p)
		return
	p.smash()
	spawn_drop("magic", p.position)


## Dani can't pay for Star Volcano.
func _pots_needed() -> bool:
	if not in_stone:
		return super._pots_needed()
	return level.volcano_taken and not _magic_about() and heroes.any(func(h): return h.who == "dani" and h.mp < T.SPELLS["dani"][VOLCANO]["cost"])


# --- Falling in, and riding up ---

func start_fall(h: Node2D) -> void:
	super.start_fall(h)
	if not in_stone or h != lead():
		return
	falling = {level.BREAKS: "fall", level.HOLE_BACK: "hole"}.get(level.look_at_cell(level.cell_of(h.position)), "")


func step_fall(h: Node2D, dt: float) -> void:
	if falling == "" or h.fall_t > dt:
		super.step_fall(h, dt)
		return
	_drop_into(falling)


func _drop_into(way: String) -> void:
	falling = ""
	for h in heroes:
		h.clear_ground()
		h.modulate.a = 0.0
	_go(way)


func _step_fade(dt: float) -> void:
	var before := fade_t
	super._step_fade(dt)
	if before > FADE and fade_t <= FADE and fade_way in ["fall", "hole"]:
		lead().modulate.a = 1.0
		lead().z = DROP_FROM
		lead().vz = 0.0
		partner().modulate.a = 0.0
		landing = true


func _land(h: Node2D) -> void:
	landing = false
	shake = 5.0
	sfx.play("slam")
	for i in 8:
		add_fx("puff", h.position + Vector2.from_angle(i * TAU / 8.0) * 12.0, {"tint": Color(0.86, 0.66, 0.46)})
	h.vel = Vector2.ZERO
	if not landed_once:
		landed_once = true
		h.cancel()
		dialogue.open("nature_landed", h.who)


func _ride_up(h: Node2D, dt: float) -> void:
	if screen.id != level.MAZE:
		return
	var on: bool = h.position.distance_to(level.lift_n) < 13.0
	if not on:
		up_ready = true
		up_t = 0.0
		return
	if not up_ready:
		return
	if up_t == 0.0:
		sfx.play("ready")
	up_t += dt
	if up_t > LAND_STEP:
		up_ready = false
		sfx.play("gust")
		_go("lift")


func _talk_of_doors_n(h: Node2D) -> void:
	var near := ""
	for way in [level.YARD_WAY, level.LIFTS_WAY]:
		var at: Vector2 = level.door_at(way, screen.id)
		if at != Vector2.INF and level.way_shut(way, screen.id) and at.distance_to(h.position) < DOOR_NEAR:
			near = way
	if screen.id == level.MAZE and not level.seal_open and level.middle(level.seal_cells[1]).distance_to(h.position) < DOOR_NEAR + 10.0:
		near = "seal"
	if near == nature_said:
		return
	nature_said = near
	match near:
		"": return
		"seal": tool_display.report("A great seal with a star on it. Nothing here opens it.")
		level.YARD_WAY: tool_display.report("Shut while a golem stands in the yard.")
		level.LIFTS_WAY: tool_display.report("Shut. A switch on this ledge has the same mark.")


# --- Enemies ---

## In the Sleeping Court they all wake together.
func golem_woke(_one: Node2D) -> void:
	if screen.id != level.SLEEPERS:
		return
	for s in slimes:
		if s is PebbleGolem:
			s.wake()


func golem_guarded(cobalt: bool, by: String) -> void:
	var key := "slam" if cobalt and by == "hammer" else "cobalt" if cobalt else "stone"
	if golem_told.has(key):
		return
	golem_told[key] = true
	tool_display.report({"stone": "Its shell of rock turns the blow. Something heavier might crack it.", "cobalt": "This shell is harder still.",
		"slam": "The hammer only leaves a dent. Hold X for the slam!"}[key])


func colossus_guarded(stuck: bool) -> void:
	if not colossus_told:
		colossus_told = true
		tool_display.report("Solid rock. Hit the glowing crack in its fist!" if stuck else "Solid rock. Wait until its fist is stuck in the floor.")


func kaspien_guarded() -> void:
	if not kaspien_told:
		kaspien_told = true
		tool_display.report("He turns everything away. But he can't stay up there forever.")


## Up to two Pebble Golems beside him, in the second half.
func kaspien_calls() -> void:
	var here := slimes.filter(func(s): return s is PebbleGolem).size()
	for i in range(here, 2):
		var at := _tiles(HELPERS_N[i].x, HELPERS_N[i].y)
		if at.distance_to(lead().position) < 70.0:
			at = _tiles(14, 14.5) if lead().position.y < _tiles(0, 8).y else _tiles(14, 2)
		_add_nature_foe("pebble", at).wake()


func slime_beaten(s: Node2D) -> void:
	if s == null or s != colossus and s != kaspien:
		super.slime_beaten(s)
		if in_stone and is_instance_valid(s):
			if s.has_method("fall_apart"):
				s.fall_apart()
			for i in 5:
				add_fx("puff", s.position + Vector2.from_angle(i * TAU / 5.0) * 11.0 + Vector2(0, -6), {"tint": Color(0.8, 0.62, 0.45)})
		return
	slimes.erase(s)
	level.boss_shut = false
	shake = 8.0
	sfx.play("slam")
	_choose_song()
	if s == colossus:
		colossus = null
		s.fall_apart()
		s.queue_free()
		for i in 14:
			add_fx("puff", s.position + Vector2.from_angle(i * 2.4) * (8.0 + i * 3.0) + Vector2(0, -24 + i), {"tint": Color(0.86, 0.66, 0.46)})
		level.colossus_beaten = true
		cam.zoom = Vector2.ONE
		_aim_camera(screen, lead().position)
		level.lay_nature_floor()
		add_fx("upgrade", level.volcano_at)
		sfx.play("solved")
		tool_display.report("The Colossus falls to pieces. A star burns where it kept watch.")
		return
	for other in slimes.duplicate():
		add_fx("puff", other.position + Vector2(0, -8))
		slimes.erase(other)
		other.queue_free()
	_play_end_scene()


# --- Scenes ---
# Each step is ["say", conversation], ["do", what to call] or ["for", seconds, what to call with
# how far it is, 0 to 1]. The world holds still, only what a step moves goes on.

func _step_scene(dt: float) -> void:
	var step_now: Array = scene[0]
	match step_now[0]:
		"say":
			scene.pop_front()
			for h in heroes:
				h.cancel()
			dialogue.open(step_now[1], lead().who)
		"do":
			scene.pop_front()
			step_now[1].call()
		"for":
			scene_t += dt
			if step_now.size() > 2:
				step_now[2].call(clampf(scene_t / step_now[1], 0.0, 1.0))
			if scene_t >= step_now[1]:
				scene_t = 0.0
				scene.pop_front()
	level.step(dt)
	for e in effects.duplicate():
		e.tick(dt)
		if e.dead:
			effects.erase(e)
			e.queue_free()
	for n in nature_things:
		n.tick(dt)
	_tick_remains(dt)
	if kaspien:
		kaspien.life_t += dt
		kaspien.queue_redraw()
	dark.tick(dt)
	tool_display.tick(dt)
	title_t -= dt
	shake = move_toward(shake, 0.0, dt * 14.0)
	cam.offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	for h in heroes:
		h.queue_redraw()


func _hold_heroes() -> void:
	scene_t = 0.0
	for h in heroes:
		h.cancel()
		h.moving = false
	partner().modulate.a = 1.0
	if tool_display.running():
		tool_display.stop_run(lead())


func _play_fall_scene() -> void:
	_hold_heroes()
	var mid: Vector2 = level.break_box.get_center()
	scene = [["for", 0.45, _gather.bind(lead().position, partner().position, mid)], ["say", "nature_where"], ["for", 1.0, _crack_ground], ["say", "nature_standing"],
		["for", 0.5, _crack_ground.bind(true)], ["do", _break_ground], ["for", F.n("fall_time"), _both_fall], ["do", _drop_into.bind("fall")]]


func _gather(k: float, a: Vector2, b: Vector2, mid: Vector2) -> void:
	lead().position = a.lerp(mid + Vector2(-11, 2), k)
	partner().position = b.lerp(mid + Vector2(11, 2), k)
	lead().facing = Vector2.DOWN
	partner().facing = Vector2.DOWN
	cam.position = lead().position


func _crack_ground(k: float, more := false) -> void:
	if k < 0.05 and level.ground_crack < 0.01 or more and k < 0.05:
		sfx.play("crack")
	level.ground_crack = maxf(level.ground_crack, 0.7 + 0.3 * k if more else 0.7 * k)
	shake = maxf(shake, 2.5)


func _break_ground() -> void:
	level.ground_open = true
	level.lay_nature_floor()
	sfx.play("slam")
	shake = 7.0
	for cell in level.break_cells:
		add_fx("puff", level.middle(cell), {"tint": Color(0.86, 0.66, 0.46)})


func _both_fall(k: float) -> void:
	for h in heroes:
		h.fall_t = maxf(0.01, F.n("fall_time") * (1.0 - k))


## Far below, the seal in the maze burns open. Then the floor of the shrine gives way.
func _play_seal_scene() -> void:
	_hold_heroes()
	scene = [["for", 0.35, _veil_in], ["do", _look_at_seal], ["for", 0.35, _veil_out], ["for", 0.5], ["for", 1.5, _burn_seal], ["do", _open_seal], ["for", 0.8],
		["for", 0.35, _veil_in], ["do", _look_back], ["for", 0.35, _veil_out], ["do", _open_hole], ["for", 0.6]]


func _veil_in(k: float) -> void:
	veil = k


func _veil_out(k: float) -> void:
	veil = 1.0 - k


func _look_at_seal() -> void:
	var there: RefCounted = level.room(level.MAZE)
	level.show_screen(there)
	var at: Vector2 = level.middle(level.seal_cells[1])
	dark.forget()
	dark.eyes = at + Vector2(level.tile * 1.6, 0)
	world.visible = false
	cam.zoom = Vector2.ONE
	_aim_camera(there, at)


func _aim_camera(at_room: RefCounted, at: Vector2) -> void:
	var box: Rect2 = level.screen_box(at_room)
	cam.limit_left = int(box.position.x - CORNER.x)
	cam.limit_top = int(box.position.y - CORNER.y)
	cam.limit_right = int(box.end.x)
	cam.limit_bottom = int(box.end.y)
	cam.position = at
	cam.reset_smoothing()


func _burn_seal(k: float) -> void:
	if level.seal_gone <= 0.0:
		sfx.play("fire")
	level.seal_gone = maxf(0.001, k)
	level.redraw()
	shake = maxf(shake, 1.5)
	if randf() < 0.25:
		var at: Vector2 = level.middle(level.seal_cells[randi() % 3])
		add_fx("puff", at + Vector2(randf_range(-9, 9), randf_range(-9, 9)), {"tint": Color(1, 0.65, 0.25)})


func _open_seal() -> void:
	level.seal_open = true
	level.seal_gone = 1.0
	level.lay_nature_floor()
	sfx.play("solved")


func _look_back() -> void:
	dark.eyes = Vector2.INF
	dark.forget()
	world.visible = true
	level.show_screen(screen)
	_aim_camera(screen, lead().position)


func _open_hole() -> void:
	level.hole_open = true
	level.lay_nature_floor()
	sfx.play("slam")
	shake = 5.0
	add_fx("puff", level.middle(level.hole_back), {"tint": Color(0.86, 0.66, 0.46)})
	tool_display.report("The seal in the lower left of the maze is open, and a hole here drops back into its middle.")


## Kaspien is beaten. He gets away and tells Stolzar that they are coming.
func _play_end_scene() -> void:
	_hold_heroes()
	kaspien.give_up()
	level.stones_rest = true
	high = false
	var at: Vector2 = _tiles(14, 7.6)
	scene = [["for", 0.7, _kneel_down.bind(kaspien.position, at, lead().position, partner().position)], ["for", 0.5], ["say", "kaspien_beaten"], ["for", 1.0, _sink_away],
		["for", 0.6, _vision_in], ["for", 0.5], ["say", "kaspien_warns"], ["for", 0.6, _vision_out], ["say", "kaspien_gone"], ["do", _leave_crystal]]


func _kneel_down(k: float, a: Vector2, mid: Vector2, l: Vector2, p: Vector2) -> void:
	kaspien.position = a.lerp(mid, k)
	lead().position = l.lerp(mid + Vector2(-14, 40), k)
	partner().position = p.lerp(mid + Vector2(14, 40), k)
	for n in [kaspien, lead(), partner()]:
		rises[n] = 0.0
	for h in heroes:
		h.z = 0.0
		h.facing = Vector2.UP


func _sink_away(k: float) -> void:
	kaspien.sunk = k
	if k < 0.05:
		sfx.play("crack")
	shake = maxf(shake, 2.0)


func _vision_in(k: float) -> void:
	vision = k


func _vision_out(k: float) -> void:
	vision = 1.0 - k


func _leave_crystal() -> void:
	kaspien.queue_free()
	kaspien = null
	level.kaspien_beaten = true
	level.nature_crystal_out = true
	level.lay_nature_floor()
	add_fx("upgrade", crystal_spot())
	sfx.play("solved")
	safe_spot = lead().position
	_rejoin()
	partner().modulate.a = 1.0


# --- Display ---

func _fit_camera() -> void:
	super._fit_camera()
	if in_stone and VIEWS.has(screen.id) and cam.zoom.x < 1.0:
		_look_at_room()


func _look_at_room() -> void:
	cam.zoom = Vector2.ONE * VIEWS[screen.id]
	var view: Vector2 = get_viewport_rect().size / VIEWS[screen.id]
	var corner: Vector2 = level.screen_box(screen).get_center() - view / 2.0
	cam.limit_left = int(corner.x)
	cam.limit_top = int(corner.y)
	cam.limit_right = int(corner.x + view.x)
	cam.limit_bottom = int(corner.y + view.y)
	cam.reset_smoothing()


func hud_extra(h: Control) -> void:
	super.hud_extra(h)
	if not in_stone:
		return
	tool_display.draw_slot(h, Vector2(77, 55))
	if colossus:
		_boss_bar(h, "Stone Colossus", colossus)
	if kaspien and not kaspien.gone:
		_boss_bar(h, "Kaspien", kaspien)
	if level.star_up > 0.0 and scene.is_empty():
		var share: float = level.star_up / F.n("star_time")
		h.draw_circle(Vector2(240, 26), 10.0, Color(0.1, 0.08, 0.08, 0.6))
		h.draw_arc(Vector2(240, 26), 8.0, -PI / 2.0, -PI / 2.0 + TAU * share, 28, Color("ffd76a") if share > 0.2 or int(level.age * 8.0) % 2 == 0 else Color("e8506a"), 3.0)
		level._star(h, Vector2(240, 26), 5.0, Color("ffd76a"))
	if nature_t > 0.0:
		var clear := clampf(minf(nature_t, SHOWS - nature_t) / 0.4, 0.0, 1.0)
		var mid := Vector2(240, 86)
		h.draw_circle(mid, 44.0, Color(0.1, 0.1, 0.2, 0.55 * clear))
		h.draw_circle(mid, 40.0, Color(1, 0.8, 0.55, 0.25 * clear))
		Pictures.draw(h, "nature-detail", mid + Vector2(0, 36), int(nature_t * 6.0) % 4, Color(1, 1, 1, clear), 0.0, Vector2.ONE * 1.5)
	if vision > 0.0:
		_draw_vision(h)
	if veil > 0.0:
		h.draw_rect(Rect2(Vector2.ZERO, h.size), Color(0.04, 0.03, 0.03, veil))


## Kaspien on his knees before a green fire. Stolzar stands in it, see-through.
func _draw_vision(h: Control) -> void:
	var t: float = level.age
	var show := vision
	h.draw_rect(Rect2(Vector2.ZERO, h.size), Color(0.04, 0.06, 0.05, show))
	if show < 0.5:
		return
	var glow := (show - 0.5) * 2.0
	var fire := Vector2(274, 168)
	h.draw_set_transform(Vector2(236, 176), 0.0, Vector2(1, 0.24))
	h.draw_circle(Vector2.ZERO, 120.0, Color(0.16, 0.24, 0.17, glow))
	h.draw_set_transform(Vector2.ZERO)
	for i in 9:
		var off := (i - 4) * 15.0
		_flame(h, fire + Vector2(off, 16.0 - absf(off) * 0.06), 17.0, 150.0 - absf(off) * 1.3 + sin(t * 5.0 + i * 2.1) * 14.0, sin(t * 3.4 + i) * 9.0, Color(0.25, 0.75, 0.4, 0.2 * glow))
	var flicker := 0.84 + 0.06 * sin(t * 7.0) + 0.04 * sin(t * 17.0)
	Pictures.draw(h, "stolzar", fire + Vector2(0, 14), 0, Color(0.8, 1.08, 0.86, flicker * glow), 0.0, Vector2.ONE * 2.0)
	# Low flames in front of his feet.
	for i in 9:
		var off := (i - 4) * 14.0
		_flame(h, fire + Vector2(off, 20.0 - absf(off) * 0.08), 10.0, 26.0 - absf(off) * 0.2 + sin(t * 8.0 + i * 1.9) * 6.0, sin(t * 5.0 + i) * 3.0, Color(0.4, 0.95, 0.5, 0.45 * glow))
	Kaspien.draw_kaspien(h, Vector2(156, 184), "kneel", Vector2.RIGHT, 0.0, t, 0.0, Color(0.85, 1, 0.88), 2.0)


## One tongue of flame standing on `at`, its tip blown `lean` to the side.
func _flame(h: Control, at: Vector2, half: float, tall: float, lean: float, tint: Color) -> void:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for k in 7:
		var up := k / 6.0
		var wide := half * sin(PI * (0.3 + 0.7 * up)) if k < 6 else 0.5
		var mid := at + Vector2(lean * up * up, -tall * up)
		left.append(mid - Vector2(wide, 0))
		right.insert(0, mid + Vector2(wide, 0))
	h.draw_colored_polygon(left + right, tint)


## The world stays as it is while the scene shows another room.
func lead_busy() -> bool:
	return super.lead_busy() or landing
