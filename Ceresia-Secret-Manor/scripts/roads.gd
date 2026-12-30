extends "res://scripts/foundry.gd"
## The roads around Fayrock: Petal Bridge into town, the flower crossing out of it, and
## Valley Fork, where the hard road goes to Ice and the short one to Fire. Each road leads
## to a screen or two of walking before its dungeon comes into view.
## Pyra and Rime wait at the fork. Winning their games teaches the abilities that open the
## dungeons, and challenges.gd runs all of that.
## The map is data/levels/fayrock_roads.txt. The numbers are on the Flowers and Roads
## pages of the tuning panel, with their defaults in foundry_tuning.gd.

const RoadsLevel = preload("res://scripts/roads_level.gd")
const FlowerTools = preload("res://scripts/flower_tools.gd")
const Thing = preload("res://scripts/roads_thing.gd")
const Crow = preload("res://scripts/crow.gd")
const Challenges = preload("res://scripts/challenges.gd")
const RoadsChecks = preload("res://scripts/roads_checks.gd")

const ROAD_ROWS := [
	["Left stick", "WASD", "Move"],
	["A", "Space", "Jump"],
	["X", "X / J", "Read, talk or untie, when an X shows"],
	["X", "X / J", "Strike everywhere else. Hold for the strong one"],
	["B", "K", "Cast the ability that shows"],
	["LB / RB", "Q / E", "Choose an ability"],
	["Y", "L", "Change character"],
	["View", "F1", "Tuning, and starting over"],
]
const SONGS := [
	["Valley Rim (Fayrock)", "c-fayrock-valley-rim"],
	["Open Road (Kadri)", "a-kadri-open-road"],
	["Roads of Fortune (Trident Harbor)", "e-trident-harbor-roads-of-fortune"],
	["Beyond the Clouds (Falco)", "f-falco-beyond-the-clouds"],
	["Sapphire Coast (Calidor)", "g-calidor-sapphire-coast"],
	["Where the Light Fades (East Woods)", "h-east-woods-where-the-light-fades"],
	["Frost Hollow (Ice Dungeon)", "ice-frost-hollow"],
	["Ember Rise (Fire Dungeon)", "fire-ember-rise"],
	["Rootbound Grove (Earth Dungeon)", "earth-rootbound-grove"],
	["Bandit Hideout", "bandit-hideout"],
	["Trident Rock (Water Dungeon)", "water-trident-rock"],
	["Cloudstair (Light Dungeon)", "light-cloudstair"],
	["Storm Point (Windom Dungeon)", "windum-storm-point"],
	["Stone Roost (Nature Dungeon)", "nature-stone-roost"],
	["Boss battle", "boss-battle"],
	["Dragon Cove (Dark Dungeon)", "dark-dragon-cove"],
]
const JINGLE := "res://music/item-get-5s.mp3"   # for a new ability or item
const JINGLE_TIME := 4.6         # the rest of the file is silence
const JINGLE_LEVEL := -3.0       # decibels. It is mixed louder than the songs.
const ROADS_PAGE := 7
const FADE := 0.25
const SEEN_FROM := 8.5           # tiles from a dungeon's door when its name shows
const TALL_PART := 16            # Valley Fork is wider above this row, for the crown piece
const EXTRA_WIDTH := 16
const DUNGEONS := {"C2": "7", "C4": "8"}
const FORK := "C11"
const CAMP := "C3"
const NEAR := Vector2(6.0, 5.5)  # how close to Pyra and Rime their scene starts, in tiles
const GLIDE := 0.7               # seconds for the camera to get there
const CROWNS := 30               # in the whole game
const SHOW_FALLS := ["FIRE", "ICE8", "FIRE8"]
const HALLS := {"ICE": "i", "FIRE": "y"}
const TALK := {"C10": ["bridge_neighbor", "road_neighbor"], "C8": ["town_neighbor"], "C11": ["rime", "pyra"], "C3": ["rime", "pyra"]}
const SIGNS := {"C10": ["road_sign"], "C8": ["flower_sign"], "C11": ["fork_sign", "valley_sign"], "C2": ["frost_sign", "gate_sign"], "C3": ["camp_sign"], "C4": ["ember_sign"], "ICE": ["ice_sign"], "FIRE": ["fire_sign"], "FIRE7": ["fuse_sign"], "FIRE10": ["pillar_sign"], "EARTH": ["earth_sign"], "EARTH0": ["grove_sign"], "HIDE1": ["hide_strike_sign", "hide_jump_sign", "hide_swap_sign"], "WATER1": ["tide_sign"], "WATER2": ["swim_sign"], "WATER6": ["weir_sign"], "NATURE5": ["lift_sign"], "NATURE9": ["star_steps_sign"], "WINDOM1": ["storm_sign"], "DARK1": ["dark_sign"], "DARK4": ["bridge_d_sign"], "DARK5": ["lantern_sign"], "MANOR0": ["manor0_sign"], "MANOR1": ["manor1_sign"], "MANOR2": ["manor2_sign"], "MANOR3": ["manor3_sign"], "MANOR4": ["manor4_sign"], "MANOR5": ["manor5_sign"], "MANOR6": ["manor6_sign"], "MANOR7": ["manor7_sign"], "MANOR8": ["manor8_sign"], "MANOR9": ["manor9_sign"], "MANOR10": ["manor10_sign"], "MANOR12": ["manor12_sign"], "MANOR11": ["manor11_sign"], "LIGHT1": ["cloud_sign"], "LIGHT3": ["sun_sign"], "LIGHT4": ["sky_river_sign"], "LIGHT5": ["heels_sign"], "LIGHT9": ["tower_sign"], "LIGHT10": ["dial_sign"]}
const END_WORDS := {
	"i": ["You reached the Ice Dungeon!", "Someone waits behind the great door."],
	"y": ["You reached the Fire Dungeon!", "Its walls hide more than they show."],
	"l": ["Mirror Lake", "This way isn't part of the test."],
	"Я": ["North Meadow", "This way isn't part of the test."],
	"㉟": ["Outside the hideout", "This way isn't part of the test."],
	"㋀": ["Outside the Water Dungeon", "This way isn't part of the test."],
	"㊊": ["Outside the Nature Dungeon", "This way isn't part of the test."],
	"㋍": ["Outside the Windom Dungeon", "This way isn't part of the test."],
	"㋩": ["Outside the Dark Dungeon", "This way isn't part of the test."],
	"㈤": ["The road from Mirror Lake", "This way isn't part of the test."],
	"㋌": ["Outside the Light Dungeon", "This way isn't part of the test."],
	"Ц": ["The road to Picea is open!", "This way isn't part of the test."],
}

