extends "res://scripts/hideout.gd"
## The Water Dungeon: twelve rooms on three floors. The heroes swim while the water is high.
## Three wheels drain it, floor by floor, and then the Latchline crosses where there was water.
## At the bottom lies the boss key, a faucet handle: it fills the top floor again, up to the
## door of the Shard-Changed Fish.
## The other dungeons are still here too, behind the "Start at" slider.
## The rooms are data/levels/water_dungeon.txt. The numbers are on the tuning panel's last two pages.

const WaterLevel = preload("res://scripts/water_level.gd")
const WaterTools = preload("res://scripts/water_tools.gd")
const WaterThing = preload("res://scripts/water_thing.gd")
const Eel = preload("res://scripts/eel.gd")
const Skater = preload("res://scripts/skater.gd")
const Sentinel = preload("res://scripts/sentinel.gd")
const Guardian = preload("res://scripts/tide_guardian.gd")
const Fish = preload("res://scripts/shard_fish.gd")
const WaterFallen = preload("res://scripts/water_fallen.gd")
const Kelsira = preload("res://scripts/kelsira.gd")
const WaterChecks = preload("res://scripts/water_checks.gd")

const WATER_PAGE := 20
const WATER_SONG := 10
const WATER_START := 52
## "Start over": the way in, the room, what the water counts by then, and whether they carry the key.
const WATER_STARTS := {53: ["㊳", "WATER2", 0, false], 54: ["㊵", "WATER6", 0, false], 55: ["㊶", "WATER5", 0, false], 56: ["㊷", "WATER3", 1, false],
	57: ["㊹", "WATER4", 1, false], 58: ["㊻", "WATER7", 1, false], 59: ["㊼", "WATER11", 2, false], 60: ["㊾", "WATER10", 3, false],
	61: ["㊿", "WATER12", 3, true], 62: ["㊷", "WATER5", 3, true], 63: ["㊸", "WATER8", 4, true], 64: ["㊽", "WATER9", 2, false], 65: ["㊸", "WATER8", 4, true]}
const KELSIRA_START := 65
const INFERNO := 1               # its place in Dani's list of spells
const TURN_REACH := 32.0         # how close to a wheel to turn it
const WATER_PRIZES := {"WATER2": "magic", "WATER9": "heart"}
const BASIN_VIEW := 0.6          # the camera backs off so all nine platforms show, in the middle of the screen
const BANK := Vector2(13.5, 2.5) # in the Sluice Hall, near the way to the fish
## Who waits where, [kind, x, y] in tiles. HIGH is with the water in, LOW without it.
const HIGH := {
	"WATER3": [["skater", 21, 6], ["red skater", 15, 11]],
	"WATER4": [["red skater", 7, 8], ["eel", 17, 9]],
	"WATER5": [["sentinel", 8, 2]],
	"WATER6": [["eel", 8, 7]],
	"WATER11": [["eel", 8, 8], ["red eel", 18, 7]],
}
const LOW := {
	"WATER3": [["gap eel", 17, 4]],
	"WATER4": [["gap eel", 16, 8]],
	"WATER5": [["sentinel", 8, 2], ["gap eel", 14, 6]],
	"WATER10": [["sentinel", 9, 2.5], ["sentinel", 13, 7]],
	"WATER11": [["floor eel", 20.5, 4.5], ["floor eel", 23.5, 4.5], ["red floor eel", 21.5, 10.5]],
}

var in_wet := false
var in_tide: bool:               # in one of these rooms right now
	get: return level.in_water(screen)
var lower := false               # the lead stands on sunken floor, too low to climb the bank
var water_things: Array = []
var near_thing: Node2D = null    # the wheel or faucet that X would turn
var guardian: Node2D = null
var fish: Node2D = null
var kelsira: Node2D = null
var said := ""                   # the shut way last talked about
var shell_told := false
var shield_told := false
var water_t := 0.0               # above 0 while the crystal's big picture shows


func _init() -> void:
	super()
	build = "Water Dungeon 2.2"


