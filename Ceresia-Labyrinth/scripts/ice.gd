extends "res://scripts/roads.gd"
## The Ice Dungeon, entered from Frost Hollow: ice to slide on, water too cold to stand in,
## sliding ice blocks, two enemies, the Flame Arrows, two amulets and Nunes.
## The rooms are data/levels/ice_dungeon.txt. The numbers are on the tuning panel's last two pages.

const IceLevel = preload("res://scripts/ice_level.gd")
const Hopper = preload("res://scripts/rime_hopper.gd")
const Shell = preload("res://scripts/frost_shell.gd")
const IceThing = preload("res://scripts/ice_thing.gd")
const Nunes = preload("res://scripts/nunes.gd")
const Shade = preload("res://scripts/shade.gd")
const GreatShell = preload("res://scripts/great_shell.gd")
const Icicle = preload("res://scripts/icicle.gd")
const IceChecks = preload("res://scripts/ice_checks.gd")

const ICE_PAGE := 10
const DUNGEON_SONG := 6
const ARROWS := 0                # their place in Dani's list of spells
const ARROWS_PICTURE := "res://art/shine-gets/Dani-Flame-Arrow-Shine-Get-16x9.png"
const OUTSIDE := Vector2(23.5, 6.0)   # in Frost Hollow, in front of the wall of ice
const TAKE := 20.0
const STUCK_WAIT := 0.7          # before the blocks go back when they shut someone in
const FOUNTAIN_REACH := 34.0
const NEXT_WAVE := 0.8           # before the Rime Hopper comes to the rink
const SETTLE := 0.35             # before a choice can be made, so a held button doesn't make it
const ROOM_STARTS := {10: ["m", "ICE5"], 11: ["d", "ICE6"], 12: ["⑰", "ICE7"], 13: ["V", "ICE"], 14: ["z", "ICE9"],
	29: ["g", "ICE10"], 30: ["⑭", "ICE11"], 31: ["⑮", "ICE12"], 32: ["⑯", "ICE13"]}   # "Start over": the way in, and the room
const JEWELS := {"ICE5": "magic", "ICE9": "heart"}

var cold_t := 0.0                # how long the lead has stood in cold water
var push_t := 0.0                # how long the lead has pushed a block
var stuck_t := 0.0
var inside := false
var road_song := 0               # goes on again outside
var things: Array = []
var brazier: Node2D
var fizzled: Array = []          # Infernos that already hit something frozen by magic
var wave_t := 0.0                # above 0 while the rink's second wave is on its way
var second_wave := false
var gift := ""                   # the amulet waiting for someone to take it
var gift_t := 0.0
var icicles: Array = []
var great: Node2D = null         # the Great Frost Shell
var shade: Node2D = null         # what is left of Nunes in the Shadow Hall
var nunes: Node2D = null         # the real one, while the fight goes on


func _init() -> void:
	super()
	build = "Ice Dungeon 3.1"


func _ready() -> void:
	super._ready()
	panel.page = ICE_PAGE
	var list := [["brazier", level.brazier], ["arrows", level.arrows], ["crystal", level.court]]
	list.append_array(level.braziers.map(func(at): return ["fire", at]))
	list.append_array(level.amulets.keys().map(func(id): return [JEWELS[id], level.amulets[id]]))
	list.append_array(level.thaw_fires.keys().map(func(id): return ["thaw", level.thaw_fires[id]]))
	for info in list:
		var n: Node2D = IceThing.new()
		n.arena = self
		n.kind = info[0]
		n.position = info[1]
		n.number = level.braziers.find(info[1])
		if n.kind == "thaw":
			n.room = level.thaw_fires.find_key(info[1])
		world.add_child(n)
		things.append(n)
	brazier = things[0]
	var args := OS.get_cmdline_user_args()
	if args.has("--ice-selftest") or args.has("--ice-shots"):
		var t := IceChecks.new()
		t.arena = self
		t.shots = args.has("--ice-shots")
		add_child(t)