var screen: RefCounted = null    # the one the heroes are on
var has_task := false            # Mallow has given the Fire and Ice task
var reached := {}                # the ways out reached so far
var falls := {}                  # screen title: how many
var title_t := 0.0
var end_t := 0.0
var end_words: Array = []
var fade_t := 0.0                # above 0 while going to another screen
var fade_way := ""
var challenges: Node
var met := {}                    # screens where Pyra and Rime have had their scene
var glide_t := 0.0               # above 0 while the camera glides to them
var crowns := 0                  # crown pieces found or won
var seen := {}                   # dungeons that have come into view
var flower_age := 0.0            # how long the lead has stood on this flower
var last_vents := []
var song := 0
var player: AudioStreamPlayer
var jingle: AudioStreamPlayer
var jingle_t := 0.0              # above 0 while it plays and the song waits


func _init() -> void:
	super()
	build = "Fayrock Roads 4.2"
	pause_slimes = false


func _ready() -> void:
	player = AudioStreamPlayer.new()
	add_child(player)
	jingle = AudioStreamPlayer.new()
	add_child(jingle)
	challenges = Challenges.new()
	challenges.arena = self
	add_child(challenges)
	super._ready()
	panel.page = ROADS_PAGE
	# The text box also shows over the ability pictures.
	var top := CanvasLayer.new()
	top.layer = Challenges.COVER_LAYER + 2
	add_child(top)
	dialogue.reparent(top)
	play_song(0)
	reset()
	var args := OS.get_cmdline_user_args()
	if args.has("--roads-selftest") or args.has("--roads-shots"):
		var t := RoadsChecks.new()
		t.arena = self
		t.shots = args.has("--roads-shots")
		add_child(t)