func _ready() -> void:
	super._ready()
	panel.page = WATER_PAGE
	if in_wet:
		play_song(WATER_SONG)   # the roads chose theirs after the first reset
	for info in _water_list():
		var n: Node2D = WaterThing.new()
		n.arena = self
		n.kind = info[0]
		n.position = info[1]
		n.room = level.screen_at(info[1]).id
		if info.size() > 2:
			n.pole = info[2]
		world.add_child(n)
		water_things.append(n)
	var args := OS.get_cmdline_user_args()
	if args.has("--water-selftest") or args.has("--water-shots"):
		var t := WaterChecks.new()
		t.arena = self
		t.shots = args.has("--water-shots")
		add_child(t)


## [kind, where it stands]
func _water_list() -> Array:
	var foot := Vector2(0, level.tile / 2.0 - 2.0)
	var out := [["faucet", level.faucet + foot], ["gate", level.key_gate], ["key", level.boss_key], ["crystal", level.platform_mid(4) + Vector2(0, 12)]]
	for id in level.wheels:
		out.append(["wheel", level.wheels[id] + foot])
	for id in level.water_amulets:
		out.append([WATER_PRIZES[id], level.water_amulets[id]])
	for id in level.rings_here:
		for r in level.rings_here[id]:
			out.append(["pole", r[1] + Vector2(0, 3), r])
	return out


## Whether they carry the Latchline here.
func has_line() -> bool:
	return in_tide


func _make_level() -> Node2D:
	return WaterLevel.new()


func _make_tools() -> Node2D:
	return WaterTools.new()


func rebuild() -> void:
	super.rebuild()
	var list := _water_list()
	for i in list.size():
		water_things[i].position = list[i][1]
		if list[i].size() > 2:
			water_things[i].pole = list[i][2]


func control_list(rows: Array) -> Array:
	var out: Array = super.control_list(rows)
	if not in_tide:
		return out
	return out.map(func(r): return ["RT", "R", "Throw the Latchline toward a pole with a ball"] if r[0] == "RT" else ["A", "Space", "Jump. In water: hold a direction, one stroke per tap"] if r[0] == "A" else ["X", "X / J", "Read, or turn a wheel, when an X shows"] if r[2].begins_with("Read") else r)


# --- Starting over, and going from room to room ---

func start_spot(from: int) -> Array:
	if from < WATER_START:
		return super.start_spot(from)
	# By now they have Flame Arrows and Rose's Thorn too.
	level.arrows_taken = true
	level.thorn_taken = true
	if from == WATER_START:
		return [level.tide_in + Vector2(0, -level.tile * 1.4), Vector2.UP]
	var to: Array = WATER_STARTS[from]
	level.skip_to_water(to[2], to[3])
	level.fish_beaten = from == KELSIRA_START
	return level.into(to[0], to[1])


func reset() -> void:
	super.reset()
	said = ""
	shell_told = false
	shield_told = false
	lower = false
	water_t = 0.0
	if int(F.n("start_at")) < WATER_START:
		return
	for sibling in challenges.learned:
		challenges.learned[sibling] = true
	for h in heroes:
		h.spell_i = INFERNO if h.who == "dani" else THORN
		h.mp = float(h.max_mp)


func _enter_screen() -> void:
	var before := screen
	var next: RefCounted = level.screen_at(lead().position)
	if next != null and next != screen:
		_clear_bosses()
		if in_wet and not level.in_water(next):
			in_wet = false
			tool_display.take_latchline(false)
			if song == WATER_SONG:
				play_song(road_song)
	super._enter_screen()
	if screen == before:
		return
	cam.zoom = Vector2.ONE
	said = ""
	lower = false
	near_thing = null
	if not in_tide:
		return
	if not in_wet:
		in_wet = true
		road_song = song
		play_song(WATER_SONG)
	tool_display.take_latchline(true)
	_add_water_foes()
	if screen.id == level.BASIN:
		_look_at_basin()


func _clear_bosses() -> void:
	guardian = null
	if fish:
		fish.clear()
		fish.queue_free()
		fish = null
	kelsira = null   # she goes with the other enemies
	level.fish_shut = false


