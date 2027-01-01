extends "res://scripts/ice.gd"
## The Fire Dungeon, entered from Ember Rise: lava to jump, fire vents, stones that harden
## in the slag, Cinder Newts, the Popstone Bombs and the walls they break.
## The Ice Dungeon is here too, so the bombs also open its cracked wall.
## The rooms are data/levels/fire_dungeon.txt. The numbers are on the tuning panel's last three pages.

const FireLevel = preload("res://scripts/fire_level.gd")
const FireTools = preload("res://scripts/fire_tools.gd")
const FireThing = preload("res://scripts/fire_thing.gd")
const Stone = preload("res://scripts/stone.gd")
const Newt = preload("res://scripts/cinder_newt.gd")
const Ember = preload("res://scripts/ember.gd")
const Carry = preload("res://scripts/carry_sprites.gd")
const Kilnback = preload("res://scripts/kilnback.gd")
const Lizard = preload("res://scripts/fire_lizard.gd")
const LizardFire = preload("res://scripts/lizard_fire.gd")
const Pot = preload("res://scripts/pot.gd")
const PillarPicture = preload("res://scripts/pillar.gd")
const Moth = preload("res://scripts/ember_moth.gd")
const Sparks = preload("res://scripts/sparks.gd")
const LavaShot = preload("res://scripts/lava_shot.gd")
const FireChecks = preload("res://scripts/fire_checks.gd")

const FIRE_PAGE := 11
const FIRE_SONG := 7
const LIZARD_STORY := ["res://art/cutscenes/fire-lizard/01-nunes-enchants-fire-lizard.png", "res://art/cutscenes/fire-lizard/02-fire-lizard-growth.png"]
const BOMBS_PICTURE := "res://art/shine-gets/Popstone-Bomb-Shine-Get-16x9.png"
const FLAME_START := 15
const FIRE_STARTS := {16: ["8", "FIRE"], 17: ["①", "FIRE2"], 18: ["②", "FIRE3"], 19: ["③", "FIRE4"], 20: ["⑤", "FIRE5"],
	21: ["⑥", "FIRE6"], 22: ["⑦", "FIRE7"], 23: ["⑧", "FIRE13"], 24: ["⑨", "FIRE9"],
	25: ["⑩", "FIRE10"], 26: ["⑪", "FIRE11"], 27: ["⑫", "FIRE12"], 28: ["⑬", "FIRE13"]}   # "Start over": the way in, and the room
const BLAST_SIZE := 1.3          # its picture is then about as wide as its reach
const BREAK_REACH := 36.0        # a tile and a half: a bomb clears the 3 by 3 tiles around it
const KNOCK_REACH := 22.0        # a strike this close to a cracked wall sounds hollow
const PILLAR_REACH := 44.0       # how far a bomb can lie from a pillar it topples
const JET_DAMAGE := 1
const JET_PUSH := 0.6            # tiles, so nobody is thrown off the ledge
const LIFT_ANGLE := 60.0         # degrees either side of where the hero faces
const PLATE_SNAP := 16.0         # a stone this close to the plate settles on it
const PLATE_REACH := 11.0
const POWDER_REACH := 36.0       # how far a bomb can lie from the powder it lights
const CORD_REACH := 32.0
const ICE_REACH := 26.0
const STONES_BACK := 0.9         # before used up stones come back

var in_fire := false
var fire_things: Array = []
var embers: Array = []
var stones: Array = []
var carried: Node2D = null
var lift_target: Node2D = null
var stones_t := 0.0
var on_plate := false
var knocked := false             # this strike has already been tried against the walls
var last_jets := []
var pots: Array = []
var pots_t := 0.0
var pillars: Array = []          # pictures only
var last_pads := []
var shots_left := {}             # mouth: seconds until its next shot, one tick ago
var kiln_wave := 0               # 1 while the Newts are there, 2 for the Kilnback. Also in the Forge Gate.
var lizard: Node2D = null
var stories := not testing()     # the checks turn them on where they need them
var lizard_told := false         # how Nunes made it grow, once each time the game is started over
var by_ice := false


func _init() -> void:
	super()
	build = "Ceresia Dungeons 5"


func _ready() -> void:
	super._ready()
	panel.page = FIRE_PAGE
	for info in _thing_list():
		var n: Node2D = FireThing.new()
		n.arena = self
		n.kind = info[0]
		n.position = info[1]
		n.room = info[2]
		world.add_child(n)
		fire_things.append(n)
	var args := OS.get_cmdline_user_args()
	if args.has("--fire-selftest") or args.has("--fire-shots"):
		var t := FireChecks.new()
		t.arena = self
		t.shots = args.has("--fire-shots")
		add_child(t)


