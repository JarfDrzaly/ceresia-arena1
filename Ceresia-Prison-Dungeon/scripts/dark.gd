extends "res://scripts/nature.gd"
## The Dark Dungeon: nine rooms under the last hill before the labyrinth. The heroes find the
## Mothlight Lantern, and from then on its light decides which floors, walls and enemies are
## real. Mothlamps burn for a while without them, and the Latchline only catches in their light.
## The Dark Guardian hides among its own shadows, and the Lamp Eater hunts whatever shines.
## The other dungeons are still here too, behind the "Start at" slider.
## The rooms are data/levels/dark_dungeon.txt. The numbers are on the tuning panel's last four pages.

const DarkLevel = preload("res://scripts/dark_level.gd")
const DarkTools = preload("res://scripts/dark_tools.gd")
const DarkThing = preload("res://scripts/dark_thing.gd")
const GutterRat = preload("res://scripts/gutter_rat.gd")
const MireHand = preload("res://scripts/mire_hand.gd")
const DarkShade = preload("res://scripts/dark_shade.gd")
const DarkGuardian = preload("res://scripts/dark_guardian.gd")
const LampEater = preload("res://scripts/lamp_eater.gd")
const DarkFoe = preload("res://scripts/dark_foe.gd")
const DarkChecks = preload("res://scripts/dark_checks.gd")
const DARK_PAGE_NAME := "Dark Dungeon"
const DARK_SONG_FILE := "dark-dragon-cove"
const DARK_START := 97
const LAST_BEFORE := 96          # the last "Start at" of the dungeons this build is made on. make.py sets it.
const LATE_START := 107
## "Start over": the way in, the room, and how much is done by then, see skip_to_dark.
const DARK_STARTS := {98: ["㋠", "DARK3", 0], 99: ["㋡", "DARK2", 0], 100: ["㋥", "DARK5", 1], 101: ["㋥", "DARK2", 2], 102: ["㋣", "DARK6", 2],
	103: ["㋢", "DARK4", 2], 104: ["㋦", "DARK9", 2], 105: ["㋧", "DARK7", 2], 106: ["㋨", "DARK8", 4], 107: ["㋨", "DARK8", 4]}
const LANTERN_PICTURE := "res://art/shine-gets/Mothlight-Lantern-Shine-Get-16x9.png"
const DARK_PRIZES := {"DARK4": "magic", "DARK6": "heart"}
const SUMP_WAVES := [[["rat", 6, 6.5], ["rat", 10.5, 5.7], ["cobalt rat", 13.5, 7]], [["hand", 5.5, 3.5]], [["cobalt hand", 15.5, 9.5]]]
const SUMP_LATER := [["rat", 6, 6.5], ["rat", 14, 5.7], ["cobalt rat", 10.5, 7]]
const RUN_START := [9.5, 12.5]   # the two rats behind the fence, in tiles
const RUN_SPEED_R := 150.0
const PLATE_NEAR := 1.2          # tiles
const RUN_VIEW := 0.75           # the camera backs off in the two rooms with long throws
const UNDER_BARS := Rect2(0, 0, 125, 72)   # the health bars, on the screen
const RAT_BACK := 1.6            # on another island this long, a rat climbs out on theirs

var in_murk := false             # the dungeon's song is on
var in_dark: bool:               # in one of these rooms right now
	get: return level.in_dark(screen)
var dark_things: Array = []
var dark_guard: Node2D = null
var eater: Node2D = null
var sump_wave := 0
var run_x := [0.0, 0.0]          # where the two rats are, in pixels from the room's west edge
var run_fast := [false, false]
var dark_said := ""
var shade_told := false
var guarded_told := false
var dark_t := 0.0                # above 0 while the crystal's big picture shows
var rat_away := {}               # rat: how long it has been on another island
var fallen_t := 0.0              # above 0 while the beaten moth burns up
var fell_at := Vector2.ZERO
var dark_song := 0
var boss_song := false


