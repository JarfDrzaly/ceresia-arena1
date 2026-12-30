extends "res://scripts/fire.gd"
## The Earth Dungeon and the grove before it: falling leaves over pits, tangled roots, Rose's
## Thorn that cuts them, buds that want to open together, a leaf raft and the Giant Tree.
## The Ice and Fire Dungeons are still here too, behind the "Start at" slider.
## The rooms are data/levels/earth_dungeon.txt. The numbers are on the tuning panel's last two pages.

const EarthLevel = preload("res://scripts/earth_level.gd")
const EarthThing = preload("res://scripts/earth_thing.gd")
const MossSlime = preload("res://scripts/moss_slime.gd")
const Beetle = preload("res://scripts/barkback_beetle.gd")
const Sporecap = preload("res://scripts/sporecap.gd")
const BudPot = preload("res://scripts/bud_pot.gd")
const GiantTree = preload("res://scripts/giant_tree.gd")
const EarthChecks = preload("res://scripts/earth_checks.gd")

const EARTH_PAGE := 16
const EARTH_SONG := 8
const THORN := 0                 # its place in Angela's list of spells
const THORN_PICTURE := "res://art/shine-gets/Angela-Roses-Thorn-Shine-Get-16x9.png"
const EARTH_START := 33
const TREE_VIEW := 66.0           # its face shows from the middle of the room
const GROVE_START := 42
const EARTH_STARTS := {33: ["㉗", "EARTH"], 34: ["⑱", "EARTH2"], 35: ["⑲", "EARTH3"], 36: ["⑳", "EARTH4"], 37: ["㉒", "EARTH5"], 38: ["㉓", "EARTH9"],
	39: ["㉔", "EARTH6"], 40: ["㉕", "EARTH7"], 41: ["㉖", "EARTH8"]}   # "Start over": the way in, and the room

var in_earth := false
var earth_things: Array = []
var root_fires: Array = []       # Infernos that already hit a root knot
var struck_roots := false        # this strike has already been tried against the roots
var bark_told := false
var root_told := false
var bud_casts: Array = []        # Rose's Thorns the buds already felt
var tree: Node2D = null
var leaving: Array = []          # [node, seconds until it is freed]


func _init() -> void:
	super()
	build = "Earth Dungeon 3"


func _ready() -> void:
	super._ready()
	panel.page = EARTH_PAGE
	if in_earth:
		play_song(EARTH_SONG)   # the roads chose theirs after the first reset
	for info in _earth_list():
		var n: Node2D = EarthThing.new()
		n.arena = self
		n.kind = info[0]
		n.position = info[1]
		n.room = info[2]
		world.add_child(n)
		earth_things.append(n)
	var args := OS.get_cmdline_user_args()
	if args.has("--earth-selftest") or args.has("--earth-shots"):
		var t := EarthChecks.new()
		t.arena = self
		t.shots = args.has("--earth-shots")
		add_child(t)


func _earth_list() -> Array:
	return [["thorn", level.thorn, ""], ["magic", level.earth_amulets[level.LEAVES], level.LEAVES], ["heart", level.earth_amulets[level.HEARTWOOD], level.HEARTWOOD],
		["bud", level.buds[0], ""], ["bud", level.buds[1], ""], ["crystal", level.crystal, ""]]


func _make_level() -> Node2D:
	return EarthLevel.new()


func rebuild() -> void:
	super.rebuild()
	var list := _earth_list()
	for i in list.size():
		earth_things[i].position = list[i][1]


## Rose's Thorn has to be found here first.
func spell_open(who: String, i: int) -> bool:
	if who == "angela" and i == THORN:
		return level.thorn_taken
	return super.spell_open(who, i)


# --- Starting over, and going from room to room ---

func start_spot(from: int) -> Array:
	if from == GROVE_START:
		return [level.ends["Я"] + Vector2(0, -level.tile * 1.6), Vector2.UP]
	if EARTH_STARTS.has(from):
		var to: Array = EARTH_STARTS[from]
		level.skip_to_earth(to[1])
		return level.into(to[0], to[1])
	# In the other dungeons Angela has it already.
	level.thorn_taken = true
	return super.start_spot(from)


