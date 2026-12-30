extends "res://scripts/earth.gd"
## The Bandit Hideout, the first level: nine rooms that teach moving, striking, jumping and
## carrying, five kinds of enemies and the Aurora Crystal. No spells and no items here.
## The Ice, Fire and Earth Dungeons are still here too, behind the "Start at" slider.
## The rooms are data/levels/bandit_hideout.txt. The numbers are on the tuning panel's last two pages.

const HideLevel = preload("res://scripts/hideout_level.gd")
const HideThing = preload("res://scripts/hide_thing.gd")
const Lookout = preload("res://scripts/lookout.gd")
const Clubber = preload("res://scripts/clubber.gd")
const Slinger = preload("res://scripts/slinger.gd")
const Mole = preload("res://scripts/mound_mole.gd")
const Bat = preload("res://scripts/cave_bat.gd")
const SlingStone = preload("res://scripts/sling_stone.gd")
const Fallen = preload("res://scripts/fallen.gd")
const HayPile = preload("res://scripts/hay_pile.gd")
const Crate = preload("res://scripts/crate.gd")
const HideChecks = preload("res://scripts/hideout_checks.gd")
const Pictures = preload("res://scripts/pictures.gd")

const HIDE_PAGE := 18
const HIDE_SONG := 9
const HIDE_START := 43
const HIDE_STARTS := {43: ["", "HIDE1"], 44: ["㉘", "HIDE2"], 45: ["㉙", "HIDE3"], 46: ["㉚", "HIDE4"], 47: ["㉛", "HIDE5"], 48: ["㉝", "HIDE6"], 49: ["㉞", "HIDE7"], 50: ["㊱", "HIDE8"], 51: ["㊲", "HIDE9"]}
const DOOR_NEAR := 30.0          # this close to a shut door something is said about it
const NAP := 3.5                 # how long the Clubber in the Bunkhouse sleeps on
const HIDE_PRIZES := {"HIDE3": "heart", "HIDE6": "magic"}
const FAR_BANK := 20             # the column where the bats' bank begins
const SHOWS := 6.0               # seconds the crystal's big picture stays
const VAULT_SPOTS := [Vector2(3.5, 7.5), Vector2(24.5, 7.5)]   # where the second Clubber can come in

const VAULT_HOLE := Vector2(14, 2.5)   # and where the mole digs up
const SCENE := "res://art/cutscenes/bandit-hideout/"
const PASSAGE_PICTURES := [1, 1]  # the numbers of the first and last: on entering the passage
const GOLD_PICTURES := [2, 5]     # on first seeing the gold
const CRYSTAL_PICTURES := [6, 9]  # on taking the crystal, which breaks
const HEAP_NEAR := 12.0          # this close to the giant heap a hero takes the crystal
const COIN_REACH := 15.0

var in_hide := false
var hide_things: Array = []
var fallen: Array = []
var fight_wave := 0              # 1 and 2 in the hall and the vault, 0 without a fight
var told := ""                   # the shut door that was last talked about
var gate_t := 0.0
var mound_told := false
var on_bank := false
var struck_dummy := false
var crystal_t := 0.0
var scenes_told := {}            # rooms whose pictures were shown
var shattering := false          # the pictures of the crystal breaking are on


func _init() -> void:
	super()
	build = "Bandit Hideout 3.1"


func _ready() -> void:
	super._ready()
	panel.page = HIDE_PAGE
	if in_hide:
		play_song(HIDE_SONG)   # the roads chose theirs after the first reset
	for info in _hide_list():
		var n: Node2D = HideThing.new()
		n.arena = self
		n.kind = info[0]
		n.position = info[1]
		n.room = level.screen_at(info[1]).id
		world.add_child(n)
		hide_things.append(n)
	var args := OS.get_cmdline_user_args()
	if args.has("--hideout-selftest") or args.has("--hideout-shots"):
		var t := HideChecks.new()
		t.arena = self
		t.shots = args.has("--hideout-shots")
		add_child(t)