func _add_water_foes() -> void:
	var low: bool = level.is_low(screen.id)
	for info in (LOW if low else HIGH).get(screen.id, []):
		if screen.id == level.LOCK_HOUSE and level.lock_done:
			break
		_add_water_foe(info[0], Vector2(info[1], info[2]))
	if screen.id == level.TIDE_SHRINE and not level.guardian_beaten:
		guardian = _put_foe(Guardian.new(), _tiles(12, 7))
		guardian.home_box = Rect2(_tiles(3, 5.6), Vector2(18, 2.8) * level.tile)
	elif screen.id == level.BASIN and not level.fish_beaten:
		level.shut_fish(true)
		fish = Fish.new()
		fish.arena = self
		fish.origin = _tiles(0, 0)
		world.add_child(fish)
	elif screen.id == level.BASIN and not level.kelsira_beaten:
		level.shut_fish(true)
		_bring_kelsira(4)


func _bring_kelsira(i: int) -> void:
	kelsira = Kelsira.new()
	kelsira.origin = _tiles(0, 0)
	_put_foe(kelsira, level.platform_mid(i))


## She crashes through the north wall, onto a platform they aren't on.
func _kelsira_comes() -> void:
	var i: int = 1 if level.platform_at(level.cell_of(lead().position)) == 4 else 4
	_bring_kelsira(i)
	kelsira.bash_in(i)
	level.open_hole()
	shake = 7.0
	sfx.play("slam")
	sfx.play("splash")
	for k in 6:
		add_fx("puff", _tiles(11.2 + k * 0.55, 1.0 + k % 2 * 0.5), {"tint": Color(0.6, 0.72, 0.85)})


## A spot in this room, in tiles.
func _tiles(x: float, y: float) -> Vector2:
	return (Vector2(screen.cells.position) + Vector2(x, y)) * level.tile


func _add_water_foe(kind: String, at: Vector2) -> Node2D:
	var red := kind.begins_with("red ")
	var n: Node2D
	match kind.trim_prefix("red "):
		"sentinel": n = Sentinel.new()
		"skater":
			n = Skater.new()
			n.set_up(red)
		_:
			n = Eel.new()
			n.set_up({"eel": "swim", "gap eel": "leap", "floor eel": "floor"}[kind.trim_prefix("red ")], red)
	return _put_foe(n, _tiles(at.x, at.y))


func _put_foe(n: Node2D, at: Vector2) -> Node2D:
	n.arena = self
	n.position = at
	n.home = at
	world.add_child(n)
	n.state_t += 0.5 * slimes.size()   # they take turns
	slimes.append(n)
	return n


## Losing to the Tide Guardian or the fish puts them back outside the door. Losing to Kelsira
## puts them at the way into the dungeon. The fish stays beaten, so then only she waits inside.
func _after_defeat() -> void:
	super._after_defeat()
	if screen.id == level.TIDE_SHRINE and not level.guardian_beaten:
		_put_outside(level.into(level.GUARD_DOOR, level.WHIRL_WELL))
	elif screen.id == level.BASIN and level.fish_beaten and not level.kelsira_beaten:
		_put_outside([level.tide_in + Vector2(0, -level.tile * 1.4), Vector2.UP])
	elif screen.id == level.BASIN and not level.fish_beaten:
		_put_outside(level.into(level.FISH_DOOR, level.SLUICE))
		safe_spot = _tiles(BANK.x, BANK.y)


func _put_outside(spot: Array) -> void:
	lead().position = spot[0]
	lead().facing = spot[1]
	safe_spot = spot[0]
	_rejoin()
	partner().modulate.a = 1.0
	_enter_screen()


# --- One tick ---