func _init() -> void:
	super()
	build = "Dark Dungeon 1.3"
	for i in SONGS.size():
		if SONGS[i][1] == DARK_SONG_FILE:
			dark_song = i


func _ready() -> void:
	super._ready()
	panel.page = F.PAGES.find(DARK_PAGE_NAME)
	if in_murk:
		play_song(dark_song)   # the roads chose theirs after the first reset
	for info in _dark_list():
		var n: Node2D = DarkThing.new()
		n.arena = self
		n.kind = info[0]
		n.position = info[1]
		n.room = info[2]
		n.number = info[3] if info.size() > 3 else 0
		n.lamp = info[4] if info.size() > 4 else null
		world.add_child(n)
		dark_things.append(n)
	var args := OS.get_cmdline_user_args()
	if args.has("--dark-selftest") or args.has("--dark-shots"):
		var t := DarkChecks.new()
		t.arena = self
		t.shots = args.has("--dark-shots")
		add_child(t)


## [kind, where it stands, its room, its number, its lamp]
func _dark_list() -> Array:
	var out := [["lantern", level.stand_d, level.LANTERN_ROOM], ["crystal", level.nave_middle(), level.NAVE], ["rat", Vector2.ZERO, level.RAT_ROOM, 0], ["rat", Vector2.ZERO, level.RAT_ROOM, 1]]
	for l in level.lamps:
		out.append(["lamp", l.spot, l.room, 0, l])
	for i in level.eyes.size():
		out.append(["eye", level.eyes[i], level.GALLERY, i])
	for id in level.dark_gold:
		out.append(["gold", level.dark_gold[id], id])
	for id in level.dark_amulets:
		out.append([DARK_PRIZES[id], level.dark_amulets[id], id])
	return out


func _make_level() -> Node2D:
	return DarkLevel.new()


func _make_tools() -> Node2D:
	return DarkTools.new()


func rebuild() -> void:
	super.rebuild()
	var list := _dark_list()
	for i in list.size():
		dark_things[i].position = list[i][1]
		dark_things[i].lamp = list[i][4] if list[i].size() > 4 else null


func has_line() -> bool:
	return super.has_line() or in_dark


func control_list(rows: Array) -> Array:
	if not in_dark:
		return super.control_list(rows)
	var out := []
	for r in rows if rows.size() > 0 else ROAD_ROWS:
		out.append(r)
	out = super.control_list(out).filter(func(r): return r[0] != "RT")
	if level.lantern_taken:
		out.insert(2, ["RT", "R", "Raise or lower the lantern, or use the other tool"])
		out.insert(3, ["LT", "F", "Lantern, Latchline or Springheels"])
	else:
		out.insert(2, ["RT", "R", "Latchline, or hold to run with the Springheels"])
		out.insert(3, ["LT", "F", "Latchline or Springheels"])
	return out


# --- Starting over, and going from room to room ---

func start_spot(from: int) -> Array:
	if from < DARK_START:
		return super.start_spot(mini(from, LAST_BEFORE))
	# By now they have every ability but Star Volcano.
	level.arrows_taken = true
	level.thorn_taken = true
	level.prowler_taken = true
	if from == DARK_START:
		return [level.dark_in + Vector2(0, -level.tile), Vector2.UP]
	var to: Array = DARK_STARTS[from]
	level.skip_to_dark(to[2])
	return level.into(to[0], to[1])


func reset() -> void:
	super.reset()
	dark_said = ""
	shade_told = false
	guarded_told = false
	dark_t = 0.0
	fallen_t = 0.0


