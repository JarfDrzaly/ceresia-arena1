extends "res://scripts/water.gd"
## The Light Dungeon: ten rooms in the clouds above Calidor. The heroes find the Springheels,
## run over sky rivers, ram gates, light sun plates in one run, ring the bell that opens the
## Halo Ring, and face the Solar Guardian there. Someone told it that they are evil.
## The other dungeons are still here too, behind the "Start at" slider.
## The rooms are data/levels/light_dungeon.txt. The numbers are on the tuning panel's last four pages.

const LightLevel = preload("res://scripts/light_level.gd")
const LightTools = preload("res://scripts/light_tools.gd")
const LightThing = preload("res://scripts/light_thing.gd")
const Wisp = preload("res://scripts/halo_wisp.gd")
const Sentry = preload("res://scripts/choir_sentry.gd")
const Avain = preload("res://scripts/avain_skirmisher.gd")
const Solar = preload("res://scripts/solar_guardian.gd")
const ChoirLight = preload("res://scripts/choir_light.gd")
const LightChecks = preload("res://scripts/light_checks.gd")

const LIGHT_PAGE := 25
const LIGHT_SONG := 11
const LIGHT_START := 66
const SOLAR_START := 75
## "Start over": the way in, the room, and what is done by then: Springheels, Choir Pair, Sun Dial, bell.
const LIGHT_STARTS := {67: ["㋁", "LIGHT3", false, false, false, false], 68: ["㋃", "LIGHT2", false, false, false, false],
	69: ["㋈", "LIGHT5", false, false, false, false], 70: ["㋉", "LIGHT7", true, false, false, false], 71: ["㋅", "LIGHT4", true, true, false, false],
	72: ["㋊", "LIGHT10", true, true, false, false], 73: ["㋋", "LIGHT6", true, true, true, false], 74: ["㋂", "LIGHT9", true, true, true, true],
	75: ["㋇", "LIGHT8", true, true, true, true]}
const HEELS_PICTURE := "res://art/shine-gets/Springheels-Shine-Get-16x9.png"
const LIGHT_PRIZES := {"LIGHT7": "magic", "LIGHT9": "heart"}
## Who waits where, [kind, x, y] in tiles.
const LIGHT_FOES := {
	"LIGHT2": [["wisp", 13, 4], ["red wisp", 8, 4]],
	"LIGHT4": [["avain", 27, 4], ["red wisp", 27, 8]],
	"LIGHT6": [["sentry", 23, 7], ["red sentry", 14.5, 10.5]],
}
## The two Halo Wisps that help the Choir Pair.
const HELPERS := [Vector2(24, 8.5), Vector2(24, 13)]
## Who fights beside the Solar Guardian, and who comes instead from half health on.
const RING_FOES := [["wisp", 3.5, 5.5], ["wisp", 21.5, 5.5], ["sentry", 12.5, 12.5]]
const RING_FOES_LATE := [["red wisp", 3.5, 5.5], ["red wisp", 21.5, 5.5], ["red sentry", 12.5, 12.5], ["avain", 12.5, 8]]

var in_wet_sun := false          # the dungeon's song is on
var in_sun: bool:                # in one of these rooms right now
	get: return level.in_light(screen)
var light_things: Array = []
var solar: Node2D = null
var pair: Node2D = null          # the light around the Choir Pair
var solar_thanks := false        # its last words are still to come
var light_said := ""
var sentry_told := false
var stood_on := -1               # the plate under the lead's feet
var light_t := 0.0               # above 0 while the crystal's big picture shows


func _init() -> void:
	super()
	build = "Light Dungeon 2"


func _ready() -> void:
	super._ready()
	panel.page = LIGHT_PAGE
	if in_wet_sun:
		play_song(LIGHT_SONG)   # the roads chose theirs after the first reset
	for info in _light_list():
		var n: Node2D = LightThing.new()
		n.arena = self
		n.kind = info[0]
		n.position = info[1]
		n.room = level.HALO if info[0] == "crystal" else level.screen_at(info[1]).id
		world.add_child(n)
		light_things.append(n)
	var args := OS.get_cmdline_user_args()
	if args.has("--light-selftest") or args.has("--light-shots"):
		var t := LightChecks.new()
		t.arena = self
		t.shots = args.has("--light-shots")
		add_child(t)


## [kind, where it stands]
func _light_list() -> Array:
	var out := [["bell", level.bell], ["heels", level.heels], ["crystal", level.crystal_at]]
	for id in level.light_amulets:
		out.append([LIGHT_PRIZES[id], level.light_amulets[id]])
	return out


func _make_level() -> Node2D:
	return LightLevel.new()


func _make_tools() -> Node2D:
	return LightTools.new()