func _tick_world(dt: float) -> void:
	super._tick_world(dt)
	water_t = maxf(0.0, water_t - dt)
	for n in water_things:
		n.tick(dt)
	if not in_tide or fade_t > 0.0:
		return
	if fish:
		fish.tick(dt)
		if fish and level.fish_beaten and fish.gone > 1.6:
			fish.queue_free()
			fish = null
			if not level.kelsira_beaten:
				_kelsira_comes()
	if kelsira and kelsira.landed:
		kelsira.landed = false
		if not level.kelsira_met:
			level.kelsira_met = true
			lead().cancel()
			dialogue.open("kelsira_enters", lead().who)
	var h := lead()
	if h.z > 0.0 or h.fall_t > 0.0 or h.down_t > 0.0 or tool_display.hooking():
		return
	_talk_of_doors(h)
	if level.springs.has(screen.id) and h.position.distance_to(level.springs[screen.id]) < FOUNTAIN_REACH:
		_drink()
	if level.water_amulets.has(screen.id) and not level.amulets_taken.has(screen.id) and h.position.distance_to(level.water_amulets[screen.id]) < TAKE:
		gift = WATER_PRIZES[screen.id]
		gift_t = 0.0
		h.cancel()
		partner().cancel()
		sfx.play("tick")
	if screen.id == level.LOCK_HOUSE and level.lock_done and not level.has_faucet_key and h.position.distance_to(level.boss_key) < TAKE:
		_take_key(h)
	if screen.id == level.BASIN and level.kelsira_beaten and not level.water_crystal_taken and kelsira == null and h.position.distance_to(level.platform_mid(4)) < TAKE:
		_take_water_crystal(h)


## Swimming, the water carries them. On the sunken floor the bank is a wall.
func _settle(h: Node2D, dt: float) -> void:
	super._settle(h, dt)
	if not in_tide or h.fall_t > 0.0 or h.down_t > 0.0 or tool_display.hooking():
		return
	if h.z <= 0.0:
		lower = level.at(h.position) == level.LOW
	if not h.swimming:
		return
	var push: Vector2 = level.flow_at(h.position)
	if push != Vector2.ZERO:
		h.position = collide(h.position + push * dt, h.RADIUS)


func collide(p: Vector2, r: float) -> Vector2:
	p = super.collide(p, r)
	return level.push_out(p, r, ".") if lower and in_tide else p


## An enemy stays in its room and on its own kind of ground.
func keep_foe(p: Vector2, ground: String) -> Vector2:
	var box: Rect2 = level.screen_box(screen).grow(-level.tile - T.SLIME_RADIUS)
	return level.push_out(p, T.SLIME_RADIUS, ground).clamp(box.position, box.end)


## The line holds when someone is hurt on it. If they faint, the other one goes on along it.
func swap_hero() -> void:
	var old := lead()
	super.swap_hero()
	if lead() != old and tool_display.hooking() and tool_display.hook_hero == old:
		tool_display.hook_hero = lead()


func hero_fainted() -> void:
	super.hero_fainted()
	if defeat_t > 0.0 and in_tide:
		tool_display.hook_phase = ""


# --- Wheels, the faucet and the boss key ---

## Runs before the heroes act, so a press used here never becomes a strike.
func _hands() -> void:
	near_thing = null
	if not in_tide:
		super._hands()
		return
	var h := lead()
	if fade_t > 0.0 or h.z > 0.0 or h.swimming or h.hurt_t > 0.0 or h.fall_t > 0.0 or h.down_t > 0.0 or h.action != "" or tool_display.hooking():
		return
	for n in water_things:
		if n.room == screen.id and n.kind in ["wheel", "faucet"] and n.position.distance_to(h.position) < TURN_REACH and h.position.y > n.position.y - 4.0:
			if n.kind == "faucet" and not level.faucet_free() or n.kind == "wheel" and level.water >= level.WHEELS[n.room]:
				continue
			near_thing = n
	if near_thing and h.attack_buffer > 0.0:
		h.attack_buffer = 0.0
		h.facing = Vector2.UP
		_turn(near_thing)


func _turn(n: Node2D) -> void:
	if n.kind == "faucet":
		if not level.has_faucet_key:
			sfx.play("deny")
			tool_display.report("A faucet, but its handle is missing.")
			return
		if level.water < 3:
			return
		n.spin_t = 1.4
		_change_water(3 if level.water == 4 else 4)
		tool_display.report("The top floor fills up again! Swim to the door with the fish." if level.water == 4 else "The top floor drains again.")
		return
	if screen.id == level.TIDE_SHRINE and not level.guardian_beaten:
		sfx.play("deny")
		tool_display.report("It won't budge while the Tide Guardian holds the water.")
		return
	n.spin_t = 1.4
	_change_water(level.WHEELS[n.room])
	tool_display.report({level.SLUICE: "The top floor drains! There were stairs under the water.",
		level.TIDE_SHRINE: "The middle floor drains! The great whirlpool is gone.",
		level.DROWNED: "The bottom floor drains! A door shows in the east."}[screen.id])