func _enter_screen() -> void:
	var before := screen
	var next: RefCounted = level.screen_at(lead().position)
	if in_murk and next != null and next != screen and not level.in_dark(next):
		in_murk = false
		tool_display.take_dark_tools(false)
		world.modulate = Color.WHITE
		if song == dark_song:
			play_song(road_song)
	super._enter_screen()
	if screen == before:
		return
	level.put_out()
	level.lantern_shakes = false
	dark_said = ""
	rat_away.clear()
	fallen_t = 0.0
	if not in_dark:
		return
	if not in_murk:
		in_murk = true
		road_song = song
		play_song(dark_song)
	if before == null or not level.in_dark(before):
		tool_display.take_dark_tools(true)
		if level.lantern_taken:
			tool_display.lantern = true
	world.modulate = Color(0.86, 0.87, 1.0)
	sump_wave = 0
	if screen.id == level.GALLERY and not level.gallery_seen:
		level.gallery_seen = true
		level.lay_dark_floor()
		tool_display.report("A bolt slides back in the west wall. That way leads to the fountain.")
	match screen.id:
		level.SUMP:
			if level.sump_won:
				_add_dark_foes(SUMP_LATER)
			else:
				sump_wave = 1
				_add_dark_foes(SUMP_WAVES[0])
		level.LAMP_HALL:
			if level.lantern_taken:
				_add_dark_foes([["shade", 15, 4.5], ["shade", 9, 4], ["shade", 13, 12.5]])
		level.BRIDGE_D:
			_add_dark_foes([["cobalt shade", 38, 2]])
		level.RAT_ROOM:
			run_x = RUN_START.map(func(x): return x * level.tile)
		level.GALLERY:
			if not level.guardian_down:
				dark_guard = _put_foe(DarkGuardian.new(), level.guardian_d)
		level.NAVE:
			_start_nave()
	cam.zoom = Vector2.ONE * view_size()
	cam.reset_smoothing()
	_shine(0.0)


func _clear_bosses() -> void:
	super._clear_bosses()
	dark_guard = null   # these go with the other enemies
	eater = null
	level.nave_shut = false
	level.nave_fallen = false
	level.nave_cracks = 0.0


func _add_dark_foes(list: Array) -> void:
	for info in list:
		_add_dark_foe(info[0], _tiles(info[1], info[2]))


func _add_dark_foe(kind: String, at: Vector2) -> Node2D:
	var n: Node2D
	match kind.trim_prefix("cobalt "):
		"rat": n = GutterRat.new()
		"hand": n = MireHand.new()
		_: n = DarkShade.new()
	n.set_up(kind.begins_with("cobalt "))
	return _put_foe(n, at)


func _start_nave() -> void:
	level.lay_dark_floor()
	if level.moth_beaten:
		return
	level.nave_shut = true
	level.lay_dark_floor()
	eater = _put_foe(LampEater.new(), level.nave_middle() + Vector2(0, -90))
	eater.state_t = 2.2
	if not level.nave_met:
		level.nave_met = true
		tool_display.report("Something huge circles above, toward every light.")
	if int(F.n("start_at")) == LATE_START:
		eater.hp = eater.full / 2
		eater.roar()
	call_rats()


## Losing to the Dark Guardian puts them back in the Moth Well, losing to the Lamp Eater
## outside the boss door.
func _after_defeat() -> void:
	super._after_defeat()
	if screen.id == level.GALLERY and not level.guardian_down:
		_put_outside(level.into("㋧", level.MOTH_WELL))
	elif screen.id == level.NAVE and not level.moth_beaten:
		_put_outside(level.into(level.EYE_WAY, level.GALLERY))


# --- One tick ---