func _thing_list() -> Array:
	return [["bombs", level.bombs, ""], ["magic", level.fire_amulets[level.CELLS], level.CELLS], ["heart", level.fire_amulets[level.ASH], level.ASH],
		["brazier", level.high_brazier, ""], ["crystal", level.crown, ""]]


func _make_level() -> Node2D:
	return FireLevel.new()


func _make_tools() -> Node2D:
	return FireTools.new()


func control_list(rows: Array) -> Array:
	var out: Array = super.control_list(rows).duplicate()
	out[2] = ["X", "X / J", "Read, talk or lift a stone, when an X shows"]
	out.insert(6, ["RT", "R", "Set down a bomb. Pots and bushes hold more"])
	return out


func rebuild() -> void:
	super.rebuild()
	var list := _thing_list()
	for i in list.size():
		fire_things[i].position = list[i][1]


# --- Starting over, and going from room to room ---

func start_spot(from: int) -> Array:
	if F.n("start_bombs") > 0.0:
		level.bombs_taken = true
	if from == FLAME_START:
		for at in level.links["8"]:
			if level.screen_at(at).id == "C4":
				return [at + Vector2(0, level.tile * 3.6), Vector2.UP]
	if FIRE_STARTS.has(from):
		var to: Array = FIRE_STARTS[from]
		level.skip_to_fire(level.CROWN if from == 23 else to[1])
		return level.into(to[0], to[1])
	return super.start_spot(from)


func reset() -> void:
	super.reset()
	knocked = false
	lizard_told = false
	# Only Angela can break the wall of flame.
	if int(F.n("start_at")) == FLAME_START and challenges.hero_knows("angela"):
		lead_with("angela")


func _enter_screen() -> void:
	var before := screen
	super._enter_screen()
	if screen == before:
		return
	for list in [embers, stones, pots, pillars]:
		for n in list:
			n.queue_free()
		list.clear()
	carried = null
	lift_target = null
	stones_t = 0.0
	on_plate = false
	for h in heroes:
		h.carry = ""
	if before and before.id == level.SLAG:
		level.reset_slag()
	if before:
		if [before.id, screen.id] in [[level.TOP, level.STEPS], [level.STEPS, level.FERRY]]:
			level.crossed[before.id] = true
		level.reset_pillars(before.id)
	_lay_pots()
	last_pads = []
	if screen.id == level.SLAG:
		_lay_stones()
	level.reset_fuses()
	by_ice = false
	kiln_wave = 0
	if not (level.kiln_done if screen.id == level.KILN else level.forge_done and screen.id == level.FORGE):
		_add_newts("ηρΣ")
		kiln_wave = 1 if screen.id in [level.KILN, level.FORGE] else 0
	lizard = null
	level.shut_crown(screen.id == level.CROWN and not level.lizard_beaten)
	if level.crown_shut:
		lizard = Lizard.new()
		lizard.arena = self
		world.add_child(lizard)
		slimes.append(lizard)
	if level.in_fire(screen) != in_fire:
		in_fire = not in_fire
		if in_fire:
			road_song = song
			play_song(FIRE_SONG)
		elif song == FIRE_SONG:
			play_song(road_song)


func _add_newts(kinds: String) -> void:
	for info in level.newts:
		if not kinds.contains(info[0]) or level.screen_at(info[1]) != screen:
			continue
		var n: Node2D = Kilnback.new() if info[0] == "θ" else Moth.new() if info[0] == level.MOTH else Newt.new()
		n.arena = self
		n.position = info[1]
		if info[0] == "ρ":
			n.make_red()
		elif info[0] == level.MOTH:
			n.home = info[1]
		world.add_child(n)
		slimes.append(n)


## Losing to the Fire Lizard puts them back outside its door.
func _after_defeat() -> void:
	super._after_defeat()
	if screen.id != level.CROWN:
		return
	var spot: Array = level.into(level.CROWN_DOOR, level.FORGE)
	lead().position = spot[0]
	lead().facing = spot[1]
	safe_spot = spot[0]
	_rejoin()
	partner().modulate.a = 1.0
	_enter_screen()