func _make_level() -> Node2D:
	return IceLevel.new()


## Flame Arrows are open once Dani has found them.
func spell_open(who: String, i: int) -> bool:
	return who == "dani" and i == ARROWS and level.arrows_taken or super.spell_open(who, i)


func rebuild() -> void:
	super.rebuild()
	brazier.position = level.brazier
	things[1].position = level.arrows
	things[2].position = level.court
	for n in things:
		if n.kind == "fire":
			n.position = level.braziers[n.number]
		elif n.kind == "thaw":
			n.position = level.thaw_fires[n.room]
		elif JEWELS.values().has(n.kind):
			n.position = level.amulets[JEWELS.find_key(n.kind)]


# --- Starting over, and going from room to room ---

func start_spot(from: int) -> Array:
	if from == 5:
		return [(Vector2(level.room("C2").cells.position) + OUTSIDE) * level.tile, Vector2.LEFT]
	if ROOM_STARTS.has(from):
		var to: Array = ROOM_STARTS[from]
		level.skip_to(level.COURT if from == 13 else to[1])
		return level.into(to[0], to[1])
	var way: String = {6: "7", 7: "9", 8: "j", 9: "k"}.get(from, "")
	if way != "":
		return level.arrival(way, level.links[way][0])
	return super.start_spot(from)


func reset() -> void:
	super.reset()
	cold_t = 0.0
	push_t = 0.0
	stuck_t = 0.0
	gift = ""


func _enter_screen() -> void:
	var before := screen
	super._enter_screen()
	if screen == before:
		return
	cold_t = 0.0
	stuck_t = 0.0
	wave_t = 0.0
	second_wave = false
	nunes = null
	great = null
	shade = null
	level.thaw.clear()
	for i in icicles:
		i.queue_free()
	icicles.clear()
	if before and level.plates.has(before.id) and not level.solved.has(before.id):
		level.reset_blocks(before.id)
	if screen.id == level.RINK:
		if not level.rink_done:
			_add_foes("T")
	elif screen.id == level.SHADOWS:
		if not level.shadows_done:
			_add_foes("RT")
	elif screen.id == level.DRIFT:
		if not level.shell_beaten:
			great = _add_big(GreatShell, level.shell_home)
	else:
		_add_foes("RT")
	level.set_fight(screen.id == level.COURT and not level.boss_beaten)
	if level.fighting:
		nunes = Nunes.new()
		nunes.arena = self
		nunes.position = level.court
		world.add_child(nunes)
		slimes.append(nunes)
	if level.in_dungeon(screen) != inside:
		inside = not inside
		if inside:
			road_song = song
			play_song(DUNGEON_SONG)
		elif song == DUNGEON_SONG:
			play_song(road_song)


func _add_big(script: Script, at: Vector2) -> Node2D:
	var foe: Node2D = script.new()
	foe.arena = self
	foe.position = at
	world.add_child(foe)
	slimes.append(foe)
	return foe


func _add_foes(kinds: String) -> void:
	for info in level.foes:
		if kinds.contains(info[0]) and level.screen_at(info[1]) == screen:
			var foe: Node2D = Hopper.new() if info[0] == "R" else Shell.new()
			foe.arena = self
			foe.position = info[1]
			world.add_child(foe)
			slimes.append(foe)


## Losing to Nunes puts them back outside the great door, and losing to the Great Frost
## Shell before the drifting ice.
func _after_defeat() -> void:
	super._after_defeat()
	if not screen.id in [level.COURT, level.DRIFT]:
		return
	var spot: Array = level.into(level.BOSS_DOOR, level.GATE_ROOM) if screen.id == level.COURT else level.into(level.LOCK_DOOR, level.DRIFT)
	if screen.id == level.DRIFT:
		screen = null   # so that it is entered anew
	lead().position = spot[0]
	lead().facing = spot[1]
	safe_spot = spot[0]
	_rejoin()
	partner().modulate.a = 1.0
	_enter_screen()