func _change_water(to: int) -> void:
	level.set_water(to)
	shake = maxf(shake, 4.0)
	sfx.play("slam")
	sfx.play("splash")
	sfx.play("solved")
	for s in slimes:
		s.queue_free()
	slimes.clear()
	guardian = null
	_add_water_foes()
	_rejoin()


func _take_key(h: Node2D) -> void:
	level.take_faucet_key()
	add_fx("upgrade", h.position)
	play_jingle()
	shake = maxf(shake, 2.0)
	end_words = ["You got the boss key!", "It is a faucet handle. The gate to the east is open."]
	end_t = 5.0


func _take_water_crystal(h: Node2D) -> void:
	level.water_crystal_taken = true
	add_fx("upgrade", h.position)
	play_jingle()
	h.cancel()
	partner().cancel()
	h.facing = Vector2.DOWN
	water_t = SHOWS
	end_words = ["You got the Water crystal!", "The Water Dungeon is done, and so is this test."]
	end_t = 8.0


## Says why a way is shut, once each time they come near.
func _talk_of_doors(h: Node2D) -> void:
	var near := ""
	for way in [level.HUB_DOOR, level.DOWN_DOOR, level.DRAIN_DOOR, level.LOCK_DOOR_W, level.CLIMB_DOOR, level.FISH_DOOR]:
		var at: Vector2 = level.door_at(way, screen.id)
		if at != Vector2.INF and level.way_shut(way, screen.id) and at.distance_to(h.position) < DOOR_NEAR:
			near = way
	if screen.id == level.LOCK_HOUSE and not level.has_faucet_key and absf(h.position.x - level.key_gate.x) < 30.0 and absf(h.position.y - level.key_gate.y) < 60.0:
		near = "gate"
	if near == said:
		return
	said = near
	match near:
		"": return
		"gate": tool_display.report("The lock takes a key shaped like a cross.")
		level.CLIMB_DOOR: tool_display.report("Barred from below.")
		level.FISH_DOOR:
			if fish or kelsira:
				return
			tool_display.report("A great door with a fish on it, far above the floor." if level.is_low(screen.id) else "It won't open. The water isn't high enough yet.")
		_: tool_display.report("There is a way down here, but it is full of water." if near != level.HUB_DOOR else "This door is under water.")


# --- Enemies ---

func slime_beaten(s: Node2D) -> void:
	if not "no_hook" in s:
		super.slime_beaten(s)
		return
	slimes.erase(s)
	s.queue_free()
	if not s.fallen_look().is_empty():
		var n: Node2D = WaterFallen.new()
		n.look = s.fallen_look()
		n.position = s.position
		world.add_child(n)
		fallen.append(n)
	add_fx("puff", s.position + Vector2(0, -8), {"tint": Color(0.75, 0.92, 1)})
	add_fx("ripple", s.position, {"size": 20.0})
	sfx.play("splat")
	if s == guardian:
		guardian = null
		level.guardian_beaten = true
		shake = 5.0
		sfx.play("solved")
		tool_display.report("The Tide Guardian sinks. The wheel is free.")
		return
	roll_drop(s.position)
	if screen.id == level.LOCK_HOUSE and slimes.is_empty() and not level.lock_done:
		level.lock_done = true
		sfx.play("solved")
		add_fx("upgrade", level.boss_key)
		tool_display.report("Something falls from their shells: the boss key!")


func shell_struck() -> void:
	if not shell_told:
		shell_told = true
		tool_display.report("The shell turns the blow. Get behind it, or wait for its lunge.")