func _lay_pots() -> void:
	pots_t = 0.0
	for info in level.pots:
		if level.screen_at(info[1]) != screen:
			continue
		var p: Node2D = Pot.new()
		p.arena = self
		p.kind = "bush" if info[0] == "γ" else "pot"
		p.position = info[1]
		world.add_child(p)
		pots.append(p)
	for one in level.pillars:
		if screen.cells.has_point(one.cell):
			var n: Node2D = PillarPicture.new()
			n.arena = self
			n.it = one
			n.position = level.middle(one.cell)
			world.add_child(n)
			pillars.append(n)


## Once the puzzle is done, one of them stays on the plate.
func _lay_stones() -> void:
	for at in level.stone_homes:
		var s: Node2D = Stone.new()
		s.arena = self
		s.home = at
		s.position = level.weight if level.weight_done and stones.is_empty() else at
		world.add_child(s)
		stones.append(s)


# --- One tick ---

func _tick_world(dt: float) -> void:
	_hands()
	super._tick_world(dt)
	for n in fire_things:
		n.tick(dt)
	var h := lead()
	_knock_walls(h)
	_refill_pots(dt)
	if not level.in_fire(screen) or fade_t > 0.0:
		return
	_carry_look(dt)
	_keep_hold(dt)
	for s in stones:
		s.tick(dt)
	_weigh(h, dt)
	for e in embers.duplicate():
		e.tick(dt)
		if e.dead:
			embers.erase(e)
			e.queue_free()
	_burn(h)
	_burn_pads(h)
	_shoot_lava()
	_fall_pillars(dt)
	_watch_rooms(h, dt)
	if lizard and stories and not lizard_told:
		lizard_told = true
		h.cancel()
		partner().cancel()
		challenges.show_story(LIZARD_STORY)
	if h.z > 0.0 or h.fall_t > 0.0 or h.down_t > 0.0:
		return
	if screen.id == level.SHRINE:
		if not level.bombs_taken and h.position.distance_to(level.bombs) < TAKE:
			_find_bombs()
	if level.wells.has(screen.id) and h.position.distance_to(level.wells[screen.id]) < FOUNTAIN_REACH:
		_drink()
	if screen.id == level.CROWN and level.lizard_beaten and not level.fire_crystal_taken and h.position.distance_to(level.crown) < TAKE:
		_take_fire_crystal()
	if level.fire_amulets.has(screen.id) and not level.amulets_taken.has(screen.id) and h.position.distance_to(level.fire_amulets[screen.id]) < TAKE:
		gift = "magic" if screen.id == level.CELLS else "heart"
		gift_t = 0.0
		h.cancel()
		partner().cancel()
		sfx.play("tick")


## Flames throw the lead back to the side they came from, also out of the air.
func _burn(h: Node2D) -> void:
	var now: Array = level.jets.map(func(j): return j.state())
	for i in level.jets.size():
		var j: RefCounted = level.jets[i]
		var mid: Vector2 = j.box.get_center()
		if level.screen_at(mid) != screen or now[i] != "blow":
			continue
		if last_jets.size() > i and last_jets[i] != "blow" and mid.distance_to(h.position) < level.tile * 8.0:
			sfx.play("fire")
		if j.box.has_point(h.position) and h.safe_t <= 0.0 and h.fall_t <= 0.0 and h.down_t <= 0.0:
			var away: Vector2 = h.position - mid
			var wide: bool = j.box.size.x > j.box.size.y
			var dir := Vector2(0, -1.0 if away.y < 0.0 else 1.0) if wide else Vector2(-1.0 if away.x < 0.0 else 1.0, 0)
			h.hurt(JET_DAMAGE, dir * (JET_PUSH * level.tile + 12.1) / 0.22)
	last_jets = now


## The vents in a row burn whoever stands on them. Nobody is thrown, the lava is enough.
func _burn_pads(h: Node2D) -> void:
	if screen.id != level.TOP:
		return
	var now: Array = level.pads.map(func(p): return p.state())
	for i in level.pads.size():
		if now[i] != "blow":
			continue
		if last_pads.size() > i and last_pads[i] != "blow" and level.pads[i].home.distance_to(h.position) < level.tile * 8.0:
			sfx.play("fire")
		if level.pads[i].holds(h.position) and h.safe_t <= 0.0 and h.fall_t <= 0.0 and h.down_t <= 0.0:
			h.hurt(JET_DAMAGE, Vector2.ZERO)
	last_pads = now