func reset() -> void:
	super.reset()
	bark_told = false
	root_told = false
	struck_roots = false
	if int(F.n("start_at")) < EARTH_START:
		return
	# No spells here but the one the dungeon gives.
	for sibling in challenges.learned:
		challenges.learned[sibling] = false
	for h in heroes:
		h.spell_i = 0


func _enter_screen() -> void:
	var before := screen
	var next: RefCounted = level.screen_at(lead().position)
	if in_earth and next and not level.in_earth(next):
		in_earth = false
		if song == EARTH_SONG:
			play_song(road_song)
	super._enter_screen()
	if screen == before:
		return
	for pair in leaving:
		pair[0].queue_free()
	leaving.clear()
	if tree:
		tree.queue_free()
		tree = null
	level.shut_tree(screen.id == level.TREE and not level.tree_beaten)
	if not level.in_earth(screen):
		return
	if screen.id == level.STONES:
		_lay_bud()
	elif screen.id == level.TREE:
		tree = GiantTree.new()
		tree.arena = self
		tree.position = level.tree
		if level.tree_beaten:
			tree.state = "beaten"
		world.add_child(tree)
	level.reset_leaves()
	if not (level.den_done if screen.id == level.DEN else level.heart_out and screen.id == level.HEARTWOOD):
		_add_earth_foes()
	if not in_earth:
		in_earth = true
		road_song = song
		play_song(EARTH_SONG)


func _add_earth_foes() -> void:
	for info in level.earth_foes:
		if level.screen_at(info[1]) != screen:
			continue
		var n: Node2D = {"Ю": MossSlime, "Б": Beetle, "Э": Sporecap}[info[0]].new()
		n.arena = self
		n.position = info[1]
		# They take turns.
		n.state_t += 0.9 * slimes.size()
		world.add_child(n)
		slimes.append(n)


# --- One tick ---

func _tick_world(dt: float) -> void:
	var h := lead()
	if level.in_earth(screen) and h.spell_buffer > 0.0 and not spell_open(h.who, h.spell_i):
		h.spell_buffer = 0.0
		sfx.play("deny")
		tool_display.report("%s has no ability yet." % h.who.capitalize())
	super._tick_world(dt)
	for n in earth_things:
		n.tick(dt)
	if not level.in_earth(screen) or fade_t > 0.0:
		return
	for pair in leaving.duplicate():
		pair[0].tick(dt)
		pair[1] -= dt
		if pair[1] <= 0.0:
			leaving.erase(pair)
			pair[0].queue_free()
	if tree:
		tree.tick(dt)
	_carry_look(dt)
	_keep_hold(dt)
	for s in stones:
		s.tick(dt)
	_wake_buds(dt)
	h = lead()
	_strike_roots(h)
	if screen.id == level.DEN and not level.den_done and slimes.is_empty():
		level.win_den()
		sfx.play("solved")
		tool_display.report("The den is quiet. The north door is open.")
	if screen.id == level.HEARTWOOD and not level.heart_out and slimes.is_empty():
		level.heart_out = true
		add_fx("upgrade", level.earth_amulets[screen.id])
		sfx.play("solved")
		tool_display.report("Something shines where the beetle kept watch.")
	if h.z > 0.0 or h.fall_t > 0.0 or h.down_t > 0.0:
		return
	if screen.id == level.ROSE and not level.thorn_taken and h.position.distance_to(level.thorn) < TAKE:
		_find_thorn()
	elif level.springs.has(screen.id) and h.position.distance_to(level.springs[screen.id]) < FOUNTAIN_REACH:
		_drink()
	elif screen.id == level.TREE and level.tree_beaten and not level.earth_crystal_taken and h.position.distance_to(level.crystal) < TAKE:
		_take_earth_crystal()
	elif level.earth_amulets.has(screen.id) and not level.amulets_taken.has(screen.id) and (level.heart_out or screen.id != level.HEARTWOOD) and h.position.distance_to(level.earth_amulets[screen.id]) < TAKE:
		gift = "magic" if screen.id == level.LEAVES else "heart"
		gift_t = 0.0
		h.cancel()
		partner().cancel()
		sfx.play("tick")