func _physics_process(dt: float) -> void:
	if gift != "" and not panel.active:
		_choose(dt)
		hud.queue_redraw()
		return
	super._physics_process(dt)


# --- One tick ---

func _tick_world(dt: float) -> void:
	super._tick_world(dt)
	for n in things:
		n.tick(dt)
	if not level.in_dungeon(screen) or fade_t > 0.0:
		return
	var h := lead()
	_freeze(h, dt)
	_push_blocks(h, dt)
	if not level.arrows_taken and h.z <= 0.0 and h.fall_t <= 0.0 and h.down_t <= 0.0 and h.position.distance_to(level.arrows) < TAKE:
		_find_arrows()
	for i in icicles.duplicate():
		i.tick(dt)
		if i.dead:
			icicles.erase(i)
			i.queue_free()
	_look_around(h, dt)


## What the later rooms wait for.
func _look_around(h: Node2D, dt: float) -> void:
	if level.burn_down(dt):
		sfx.play("deny")
		if level.burning.max() <= 0.0:
			tool_display.report("The braziers went out. All four have to burn at once.")
	if F.n("crack_open") > 0.0 and not level.crack_open:
		level.break_crack()
	if level.thaw_fires.has(screen.id) and level.tick_thaw(screen.id, h.position, dt):
		sfx.play("ice")
		tool_display.report("Everything freezes again.")
	if screen.id == level.SHADOWS and not level.shadows_done:
		_run_shadows(dt)
	if screen.id == level.RINK and not level.rink_done:
		_run_rink(dt)
	if h.z > 0.0 or h.fall_t > 0.0 or h.down_t > 0.0:
		return
	if screen.id == level.FIRE_ROOM and h.position.distance_to(level.fountain) < FOUNTAIN_REACH:
		_drink()
	if JEWELS.has(screen.id) and not level.amulets_taken.has(screen.id) and h.position.distance_to(level.amulets[screen.id]) < TAKE:
		gift = JEWELS[screen.id]
		gift_t = 0.0
		h.cancel()
		partner().cancel()
		sfx.play("tick")
	if screen.id == level.COURT and level.boss_beaten and not level.crystal_taken and h.position.distance_to(level.court) < TAKE:
		_take_crystal()


func _run_rink(dt: float) -> void:
	if not slimes.is_empty():
		return
	if not second_wave:
		second_wave = true
		wave_t = NEXT_WAVE
	elif wave_t > 0.0:
		wave_t -= dt
		if wave_t <= 0.0:
			_add_foes("R")
			add_fx("puff", slimes[0].position, {"tint": Color(0.8, 0.97, 1)})
			sfx.play("swap")
	else:
		level.win_rink()
		sfx.play("solved")
		tool_display.report("The rink is clear. The south door is open.")


## A Frost Shell and a Rime Hopper first, then four figures with one shadow between them.
func _run_shadows(dt: float) -> void:
	if not slimes.is_empty() or shade:
		return
	if wave_t <= 0.0:
		wave_t = NEXT_WAVE
		return
	wave_t -= dt
	if wave_t <= 0.0:
		shade = _add_big(Shade, level.shadow_home)
		sfx.play("swap")
		tool_display.report("Four of them, but only one has a shadow.")


## The fountain fills health and magic for both, as often as they like.
func _drink() -> void:
	if heroes.all(func(x): return x.hp >= x.max_hp and x.mp >= x.max_mp and x.down_t <= 0.0):
		return
	for x in heroes:
		x.down_t = 0.0
		x.hp = x.max_hp
		x.mp = float(x.max_mp)
	add_fx("upgrade", lead().position)
	sfx.play("heal")
	tool_display.report("The fountain of clarity fills health and magic.")


# --- Amulets and the crystal ---