## [kind, where it stands]
func _hide_list() -> Array:
	var foot: Vector2 = Vector2(0, level.tile / 2.0 - 2.0)
	var out := [["dummy", level.dummy + foot], ["gate", level.hide_gate + foot], ["key", level.key_spot], ["hoard", Vector2(level.hoard.get_center().x, level.hoard.end.y - 1.0)],
		["heart", level.hide_amulets[level.STORE]], ["magic", level.hide_amulets[level.NOOK]]]
	for b in level.bunk_beds:
		out.append(["bunk", Vector2(b.get_center().x, b.end.y - 1.0)])
	for b in level.tables:
		out.append(["table", Vector2(b.get_center().x, b.end.y - 2.0)])
	out.append(["draft", level.door_at(level.BANNER_DOOR, level.HALL) + Vector2(1, 15)])
	for b in level.cages:
		out.append(["cage", Vector2(b.get_center().x, b.end.y - 3.0)])
	for at in level.heaps:
		out.append(["heap", at + foot])
	for at in level.coins:
		out.append(["coins", at])
	for info in [[level.HALL, 4.5], [level.HALL, 14.5], [level.BUNKS, 8.5], [level.VAULT, 9.5], [level.VAULT, 18.5]]:
		out.append(["banner", (Vector2(level.room(info[0]).cells.position) + Vector2(info[1], 1.0)) * level.tile + Vector2(0, 6)])
	return out


func _make_level() -> Node2D:
	return HideLevel.new()


func rebuild() -> void:
	super.rebuild()
	var list := _hide_list()
	for i in list.size():
		hide_things[i].position = list[i][1]


func spell_open(who: String, i: int) -> bool:
	return not level.in_hideout(screen) and super.spell_open(who, i)


func control_list(rows: Array) -> Array:
	var out: Array = super.control_list(rows)
	return out.filter(func(r): return not (r[1] in ["K", "R", "Q / E"])) if level.in_hideout(screen) else out


# --- Starting over, and going from room to room ---

func start_spot(from: int) -> Array:
	if from == HIDE_START:
		return [level.way_in + Vector2(0, -level.tile * 1.6), Vector2.UP]
	if HIDE_STARTS.has(from):
		level.skip_to_hide(HIDE_STARTS[from][1])
		return level.into(HIDE_STARTS[from][0], HIDE_STARTS[from][1])
	return super.start_spot(from)


func reset() -> void:
	super.reset()
	told = ""
	mound_told = false
	crystal_t = 0.0
	scenes_told.clear()
	shattering = false


func _enter_screen() -> void:
	var before := screen
	var next: RefCounted = level.screen_at(lead().position)
	if in_hide and next and not level.in_hideout(next):
		in_hide = false
		if song == HIDE_SONG:
			play_song(road_song)
	super._enter_screen()
	if screen == before:
		return
	for n in fallen:
		n.queue_free()
	fallen.clear()
	fight_wave = 0
	gate_t = 0.0
	on_bank = false
	told = ""
	if not level.in_hideout(screen):
		return
	# The crates are back where they were, so the gate is shut again, unless the amulet is taken.
	level.plate_down = false
	level.plate_bare = false
	level.set_gate(level.amulets_taken.has(level.STORE))
	level.shut_vault(screen.id == level.VAULT and not level.cleared.has(level.VAULT))
	if screen.id == level.STORE:
		_lay_store()
	if not level.cleared.has(screen.id):
		_start_fight()
	if not in_hide:
		in_hide = true
		road_song = song
		play_song(HIDE_SONG)


func _lay_store() -> void:
	for at in level.hay:
		var p: Node2D = HayPile.new()
		p.arena = self
		p.position = at
		world.add_child(p)
		pots.append(p)
	for at in level.crates:
		var s: Node2D = Crate.new()
		s.arena = self
		s.home = at
		s.position = at
		world.add_child(s)
		stones.append(s)


func _start_fight() -> void:
	match screen.id:
		level.HALL:
			fight_wave = 1
			_add_hide_foes("ⓛ")
		level.VAULT:
			fight_wave = 1
			_add_hide_foes("ⓢⓦ")
		level.BUNKS:
			_add_hide_foes("ⓢⓦ")
			for s in slimes:
				if s is Clubber:
					s.nap(NAP)
		_:
			_add_hide_foes(level.HIDE_FOES)


func _add_hide_foes(kinds: String) -> void:
	for info in level.hide_foes:
		if kinds.contains(info[0]) and level.screen_at(info[1]) == screen:
			_add_hide_foe({"ⓛ": Lookout, "ⓜ": Mole, "ⓥ": Bat, "ⓢ": Slinger, "ⓦ": Clubber}[info[0]], info[1])


func _add_hide_foe(script: Script, at: Vector2) -> Node2D:
	var n: Node2D = script.new()
	n.arena = self
	n.position = at
	n.home = at
	n.state_t += 0.4 * slimes.size()
	n.side = -1.0 if lead().position.x < at.x else 1.0
	world.add_child(n)
	slimes.append(n)
	return n