## Only Angela can use it, so Angela is the one in front.
func _find_thorn() -> void:
	level.thorn_taken = true
	lead_with("angela")
	lead().cancel()
	partner().cancel()
	lead().facing = Vector2.DOWN
	for h in heroes:
		h.mp = float(h.max_mp)
		if h.who == "angela":
			h.spell_i = THORN
	challenges.show_find("thorn", THORN_PICTURE)


## Beetles and slimes stay in their room, off the doorsteps and out of the pits.
func collide_enemy(p: Vector2, r: float) -> Vector2:
	if not level.in_earth(screen):
		return super.collide_enemy(p, r)
	var box: Rect2 = level.screen_box(screen).grow(-level.tile - r)
	return level.push_out(_around_stones(p, r), r, Level.PIT).clamp(box.position, box.end)


func bark_struck() -> void:
	if not bark_told:
		bark_told = true
		tool_display.report("Its bark turns the blow. Its back and sides are soft.")


# --- Root knots ---

## Rose's Thorn cuts every tangle its ring touches. Nothing else does.
func _hit_barriers() -> void:
	super._hit_barriers()
	if not level.in_earth(screen):
		return
	root_fires = root_fires.filter(func(e): return is_instance_valid(e))
	for e in effects:
		if e.dead:
			continue
		if e.kind == "thorn" and e.t > 0.08:
			for k in level.knots_near(e.origin, T.THORN_RADIUS):
				_cut(k)
		elif e.kind == "inferno" and not root_fires.has(e) and not level.knots_near(e.origin + e.dir * T.INFERNO_LENGTH * 0.6, level.tile).is_empty():
			root_fires.append(e)
			sfx.play("deny")
			tool_display.report("The roots are too green to burn.")


func _cut(k: RefCounted) -> void:
	level.cut_knot(k)
	for cell in k.cells:
		add_fx("puff", level.middle(cell), {"tint": Color(0.62, 0.78, 0.4)})
	shake = maxf(shake, 3.0)
	sfx.play("crack")
	sfx.play("solved")
	tool_display.report("The roots wither away.")


func _strike_roots(h: Node2D) -> void:
	if h.action != "swing" and h.action != "heavy" or h.action_t < T.WEAPONS[h.who][h.action]["startup"]:
		struck_roots = false
		return
	if struck_roots:
		return
	struck_roots = true
	if tree and not level.tree_beaten and (h.position + h.aim * h.RADIUS * 2.0).distance_to(tree.position.clamp(h.position - Vector2(60, 0), h.position + Vector2(60, 0))) < KNOCK_REACH:
		sfx.play("knock")
		tool_display.report("Its trunk doesn't feel a thing. Maybe a root does.")
	if not level.knots_near(h.position + h.aim * h.RADIUS, KNOCK_REACH).is_empty():
		sfx.play("knock")
		tool_display.report("Tough roots. " + ("Rose's Thorn could cut them." if level.thorn_taken else "It takes something sharper."))


# --- The three buds of the Stones ---

func _lay_bud() -> void:
	var s: Node2D = BudPot.new()
	s.arena = self
	s.home = level.potted
	s.position = level.pot_rest if level.buds_done else level.potted
	world.add_child(s)
	stones.append(s)


## They open when Rose's Thorn comes up beneath them, but only stay open all together.
func _wake_buds(dt: float) -> void:
	if screen.id != level.STONES:
		return
	var pot: Node2D = stones[0]
	if pot.state == "gone":
		stones_t += dt
		if stones_t > STONES_BACK:
			stones_t = 0.0
			pot.go_home()
			sfx.play("tick")
			tool_display.report("The pot turned up where it stood before.")
	bud_casts = bud_casts.filter(func(e): return is_instance_valid(e))
	if level.buds_done:
		return
	for e in effects:
		if e.kind != "thorn" or e.dead or e.t <= 0.08 or bud_casts.has(e):
			continue
		bud_casts.append(e)
		var woken := earth_things.filter(func(n): return n.kind == "bud") + [pot]
		woken = woken.filter(func(n): return n.position.distance_to(e.origin) <= F.n("bud_reach") and (n != pot or pot.state == "rest"))
		for n in woken:
			n.open_for = 0.8
		if woken.size() == 3:
			level.open_buds(pot.position)
			shake = maxf(shake, 3.0)
			sfx.play("solved")
			tool_display.report("All three are open! So is the north door.")
		elif not woken.is_empty():
			sfx.play("deny")
			tool_display.report("It opens, but not for long. Alone they won't stay open." if woken.size() == 1 else "Two open, then close again. The third is missing.")