func _tick_world(dt: float) -> void:
	if in_dark:
		_shine(dt)
	super._tick_world(dt)
	dark_t = maxf(0.0, dark_t - dt)
	_watch_song()
	hud.modulate.a = move_toward(hud.modulate.a, 0.35 if _under_hud() else 1.0, dt * 4.0)
	for n in dark_things:
		n.tick(dt)
	if not in_dark or fade_t > 0.0:
		return
	_watch_sump(dt)
	_run_rats(dt)
	_watch_eye(dt)
	_tend_rats(dt)
	if fallen_t > 0.0:
		_burn_up(dt)
	var h := lead()
	if h.z > 0.0 or h.fall_t > 0.0 or h.down_t > 0.0 or tool_display.hooking():
		return
	_talk_of_dark(h)
	if level.springs.has(screen.id) and h.position.distance_to(level.springs[screen.id]) < FOUNTAIN_REACH:
		_drink()
	if screen.id == level.LANTERN_ROOM and not level.lantern_taken and h.position.distance_to(level.stand_d) < TAKE:
		_find_lantern()
	if level.dark_gold.has(screen.id) and not level.gold_taken.has(screen.id) and h.position.distance_to(level.dark_gold[screen.id]) < TAKE:
		level.gold_taken[screen.id] = true
		collect_drop("gold", int(F.n("dark_gold")))
	if level.dark_amulets.has(screen.id) and not level.amulets_taken.has(screen.id) and h.position.distance_to(level.dark_amulets[screen.id]) < TAKE:
		gift = DARK_PRIZES[screen.id]
		gift_t = 0.0
		h.cancel()
		partner().cancel()
		sfx.play("tick")
	if screen.id == level.NAVE and level.moth_beaten and eater == null and fallen_t <= 0.0 and not level.dark_crystal_taken and h.position.distance_to(level.nave_middle()) < TAKE:
		_take_dark_crystal(h)


## What shines now, and what that light makes real.
func _shine(dt: float) -> void:
	for l in level.shine_on(screen.id, tool_display.light_from(), [lead().position, partner().position], dt):
		sfx.play("ready")
		add_fx("spark", l.spot + Vector2(0, -26))


func _find_lantern() -> void:
	level.lantern_taken = true
	lead().cancel()
	partner().cancel()
	lead().facing = Vector2.DOWN
	tool_display.take_dark_tools(true)
	tool_display.lantern = true
	level.lay_dark_floor()
	shake = maxf(shake, 5.0)
	sfx.play("crack")
	_shine(0.0)
	challenges.show_find("lantern", LANTERN_PICTURE)


# --- Rooms ---

func _watch_sump(dt: float) -> void:
	if sump_wave == 0 or not slimes.is_empty():
		return
	if sump_wave > 0:
		sump_wave = -sump_wave
		wave_t = NEXT_WAVE
		return
	wave_t -= dt
	if wave_t > 0.0:
		return
	var next := -sump_wave
	if next < SUMP_WAVES.size():
		sump_wave = next + 1
		_add_dark_foes(SUMP_WAVES[next])
		sfx.play("splash")
		if next == 1:
			tool_display.report("Something moves in the pools.")
	else:
		sump_wave = 0
		level.sump_won = true
		level.lay_dark_floor()
		sfx.play("solved")
		tool_display.report("The sump is quiet. The door to the north opens.")


func rat_spot(i: int) -> Vector2:
	return level.screen_box(level.room(level.RAT_ROOM)).position + Vector2(run_x[i], 2.85 * level.tile)


func rat_moves(i: int) -> bool:
	return run_fast[i]


## The two behind the fence run from the light, each to its own plate if it shines between them.
func _run_rats(dt: float) -> void:
	if screen.id != level.RAT_ROOM:
		return
	var light: Vector2 = tool_display.light_from()
	var on := 0
	for i in 2:
		run_fast[i] = false
		var at := rat_spot(i) - Vector2(0, 0.35 * level.tile)
		if light != Vector2.INF and light.distance_to(at) <= F.n("lantern_reach") * level.tile:
			var to: float = clampf(run_x[i] + (1.0 if at.x >= light.x else -1.0) * RUN_SPEED_R * dt, 2.5 * level.tile, 19.5 * level.tile)
			run_fast[i] = absf(to - run_x[i]) > 0.01
			run_x[i] = to
	for p in level.rat_plates:
		if [0, 1].any(func(i): return absf(rat_spot(i).x - p.x) <= PLATE_NEAR * level.tile):
			on += 1
	if on == 2 and not level.gate_d_open:
		level.gate_d_open = true
		level.lay_dark_floor()
		sfx.play("solved")
		shake = maxf(shake, 2.0)
		tool_display.report("A rat on each plate, and the gate opens.")