func _shoot_lava() -> void:
	for m in level.mouths:
		if level.screen_at(m.at) != screen:
			continue
		var left: float = m.until_shot()
		var before: float = shots_left.get(m, 0.0)
		shots_left[m] = left
		# The count starts over as it shoots. A long time ago it was on another screen.
		if left <= before or before <= 0.0 or before > 0.2:
			continue
		var s: Node2D = LavaShot.new()
		s.arena = self
		s.position = m.at + m.dir * 10.0
		s.dir = m.dir
		world.add_child(s)
		embers.append(s)
		if m.at.distance_to(lead().position) < level.tile * 12.0:
			sfx.play("fire")


func drop_sparks(at: Vector2) -> void:
	var s: Node2D = Sparks.new()
	s.arena = self
	s.position = at
	world.add_child(s)
	embers.append(s)
	sfx.play("fire")


func spit_ember(from: Vector2, dir: Vector2, damage: int) -> void:
	var e: Node2D = Ember.new()
	e.arena = self
	e.position = from
	e.dir = dir
	e.damage = damage
	world.add_child(e)
	embers.append(e)


func start_fall(h: Node2D) -> void:
	super.start_fall(h)
	if carried and h == lead():
		_send_home()
	if level.in_fire(screen):
		add_fx("puff", h.position + Vector2(0, -6), {"tint": Color(1, 0.6, 0.25)})
		sfx.play("fire")


## Newts stay on their own ground, off the doorsteps, and walk around stones.
func collide_enemy(p: Vector2, r: float) -> Vector2:
	if not level.in_fire(screen):
		return super.collide_enemy(p, r)
	var box: Rect2 = level.screen_box(screen).grow(-level.tile - r)
	return level.push_out(_around_stones(level.push_out(p, r, Level.PIT), r), r, Level.PIT).clamp(box.position, box.end)


# --- The Kiln Pit, the fuses and the ice door ---

func _watch_rooms(h: Node2D, dt: float) -> void:
	match screen.id:
		level.KILN, level.FORGE:
			if kiln_wave > 0 and slimes.is_empty():
				_next_kiln_wave(dt)
		level.FUSES:
			match level.burn_fuses(dt):
				"arrived": sfx.play("ready")
				"alone":
					sfx.play("deny")
					tool_display.report("That spark went out alone. Both have to reach the door together.")
				"open":
					shake = 4.0
					sfx.play("fire")
					sfx.play("solved")
					tool_display.report("Both sparks together! The stairs are open.")
			var near: bool = not level.ice_melted and h.position.distance_to(level.links["⑨"][0 if level.screen_at(level.links["⑨"][0]) == screen else 1] - Vector2(level.tile, 0)) < ICE_REACH
			if near and not by_ice:
				tool_display.report("Thick ice. The brazier beside it is high up and cold.")
			by_ice = near


func _next_kiln_wave(dt: float) -> void:
	if wave_t <= 0.0:
		if kiln_wave == 2:
			kiln_wave = 0
			if screen.id == level.FORGE:
				level.win_forge()
			else:
				level.win_kiln()
			sfx.play("solved")
			tool_display.report("The forge is quiet. The great door is open." if screen.id == level.FORGE else "The pit is clear. The east door is open.")
		else:
			wave_t = NEXT_WAVE
		return
	wave_t -= dt
	if wave_t <= 0.0:
		kiln_wave = 2
		_add_newts("θ")
		add_fx("puff", slimes[0].position, {"tint": Color(1, 0.7, 0.4)})
		sfx.play("slam")
		shake = maxf(shake, 3.0)


func light_high_brazier() -> void:
	if level.ice_melted:
		return
	level.melt_ice()
	add_fx("melt", level.ice_foot(), {"text": "clear-ice-block"})
	add_fx("upgrade", level.high_brazier + Vector2(0, -36))
	shake = 3.0
	sfx.play("fire")
	sfx.play("solved")
	tool_display.report("The brazier burns, and the ice beside it melts.")


func arrow_targets() -> Array:
	var out: Array = super.arrow_targets()
	if screen.id == level.FUSES and not level.ice_melted:
		return out + [fire_things[3]]
	return out


## Inferno is too low for the brazier, and too short for the thick ice.
func _hit_barriers() -> void:
	super._hit_barriers()
	if screen.id != level.FUSES or level.ice_melted:
		return
	var ice: Vector2 = level.high_brazier + Vector2(0, level.tile * 2.0)
	for e in effects:
		if e.kind == "inferno" and not e.dead and not fizzled.has(e) and (_burns(e, level.high_brazier) or _burns(e, ice)):
			_fizzle(e, "Inferno can't do it. It needs a flame that flies and sticks.")