## Losing the last stand puts them back outside the vault. In the other rooms they get up
## where they last stood, as everywhere.
func _after_defeat() -> void:
	super._after_defeat()
	if screen.id != level.VAULT:
		return
	var spot: Array = level.into(level.VAULT_DOOR, level.HALL)
	lead().position = spot[0]
	lead().facing = spot[1]
	safe_spot = spot[0]
	_rejoin()
	partner().modulate.a = 1.0
	_enter_screen()


## The first trench is there to learn on.
func fall_cost() -> int:
	return 0 if screen and screen.id == level.CAVE_MOUTH else super.fall_cost()


# --- One tick ---

func _tick_world(dt: float) -> void:
	var h := lead()
	var here: bool = level.in_hideout(screen)
	if here and h.spell_buffer > 0.0 and not carried:
		h.spell_buffer = 0.0
		sfx.play("deny")
		tool_display.report("No magic yet.")
	super._tick_world(dt)
	for n in hide_things:
		n.tick(dt)
	for n in fallen.duplicate():
		n.tick(dt)
		if n.done():
			fallen.erase(n)
			n.queue_free()
	crystal_t = maxf(0.0, crystal_t - dt)
	if not level.in_hideout(screen) or fade_t > 0.0:
		return
	_carry_look(dt)
	_keep_hold(dt)
	for s in stones:
		s.tick(dt)
	for e in embers.duplicate():
		e.tick(dt)
		if e.dead:
			embers.erase(e)
			e.queue_free()
	h = lead()
	_watch_fight(dt)
	if screen.id == level.STORE:
		_watch_plate(h, dt)
	elif screen.id in [level.PASSAGE, level.HOARD] and not scenes_told.has(screen.id):
		scenes_told[screen.id] = true
		if show_scene(PASSAGE_PICTURES if screen.id == level.PASSAGE else GOLD_PICTURES):
			return
	if shattering and not challenges.holds():
		shattering = false
		end_words = ["The Aurora Crystal broke apart!", "Its eight pieces flew away. The Bandit Hideout is done, and so is this test."]
		end_t = 8.0
	if h.z > 0.0 or h.fall_t > 0.0 or h.down_t > 0.0:
		return
	if screen.id == level.ROPES and not on_bank and level.cell_of(h.position).x - screen.cells.position.x >= FAR_BANK and level.is_safe(h.position):
		on_bank = true
		for i in slimes.size():
			slimes[i].wake(0.4 + 1.6 * i)
	_touch_doors(h)
	if level.springs.has(screen.id) and h.position.distance_to(level.springs[screen.id]) < FOUNTAIN_REACH:
		_drink()
	if level.key_out and screen.id == level.BUNKS and h.position.distance_to(level.key_spot) < TAKE:
		level.key_out = false
		level.has_key = true
		sfx.play("upgrade")
		add_fx("upgrade", level.key_spot)
		tool_display.report("The vault key! The vault is north of the Guard Hall.")
	if level.hide_amulets.has(screen.id) and not level.amulets_taken.has(screen.id) and h.position.distance_to(level.hide_amulets[screen.id]) < TAKE:
		gift = HIDE_PRIZES[screen.id]
		gift_t = 0.0
		h.cancel()
		partner().cancel()
		sfx.play("tick")
	_take_coins(h)
	if screen.id == level.HOARD and not level.aurora_taken and h.position.distance_to(h.position.clamp(level.hoard.position, level.hoard.end)) < HEAP_NEAR:
		_take_aurora()


## The coins that rolled away, here and in the passage.
func _take_coins(h: Node2D) -> void:
	for at in level.coins:
		if not level.coins_taken.has(at) and h.position.distance_to(at) < COIN_REACH:
			level.coins_taken[at] = true
			collect_drop("gold", int(F.n("hoard_gold")))


## The pictures in this folder, in the order of their names. None yet: then nothing is shown.
func story_files(folder: String) -> Array:
	if not DirAccess.dir_exists_absolute(folder):
		return []
	var names := {}
	for f in DirAccess.get_files_at(folder):
		if f.trim_suffix(".import").ends_with(".png"):
			names[f.trim_suffix(".import")] = true
	var out := names.keys()
	out.sort()
	return out.map(func(f): return folder + f)


## Shows the pictures of the hideout's scene with these numbers. False when there are none.
func show_scene(numbers: Array) -> bool:
	var files: Array = story_files(SCENE).filter(func(f):
		var n: int = f.get_file().get_slice("-", 0).to_int()
		return n >= numbers[0] and n <= numbers[1])
	if not stories or files.is_empty():
		return false
	lead().cancel()
	partner().cancel()
	challenges.show_story(files)
	return true