## Once the guardian is gone, one of the four painted eyes blinks in the light.
func _watch_eye(dt: float) -> void:
	if screen.id != level.GALLERY or not level.guardian_down or level.eye_open:
		return
	var at: Vector2 = level.eyes[-1] + Vector2(0, 14)
	if level.blink_t > 0.0:
		if level.blink_t <= dt * 1.5:
			level.blink_t = 0.0
			level.eye_open = true
			level.lay_dark_floor()
			shake = maxf(shake, 4.0)
			sfx.play("slam")
			sfx.play("solved")
			tool_display.report("The eye was a door!")
	elif level.lit_at(at) and lead().position.distance_to(at) < F.n("lantern_reach") * level.tile * 0.92:
		level.blink_t = 1.5
		sfx.play("swap")


## Says why a way is shut, once each time they come near.
func _talk_of_dark(h: Node2D) -> void:
	var near := ""
	for way in [level.DARK_SHRINE_WAY, level.SHORT_WAY]:
		var at: Vector2 = level.door_at(way, screen.id)
		if at != Vector2.INF and level.way_shut(way, screen.id) and at.distance_to(h.position) < DOOR_NEAR:
			near = way
	if screen.id == level.RAT_ROOM and not level.gate_d_open and level.middle(level.gate_d).distance_to(h.position) < DOOR_NEAR:
		near = "gate"
	if screen.id == level.LAMP_HALL and not level.lantern_taken and h.position.x > _tiles(18.0, 0).x:
		near = "pit"
	if near == dark_said:
		return
	dark_said = near
	match near:
		"": return
		"gate": tool_display.report("A gate. Two plates are carved over it, one at each end.")
		"pit": tool_display.report("Too wide to jump. There is a door on the far side.")
		level.SHORT_WAY: tool_display.report("Bolted from the other side.")
		level.DARK_SHRINE_WAY: tool_display.report("Shut while the sump is not quiet.")


# --- Enemies ---

func shade_struck() -> void:
	if not shade_told:
		shade_told = true
		tool_display.report("The blow goes through it. It isn't really there without light.")


func dark_guarded() -> void:
	if not guarded_told:
		guarded_told = true
		tool_display.report("Only shadow. Bring the light close to it.")


## What a rat runs from. In the nave only the lantern scares them, the lamps don't.
func rat_fears(p: Vector2) -> Vector2:
	if screen.id != level.NAVE:
		return level.light_near(p) if level.lit_at(p) else Vector2.INF
	var at: Vector2 = tool_display.light_from()
	return at if at != Vector2.INF and at.distance_to(p) <= F.n("lantern_reach") * level.tile else Vector2.INF


func slime_beaten(s: Node2D) -> void:
	if not s is DarkFoe:
		super.slime_beaten(s)
		return
	slimes.erase(s)
	var n: Node2D = WaterFallen.new()
	n.look = s.fallen_look()
	n.position = s.position
	world.add_child(n)
	fallen.append(n)
	if s is GutterRat:
		n.scale = Vector2.ONE * GutterRat.SIZE
	if s == eater:
		_eater_down()
		s.queue_free()
		return
	add_fx("puff", s.position + Vector2(0, -8), {"tint": Color(0.6, 0.6, 0.95)})
	add_fx("splat", s.position)
	sfx.play("splat")
	s.queue_free()
	if s != dark_guard:
		roll_drop(s.position)
		return
	dark_guard = null
	level.guardian_down = true
	shake = 6.0
	sfx.play("slam")
	sfx.play("solved")
	for i in 3:
		spawn_drop("health" if i < 2 else "gold", s.position + Vector2.from_angle(i * TAU / 3.0) * 16.0)
	tool_display.report("The Dark Guardian comes apart. Four eyes are painted on the north wall.")