## The world waits while the player picks who gets the amulet.
func _choose(dt: float) -> void:
	gift_t += dt
	if gift_t < SETTLE:
		return
	if Input.is_action_just_pressed("jump"):
		give_amulet("dani")
	elif Input.is_action_just_pressed("spell"):
		give_amulet("angela")


func give_amulet(who: String) -> void:
	var kind := gift
	lead_with(who)
	if not take_upgrade(kind):
		sfx.play("deny")   # full already, so it has to be the other one
		return
	gift = ""
	lead().jump_buffer = 0.0
	lead().spell_buffer = 0.0
	level.take_amulet(screen.id)
	play_jingle()
	end_words = ["%s got the %s Amulet!" % [who.capitalize(), kind.capitalize()], "One more slot of %s." % ("health" if kind == "heart" else "magic")]
	end_t = 5.0
	if screen.id == level.CISTERN:
		sfx.play("ice")
		end_words[1] += " A bridge freezes to the south."


func _take_crystal() -> void:
	level.crystal_taken = true
	add_fx("upgrade", level.court)
	play_jingle()
	lead().cancel()
	partner().cancel()
	dialogue.open("ice_crystal", lead().who)
	end_words = ["You got the Ice crystal!", "The Ice Dungeon is done, and so is this test."]
	end_t = 8.0


# --- Nunes ---

func throw_icicle(from: Vector2, dir: Vector2, wait := 0.0) -> void:
	var i: Node2D = Icicle.new()
	i.arena = self
	i.position = from
	i.dir = dir
	i.wait = wait
	world.add_child(i)
	icicles.append(i)


func slime_beaten(s: Node2D) -> void:
	if s == great:
		great = null
		level.win_shell()
		add_fx("shell_down", s.position, {"dir": Vector2(signf(s.dir.x + 0.01), 0)})
		_big_win(s, "The Great Frost Shell is beaten! The way north freezes over.")
		return
	if s == shade:
		s.drop_copies()
		shade = null
		level.win_shadows()
		_big_win(s, "The shadows are gone. The north door is open.")
		return
	if s != nunes:
		super.slime_beaten(s)
		return
	s.drop_copies()
	slimes.erase(s)
	s.queue_free()
	nunes = null
	for i in icicles:
		i.dead = true
	level.boss_beaten = true
	level.set_fight(false)
	add_fx("puff", s.position + Vector2(0, -12), {"tint": Color(0.8, 0.97, 1)})
	add_fx("nunes_away", s.position, {"dir": lead().position.direction_to(s.position)})
	shake = 5.0
	sfx.play("solved")
	dialogue.open("nunes_beaten", lead().who)


func _big_win(s: Node2D, words: String) -> void:
	super.slime_beaten(s)
	for i in icicles:
		i.dead = true
	add_fx("puff", s.position + Vector2(0, -12), {"tint": Color(0.8, 0.97, 1)})
	shake = 5.0
	sfx.play("solved")
	tool_display.report(words)


func hud_extra(h: Control) -> void:
	super.hud_extra(h)
	if nunes and nunes.state != "appear":
		_boss_bar(h, "Nunes", nunes)
	if great and great.awake():
		_boss_bar(h, "Great Frost Shell", great)
	if gift != "":
		var box := Rect2(80, 186, 320, 58)
		h._panel(box, Color("f3c64a"))
		h._label(Vector2(80, 207), "Who takes the %s Amulet?" % gift.capitalize(), 12, HORIZONTAL_ALIGNMENT_CENTER, 320)
		h._label(Vector2(80, 229), "A / Space: Dani          B / K: Angela", 10, HORIZONTAL_ALIGNMENT_CENTER, 320)