func _make_level() -> Node2D:
	return RoadsLevel.new()


func _make_tools() -> Node2D:
	return FlowerTools.new()


func _things_to_find() -> Array:
	return []


func control_list(_rows: Array) -> Array:
	return ROAD_ROWS


func pause_lines() -> Array:
	return ["While paused:  LB / RB (Q / E) changes the song", "Song: " + SONGS[song][0]]


## Rose Thorn comes from the Earth dungeon. The second ones are won from Pyra and Rime.
func spell_open(who: String, i: int) -> bool:
	return i == 0 and who == "angela" or i == 1 and challenges.hero_knows(who)


func turn_spell(h: Node2D, by: int) -> int:
	var count: int = T.SPELLS[h.who].size()
	for k in range(1, count):
		var i := posmod(h.spell_i + by * k, count)
		if spell_open(h.who, i):
			return i
	return h.spell_i


# --- People, signs and the post ---

func _add_people() -> void:
	for n in npcs:
		n.queue_free()
	npcs.clear()
	talk_target = null
	var used := {}
	for list in [[level.signs, SIGNS, "sign"], [level.neighbors, TALK, "neighbor"]]:
		for at in list[0]:
			var id: String = level.screen_at(at).id
			if id in [FORK, CAMP] and list[2] == "neighbor" and id != level.siblings_at:
				continue
			var key: String = list[2] + id
			var talks: Array = list[1].get(id, [""])
			_add_thing(list[2], at, talks[mini(used.get(key, 0), talks.size() - 1)])
			used[key] = used.get(key, 0) + 1
	for b in level.bridges:
		if b.post != Vector2.INF:
			_add_thing("post", b.post, "")
	_add_thing("mallow", level.mallow, "mallow_again" if has_task else "mallow_task")
	if level.lever != Vector2.INF:
		_add_thing("lever", level.lever, "")


func _add_thing(kind: String, at: Vector2, talk: String) -> void:
	var n: Node2D = Thing.new()
	n.arena = self
	n.kind = kind
	var old := kind == "mallow"
	var coat := "#66754a" if old else "#5fa38a"
	var hair := "#a59a98" if old else "#8a4f2c"
	if talk == "pyra":
		coat = "#b8432f"
		hair = "#e0703a"
	elif talk == "rime":
		coat = "#4a7fb0"
		hair = "#cfeaf5"
	if talk in ["pyra", "rime"]:
		n.sibling = talk
	n.setup({"id": kind, "talk": talk, "color": coat, "hair": hair, "at": [at.x, at.y]})
	world.add_child(n)
	npcs.append(n)


func collide(p: Vector2, r: float) -> Vector2:
	for n in npcs:
		var away: Vector2 = p - n.position
		var gap: float = Npc.RADIUS + r
		if away.length() < gap:
			p = n.position + (away.normalized() if away.length() > 0.01 else Vector2.DOWN) * gap
	return super.collide(p, r)


func _bridge_of(n: Node2D) -> RefCounted:
	for b in level.bridges:
		if b.post == n.position:
			return b
	return null


func _find_talk_target() -> Node2D:
	var n := super._find_talk_target()
	if n and (n.kind == "post" and _bridge_of(n).down or n.kind == "lever" and level.gate_open):
		return null
	return n


func start_talk(n: Node2D) -> void:
	if n.kind == "post":
		_drop_bridge(_bridge_of(n))
		return
	if n.kind == "lever":
		level.open_gate()
		lead().attack_buffer = 0.0
		sfx.play("slam")
		tool_display.report("The snow gate is clear. Pyra and Rime's camp is just south.")
		return
	if n.sibling != "":
		_face(n)
		challenges.talk_to(n.sibling)
		return
	super.start_talk(n)
	if n.kind == "mallow":
		has_task = true
		n.conversation = "mallow_again"