# --- The Fire Lizard ---

## A spot glows, then a glob of fire lands there. Rocks in between stop it.
func spit_glob(from: Vector2, at: Vector2, wait: float) -> void:
	_add_lizard_fire("glob", from, at, wait)


func leave_fire(at: Vector2) -> void:
	_add_lizard_fire("patch", at, at, 0.0)


func _add_lizard_fire(kind: String, from: Vector2, at: Vector2, wait: float) -> void:
	var f: Node2D = LizardFire.new()
	f.arena = self
	f.kind = kind
	f.from = from
	f.to = at
	f.wait = wait
	f.position = at
	world.add_child(f)
	embers.append(f)


static func testing() -> bool:
	for a in OS.get_cmdline_user_args():
		if a.ends_with("-selftest") or a.ends_with("-shots"):
			return true
	return false


func slime_beaten(s: Node2D) -> void:
	if s != lizard:
		super.slime_beaten(s)
		return
	slimes.erase(s)
	s.queue_free()
	lizard = null
	for e in embers:
		e.dead = true
	level.lizard_beaten = true
	level.shut_crown(false)
	add_fx("puff", s.position + Vector2(0, -12), {"tint": Color(1, 0.7, 0.4)})
	add_fx("splat", s.position)
	shake = 5.0
	sfx.play("solved")
	dialogue.open("lizard_beaten", lead().who)


func _take_fire_crystal() -> void:
	level.fire_crystal_taken = true
	add_fx("upgrade", level.crown)
	play_jingle()
	lead().cancel()
	partner().cancel()
	dialogue.open("fire_crystal", lead().who)
	end_words = ["You got the Fire crystal!", "Both dungeons are done!" if level.crystal_taken else "The Fire Dungeon is done, and so is this test."]
	end_t = 8.0


# --- Bombs and the walls they break ---

func _find_bombs() -> void:
	level.bombs_taken = true
	lead().cancel()
	partner().cancel()
	lead().facing = Vector2.DOWN
	tool_display.take_bombs()
	challenges.show_find("bombs", BOMBS_PICTURE)


func _in_blast(p: Vector2, at: Vector2) -> bool:
	return maxf(absf(p.x - at.x), absf(p.y - at.y)) <= BREAK_REACH + 6.0


## Called as a bomb goes off.
func blast(at: Vector2) -> void:
	sfx.play("slam")
	sfx.play("fire")
	shake = maxf(shake, 5.0)
	add_fx("slam", at, {"size": 40.0})
	add_fx("blast", at, {"size": BLAST_SIZE})
	for i in 6:
		add_fx("puff", at + Vector2.from_angle(i * TAU / 6.0) * 18.0 + Vector2(0, -6), {"tint": Color(1, 0.75, 0.4)})
	for c in level.cracks_near(at, BREAK_REACH):
		level.break_wall(c)
		for cell in c.cells:
			add_fx("puff", level.middle(cell), {"tint": Color(0.8, 0.7, 0.65)})
		sfx.play("crack")
		sfx.play("solved")
		tool_display.report("The wall is gone!")
	for p in pots.duplicate():
		if not p.broken and _in_blast(p.position, at):
			break_pot(p)
	var pillar: RefCounted = level.pillar_near(at, PILLAR_REACH)
	if pillar:
		level.topple(pillar, at)
		sfx.play("crack")
	for s in slimes.duplicate():
		if s.has_method("blasted"):
			s.blasted(at)
	if screen.id == level.FUSES and not level.fuses_done:
		_light_fuse(at)
	if screen.id == level.ARROW_ROOM and not level.crack_open and at.distance_to(level.crack) < BREAK_REACH + level.tile / 2.0:
		level.break_crack()
		add_fx("puff", level.crack, {"tint": Color(0.85, 0.97, 1)})
		sfx.play("crack")
		sfx.play("solved")
		tool_display.report("The wall is gone! Cold air blows out.")


func _light_fuse(at: Vector2) -> void:
	var f: RefCounted = level.fuse_near(at, POWDER_REACH)
	if f == null:
		if level.near_cord(at, CORD_REACH):
			tool_display.report("The cord is only singed. It has to be lit at its powder.")
		return
	level.break_wall(level.crack_of(level.cell_of(f.path[1])))
	if f.resting():
		f.gone = 0.0
		sfx.play("fire")
		tool_display.report("The powder catches! The spark runs along the fuse.")