func _boss_bar(h: Control, title: String, boss: Node2D) -> void:
	var left := clampf(float(boss.hp) / boss.full, 0.0, 1.0)
	h._label(Vector2(0, 244), title, 10, HORIZONTAL_ALIGNMENT_CENTER, 480)
	h.draw_rect(Rect2(139, 249, 202, 8), Color("1d1a2b"))
	h.draw_rect(Rect2(140, 250, 200, 6), Color("4a4560"))
	h.draw_rect(Rect2(140, 250, 200 * left, 6), Color("e8506a"))


## Cold water takes a slot of health each second. Jumping out and in again doesn't start
## the second over. It runs back down on dry floor and ice.
func _freeze(h: Node2D, dt: float) -> void:
	if h.down_t > 0.0 or defeat_t > 0.0:
		return
	if level.at(h.position) != level.COLD or h.deck or h.z <= 0.0 and foothold(h.position, level.COLD) != Vector2.INF:
		cold_t = maxf(0.0, cold_t - dt)
		return
	if h.z > 0.0:
		return
	cold_t += dt
	if cold_t < F.n("cold_time"):
		return
	cold_t = 0.0
	h.hp = maxi(0, h.hp - 1)
	add_fx("popup", h.position + Vector2(0, -26), {"text": "-1"})
	add_fx("ripple", h.position, {"size": 14.0})
	sfx.play("hurt")
	if h.hp == 0:
		h.cancel()
		h.down_t = T.DOWN_TIME
		hero_fainted()


## Walking straight into a block for a moment sends it sliding.
func _push_blocks(h: Node2D, dt: float) -> void:
	var was_done: bool = level.solved.has(screen.id)
	if not level.slide_blocks(dt).is_empty():
		sfx.play("slam")
		shake = maxf(shake, 1.5)
	if level.solved.has(screen.id) and not was_done:
		sfx.play("solved")
		tool_display.report({
			level.BLOCK_ROOM: "The plate is down. The north door is open.",
			level.FIRE_ROOM: "Both plates are down. The frost on the braziers is gone.",
			level.LOCK: "Both plates are down. The east door is open.",
			level.CACHE: "The plate is down. The gate is open.",
		}[screen.id])
	var block: RefCounted = null
	var way := Vector2i.ZERO
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down", 0.3)
	if dir != Vector2.ZERO and h.z <= 0.0 and h.hurt_t <= 0.0 and h.action == "":
		dir = Vector2.from_angle(snappedf(dir.angle(), PI / 4.0))
		if minf(absf(dir.x), absf(dir.y)) < 0.1:
			way = Vector2i(dir.round())
			block = level.block_at(level.cell_of(h.position + dir * (h.RADIUS + 3.0)))
	push_t = push_t + dt if block else 0.0
	if block and push_t >= F.n("block_push"):
		push_t = 0.0
		sfx.play("ice" if level.shove(block, way) else "tick")
	# Shut in by blocks, with no way to walk out: they go back by themselves.
	if not level.plates.has(screen.id) or h.fall_t > 0.0 or level.blocks.any(func(x): return x.moving) or level.can_leave(h.position):
		stuck_t = 0.0
		return
	stuck_t += dt
	if stuck_t > STUCK_WAIT:
		stuck_t = 0.0
		level.reset_blocks(screen.id)
		h.position = collide(h.position, h.RADIUS)
		sfx.play("crack")
		tool_display.report("Shut in! The blocks went back to where they were.")


## Enemies also keep out of cold water and off the doorsteps.
func collide_enemy(p: Vector2, r: float) -> Vector2:
	if not level.in_dungeon(screen):
		return super.collide_enemy(p, r)
	var box: Rect2 = level.screen_box(screen).grow(-level.tile - r)
	return level.push_out(p, r, Level.PIT + Level.DEEP + level.COLD).clamp(box.position, box.end)


func speed_scale(h: Node2D) -> float:
	if h.z <= 0.0 and h.surface == level.COLD:
		return F.n("cold_speed")
	return super.speed_scale(h)