func _face(n: Node2D) -> void:
	lead().cancel()
	partner().cancel()
	lead().facing = Vector2.from_angle(snappedf((n.position - lead().position).angle(), PI / 4.0))
	sfx.play("tick")


func _drop_bridge(b: RefCounted) -> void:
	b.down = true
	lead().attack_buffer = 0.0
	sfx.play("slam")
	tool_display.report("The rope bridge is down. The way back is easy now.")


# --- Starting over, and going from screen to screen ---

func reset() -> void:
	level.start_over()
	challenges.reset()
	var spot := start_spot(int(F.n("start_at")))
	hero_home = spot[0]
	super.reset()
	for h in heroes:
		h.facing = spot[1]
	_rejoin()
	partner().modulate.a = 1.0
	has_task = false
	reached = {}
	falls = {}
	title_t = 0.0
	end_t = 0.0
	fade_t = 0.0
	seen = {}
	met = {}
	glide_t = 0.0
	crowns = 0
	flower_age = 0.0
	screen = null
	var ahead := int(F.n("start_with"))
	if ahead > 0:
		met = {FORK: true}
		for sibling in challenges.learned:
			challenges.learned[sibling] = true
		for h in heroes:
			learn(h.who)
	if ahead > 1:
		reached = {"i": true, "y": true}
		level.move_siblings(CAMP)
	_add_people()
	_enter_screen()


## Where "Start over" begins, and which way they face.
func start_spot(from: int) -> Array:
	if from > 0 and level.links.has(str(from)):
		return level.arrival(str(from), level.links[str(from)][0 if _is_east(str(from)) else 1])
	return [level.start, Vector2.LEFT]


## Whether the first side of this way is the one on the earlier screen.
func _is_east(way: String) -> bool:
	var pair: Array = level.links[way]
	return level.screens.find(level.screen_at(pair[0])) < level.screens.find(level.screen_at(pair[1]))


## After the tile size changes.
func rebuild() -> void:
	level.load_map()
	_fit_to_level()
	reset()


func _fit_to_level() -> void:
	super._fit_to_level()
	hero_home = level.start


## The camera stays on this screen, and its crows are back on their perches.
func _enter_screen() -> void:
	var now: RefCounted = level.screen_at(lead().position)
	if now == null or now == screen:
		return
	screen = now
	level.show_screen(now)
	title_t = 2.5
	if HALLS.has(now.id):
		var way: String = HALLS[now.id]
		if not reached.has(way):
			sfx.play("solved")
		reached[way] = true
		end_words = END_WORDS[way]
		end_t = 6.0
		if reached.size() == HALLS.size() and level.siblings_at != CAMP:
			level.move_siblings(CAMP)
			_add_people()
			end_words = [END_WORDS[way][0], "That's both! Pyra and Rime went back to their camp."]
	for s in slimes:
		s.queue_free()
	slimes.clear()
	for at in level.perches:
		if level.screen_at(at) == now:
			var c: Node2D = Crow.new()
			c.arena = self
			c.home = at
			c.position = at
			world.add_child(c)
			slimes.append(c)
	var box: Rect2 = level.screen_box(now)
	# A little past the top left corner, so nothing there hides under the bars.
	cam.limit_left = int(box.position.x - CORNER.x)
	cam.limit_top = int(box.position.y - CORNER.y)
	cam.limit_right = int(box.end.x)
	cam.limit_bottom = int(box.end.y)
	_fit_camera()
	cam.position = lead().position
	cam.reset_smoothing()


## Past the lower part of Valley Fork there is only cliff, so the camera stops short of it.
func _fit_camera() -> void:
	# A scene can pull this down. It eases back, so the picture doesn't jump.
	cam.limit_bottom = maxi(int(level.screen_box(screen).end.y), cam.limit_bottom - 2)
	if screen.id == "C11":
		var low: bool = level.cell_of(lead().position).y - screen.cells.position.y >= TALL_PART
		cam.limit_right = int(level.screen_box(screen).end.x - (EXTRA_WIDTH * level.tile if low else 0.0))