# --- Pillars ---

func _fall_pillars(dt: float) -> void:
	for p in level.fall_pillars(dt):
		shake = maxf(shake, 5.0)
		sfx.play("slam")
		var box: Rect2 = level.under_pillar(p)
		for i in range(1, level.REACH + 1):
			add_fx("puff", level.middle(p.cell + p.way * i), {"tint": Color(0.85, 0.78, 0.74)})
		for s in slimes.duplicate():
			if box.grow(6.0).has_point(s.position):
				if s.has_method("crushed"):
					s.crushed()
				s.take_hit(int(F.n("pillar_damage")), Vector2.ZERO)
		if p.state == "lies":
			sfx.play("solved")
			tool_display.report("The pillar lies across the lava.")
		else:
			sfx.play("crack")
			if screen.id != level.FORGE:
				tool_display.report("It broke. A pillar needs lava to cross and ground beyond it.")
	for p in level.pillars:
		if p.state == "broken" and p.t >= F.n("pillar_back") and level.middle(p.cell).distance_to(lead().position) > level.tile * 1.3:
			level.raise_pillar(p)
			if screen.cells.has_point(p.cell):
				add_fx("puff", level.middle(p.cell))


# --- Pots and bushes ---

## Always a bomb while the bag has room for one, counting those on the ground.
func break_pot(p: Node2D) -> void:
	p.smash()
	if level.thaw_fires.has(screen.id) and _needs_magic():
		spawn_drop("magic", p.position)
		return
	var room: int = tool_display.capacity() - tool_display.bombs - _bombs_about()
	if level.bombs_taken and room > 0:
		spawn_drop("bomb", p.position)
	else:
		roll_drop(p.position)


func _bombs_about() -> int:
	return drops.filter(func(d): return d.kind == "bomb" and not d.dead).size()


func collect_drop(kind: String, amount: int) -> bool:
	if kind != "bomb":
		return super.collect_drop(kind, amount)
	if tool_display.bombs >= tool_display.capacity():
		return false
	tool_display.bombs += 1
	add_fx("popup", lead().position + Vector2(0, -26), {"text": "+1"})
	sfx.play("coin")
	return true


## With no bombs left, or no magic for a Flame Arrow where one is needed, the broken pots
## here come back. So nobody gets stuck.
func _refill_pots(dt: float) -> void:
	var broken := pots.filter(func(p): return p.broken)
	if broken.is_empty() or not _pots_needed():
		pots_t = 0.0
		return
	pots_t += dt
	if pots_t < F.n("pots_back") or broken.any(func(p): return p.position.distance_to(lead().position) < 20.0):
		return
	pots_t = 0.0
	for p in broken:
		p.mend()
	sfx.play("tick")


func _pots_needed() -> bool:
	if level.thaw_fires.has(screen.id):
		return _needs_magic() and not _magic_about()
	return level.bombs_taken and tool_display.bombs <= 0 and tool_display.bomb_left <= 0.0 and _bombs_about() == 0


func _magic_about() -> bool:
	return drops.any(func(d): return d.kind == "magic" and not d.dead)


## Dani can't pay for a Flame Arrow.
func _needs_magic() -> bool:
	return level.arrows_taken and heroes.any(func(h): return h.who == "dani" and h.mp < T.SPELLS["dani"][ARROWS]["cost"])


func _strike_pots(h: Node2D) -> void:
	var w: Dictionary = T.WEAPONS[h.who][h.action]
	for p in pots.duplicate():
		var to: Vector2 = p.position - h.position
		var hit: bool = p.position.distance_to(h.position + h.aim * 26.0) <= w["radius"] + p.RADIUS if w.has("radius") else to.length() <= w["reach"] + p.RADIUS and (absf(h.aim.angle_to(to)) <= deg_to_rad(w["arc"]) or to.length() < 14.0)
		if hit and not p.broken:
			break_pot(p)


## Hitting a cracked wall with the sword or hammer sounds hollow, hidden ones included.
func _knock_walls(h: Node2D) -> void:
	if h.action != "swing" and h.action != "heavy" or h.action_t < T.WEAPONS[h.who][h.action]["startup"]:
		knocked = false
		return
	if knocked:
		return
	knocked = true
	_strike_pots(h)
	if not level.cracks_near(h.position + h.aim * h.RADIUS, KNOCK_REACH).is_empty():
		sfx.play("hollow")
		tool_display.report("It sounds hollow.")