## Quick little steps on ice, even while turning around has almost stopped them.
func leg_speed(h: Node2D, dir: Vector2, speed: float) -> float:
	if dir == Vector2.ZERO or h.z > 0.0 or level.at(h.position) != "=":
		return speed
	return maxf(speed, T.WALK_SPEED) * F.n("ice_steps")


# --- Flame Arrows and the brazier ---

func _find_arrows() -> void:
	level.arrows_taken = true
	# Only Dani can use them, so Dani is the one in front.
	lead_with("dani")
	lead().cancel()
	partner().cancel()
	lead().facing = Vector2.DOWN
	for h in heroes:
		h.mp = float(h.max_mp)
		if h.who == "dani":
			h.spell_i = ARROWS
	challenges.show_find("arrows", ARROWS_PICTURE)


## Braziers count too, from anywhere in their room. Copies of Nunes never fool an arrow.
func arrow_targets() -> Array:
	if nunes:
		return [nunes]
	return slimes.filter(func(s): return not _behind_ice(s)) + _cold_braziers().filter(func(n): return n.kind != "fire" or level.thawed())


## Across a frozen wall in the Thaw Hall. Arrows go to the brazier then, not to these.
func _behind_ice(s: Node2D) -> bool:
	if screen.id != level.THAW:
		return false
	var a := lead().position
	for i in range(1, 40):
		var p := a.lerp(s.position, i / 40.0)
		if level.look_at_cell(Vector2i(p / level.tile)) == level.ICE_WALL and level.solid(p):
			return true
	return false


## Those in this room that aren't burning.
func _cold_braziers() -> Array:
	return things.filter(func(n): return n.kind in ["brazier", "fire", "thaw"] and level.screen_at(n.position) == screen and not n.lit())


func light_fire(i: int) -> void:
	if level.is_burning(i):
		return
	var done: bool = level.light(i)
	add_fx("upgrade", level.braziers[i])
	sfx.play("fire")
	if done:
		shake = 4.0
		sfx.play("solved")
		tool_display.report("All four burn! The great door has thawed. The west door leads there.")


func light_thaw(id: String) -> void:
	if not level.thaw.has(id):
		for info in level.melting(id):
			add_fx("melt", info[1], {"text": info[0]})
	level.light_thaw(id)
	add_fx("upgrade", level.thaw_fires[id])
	shake = 2.0
	sfx.play("fire")
	tool_display.report("The ice melts, but not for long.")


func light_brazier() -> void:
	if level.brazier_lit:
		return
	level.light_brazier()
	add_fx("upgrade", level.brazier)
	shake = 3.0
	sfx.play("fire")
	sfx.play("solved")
	tool_display.report("The brazier burns. The east door is open.")


## Inferno melts neither the magic ice on the great door nor the frost in the brazier.
func _hit_barriers() -> void:
	super._hit_barriers()
	fizzled = fizzled.filter(func(e): return is_instance_valid(e))
	if not level.in_dungeon(screen):
		return
	for e in effects:
		if e.kind != "inferno" or e.dead or fizzled.has(e):
			continue
		if not level.fires_done and _burns(e, level.boss_door):
			_fizzle(e, "Magic keeps this door frozen. Inferno can't melt it.")
		elif _cold_braziers().any(func(n): return _burns(e, n.position)):
			_fizzle(e, "Inferno dies on the frosted wood. It needs a flame that sticks.")


func _burns(e: Node2D, at: Vector2) -> bool:
	var to: Vector2 = at - e.origin
	var along := to.dot(e.dir)
	return along > -8.0 and along <= T.INFERNO_LENGTH + level.tile / 2.0 and absf(to.cross(e.dir)) < 14.0 + level.tile / 2.0


func _fizzle(e: Node2D, words: String) -> void:
	fizzled.append(e)
	add_fx("puff", e.origin + e.dir * T.INFERNO_LENGTH, {"tint": Color(0.85, 0.97, 1)})
	sfx.play("deny")
	tool_display.report(words)