func _physics_process(dt: float) -> void:
	player.volume_db = linear_to_db(maxf(0.0001, F.n("music") / 10.0 * 0.7))
	jingle.volume_db = player.volume_db + JINGLE_LEVEL
	if jingle_t > 0.0:
		jingle_t -= dt
		if jingle_t <= 0.0:
			play_song(song)
	var held: bool = paused or panel.active or dialogue.active
	if fade_t > 0.0 and not held:
		_step_fade(dt)
		hud.queue_redraw()
		return
	if glide_t > 0.0 and not held:
		_step_glide(dt)
		hud.queue_redraw()
		return
	if dialogue.active or challenges.holds():
		for n in _siblings():
			n.bob += dt
			n.queue_redraw()
	if challenges.holds():
		if not challenges.finding:
			_look_at_siblings()
		challenges.step(dt)
		hud.queue_redraw()
		return
	if paused:
		if Input.is_action_just_pressed("spell_next"):
			play_song(posmod(song + 1, SONGS.size()))
		elif Input.is_action_just_pressed("spell_prev"):
			play_song(posmod(song - 1, SONGS.size()))
	super._physics_process(dt)


func _go(way: String) -> void:
	fade_way = way
	fade_t = FADE * 2.0
	lead().cancel()


func _step_fade(dt: float) -> void:
	var before := fade_t
	fade_t -= dt
	if before > FADE and fade_t <= FADE:
		var spot: Array = level.arrival(fade_way, lead().position)
		var h := lead()
		h.clear_ground()
		h.position = spot[0]
		h.facing = spot[1]
		safe_spot = spot[0]
		_rejoin()
		partner().modulate.a = 1.0
		_enter_screen()


# --- One tick ---

func _tick_world(dt: float) -> void:
	var h := lead()
	if h.spell_buffer > 0.0 and not spell_open(h.who, h.spell_i):
		h.spell_buffer = 0.0
		sfx.play("deny")
		tool_display.report("Dani has no ability yet. Pyra teaches Inferno, at the fork.")
	super._tick_world(dt)
	_hit_barriers()
	title_t -= dt
	end_t -= dt
	h = lead()
	_stand_on_flower(h, dt)
	_blow(h)
	if h.z > 0.0 or h.fall_t > 0.0 or h.down_t > 0.0:
		return
	for b in level.bridges:
		if not b.down and b.post == Vector2.INF and _at_west_end(b, h.position):
			_drop_bridge(b)
	_fit_camera()
	_look_for_dungeon(h)
	_look_for_siblings(h)
	for at in level.crowns:
		if not level.crowns_taken.has(at) and h.position.distance_to(at) < 18.0:
			level.crowns_taken.append(at)
			win_crown()
	var way: String = level.way_out(h.position)
	if level.links.has(way):
		_go(way)
	elif way != "" and end_t <= 0.0:
		end_words = END_WORDS[way]
		end_t = 5.0


func _at_west_end(b: RefCounted, p: Vector2) -> bool:
	var first: Vector2 = level.middle(b.cells[0])
	return level.is_safe(p) and p.x < first.x and p.x > first.x - level.tile * 6.0 and absf(p.y - first.y) < level.tile * 3.0


func _stand_on_flower(h: Node2D, dt: float) -> void:
	var flower: RefCounted = level.flower_at(h.position) if h.z <= 0.0 and h.fall_t <= 0.0 else null
	if flower == null:
		flower_age = 0.0
		return
	var was: bool = flower.trembling()
	flower.land()
	if flower.trembling() and (not was or int(flower_age * 8.0) != int((flower_age + dt) * 8.0)):
		sfx.play("tick")
	flower_age += dt