func rebuild() -> void:
	super.rebuild()
	var list := _light_list()
	for i in list.size():
		light_things[i].position = list[i][1]


## The Latchline works here as in the Water Dungeon.
func has_line() -> bool:
	return super.has_line() or in_sun


func control_list(rows: Array) -> Array:
	if not in_sun:
		return super.control_list(rows)
	var out := []
	for r in rows if rows.size() > 0 else ROAD_ROWS:
		out.append(r)
	out = super.control_list(out).filter(func(r): return r[0] != "RT")
	if level.heels_taken:
		out.insert(2, ["RT", "R", "Hold to run with the Springheels. A jumps"])
		out.insert(3, ["LT", "F", "Springheels or Latchline"])
	else:
		out.insert(2, ["RT", "R", "Throw the Latchline"])
	return out


# --- Starting over, and going from room to room ---

func start_spot(from: int) -> Array:
	if from < LIGHT_START:
		return super.start_spot(from)
	# By now they have Flame Arrows and Rose's Thorn too.
	level.arrows_taken = true
	level.thorn_taken = true
	if from == LIGHT_START:
		return _front_door()
	var to: Array = LIGHT_STARTS[from]
	level.skip_to_light(to[2], to[3], to[4], to[5])
	return level.into(to[0], to[1])


func _front_door() -> Array:
	return [level.sun_in + Vector2(0, -level.tile), Vector2.UP]


func reset() -> void:
	super.reset()
	light_said = ""
	sentry_told = false
	stood_on = -1
	light_t = 0.0


func _enter_screen() -> void:
	var before := screen
	var next: RefCounted = level.screen_at(lead().position)
	if in_wet_sun and next != null and next != screen and not level.in_light(next):
		in_wet_sun = false
		tool_display.take_light_tools(false)
		if song == LIGHT_SONG:
			play_song(road_song)
	super._enter_screen()
	if screen == before:
		return
	light_said = ""
	stood_on = -1
	if not in_sun:
		return
	if not in_wet_sun:
		in_wet_sun = true
		road_song = song
		play_song(LIGHT_SONG)
	if before == null or not level.in_light(before):
		tool_display.take_light_tools(true)
	level.dim_plates()
	for info in LIGHT_FOES.get(screen.id, []):
		_add_light_foe(info[0], _tiles(info[1], info[2]))
	if screen.id == level.CHOIR and not level.pair_beaten:
		_put_pair()
		more_wisps()
	elif screen.id == level.HALO:
		level.shut_halo(not level.solar_beaten)
		solar = _put_foe(Solar.new(), level.solar_home())
		if level.solar_beaten:
			solar.kneel()
		else:
			call_helpers(false)
	if screen.id == level.HALO:
		_look_at_basin()


func _clear_bosses() -> void:
	super._clear_bosses()
	solar = null     # it goes with the other enemies
	solar_thanks = false
	if pair:
		pair.queue_free()
		pair = null
	level.halo_shut = false


func _add_light_foe(kind: String, at: Vector2) -> Node2D:
	var n: Node2D
	match kind.trim_prefix("red "):
		"wisp": n = Wisp.new()
		"sentry": n = Sentry.new()
		_: n = Avain.new()
	if n.has_method("set_up"):
		n.set_up(kind.begins_with("red "))
	return _put_foe(n, at)


## Two red Choir Sentries, the mini-boss.
func _put_pair() -> void:
	pair = ChoirLight.new()
	pair.arena = self
	pair.position = level.pair_home
	pair.z_index = 1
	world.add_child(pair)
	for i in 2:
		pair.add(_add_light_foe("red sentry", level.pair_home))
	pair._take_places()
	for s in pair.members:
		s.position = s.home


## Beside the one they help, wherever one is missing.
func more_wisps() -> void:
	for at in HELPERS:
		if not slimes.any(func(s): return s is Wisp and s.home.distance_to(_tiles(at.x, at.y)) < 4.0):
			_add_light_foe("wisp", _tiles(at.x, at.y))


## Fills up whoever is missing beside the Solar Guardian.
func call_helpers(late: bool) -> void:
	var list := RING_FOES_LATE if late else RING_FOES
	var most := mini(list.size(), int(F.n("solar_foes_late" if late else "solar_foes")))
	for info in list:
		if slimes.size() - 1 >= most:
			return
		var at := _tiles(info[1], info[2])
		if slimes.any(func(s): return s != solar and s.home.distance_to(at) < 4.0):
			continue
		_add_light_foe(info[0], at)
		add_fx("puff", at + Vector2(0, -8), {"tint": Color(1, 0.95, 0.6)})