# --- The Unlit Nave ---

func nave_falls() -> void:
	level.nave_fallen = true
	level.lay_dark_floor()
	for l in level.lamps_in(level.NAVE):
		l.dead = 0.0
		l.left = 0.0
	_shine(0.0)
	shake = 8.0
	sfx.play("slam")
	sfx.play("lost")
	for s in slimes.duplicate():
		if s is GutterRat:
			slimes.erase(s)
			s.queue_free()
	call_rats()
	tool_display.report("The floor is gone! Your light shows narrow ways between the islands.")


func eater_fed() -> void:
	call_rats()


## Two of them, wherever one is missing. In the second half one is cobalt.
func call_rats() -> void:
	if eater == null:
		return
	var here := slimes.filter(func(s): return s is GutterRat)
	var kinds := ["rat", "cobalt rat"] if level.nave_fallen else ["rat", "rat"]
	for s in here:
		kinds.erase("cobalt rat" if s.red else "rat")
	for kind in kinds:
		var at := _rat_hole()
		if at == Vector2.INF:
			continue
		_add_dark_foe(kind, at)
		add_fx("puff", at)


## Where a rat climbs out: far from the hero, and in the second half on their island.
func _rat_hole() -> Vector2:
	var i: int = level.island_of(lead().position)
	var spots := []
	for k in 5:
		if level.nave_fallen and k != i:
			continue
		for cell in level.island_cells(k):
			var at: Vector2 = level.middle(cell)
			if at.distance_to(lead().position) > (62.0 if level.nave_fallen else 130.0) and level.is_safe(at):
				spots.append(at)
	return Vector2.INF if spots.is_empty() else spots.pick_random()


## Whoever is left behind on another island turns up on theirs.
func _tend_rats(dt: float) -> void:
	if eater == null or not level.nave_fallen:
		return
	var i: int = level.island_of(lead().position)
	if i < 0 or eater.state == "roar":
		return
	for s in slimes:
		if not s is GutterRat:
			continue
		if level.island_of(s.position) == i:
			rat_away[s] = 0.0
			continue
		rat_away[s] = rat_away.get(s, 0.0) + dt
		if rat_away[s] > RAT_BACK:
			var at := _rat_hole()
			if at != Vector2.INF:
				add_fx("puff", s.position)
				s.position = at
				s._enter("run", 0.8)
				add_fx("puff", at)
			rat_away[s] = 0.0


func _eater_down() -> void:
	fell_at = eater.position
	eater = null
	for s in slimes.duplicate():
		add_fx("puff", s.position)
		slimes.erase(s)
		s.queue_free()
	level.moth_beaten = true
	level.nave_shut = false
	level.lantern_shakes = false
	level.lay_dark_floor()
	fallen_t = 1.4
	shake = 8.0
	sfx.play("slam")
	sfx.play("solved")
	tool_display.report("The Lamp Eater comes apart in light, and every lamp in the nave wakes.")


## Sparks where it was, then the crystal.
func _burn_up(dt: float) -> void:
	var was := fallen_t
	fallen_t -= dt
	if int(was * 9.0) != int(fallen_t * 9.0):
		var at := fell_at + Vector2(randf_range(-40, 40), randf_range(-44, 10))
		add_fx("puff", at, {"tint": Color(1, 0.85, 0.5)})
		add_fx("spark", at)
	if fallen_t <= 0.0:
		add_fx("upgrade", level.nave_middle())
		sfx.play("upgrade")


func _take_dark_crystal(h: Node2D) -> void:
	level.dark_crystal_taken = true
	add_fx("upgrade", h.position)
	play_jingle()
	h.cancel()
	partner().cancel()
	h.facing = Vector2.DOWN
	dark_t = SHOWS
	end_words = ["You got the Dark crystal!", "The Dark Dungeon is done, and so is this test."]
	end_t = 8.0