## Steam throws whoever stands on the stone off its nearer side.
func _blow(h: Node2D) -> void:
	var now: Array = level.vents.map(func(v): return v.state())
	for i in level.vents.size():
		var v: RefCounted = level.vents[i]
		if v.home.distance_to(h.position) > level.tile * 8.0:
			continue
		if now[i] == "blow" and last_vents.size() > i and last_vents[i] != "blow":
			sfx.play("gust")
		if now[i] == "blow" and h.z <= 0.0 and h.fall_t <= 0.0 and level.deck_at(h.position) == v:
			bump(h, Vector2.UP if h.position.y < v.home.y else Vector2.DOWN, 1.0)
	last_vents = now


## Knocks a hero this many tiles without hurting them. True if it landed.
func bump(h: Node2D, dir: Vector2, tiles: float) -> bool:
	if h.safe_t > 0.0 or h.down_t > 0.0 or h.fall_t > 0.0:
		return false
	# hurt() lets go after 0.22 s, slowing by 500 a second all the while.
	h.hurt(0, dir.normalized() * (tiles * level.tile + 12.1) / 0.22)
	return true


func start_fall(h: Node2D) -> void:
	super.start_fall(h)
	if h == lead():
		falls[screen.title] = falls.get(screen.title, 0) + 1


## The partner jumps a step after the lead. If the flower curls in between, it goes at once.
func partner_follow(h: Node2D, dt: float) -> bool:
	while trail.size() > 1 and trail[0]["rest"] and trail[0]["deck"] is RoadsLevel.Flower and not trail[0]["deck"].is_open():
		trail.pop_front()
	return super.partner_follow(h, dt)


# --- The dungeons come into view after a walk ---

func _look_for_dungeon(h: Node2D) -> void:
	if not DUNGEONS.has(screen.id) or seen.has(screen.id):
		return
	for at in level.links[DUNGEONS[screen.id]]:
		if level.screen_at(at) == screen and at.distance_to(h.position) < SEEN_FROM * level.tile:
			seen[screen.id] = true
			var ice: bool = screen.id == "C2"
			end_words = ["The Ice Dungeon" if ice else "The Fire Dungeon", ""]
			if level.barriers.any(func(b): return not b.open and b.kind == ("I" if ice else "Z") and level.middle(b.cells[0]).distance_to(at) < level.tile * 2.0):
				end_words[1] = "Only Inferno melts this wall of ice." if ice else "Only Shatter Shot breaks this wall of flame."
			end_t = 4.0


# --- Pyra and Rime ---

func _siblings() -> Array:
	return npcs.filter(func(n): return n.sibling != "")


## Between the two of them.
func _middle() -> Vector2:
	var two := _siblings()
	return (two[0].position + two[1].position) / 2.0


## Their scene starts by itself the first time: the argument at the fork, the wager at the camp.
func _look_for_siblings(h: Node2D) -> void:
	if screen.id != level.siblings_at or met.has(screen.id):
		return
	var away: Vector2 = (h.position - _middle()).abs() / level.tile
	if away.x > NEAR.x or away.y > NEAR.y:
		return
	met[screen.id] = true
	glide_t = GLIDE
	for x in heroes:
		x.cancel()
		x.facing = Vector2(signf(_middle().x - h.position.x), 0) if away.x > 1.5 else Vector2.UP
	for n in _siblings():
		n.facing = signf(_middle().x - n.position.x)


## Low enough that everyone shows above the text box, even at the bottom of a screen.
func _look_at_siblings() -> void:
	cam.position = _middle() + Vector2(0, level.tile * 2.7)
	cam.offset = Vector2.ZERO
	cam.limit_bottom = int(level.screen_box(screen).end.y + level.tile * 4.0)


func _step_glide(dt: float) -> void:
	glide_t -= dt
	_look_at_siblings()
	if glide_t <= 0.0:
		dialogue.open("fork_scene" if screen.id == FORK else "wager_scene", lead().who)


## Puts this hero in front, up again if they had fainted.
func lead_with(who: String) -> void:
	if lead().who == who:
		return
	var h := partner()
	if h.down_t > 0.0:
		h.down_t = 0.0
		h.hp = ceili(h.max_hp / 2.0)
	swap_hero()