## Losing to the Choir Pair or the Solar Guardian puts them back outside the door.
func _after_defeat() -> void:
	super._after_defeat()
	if screen.id == level.CHOIR and not level.pair_beaten:
		_put_outside(level.into(level.SHRINE_DOOR, level.HEEL_SHRINE))
	elif screen.id == level.HALO and not level.solar_beaten:
		_put_outside(level.into(level.HALO_DOOR, level.COURT_L))


# --- One tick ---

func _tick_world(dt: float) -> void:
	super._tick_world(dt)
	light_t = maxf(0.0, light_t - dt)
	for n in light_things:
		n.tick(dt)
	if not in_sun or fade_t > 0.0:
		return
	var h := lead()
	if pair:
		pair.tick(dt)
	if screen.id == level.HALO and solar and not level.solar_met:
		level.solar_met = true
		h.cancel()
		dialogue.open("solar_meets", h.who)
	elif solar_thanks and h.z <= 0.0 and h.fall_t <= 0.0 and solar.state_t <= 0.0:
		solar_thanks = false
		h.cancel()
		partner().cancel()
		dialogue.open("solar_beaten", h.who)
		level.lay_crystal()
		add_fx("upgrade", level.crystal_at)
	_watch_plates(h)
	if h.z > 0.0 or h.fall_t > 0.0 or h.down_t > 0.0 or tool_display.hooking():
		return
	_talk_of_ways(h)
	if level.springs.has(screen.id) and h.position.distance_to(level.springs[screen.id]) < FOUNTAIN_REACH:
		_drink()
	if screen.id == level.HEEL_SHRINE and not level.heels_taken and h.position.distance_to(level.heels) < TAKE:
		_find_heels()
	if level.light_amulets.has(screen.id) and not level.amulets_taken.has(screen.id) and h.position.distance_to(level.light_amulets[screen.id]) < TAKE:
		gift = LIGHT_PRIZES[screen.id]
		gift_t = 0.0
		h.cancel()
		partner().cancel()
		sfx.play("tick")
	if screen.id == level.HALO and level.crystal_at != Vector2.ZERO and not level.light_crystal_taken and h.position.distance_to(level.crystal_at) < TAKE:
		_take_light_crystal(h)


## The river carries them, less while they run on it.
func _settle(h: Node2D, dt: float) -> void:
	super._settle(h, dt)
	if not in_sun or h.z > 0.0 or h.fall_t > 0.0 or h.down_t > 0.0 or tool_display.hooking():
		return
	if level.at(h.position) != "w":
		return
	var speed: float = F.n("river_run") if tool_display.running() else F.n("river_carry")
	h.position = collide(h.position + Vector2(0, speed * dt), h.RADIUS)


## The light around the Choir Pair can't be walked through.
func collide(p: Vector2, r: float) -> Vector2:
	p = super.collide(p, r)
	if pair and pair.on:
		p = super.collide(_out_of(pair.position, pair.wide + r, p), r)
	return p


func _out_of(mid: Vector2, wide: float, p: Vector2) -> Vector2:
	var off := p - mid
	return p if off.length() >= wide else mid + (off.normalized() if off.length() > 0.1 else Vector2.LEFT) * wide


func _find_heels() -> void:
	level.heels_taken = true
	lead().cancel()
	partner().cancel()
	lead().facing = Vector2.DOWN
	tool_display.take_light_tools(true)
	challenges.show_find("heels", HEELS_PICTURE)


# --- Gates, plates and the bell ---

func gate_broken(cell: Vector2i) -> void:
	level.break_gate(cell)
	shake = maxf(shake, 5.0)
	sfx.play("slam")
	sfx.play("crack")
	for i in 5:
		add_fx("puff", level.middle(cell) + Vector2.from_angle(i * TAU / 5.0) * 9.0, {"tint": Color(1, 0.88, 0.5)})


func ring_the_bell() -> void:
	var first: bool = not level.bell_rung
	level.ring_bell()
	shake = maxf(shake, 6.0)
	sfx.play("upgrade")
	sfx.play("slam")
	if first:
		sfx.play("solved")
		tool_display.report("The bell rings through the whole dungeon! Two doors open at the Sun Court.")


## A plate glows from the moment they step on it, and keeps full while they stand there.
func _watch_plates(h: Node2D) -> void:
	var id: String = screen.id
	if level.glow[id].is_empty():
		return
	var i: int = level.plate_at(id, h.position) if h.z <= 0.0 and h.fall_t <= 0.0 else -1
	if i >= 0:
		if level.glow[id][i] <= 0.0 or i != stood_on:
			sfx.play("ready")
		level.glow[id][i] = level.glow_time(id)
	stood_on = i
	if not level.all_lit(id):
		return
	if id == level.CHOIR:
		if pair and pair.on:
			pair.go_out()
	elif id == level.HALO:
		if solar:
			solar.go_dark()
	elif id == level.TOWER:
		if not level.tower_done:
			level.tower_done = true
			level.lay_light_floor()
			sfx.play("solved")
			shake = maxf(shake, 3.0)
			tool_display.report("Both suns glow at once! A bridge of light opens.")
	elif not level.dial_done:
		level.dial_done = true
		level.lay_light_floor()
		sfx.play("solved")
		shake = maxf(shake, 3.0)
		tool_display.report("All four glow at once! The door to the north opens.")