## Nothing is set down into a pit here. Thrown into one, the pot comes back.
func _put_spot(h: Node2D, s: Node2D) -> Vector2:
	var spot := super._put_spot(h, s)
	return Vector2.INF if level.in_earth(screen) and level.is_pit(spot) else spot


func stone_in_slag(at: Vector2) -> void:
	if not level.in_earth(screen):
		super.stone_in_slag(at)


## Buds and the tree's roots are in the way too.
func _around_stones(p: Vector2, r: float) -> Vector2:
	p = super._around_stones(p, r)
	var others: Array = []
	if screen and screen.id == level.STONES:
		others = level.buds
	elif tree:
		others = tree.roots.filter(func(n): return n.up()).map(func(n): return n.position)
	for at in others:
		var away: Vector2 = p - at
		if away.length() < 6.0 + r:
			p = at + (away.normalized() if away.length() > 0.01 else Vector2.DOWN) * (6.0 + r)
	return p


func collide(p: Vector2, r: float) -> Vector2:
	p = super.collide(p, r)
	return level.push_out(_around_stones(p, r), r) if tree else p


# --- The Giant Tree ---

## Looks a little further up during the fight, so the tree's face is in view.
func _tick_camera(dt: float) -> void:
	super._tick_camera(dt)
	if tree and not level.tree_beaten:
		cam.position.y -= TREE_VIEW


func root_struck() -> void:
	if not root_told:
		root_told = true
		tool_display.report("This root is hard as stone. The red one looks tender.")


func knot_struck(open: bool) -> void:
	tool_display.report("The knot is off!" if open else "A knot covers the red root.")


## Roots that sink back are out of the fight, but still to be seen for a moment.
func free_later(list: Array, time: float) -> void:
	for n in list:
		leaving.append([n, time])


func tree_down() -> void:
	level.tree_beaten = true
	level.shut_tree(false)
	add_fx("upgrade", level.crystal)
	shake = 6.0
	sfx.play("slam")
	sfx.play("solved")
	dialogue.open("tree_beaten", lead().who)


func _take_earth_crystal() -> void:
	level.earth_crystal_taken = true
	add_fx("upgrade", level.crystal)
	play_jingle()
	lead().cancel()
	partner().cancel()
	dialogue.open("earth_crystal", lead().who)
	end_words = ["You got the Earth crystal!", "The Earth Dungeon is done, and so is this test."]
	end_t = 8.0


## Losing to the Giant Tree puts them back outside its door.
func _after_defeat() -> void:
	super._after_defeat()
	if screen.id != level.TREE:
		return
	var spot: Array = level.into(level.TREE_DOOR, level.CANOPY)
	lead().position = spot[0]
	lead().facing = spot[1]
	safe_spot = spot[0]
	_rejoin()
	partner().modulate.a = 1.0
	_enter_screen()


func hud_extra(h: Control) -> void:
	super.hud_extra(h)
	if tree and not level.tree_beaten:
		_boss_bar(h, "Giant Tree", tree)


# --- Pots with magic ---

## Here they always hold magic while someone could use it.
func break_pot(p: Node2D) -> void:
	if not level.in_earth(screen) or not heroes.any(func(h): return h.mp < h.max_mp):
		super.break_pot(p)
		return
	p.smash()
	spawn_drop("magic", p.position)


## Angela can't pay for Rose's Thorn.
func _pots_needed() -> bool:
	if not level.in_earth(screen):
		return super._pots_needed()
	return level.thorn_taken and not _magic_about() and heroes.any(func(h): return h.who == "angela" and h.mp < T.SPELLS["angela"][THORN]["cost"])