# --- Stones: lifting, setting down and throwing, as in Door Rooms ---

## Runs before the heroes act, so a press used here never becomes a strike or starts a charge.
func _hands() -> void:
	var h := lead()
	lift_target = null
	if stones.is_empty() or fade_t > 0.0 or h.hurt_t > 0.0 or h.fall_t > 0.0 or h.down_t > 0.0:
		return
	if carried:
		if h.spell_buffer > 0.0:
			h.spell_buffer = 0.0
			sfx.play("deny")
			tool_display.report("Hands full. X puts it down.")
		if h.attack_buffer > 0.0:
			h.attack_buffer = 0.0
			_use_carried(h)
		return
	lift_target = _find_lift(h)
	if lift_target and h.attack_buffer > 0.0:
		h.attack_buffer = 0.0
		_lift(h, lift_target)


func _find_lift(h: Node2D) -> Node2D:
	if h.z > 0.0 or h.action != "" or h.charging or h.spell_charging:
		return null
	var best: Node2D = null
	var best_d := F.n("lift_reach")
	for s in stones:
		var to: Vector2 = s.position - h.position
		if s.state == "rest" and to.length() <= best_d and absf(h.facing.angle_to(to)) <= deg_to_rad(LIFT_ANGLE):
			best = s
			best_d = to.length()
	return best


func _lift(h: Node2D, s: Node2D) -> void:
	carried = s
	lift_target = null
	h.heavy_ready = false
	h.carry = "lift"
	h.carry_t = 0.0
	s.hold(h)
	sfx.play("swap")


## Moving or in the air throws it. Standing still sets it down, into the slag if facing it.
func _use_carried(h: Node2D) -> void:
	var walking := Input.get_vector("move_left", "move_right", "move_up", "move_down", 0.3) != Vector2.ZERO
	var s := carried
	if walking or h.z > 0.0:
		carried = null
		s.let_go(Vector2(s.position.x, h.position.y), _throw_goal(h.position, h.facing, s), F.n("throw_time"), true)
		# It leaves the hands at once, so the picture starts at the release.
		h.carry = "throw"
		h.carry_t = Carry.starts("throw", 2)
		sfx.play("swing")
		return
	var spot := _put_spot(h, s)
	if spot == Vector2.INF:
		sfx.play("deny")
		tool_display.report("No room to put it down here.")
		return
	carried = null
	s.let_go(Vector2(s.position.x, h.position.y), spot, Carry.starts("set_down", 3), false)
	h.carry = "set_down"
	h.carry_t = 0.0


## As far as it flies before a wall or another stone.
func _throw_goal(start: Vector2, dir: Vector2, s: Node2D) -> Vector2:
	var goal := start
	var d := 0.0
	while d < F.n("throw_distance"):
		d += 4.0
		var q := start + dir * d
		if level.push_out(q, s.RADIUS).distance_to(q) > 1.0 or _stone_at(q, s):
			break
		goal = q
	return goal


func _stone_at(q: Vector2, but: Node2D) -> bool:
	return stones.any(func(o): return o != but and o.state == "rest" and o.position.distance_to(q) < o.RADIUS * 2.0)


func _clear_for(q: Vector2, s: Node2D) -> bool:
	return level.is_safe(q) and level.screen_at(q) == screen and level.push_out(q, s.RADIUS).distance_to(q) < 1.0 and not _stone_at(q, s)


func _put_spot(h: Node2D, s: Node2D) -> Vector2:
	# Standing on the plate or right by it, the stone goes on the plate.
	for q in [h.position, h.position + h.facing * 17.0]:
		var on := plate_near(q)
		if on != q and _clear_for(on, s):
			return on
	# At the edge of the slag, facing it, the stone goes in.
	var ahead: Vector2 = h.position + h.facing * 24.0
	if level.is_pit(ahead) and level.is_pit(h.position + h.facing * 17.0):
		return ahead
	for turn in [0.0, PI / 4.0, -PI / 4.0]:
		var q: Vector2 = h.position + h.facing.rotated(turn) * 17.0
		if _clear_for(q, s):
			return q
	return Vector2.INF


## The middle of the plate if it is close, otherwise the same spot.
func plate_near(q: Vector2) -> Vector2:
	return level.weight if level.weight.distance_to(q) <= PLATE_SNAP else q