## The ability is theirs, chosen and ready, with full magic for both.
func learn(who: String) -> void:
	for h in heroes:
		h.mp = float(h.max_mp)
		if h.who == who:
			h.spell_i = 1


func win_crown() -> void:
	crowns += 1
	sfx.play("solved")
	end_words = ["You found a crown piece!" if screen.id != CAMP else "You won a crown piece!", "%d of %d. All of them open the secret manor." % [crowns, CROWNS]]
	end_t = 5.0


## Inferno melts ice and Shatter Shot breaks flame. The other way round does nothing.
func _hit_barriers() -> void:
	for e in effects:
		var kind: String = {"inferno": "I", "shatter": "Z"}.get(e.kind, "")
		if kind == "" or e.dead or e.delay > 0.0:
			continue
		for b in level.barriers:
			if b.open or b.kind != kind:
				continue
			for c in b.cells:
				var to: Vector2 = level.middle(c) - (e.origin if kind == "I" else e.position)
				var hit: bool = to.length() < level.tile * 0.9
				if kind == "I":
					var along := to.dot(e.dir)
					hit = e.t < 0.3 and along > -8.0 and along <= T.INFERNO_LENGTH + level.tile / 2.0 and absf(to.cross(e.dir)) < 14.0 + level.tile / 2.0
				if hit:
					level.clear_barrier(b)
					e.dead = kind == "Z"
					shake = 3.0
					sfx.play("fire" if kind == "I" else "crack")
					sfx.play("solved")
					break


# --- Music ---

func play_song(i: int) -> void:
	song = i
	play_file(SONGS[i][1])


func play_file(file: String) -> void:
	jingle_t = 0.0
	jingle.stop()
	var path := "res://music/%s-loop.ogg" % file
	# A song that Godot hasn't imported on this PC yet is read as it is.
	var s: AudioStreamOggVorbis = load(path) if ResourceLoader.exists(path) else AudioStreamOggVorbis.load_from_file(path)
	s.loop = true
	player.stream = s
	player.play()


## Holds the song until it is over, even if the picture is skipped sooner.
func play_jingle() -> void:
	player.stop()
	jingle.stream = load(JINGLE) if ResourceLoader.exists(JINGLE) else AudioStreamMP3.load_from_file(JINGLE)
	jingle.play()
	jingle_t = JINGLE_TIME


func picture_file(path: String) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else ImageTexture.create_from_image(Image.load_from_file(path))


# --- Display ---

func task_line() -> String:
	if not has_task:
		return ""
	return "Fire and Ice    Ice road: %s    Fire road: %s" % ["done" if reached.has("i") else "not yet", "done" if reached.has("y") else "not yet"]


func falls_line() -> String:
	var parts := PackedStringArray()
	for s in level.screens:
		if falls.has(s.title):
			parts.append("%s %d" % [s.title, falls[s.title]])
	return "Falls: " + (", ".join(parts) if not parts.is_empty() else "none")


func hud_extra(h: Control) -> void:
	if defeat_t <= 0.0:
		if end_t > 0.0:
			# At a dungeon's entrance the heroes stand where the words usually go.
			var y := 60.0 if HALLS.has(screen.id) or screen.id in SHOW_FALLS else 206.0
			h._label(Vector2(0, y), end_words[0], 16, HORIZONTAL_ALIGNMENT_CENTER, 480)
			h._label(Vector2(0, y + 14.0), end_words[1] + ("  " + falls_line() if screen.id in SHOW_FALLS else ""), 9, HORIZONTAL_ALIGNMENT_CENTER, 480)
		elif title_t > 0.0 and screen:
			h._label(Vector2(0, 60), screen.title, 16, HORIZONTAL_ALIGNMENT_CENTER, 480)
		if has_task:
			h._label(Vector2(150, 18), task_line(), 8, HORIZONTAL_ALIGNMENT_CENTER, 260)
	challenges.draw_question(h)
	if fade_t > 0.0:
		h.draw_rect(Rect2(Vector2.ZERO, h.size), Color(0.04, 0.05, 0.08, clampf(1.0 - absf(fade_t - FADE) / FADE, 0.0, 1.0)))