func _take_aurora() -> void:
	level.aurora_taken = true
	add_fx("upgrade", lead().position)
	play_jingle()
	lead().cancel()
	partner().cancel()
	lead().facing = Vector2.DOWN
	shattering = show_scene(CRYSTAL_PICTURES)
	if shattering:
		return
	crystal_t = SHOWS
	end_words = ["You got the Aurora Crystal!", "The Bandit Hideout is done, and so is this test."]
	end_t = 8.0


## Says why a door is shut, and opens the vault for whoever has the key.
func _touch_doors(h: Node2D) -> void:
	var near := ""
	for way in [level.BRIDGE_DOOR, level.BUNK_DOOR, level.HALL_DOOR, level.VAULT_DOOR]:
		if level.door_shut(way, screen.id) and level.door_at(way, screen.id).distance_to(h.position) < DOOR_NEAR:
			near = way
	if near == told:
		return
	told = near
	if near == level.VAULT_DOOR and screen.id == level.HALL:
		if level.has_key:
			level.has_key = false
			level.open_vault()
			add_fx("puff", level.door_at(near, screen.id) + Vector2(0, 6))
			shake = maxf(shake, 2.0)
			sfx.play("solved")
			tool_display.report("The padlock springs open.")
		else:
			sfx.play("deny")
			tool_display.report("A big padlock. Someone here must have the key.")
	elif near == level.BRIDGE_DOOR:
		tool_display.report("Barred. The guards next door keep it shut.")
	elif near == level.HALL_DOOR and screen.id == level.HALL:
		tool_display.report("Barred from the other side.")


# --- Fights ---

## Only one enemy attacks at a time, so a first level stays readable.
func may_attack(who: Node2D) -> bool:
	return not slimes.any(func(s): return s != who and s.busy())


func _watch_fight(dt: float) -> void:
	if level.cleared.has(screen.id) or screen.id in [level.CAVE_MOUTH, level.NOOK, level.PASSAGE, level.HOARD]:
		return
	if not slimes.is_empty():
		return
	if fight_wave != 1:
		_win_room()
		return
	if wave_t <= 0.0:
		wave_t = NEXT_WAVE
		return
	wave_t -= dt
	if wave_t > 0.0:
		return
	fight_wave = 2
	if screen.id == level.HALL:
		_add_hide_foes("ⓜ")
		tool_display.report("Something digs under the floor.")
	else:
		var spots := VAULT_SPOTS.map(func(v): return (Vector2(screen.cells.position) + v) * level.tile)
		var p: Vector2 = lead().position
		_add_hide_foe(Clubber, spots[0] if spots[0].distance_to(p) > spots[1].distance_to(p) else spots[1])
		_add_hide_foe(Mole, (Vector2(screen.cells.position) + VAULT_HOLE) * level.tile)
	for s in slimes:
		add_fx("puff", s.position, {"tint": Color(0.72, 0.55, 0.38)})
	shake = maxf(shake, 2.0)
	sfx.play("slam")


func _win_room() -> void:
	fight_wave = 0
	level.win_room(screen.id)
	match screen.id:
		level.HALL: tool_display.report("The hall is clear. A door opens back in the Cave Mouth.")
		level.BUNKS: tool_display.report("Both doors are open, and someone dropped a key.")
		level.VAULT: tool_display.report("The wall to the north grinds open. A secret way!")
		_: return
	sfx.play("solved")
	if screen.id != level.HALL:
		add_fx("upgrade", level.key_spot if screen.id == level.BUNKS else level.door_at(level.SECRET_DOOR, level.VAULT) + Vector2(0, 12))
	if screen.id == level.VAULT:
		shake = maxf(shake, 4.0)
		sfx.play("slam")
		for i in 5:
			add_fx("puff", level.door_at(level.SECRET_DOOR, level.VAULT) + Vector2(i * 10 - 20, 12), {"tint": Color(0.72, 0.62, 0.5)})


## The hideout's enemies leave a last picture instead of a splash.
func slime_beaten(s: Node2D) -> void:
	if not s.has_method("beaten_look"):
		super.slime_beaten(s)
		return
	slimes.erase(s)
	var n: Node2D = Fallen.new()
	n.look = s.beaten_look()
	n.position = s.position
	world.add_child(n)
	fallen.append(n)
	add_fx("puff", s.position + Vector2(0, -8))
	roll_drop(s.position)
	s.queue_free()
	sfx.play("splat")


func sling_stone(from: Vector2, dir: Vector2) -> void:
	var e: Node2D = SlingStone.new()
	e.arena = self
	e.position = from
	e.dir = dir
	world.add_child(e)
	embers.append(e)