## The nearest place this fits, so two stones never share a spot.
func free_spot(q: Vector2, s: Node2D) -> Vector2:
	for ring in 10:
		for i in 8:
			var at := q + Vector2.from_angle(i * TAU / 8.0) * ring * 6.0
			if _clear_for(at, s):
				return at
	return s.home


## Moves the carrying pictures along. They give way to jumping, walking off and striking,
## and nothing in the game waits for them.
func _carry_look(dt: float) -> void:
	partner().carry = ""
	var h := lead()
	h.carry_t += dt
	if carried:
		if h.carry != "lift" or h.z > 0.0 or h.carry_t >= Carry.length("lift"):
			h.carry = "hold"
		elif h.moving:
			h.carry_t = maxf(h.carry_t, Carry.starts("lift", 2))
		return
	if h.carry == "":
		return
	var over: bool = h.carry in ["hold", "lift"] or h.carry_t >= Carry.length(h.carry)
	var walked_off: bool = h.moving and (h.carry == "set_down" or h.carry_t >= Carry.starts("throw", 3))
	if over or walked_off or h.z > 0.0 or h.action != "" or h.hurt_t > 0.0:
		h.carry = ""


## Being hit knocks it out of the hands.
func _keep_hold(dt: float) -> void:
	if not carried:
		return
	var h := lead()
	if h.hurt_t > 0.0 or h.down_t > 0.0:
		_drop(h.position, h)
	else:
		carried.follow(h, dt)


func _drop(at: Vector2, h: Node2D) -> void:
	h.carry = ""
	var s := carried
	carried = null
	s.let_go(at, free_spot(at, s) if level.is_safe(at) else at, 0.2, false)


func _send_home() -> void:
	lead().carry = ""
	var s := carried
	carried = null
	s.go_home()


func swap_hero() -> void:
	var old := lead()
	super.swap_hero()
	if carried and lead() != old:
		old.carry = ""
		_drop(lead().position, lead())


func stone_in_slag(at: Vector2) -> void:
	level.harden(at)
	add_fx("puff", at, {"tint": Color(0.9, 0.85, 0.85)})
	add_fx("ripple", at, {"size": 20.0})
	shake = maxf(shake, 2.0)
	sfx.play("splash")
	sfx.play("slam")
	tool_display.report("The stone hardened in the slag. It holds your weight.")


func _around_stones(p: Vector2, r: float) -> Vector2:
	for o in stones:
		if o.state == "rest":
			var away: Vector2 = p - o.position
			if away.length() < o.RADIUS + r:
				p = o.position + (away.normalized() if away.length() > 0.01 else -lead().facing) * (o.RADIUS + r)
	for o in pots:
		var away: Vector2 = p - o.position
		if not o.broken and away.length() < o.RADIUS + r:
			p = o.position + (away.normalized() if away.length() > 0.01 else -lead().facing) * (o.RADIUS + r)
	return p


func collide(p: Vector2, r: float) -> Vector2:
	p = super.collide(p, r)
	return p if stones.is_empty() and pots.is_empty() else level.push_out(_around_stones(p, r), r)


## The plate needs a stone. If both went into the slag, they come back.
func _weigh(h: Node2D, dt: float) -> void:
	if screen.id != level.SLAG or level.weight_done:
		return
	if stones.any(func(s): return s.state == "rest" and s.position.distance_to(level.weight) < 6.0):
		level.press_weight()
		sfx.play("solved")
		tool_display.report("The plate is down. The west door is open.")
		return
	var on: bool = h.z <= 0.0 and h.fall_t <= 0.0 and h.position.distance_to(level.weight) < PLATE_REACH
	if on and not on_plate:
		sfx.play("tick")
		tool_display.report("The plate sinks a little. It needs something heavier.")
	on_plate = on
	if not stones.all(func(s): return s.state == "gone"):
		stones_t = 0.0
		return
	stones_t += dt
	if stones_t > STONES_BACK:
		stones_t = 0.0
		for s in stones:
			s.go_home()
		sfx.play("tick")
		tool_display.report("New stones rolled in where the old ones were.")


# --- Display ---

func hud_extra(h: Control) -> void:
	super.hud_extra(h)
	if tool_display.has_bombs():
		tool_display.draw_slot(h, Vector2(77, 55))
	if lizard and lizard.state != "appear":
		_boss_bar(h, "Fire Lizard", lizard)