## ChatGPT's boss song plays while a boss of this dungeon is awake.
func _watch_song() -> void:
	var fight: bool = in_dark and (eater != null or dark_guard != null and dark_guard.awake)
	if fight == boss_song:
		return
	boss_song = fight
	if fight:
		play_file("boss-battle")
	elif jingle_t <= 0.0:
		play_song(song)


# --- Display ---

## The whole nave is in view, so its northwest corner lies behind the health bars. They fade
## while a hero is there or the moth feeds there.
func _under_hud() -> bool:
	if not in_dark or screen.id != level.NAVE:
		return false
	return UNDER_BARS.has_point(on_screen(lead().position)) or eater != null and eater.open() and UNDER_BARS.has_point(on_screen(eater.position))


func on_screen(p: Vector2) -> Vector2:
	return (p - screen_rect().position) * cam.zoom


## Jared's camera: closer in normal rooms, farther back for bosses. Two rooms have throws so long
## that the next pole would be out of the picture, so there it stays farther back.
func view_size() -> float:
	if screen.id in [level.GALLERY, level.NAVE]:
		return 1.0 - F.n("view_boss") / 100.0
	if screen.id in [level.BRIDGE_D, level.MOTH_WELL]:
		return RUN_VIEW
	return 1.0 + F.n("view_in") / 100.0


func _fit_camera() -> void:
	super._fit_camera()
	if in_dark:
		cam.zoom = Vector2.ONE * view_size()


## At the edge of the picture: where a burning lamp is that can't be seen. Red and blinking is the
## one the moth goes for, violet the one it feeds on.
func _point_at_lamps(h: Control) -> void:
	var view := Rect2(Vector2.ZERO, get_viewport_rect().size)
	for l in level.lamps_in(level.NAVE):
		var at := on_screen(l.spot + Vector2(0, -20))
		var feeds: bool = eater.open() and eater.lamp == l
		if view.grow(-6.0).has_point(at) or not (l.lit() or l.flicker > 0.0 or feeds):
			continue
		var mid := view.get_center()
		var way := at - mid
		var room := view.size / 2.0 - Vector2(16, 16)
		var spot := mid + way * minf(room.x / maxf(absf(way.x), 0.01), room.y / maxf(absf(way.y), 0.01))
		if UNDER_BARS.has_point(spot):
			spot.y = UNDER_BARS.end.y + 8.0
		var tint := Color("ffd27a")
		if feeds:
			tint = Color("c08aff")
		elif l.flicker > 0.0:
			tint = Color("ff5a4a") if int(h.get_tree().get_frame() / 6.0) % 2 == 0 else Color("7a2a2a")
		var dir := mid.direction_to(at)
		h.draw_circle(spot, 8.0, Color(0.05, 0.05, 0.12, 0.85))
		h.draw_circle(spot, 5.0, tint)
		h.draw_colored_polygon(PackedVector2Array([spot + dir * 13.0, spot + dir.rotated(0.75) * 8.0, spot + dir.rotated(-0.75) * 8.0]), tint)


func hud_extra(h: Control) -> void:
	super.hud_extra(h)
	if not in_dark:
		return
	tool_display.draw_slot(h, Vector2(77, 55))
	if dark_guard and dark_guard.awake:
		_boss_bar(h, "Dark Guardian", dark_guard)
	if eater:
		_boss_bar(h, "Lamp Eater", eater)
		_point_at_lamps(h)
	if dark_t > 0.0:
		var clear := clampf(minf(dark_t, SHOWS - dark_t) / 0.4, 0.0, 1.0)
		var mid := Vector2(240, 86)
		h.draw_circle(mid, 44.0, Color(0.1, 0.1, 0.2, 0.55 * clear))
		h.draw_circle(mid, 40.0, Color(0.65, 0.6, 1, 0.25 * clear))
		Pictures.draw(h, "dark-detail", mid + Vector2(0, 36), int(dark_t * 6.0) % 4, Color(1, 1, 1, clear), 0.0, Vector2.ONE * 1.5)