## Crates and pots stop a stone too.
func blocks_stone(p: Vector2) -> bool:
	return pots.any(func(o): return not o.broken and o.position.distance_to(p) < 9.0) or stones.any(func(o): return o.state == "rest" and o.position.distance_to(p) < 11.0)


func mound_struck() -> void:
	if not mound_told:
		mound_told = true
		tool_display.report("Only dirt. Wait until it pops up, or slam the floor with the hammer.")


func collide_enemy(p: Vector2, r: float) -> Vector2:
	if not level.in_hideout(screen):
		return super.collide_enemy(p, r)
	var box: Rect2 = level.screen_box(screen).grow(-level.tile - r)
	return level.push_out(_around_stones(p, r), r, Level.PIT).clamp(box.position, box.end)


# --- The dummy, the pots and the plate ---

func _strike_pots(h: Node2D) -> void:
	super._strike_pots(h)
	if screen.id != level.CAVE_MOUTH:
		return
	var w: Dictionary = T.WEAPONS[h.who][h.action]
	var to: Vector2 = level.dummy - h.position
	var hit: bool = level.dummy.distance_to(h.position + h.aim * 26.0) <= w["radius"] + 10.0 if w.has("radius") else to.length() <= w["reach"] + 10.0 and absf(h.aim.angle_to(to)) <= deg_to_rad(w["arc"])
	if not hit:
		return
	hide_things[0].wobble = HideThing.WOBBLE
	sfx.play("hit")
	add_fx("spark", level.dummy + Vector2(0, -10))
	add_fx("popup", level.dummy + Vector2(0, -26), {"text": str(w["damage"])})
	hitstop = 0.04


## Hay only hides things. The other pots give what the hero in front needs, and the two on
## the side rock always gold.
func break_pot(p: Node2D) -> void:
	if not level.in_hideout(screen):
		super.break_pot(p)
		return
	p.smash()
	if p.kind == "hay":
		if p.position.distance_to(level.plate) < 2.0:
			level.plate_bare = true
			level.redraw()
			sfx.play("solved")
			tool_display.report("There is a floor plate under the hay.")
	elif screen.id == level.ROPES:
		spawn_drop("gold", p.position)
	else:
		roll_drop(p.position)


func plate_near(q: Vector2) -> Vector2:
	if not level.in_hideout(screen):
		return super.plate_near(q)
	var covered: bool = pots.any(func(p): return not p.broken and p.position.distance_to(level.plate) < 2.0)
	return level.plate if screen.id == level.STORE and not covered and level.plate.distance_to(q) <= PLATE_SNAP else q


## A hero holds the gate open only while standing on the plate. A crate does it for good.
func _watch_plate(h: Node2D, _dt: float) -> void:
	var weight := stones.any(func(s): return s.state == "rest" and s.position.distance_to(level.plate) < 6.0)
	var foot: bool = h.z <= 0.0 and h.down_t <= 0.0 and h.position.distance_to(level.plate) < PLATE_REACH
	var on := weight or foot
	if on != level.plate_down:
		level.plate_down = on
		level.redraw()
		sfx.play("tick")
	var want: bool = on or level.amulets_taken.has(level.STORE)
	if want == level.gate_up:
		return
	# It never comes down on anyone.
	if not want and (heroes + stones).any(func(n): return n.position.distance_to(level.hide_gate) < level.tile):
		return
	level.set_gate(want)
	sfx.play("slam")
	if weight:
		sfx.play("solved")
		tool_display.report("The crate holds the plate down. The gate stays open.")
	elif want:
		tool_display.report("The gate goes up. It needs something to stay on the plate.")
	else:
		tool_display.report("The gate comes down again.")


# --- Display ---

func hud_extra(h: Control) -> void:
	super.hud_extra(h)
	if not level.in_hideout(screen):
		return
	if level.has_key:
		Pictures.draw(h, "vault-key", Vector2(462, 44), 0, Color.WHITE, 0.0, Vector2.ONE * 1.5)
	if crystal_t > 0.0:
		var clear := clampf(minf(crystal_t, SHOWS - crystal_t) / 0.4, 0.0, 1.0)
		var mid := Vector2(240, 86)
		h.draw_circle(mid, 44.0, Color(0.1, 0.1, 0.2, 0.55 * clear))
		h.draw_circle(mid, 40.0, Color(0.85, 0.95, 1, 0.2 * clear))
		Pictures.draw(h, "aurora-detail", mid + Vector2(0, 36), int(crystal_t * 6.0) % 4, Color(1, 1, 1, clear), 0.0, Vector2.ONE * 1.5)