func _take_light_crystal(h: Node2D) -> void:
	level.light_crystal_taken = true
	add_fx("upgrade", h.position)
	play_jingle()
	h.cancel()
	partner().cancel()
	h.facing = Vector2.DOWN
	light_t = SHOWS
	end_words = ["You got the Light crystal!", "The Light Dungeon is done, and so is this test."]
	end_t = 8.0


## Says why a way is shut, once each time they come near.
func _talk_of_ways(h: Node2D) -> void:
	var near := ""
	for way in [level.RIVER_DOOR, level.CHOIR_DOOR, level.DIAL_DOOR, level.BELL_DOOR, level.HALO_DOOR]:
		var at: Vector2 = level.door_at(way, screen.id)
		if at != Vector2.INF and level.way_shut(way, screen.id) and at.distance_to(h.position) < DOOR_NEAR:
			near = way
	if near == "" and not level.heels_taken:
		for cell in level.gates:
			if not level.gates[cell] and level.middle(cell).distance_to(h.position) < DOOR_NEAR:
				near = "gate"
	if near == light_said:
		return
	light_said = near
	match near:
		"": return
		"gate": tool_display.report("Cracked gold. A strike won't do, it takes a run-up.")
		level.HALO_DOOR:
			if screen.id != level.HALO:
				tool_display.report("A great door with a dark sun. It waits for a bell.")
		level.BELL_DOOR: tool_display.report("Shut. A bell is carved over it.")
		level.DIAL_DOOR: tool_display.report("Shut. Four suns are carved over it.")
		_: tool_display.report("Shut. Two singers with shields are carved over it.")


# --- Enemies ---

func sentry_struck() -> void:
	if not sentry_told:
		sentry_told = true
		tool_display.report("The shield turns the blow. Run into it with the Springheels!")


func slime_beaten(s: Node2D) -> void:
	if solar and s == solar:
		_solar_down()
		return
	super.slime_beaten(s)
	if pair and pair.members.has(s):
		pair.lost(s)
		if pair.members.is_empty():
			_pair_down()


func _drop_helpers() -> void:
	for other in slimes.duplicate():
		if other == solar:
			continue
		add_fx("puff", other.position + Vector2(0, -8), {"tint": Color(1, 0.95, 0.6)})
		slimes.erase(other)
		other.queue_free()


func _pair_down() -> void:
	pair.queue_free()
	pair = null
	_drop_helpers()
	level.pair_beaten = true
	level.lay_light_floor()
	level.dim_plates()
	shake = 6.0
	sfx.play("solved")
	tool_display.report("The Choir falls silent. Two doors open at the Sun Court.")


## It isn't destroyed. It kneels, and sees that it was lied to.
func _solar_down() -> void:
	solar.kneel()
	_drop_helpers()
	level.solar_beaten = true
	level.shut_halo(false)
	level.dim_plates()
	solar_thanks = true
	shake = 7.0
	sfx.play("slam")
	sfx.play("solved")


# --- Pots with magic ---

func break_pot(p: Node2D) -> void:
	if not in_sun or not heroes.any(func(h): return h.mp < h.max_mp):
		super.break_pot(p)
		return
	p.smash()
	spawn_drop("magic", p.position)


# --- Display ---

func _fit_camera() -> void:
	super._fit_camera()
	if in_sun and screen.id == level.HALO and cam.zoom.x < 1.0:
		_look_at_basin()


func hud_extra(h: Control) -> void:
	super.hud_extra(h)
	if not in_sun:
		return
	tool_display.draw_slot(h, Vector2(77, 55))
	if solar and not level.solar_beaten:
		_boss_bar(h, "Solar Guardian", solar)
	if pair:
		_boss_bar(h, "Choir Pair", pair)
	if light_t > 0.0:
		var clear := clampf(minf(light_t, SHOWS - light_t) / 0.4, 0.0, 1.0)
		var mid := Vector2(240, 86)
		h.draw_circle(mid, 44.0, Color(0.1, 0.1, 0.2, 0.55 * clear))
		h.draw_circle(mid, 40.0, Color(1, 0.95, 0.6, 0.25 * clear))
		Pictures.draw(h, "light-detail", mid + Vector2(0, 36), int(light_t * 6.0) % 4, Color(1, 1, 1, clear), 0.0, Vector2.ONE * 1.5)