func fish_beaten() -> void:
	level.fish_beaten = true
	shake = 6.0
	sfx.play("slam")
	sfx.play("solved")
	add_fx("ripple", fish.position, {"size": 50.0})
	tool_display.report("The fish is beaten!")


func shield_struck() -> void:
	if not shield_told:
		shield_told = true
		tool_display.report("Her shield turns it away. Get behind her!")


## The last blow lands. She still has to get away.
func kelsira_beaten() -> void:
	shake = 6.0
	sfx.play("solved")
	add_fx("puff", kelsira.position + Vector2(0, -16), {"tint": Color(1, 0.8, 0.7)})
	tool_display.report("Kelsira drops to one knee!")


func kelsira_left() -> void:
	slimes.erase(kelsira)
	kelsira.queue_free()
	kelsira = null
	level.kelsira_beaten = true
	level.shut_fish(false)
	add_fx("upgrade", level.platform_mid(4))
	sfx.play("solved")
	tool_display.report("Kelsira is gone. Something shines on the middle platform.")


## Inferno from a bank melts the Tide Guardian's shell.
func _hit_barriers() -> void:
	super._hit_barriers()
	if not guardian or not guardian.shelled:
		return
	for e in effects:
		if e.kind == "inferno" and not e.dead and e.t < 0.3 and _burns(e, guardian.position):
			guardian.melt()
			return


# --- Pots with magic ---

## Here they always hold magic while someone could use it.
func break_pot(p: Node2D) -> void:
	if not in_tide or not heroes.any(func(h): return h.mp < h.max_mp):
		super.break_pot(p)
		return
	p.smash()
	spawn_drop("magic", p.position)


## Dani can't pay for Inferno, and there is still ice here.
func _pots_needed() -> bool:
	if not in_tide:
		return super._pots_needed()
	if _magic_about() or not heroes.any(func(h): return h.who == "dani" and h.mp < T.SPELLS["dani"][INFERNO]["cost"]):
		return false
	return guardian != null or level.ice_cells_w.keys().any(func(c): return screen.cells.has_point(c) and not level.ice_cells_w[c].open)


# --- Display ---

## All of the Deep Basin at once, in the middle of the screen.
func _look_at_basin() -> void:
	cam.zoom = Vector2.ONE * BASIN_VIEW
	var view := get_viewport_rect().size / BASIN_VIEW
	var corner: Vector2 = level.screen_box(screen).get_center() - view / 2.0
	cam.limit_left = int(corner.x)
	cam.limit_top = int(corner.y)
	cam.limit_right = int(corner.x + view.x)
	cam.limit_bottom = int(corner.y + view.y)
	cam.reset_smoothing()


func _fit_camera() -> void:
	super._fit_camera()
	if in_tide and screen.id == level.BASIN and cam.zoom.x < 1.0:
		_look_at_basin()


func screen_rect() -> Rect2:
	var view := get_viewport_rect().size / cam.zoom
	return Rect2(cam.get_screen_center_position() - view / 2.0, view)


func hud_extra(h: Control) -> void:
	super.hud_extra(h)
	if not in_tide:
		return
	tool_display.draw_slot(h, Vector2(77, 55))
	if level.has_faucet_key and level.water != 4:
		h.draw_circle(Vector2(462, 44), 13.0, Color(0.1, 0.1, 0.2, 0.5))
		WaterThing.draw_handle(h, Vector2(462, 44), 1.2)
	if guardian:
		_boss_bar(h, "Tide Guardian", guardian)
	if kelsira:   # the bar is hers alone, so nobody takes the fish for the end
		_boss_bar(h, "Kelsira", kelsira)
	if water_t > 0.0:
		var clear := clampf(minf(water_t, SHOWS - water_t) / 0.4, 0.0, 1.0)
		var mid := Vector2(240, 86)
		h.draw_circle(mid, 44.0, Color(0.1, 0.1, 0.2, 0.55 * clear))
		h.draw_circle(mid, 40.0, Color(0.7, 0.9, 1, 0.2 * clear))
		Pictures.draw(h, "water-detail", mid + Vector2(0, 36), int(water_t * 6.0) % 4, Color(1, 1, 1, clear), 0.0, Vector2.ONE * 1.5)
