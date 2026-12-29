extends "res://scripts/fire_checks.gd"
## Plays the Earth Dungeon through the real input actions and checks the results.
## Run with:  godot --headless --fixed-fps 60 --path . -- --earth-selftest
## Add --part=steps to run one part. With --earth-shots instead (and without --headless), it
## saves pictures to user://shots. The others keep their own: --fire-, --ice- and --roads-selftest.

const EarthLevel = preload("res://scripts/earth_level.gd")
const Beetle = preload("res://scripts/barkback_beetle.gd")
const MossSlime = preload("res://scripts/moss_slime.gd")
const Sporecap = preload("res://scripts/sporecap.gd")
const HeroSprites = preload("res://scripts/hero_sprites.gd")


func _ready() -> void:
	F.other_defaults = {"start_at": 42.0}   # as before the Bandit Hideout was here
	await frames(5)
	if shots:
		await _take_shots()
		get_tree().quit()
		return
	var parts := {"map": _earth_map, "starts": _earth_starts, "bare": _bare, "walk": _walk_in, "steps": _falling_steps, "skip": _step_skips, "leaf": _leaf, "falls": _leaf_falls,
		"thorn": _thorn, "roots": _roots, "magic": _magic_pots, "moss": _moss, "beetle": _beetle, "bark": _bark, "den": _den, "amulets": _amulets, "whole": _whole, "others": _others,
		"grove": _grove, "spore": _spore, "buds": _buds, "pot": _pot, "canopy": _canopy, "treehit": _tree_hits, "treeroots": _tree_roots, "treelose": _tree_lose, "treewin": _tree_win, "treedani": _tree_dani, "second": _second_half, "strike": _root_strikes, "heart": _heart, "art": _art}
	var wanted := parts.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			wanted = Array(a.trim_prefix("--part=").split(","))
	for key in wanted:
		await parts[key].call()
		let_go()
	print("Earth Dungeon checks: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


## At this spot of an Earth room, with nothing found yet unless `cut`.
func at_earth(id: String, x: float, y: float, cut := false) -> Node2D:
	await on(id, x, y, Vector2.DOWN)
	arena.level.thorn_taken = cut
	if cut:
		arena.level.skip_to_earth("EARTH5")
	return hero()


func lead_angela() -> Node2D:
	arena.lead_with("angela")
	hero().spell_i = 0
	return hero()


func cast_thorn() -> void:
	await tap("spell")
	await frames(45)


# --- The rooms ---

func _earth_map() -> void:
	F.reset_all()
	arena.reset()
	var l: Node2D = arena.level
	check("The rooms load with no problems", l.problems.is_empty(), l.problems)
	check("Leaves, knots, enemies, stumps", [l.leaves.size(), l.knots.size(), l.earth_foes.size()] == [7, 3, 12], [l.leaves.size(), l.knots.size(), l.earth_foes.size(), l.stumps.size()])
	l.skip_to_earth("EARTH5")
	for way in ["⑱", "⑲", "⑳", "㉑", "㉒", "㉓", "㉔", "㉕", "㉖", "㉗"]:
		check("Door %s leads somewhere" % way, l.links.has(way))
		for side in l.links.get(way, []):
			var spot: Array = l.arrival(way, side)
			check("  and arrives on solid floor", l.is_safe(spot[0]) and l.screen_at(spot[0]) != l.screen_at(side), l.at(spot[0]))
	for page in [16, 17]:
		arena.panel.page = page
		check("Tuning page %d fits" % page, arena.panel.rows().size() <= 12, arena.panel.rows().size())


func _earth_starts() -> void:
	for want in [[33, "EARTH"], [34, "EARTH2"], [35, "EARTH3"], [36, "EARTH4"], [37, "EARTH5"], [38, "EARTH9"], [39, "EARTH6"], [40, "EARTH7"], [41, "EARTH8"], [42, "EARTH0"]]:
		F.reset_all()
		F.put("start_at", want[0])
		arena.reset()
		await frames(3)
		check("Start over at %d is %s" % want, arena.screen.id == want[1] and arena.level.is_safe(hero().position), arena.screen.id)
		check("  with Rose's Thorn only beyond the shrine", arena.level.thorn_taken == (want[0] >= 37 and want[0] < 42))
		check("  and the Earth song", arena.song == 8)
	for want in [[15, "C4"], [16, "FIRE"], [5, "C2"], [12, "ICE7"]]:
		F.put("start_at", want[0])
		arena.reset()
		await frames(3)
		check("Start over at %d is still %s" % want, arena.screen.id == want[1] and arena.song != 8, arena.song)
		check("  with the Thorn as before", arena.spell_open("angela", 0))
	F.reset_all()


## Nothing but sword and hammer at the start.
func _bare() -> void:
	F.reset_all()
	arena.reset()
	await frames(3)
	check("The build starts in the grove", arena.screen.id == "EARTH0")
	for who in ["dani", "angela"]:
		arena.lead_with(who)
		await tap("spell")
		await frames(20)
		check("%s has no ability yet" % who.capitalize(), arena.effects.is_empty() and hero().mp == hero().max_mp and say().contains("no ability"), say())
	check("  and no bombs", not arena.tool_display.has_bombs())


func _go_door(x: float, y: float, id: String) -> bool:
	await walk(here(x, y))
	await until(func(): return arena.screen.id == id and arena.fade_t <= 0.0, 3.0)
	await frames(5)
	return arena.screen.id == id


func _walk_in() -> void:
	F.reset_all()
	F.put("start_at", 33)
	arena.reset()
	await frames(3)
	calm_crows()
	check("South is the grove", await _go_door(10.5, 7.6, "EARTH0") and arena.level.is_safe(hero().position))
	calm_crows()
	check("  and back", await _go_door(5.5, 3.4, "EARTH"))
	calm_crows()
	await walk(here(10.5, 1.5))
	check("North is the Hollow Hall", await _go_door(10.5, 0.4, "EARTH2"))
	calm_crows()
	await walk(here(10.5, 5.5))
	hero().hp = 2
	await walk(here(10.5, 5.2))
	check("Its fountain heals", hero().hp == hero().max_hp)
	await walk(here(2.5, 5.0))
	await walk(here(2.5, 4.5))
	check("West are the Falling Steps", await _go_door(0.4, 4.5, "EARTH3"))


# --- Falling Steps ---

const STEPS := [["walk", 29.6, 10.0], ["run", 26.4, 10.0], ["run", 19.2, 10.0], ["run", 13.0, 10.0], ["run", 10.0, 10.0], ["run", 6.4, 10.0], ["walk", 3.6, 9.6], ["run", 3.0, 6.0], ["run", 5.8, 3.4], ["walk", 7.5, 2.5]]
const SIDE := [["walk", 9.4, 2.5], ["run", 13.0, 3.0], ["run", 17.0, 3.0], ["run", 20.6, 2.6], ["walk", 21.5, 2.5]]


## Each jump with this reaction time and this many pixels before the edge.
func play_steps(route: Array, react: float, early: float) -> String:
	for step in route:
		if step[0] == "run":
			await frames(int(react * 60.0))
			var under: RefCounted = arena.level.deck_at(hero().position)
			var ok: bool = await leap(func(): return here(step[1], step[2])) if under else await run_jump(here(step[1], step[2]), early)
			if not ok:
				return "%s at %s" % [step, hero().position / 24.0 - Vector2(arena.screen.cells.position)]
		elif not await do_step(step, 0.0):
			return "%s at %s" % [step, hero().position / 24.0 - Vector2(arena.screen.cells.position)]
	return ""


func _falling_steps() -> void:
	for try in [[0.0, 6.0], [0.0, 2.0], [0.0, 10.0], [0.1, 6.0], [0.25, 6.0]]:
		await at_earth("EARTH3", 30.0, 10.0)
		var wrong := await play_steps(STEPS, try[0], try[1])
		check("The Falling Steps can be crossed, waiting %.2f s, jumping %d px early" % try, wrong == "" and hero().hp == hero().max_hp, wrong)
		wrong = await play_steps(SIDE, try[0], try[1])
		check("  and the amulet reached", arena.gift == "magic", wrong)
		arena.gift = ""
	await at_earth("EARTH3", 21.0, 2.0)
	arena.level.amulets_taken["EARTH3"] = true
	arena.gift = ""
	var back := await play_steps([["walk", 20.6, 2.6], ["run", 17.0, 3.0], ["run", 13.0, 3.0], ["run", 9.0, 2.6]], 0.1, 6.0)
	check("The way back from the amulet works", back == "", back)
	await at_earth("EARTH3", 7.5, 2.0)
	back = await play_steps([["walk", 5.6, 3.4], ["run", 3.0, 6.0], ["run", 4.2, 9.8], ["walk", 6.2, 10.0], ["run", 10.0, 10.0], ["run", 13.0, 10.0], ["run", 16.6, 10.0], ["run", 23.8, 10.0], ["walk", 26.2, 10.0], ["run", 29.8, 10.0]], 0.1, 6.0)
	check("The way back to the hall works", back == "", back)


## The longest jumps must not leave anything out.
func _step_skips() -> void:
	for s in [[23.6, 10.0, 13.9, 10.0], [16.4, 10.0, 10.9, 10.0], [29.4, 10.0, 19.2, 10.0], [4.0, 9.4, 6.0, 3.8], [16.2, 9.4, 13.0, 3.9], [9.4, 3.0, 16.1, 3.0], [6.8, 9.4, 7.0, 3.8]]:
		var made := 0
		for late in range(0, 14, 2):
			var h := await at_earth("EARTH3", s[0], s[1])
			var to := here(s[2], s[3])
			h.run_t = 2.0
			h.vel = h.position.direction_to(to) * 138.0
			for i in 80:
				if i == late:
					Input.action_press("jump")
				if i > late + 4 and h.z <= 0.0 or h.fall_t > 0.0:
					break
				steer_to(to, 2.0)
				await frames(1)
			let_go()
			await frames(8)
			made += int(h.fall_t <= 0.0 and h.position.distance_to(to) < 22.0)
		check("No single jump from %s to %s" % [Vector2(s[0], s[1]), Vector2(s[2], s[3])], made == 0, made)


func _leaf() -> void:
	var h := await at_earth("EARTH3", 13.0, 10.0)
	var f: RefCounted = arena.level.deck_at(h.position)
	check("A leaf holds someone", f is EarthLevel.Leaf and h.fall_t <= 0.0)
	check("  and shakes at once", f.trembling())
	await frames(48)
	check("  still there after 0.8 s", h.fall_t <= 0.0 and f.is_open())
	var hp: int = h.hp
	arena.safe_spot = here(17.5, 10.0)
	await until(func(): return h.fall_t > 0.0, 1.0)
	check("  then drops them", h.fall_t > 0.0 and not f.is_open())
	await until(func(): return h.fall_t <= 0.0, 2.0)
	await frames(3)
	check("  which costs one slot, back on firm ground", h.hp == hp - 1 and h.position.distance_to(here(17.5, 10.0)) < 3.0)
	await until(func(): return f.is_open(), 3.0)
	check("It grows back", f.is_open() and not f.trembling())


## Missing the last leaf of a row puts them on the last ledge, not on a leaf.
func _leaf_falls() -> void:
	var h := await at_earth("EARTH3", 17.5, 10.0)
	await run_jump(here(13.0, 10.0))
	await until(func(): return h.fall_t > 0.0, 3.0)
	await until(func(): return h.fall_t <= 0.0, 2.0)
	await frames(3)
	check("Back on the last solid ledge", arena.level.is_safe(h.position) and h.position.x > here(16, 0).x and h.position.x < here(19, 0).x, h.position / 24.0)


# --- Rose's Thorn ---

func _thorn() -> void:
	var h := await at_earth("EARTH4", 8.5, 6.5)
	arena.lead_with("dani")
	h = hero()
	check("The shrine's other half is shut by roots", arena.level.solid(here(15.5, 3.5)))
	await walk(here(8.5, 4.6))
	await frames(3)
	check("Taking it puts Angela in front", arena.level.thorn_taken and hero().who == "angela" and arena.challenges.holds())
	await until(func(): return arena.dialogue.active, 6.0)
	check("  and shows what it does", arena.dialogue.active)
	for i in 600:
		if not arena.challenges.holds():
			break
		await tap("advance")
		await frames(4)
	check("  then the game goes on", not arena.challenges.holds())
	check("It is ready to cast", arena.spell_open("angela", 0) and hero().spell_i == 0)
	await walk(here(13.8, 3.5))
	await cast_thorn()
	check("One cast cuts the roots", not arena.level.solid(here(15.5, 3.5)) and hero().mp == hero().max_mp - 1, hero().mp)
	await walk(here(17.5, 3.5))
	check("The way east leads to the Hollow Hall", await _go_door(19.4, 3.5, "EARTH2"))
	check("  by its northwest door", hero().position.distance_to(here(4.5, 1.6)) < 30.0, hero().position / 24.0)
	calm_crows()
	check("  and back", await _go_door(4.5, 0.4, "EARTH4"))


func _roots() -> void:
	var l: Node2D = arena.level
	var h := await at_earth("EARTH2", 14.5, 4.5)
	calm_crows()
	for who in ["dani", "angela"]:
		arena.lead_with(who)
		hero().facing = Vector2.RIGHT
		await tap("attack")
		await frames(50)
		check("%s's weapon doesn't cut roots" % who.capitalize(), l.solid(here(15.5, 4.5)) and say().contains("roots"), say())
	arena.challenges.learned["pyra"] = true
	arena.lead_with("dani")
	hero().spell_i = 1
	hero().facing = Vector2.RIGHT
	await tap("spell")
	await frames(40)
	check("Neither does Inferno", l.solid(here(15.5, 4.5)) and say().contains("burn"), say())
	l.thorn_taken = true
	h = lead_angela()
	await walk(here(11.6, 5.4))
	h.facing = Vector2.RIGHT
	await cast_thorn()
	check("Rose's Thorn doesn't reach from far away", l.solid(here(15.5, 4.5)), h.position / 24.0)
	h.mp = 6.0
	await walk(here(14.2, 4.5))
	await cast_thorn()
	check("Beside them it cuts the whole tangle", not l.solid(here(15.5, 4.5)), h.position / 24.0)
	await walk(here(17.0, 4.5))
	check("  and the den is open", await _go_door(19.4, 4.5, "EARTH5"))
	calm_crows()
	check("It stays cut", await _go_door(0.4, 4.5, "EARTH2") and not l.solid(here(15.5, 4.5)))


func _magic_pots() -> void:
	await at_earth("EARTH4", 3.5, 3.5, true)
	var h := lead_angela()
	h.mp = 0.0
	check("Two pots in the shrine", arena.pots.size() == 2)
	await walk(here(2.4, 4.5))
	h.facing = Vector2.LEFT
	await tap("attack")
	await frames(60)
	check("A pot breaks and holds magic", arena.pots.any(func(p): return p.broken) and (h.mp > 0.0 or arena._magic_about()), h.mp)
	await walk(here(1.5, 4.5))
	await frames(30)
	check("  which Angela can take", h.mp >= 2.0, h.mp)
	h.mp = 0.0
	await walk(here(6.5, 5.0))
	await until(func(): return arena.pots.all(func(p): return not p.broken), 4.0)
	check("With no magic left the pot comes back", arena.pots.all(func(p): return not p.broken))
	arena.lead_with("dani")
	h.mp = 6.0
	arena.pots[0].smash()
	await frames(200)
	check("With magic it doesn't", arena.pots[0].broken)


# --- Enemies ---

func _moss() -> void:
	var h := await at_earth("EARTH", 10.5, 5.5)
	var m: Node2D = arena.slimes[0]
	check("Two Moss Slimes with 3 HP", arena.slimes.size() == 2 and m is MossSlime and m.hp == 3)
	arena.slimes[1].ai_off = true
	m.position = here(8.0, 5.5)
	var hp: int = h.hp
	await until(func(): return h.hp < hp, 6.0)
	check("Its hop costs one slot", h.hp == hp - 1, h.hp)
	var far := 0.0
	for i in 600:
		h.hp = 6
		await frames(1)
		far = maxf(far, 0.0 if arena.level.is_safe(m.position) else 1.0)
	check("It never hops into a pit", far == 0.0)
	await at_earth("EARTH", 10.5, 5.5)
	arena.lead_with("dani")
	m = arena.slimes[0]
	calm_crows()
	m.position = hero().position + Vector2(20, 0)
	hero().facing = Vector2.RIGHT
	for i in 3:
		check("  alive before strike %d" % (i + 1), arena.slimes.has(m))
		m.position = hero().position + Vector2(20, 0)
		await tap("attack")
		await frames(25)
	check("Three sword strikes beat it", not arena.slimes.has(m))


## A beetle on its own, looking at a hero to its east.
func one_beetle(x: float, y: float, bx: float, by: float) -> Node2D:
	await at_earth("EARTH5", x, y, true)
	arena.slimes[1].queue_free()
	arena.slimes.remove_at(1)
	var b: Node2D = arena.slimes[0]
	b.position = here(bx, by)
	b.dir = b.position.direction_to(hero().position)
	return b


func _beetle() -> void:
	var b := await one_beetle(12.0, 4.5, 7.0, 4.5)
	var h := hero()
	check("A Barkback Beetle with 8 HP", b is Beetle and b.hp == 8)
	await until(func(): return b.state == "tell", 4.0)
	check("It warns first", b.state == "tell")
	var hp: int = h.hp
	await until(func(): return b.state == "charge", 2.0)
	await until(func(): return h.hp < hp, 3.0)
	check("Its charge costs two slots", h.hp == hp - 2, h.hp)
	b = await one_beetle(17.0, 2.5, 8.5, 2.5)
	await until(func(): return b.state in ["stun", "daze"], 6.0)
	check("A stump in the way stuns it", b.state == "stun" and b.state_t > 2.5, [b.state, b.position / 24.0])
	b = await one_beetle(11.0, 4.5, 7.0, 4.5)
	await until(func(): return b.state == "charge", 4.0)
	hero().position = here(11.0, 1.6)
	await until(func(): return b.state in ["stun", "daze"], 6.0)
	check("The outer wall only stops it for a moment", b.state == "daze" and b.state_t < 1.0, b.state)
	var out := 0
	b = await one_beetle(12.0, 4.5, 7.0, 4.5)
	for i in 1200:
		hero().hp = 6
		await frames(1)
		out += int(arena.level.solid(b.position) or arena.level.screen_at(b.position) != arena.screen)
	check("It stays in its den", out == 0, out)


func _bark() -> void:
	for who in ["dani", "angela"]:
		for side in [["front", 1.0, false], ["back", -1.0, true]]:
			var b := await one_beetle(10.0, 4.5, 9.0, 4.5)
			arena.lead_with(who)
			b.ai_off = true
			b.position = hero().position + Vector2(-22, 0) * side[1]
			b.dir = Vector2.RIGHT
			hero().facing = Vector2.LEFT * side[1]
			await tap("attack")
			await frames(40)
			check("%s's strike from the %s %s" % [who.capitalize(), side[0], "hurts" if side[2] else "bounces"], (b.hp < 8) == side[2], b.hp)
	var b := await one_beetle(10.0, 4.5, 9.0, 4.5)
	b.ai_off = true
	b._enter("stun", 3.0)
	b.position = hero().position + Vector2(-22, 0)
	b.dir = Vector2.RIGHT
	hero().facing = Vector2.LEFT
	await tap("attack")
	await frames(30)
	check("Stunned, its front is soft too", b.hp < 8, b.hp)
	b = await one_beetle(10.0, 4.5, 9.0, 4.5)
	b.ai_off = true
	lead_angela()
	b.position = hero().position + Vector2(-30, 0)
	b.dir = Vector2.RIGHT
	await cast_thorn()
	check("Rose's Thorn gets under the bark", b.hp == 6, b.hp)


func _den() -> void:
	F.reset_all()
	F.put("start_at", 37)
	arena.reset()
	await frames(3)
	var l: Node2D = arena.level
	check("Two beetles, and the north door is shut", arena.slimes.size() == 2 and l.solid(here(10.5, 0.5)))
	arena.slime_beaten(arena.slimes[0])
	await frames(5)
	check("One is not enough", l.solid(here(10.5, 0.5)))
	arena.slime_beaten(arena.slimes[0])
	await frames(5)
	check("Beating both opens it", l.den_done and not l.solid(here(10.5, 0.5)))
	await walk(here(10.5, 4.5))
	await walk(here(10.5, 1.5))
	check("  and the Stones lie beyond", await _go_door(10.5, 0.4, "EARTH6"))
	calm_crows()
	check("  from where it stays open", await _go_door(10.5, 11.6, "EARTH5"))
	await walk(here(10.5, 4.5))
	check("The way back is free", await _go_door(0.4, 4.5, "EARTH2"))
	calm_crows()
	await walk(here(17.0, 4.5))
	check("They stay beaten", await _go_door(19.4, 4.5, "EARTH5") and arena.slimes.is_empty() and l.den_done)


## Dani against the beetle on watch. Only then the amulet shows.
func _heart() -> void:
	var h := await at_earth("EARTH9", 9.5, 5.6, true)
	arena.lead_with("dani")
	h = hero()
	var b: Node2D = arena.slimes[0]
	check("A Barkback Beetle keeps watch in the Heartwood", arena.slimes.size() == 1 and b is Beetle)
	b.ai_off = true
	h.position = arena.level.earth_amulets["EARTH9"]
	await frames(5)
	check("  and there is no amulet yet", arena.gift == "")
	b.ai_off = false
	h.position = here(3.7, 3.5)
	var stunned := false
	for i in 1800:
		h.hp = 6
		stunned = stunned or b.state == "stun"
		await frames(1)
	check("Its stumps can stun it here too", stunned)
	check("  and it stays in the room", arena.level.is_safe(b.position) and arena.level.screen_at(b.position) == arena.screen)
	h.position = here(9.5, 5.6)
	arena.slime_beaten(b)
	await frames(5)
	check("Beating it brings out the amulet", arena.level.heart_out)
	await _go_door(9.5, 7.6, "EARTH7")
	calm_crows()
	check("It waits there, and the beetle is gone for good", await _go_door(5.5, 0.4, "EARTH9") and arena.slimes.is_empty() and arena.level.heart_out)
	await walk(here(9.5, 3.9))
	check("  ready to be taken", arena.gift == "heart")


func _amulets() -> void:
	for info in [["EARTH3", 21.5, 2.5, "magic", "max_mp"], ["EARTH9", 9.5, 3.5, "heart", "max_hp"]]:
		for who in ["dani", "angela"]:
			await at_earth(info[0], info[1], info[2], true)
			arena.level.heart_out = true
			await frames(5)
			check("The %s Amulet asks who takes it" % info[3], arena.gift == info[3], arena.gift)
			await frames(30)
			await tap("jump" if who == "dani" else "spell")
			await frames(70)
			var h: Node2D = arena.heroes.filter(func(x): return x.who == who)[0]
			check("  %s gets one more slot" % who.capitalize(), h.get(info[4]) == 7 and arena.level.amulets_taken.has(info[0]) and arena.gift == "", h.get(info[4]))


## Every door in turn, with the enemies asleep, from the first step to the last.
func _whole() -> void:
	F.reset_all()
	arena.reset()
	await frames(3)
	calm_crows()
	await walk(here(10.5, 8.0))
	await walk(here(6.0, 6.5))
	check("From the grove to the gate", await _go_door(5.5, 3.4, "EARTH"))
	calm_crows()
	await walk(here(10.5, 1.5))
	var ok := await _go_door(10.5, 0.4, "EARTH2")
	calm_crows()
	await walk(here(5.5, 5.0))
	await walk(here(2.5, 4.5))
	ok = ok and await _go_door(0.4, 4.5, "EARTH3")
	check("Gate, hall, steps", ok, arena.screen.id)
	var wrong := await play_steps(STEPS, 0.1, 6.0)
	ok = wrong == "" and await _go_door(7.5, 0.4, "EARTH4")
	check("Over the steps to the shrine", ok, wrong)
	await walk(here(10.5, 6.0))
	await walk(here(8.5, 5.5))
	await walk(here(8.5, 4.4))
	await until(func(): return arena.dialogue.active, 6.0)
	for i in 600:
		if not arena.challenges.holds():
			break
		await tap("advance")
		await frames(4)
	await walk(here(13.8, 3.5))
	await cast_thorn()
	await walk(here(17.5, 3.5))
	ok = await _go_door(19.4, 3.5, "EARTH2")
	calm_crows()
	await walk(here(5.5, 5.0))
	await walk(here(9.5, 5.6))
	await walk(here(13.6, 5.6))
	await walk(here(13.6, 5.0))
	await cast_thorn()
	await walk(here(14.4, 4.5))
	ok = ok and await _go_door(19.4, 4.5, "EARTH5")
	check("And to the Beetle Den, with magic to spare", ok and hero().mp >= 3.0, [arena.screen.id, hero().mp, hero().position / 24.0 - Vector2(arena.screen.cells.position), say(), arena.gift])
	while not arena.slimes.is_empty():
		arena.slime_beaten(arena.slimes[0])
	await frames(5)
	await walk(here(10.5, 4.5))
	ok = await _go_door(10.5, 0.4, "EARTH6")
	calm_crows()
	wrong = await solve_buds()
	check("Den and Stones", ok and wrong == "", wrong)
	ok = await _go_door(10.5, 0.4, "EARTH7")
	calm_crows()
	wrong = await canopy_route(0.1, 6.0, true)
	ok = ok and wrong == "" and await _go_door(0.4, 12.5, "EARTH8")
	check("Over the Canopy to the Giant Tree", ok, [wrong, arena.screen.id])
	var end := await fight_tree("angela", 360.0)
	check("The Giant Tree falls", end[0], end)
	await read_all()
	await walk(here(14.5, 9.0))
	await walk(arena.level.crystal)
	await frames(5)
	check("The Earth crystal is taken", arena.level.earth_crystal_taken and arena.end_words[0].contains("Earth crystal"))
	await read_all()
	check("And the way back is open", await _go_door(27.6, 8.5, "EARTH7"))


func read_all() -> void:
	for i in 100:
		if not arena.dialogue.active:
			break
		await tap("advance")
		await frames(6)


# --- The grove ---

func _grove() -> void:
	F.reset_all()
	arena.reset()
	await frames(3)
	calm_crows()
	var l: Node2D = arena.level
	check("Outside, by day, with the Earth song", arena.screen.id == "EARTH0" and arena.song == 8)
	check("The valley's green far away, the grove's by the door", l.dungeon_tint(l.cell_of(here(27.5, 5.5))) < 0.2 and l.dungeon_tint(l.cell_of(here(6.5, 5.5))) > 0.9)
	await walk(here(10.5, 11.5))
	check("The road to Picea is shut by roots", l.solid(here(1.5, 10.5)))
	await walk(here(10.5, 5.6))
	hero().hp = 1
	await walk(here(10.5, 4.7))
	check("The fountain heals", hero().hp == hero().max_hp, hero().position / 24.0)
	await walk(here(10.5, 9.5))
	check("South leads out of the test", await walk(here(10.5, 14.5)) and arena.end_t > 0.0 and arena.screen.id == "EARTH0", arena.end_words)
	await at_earth("EARTH0", 3.6, 10.8)
	l.thorn_taken = true
	calm_crows()
	lead_angela()
	await cast_thorn()
	check("Rose's Thorn opens the road west", not l.solid(here(1.5, 10.5)))
	await walk(here(0.5, 10.8))
	check("  which ends the test there", arena.end_t > 0.0 and arena.end_words[0].contains("Picea"), arena.end_words)


# --- The Stones ---

func _spore() -> void:
	var h := await at_earth("EARTH6", 8.0, 6.5, true)
	arena.lead_with("dani")
	h = hero()
	check("Two Sporecaps with 5 HP", arena.slimes.size() == 2 and arena.slimes.all(func(s): return s is Sporecap and s.hp == 5))
	var out := 0
	for i in 900:
		await frames(1)
		out += arena.slimes.filter(func(s): return not arena.level.is_safe(s.position)).size()
	check("Left alone they do nothing and stay on the grass", h.hp == h.max_hp and out == 0, [h.hp, out])
	var s: Node2D = arena.slimes[0]
	for stay in [true, false]:
		h.hp = 6
		h.safe_t = 0.0
		s.hp = 5
		s._enter("rest", 9.0)
		h.position = here(9.0, 7.0)
		s.position = h.position + Vector2(20, 0)
		h.facing = Vector2.RIGHT
		await tap("attack")
		await until(func(): return s.state == "swell", 1.0)
		check("Struck, it swells", s.state == "swell" and s.hp == 4, s.hp)
		if not stay:
			await walk(here(6.0, 7.0))
		await until(func(): return s.state == "rest", 3.0)
		check("  staying costs one slot" if stay else "  stepping back costs nothing", h.hp == (5 if stay else 6), h.hp)


## Lifts the pot from the ledge in the east and throws it over the gap, then casts.
func solve_buds() -> String:
	await walk(here(14.4, 7.2))
	if not await run_jump(here(19.6, 6.6)):
		return "no jump over"
	await walk(here(22.7, 5.5))
	hero().facing = Vector2.RIGHT
	await tap("attack")
	await frames(40)
	if not arena.carried:
		return "no pot in hand %s" % (hero().position / 24.0 - Vector2(arena.screen.cells.position))
	Input.action_press("move_left")
	await until(func(): return hero().position.x < here(19.5, 0).x, 2.0)
	await tap("attack")
	let_go()
	await frames(50)
	var pot: Node2D = arena.stones[0]
	if not arena.level.is_safe(pot.position) or pot.position.x > here(16, 0).x:
		return "the pot lies at %s" % (pot.position / 24.0 - Vector2(arena.screen.cells.position))
	await walk(here(21.6, 6.6))
	if not await run_jump(here(14.6, 6.6)):
		return "no jump back"
	# From its east, so it is set down further west.
	for i in 3:
		await walk(pot.position + Vector2(20, 0))
		if pot.position.distance_to(here(11.0, 5.2)) < 26.0:
			break
		hero().facing = Vector2.LEFT
		await tap("attack")
		await frames(40)
		if not arena.carried:
			return "not lifted again"
		await walk(here(11.9, 5.7))
		hero().facing = Vector2.LEFT
		await tap("attack")
		await frames(50)
	lead_angela()
	await walk(here(11.0, 4.0))
	await cast_thorn()
	await frames(10)
	return "" if arena.level.buds_done else "still shut, pot %s, hero %s, %s" % [pot.position / 24.0 - Vector2(arena.screen.cells.position), hero().position / 24.0 - Vector2(arena.screen.cells.position), say()]


func _buds() -> void:
	var l: Node2D = arena.level
	var h := await at_earth("EARTH6", 11.0, 4.5, true)
	calm_crows()
	h = lead_angela()
	check("The north door is shut", l.solid(here(10.5, 0.5)))
	await cast_thorn()
	check("Two buds are not enough", not l.buds_done and say().contains("third"), say())
	await frames(60)
	check("  and they close again", arena.earth_things.filter(func(n): return n.kind == "bud").all(func(n): return n.open == 0.0))
	arena.stones[0].position = here(11.0, 8.0)
	h.mp = 6.0
	await cast_thorn()
	check("A pot too far away doesn't count", not l.buds_done)
	var wrong := ""
	await at_earth("EARTH6", 10.5, 9.0, true)
	calm_crows()
	wrong = await solve_buds()
	check("Carried over and set between them, all three open", wrong == "", wrong)
	check("  with the door", not l.solid(here(10.5, 0.5)))
	check("It leads to the Canopy", await _go_door(10.5, 0.4, "EARTH7"))
	check("  and back, with the pot where it was", await _go_door(27.5, 14.6, "EARTH6") and arena.stones[0].position.distance_to(l.pot_rest) < 8.0 and not l.solid(here(10.5, 0.5)))


func _pot() -> void:
	await at_earth("EARTH6", 19.6, 5.5, true)
	var h := lead_angela()
	calm_crows()
	var pot: Node2D = arena.stones[0]
	await walk(here(22.7, 5.5))
	h.facing = Vector2.RIGHT
	await tap("attack")
	await frames(40)
	check("The pot can be lifted", arena.carried == pot)
	await tap("spell")
	check("  but no casting with full hands", arena.effects.is_empty() and say().contains("full"))
	await walk(here(19.4, 5.5))
	h.facing = Vector2.LEFT
	await frames(10)
	await tap("attack")
	await frames(30)
	check("It is never set down into the pit", pot.state in ["rest", "held"], pot.state)
	if arena.carried:
		h.position = here(23.6, 5.5)
		Input.action_press("move_left")
		await frames(4)
		await tap("attack")
		let_go()
	else:
		pot.state = "air"
		pot.to = here(17.5, 5.5)
		pot.air_t = 9.0
	await until(func(): return pot.state != "air", 2.0)
	if pot.state != "gone":
		pot.position = here(17.5, 5.5)
		pot._land()
	await frames(5)
	check("Thrown into the pit it is gone", pot.state == "gone")
	await frames(80)
	check("  and comes back where it stood", pot.state == "rest" and pot.position.distance_to(arena.level.potted) < 14.0)
	await walk(here(22.7, 5.5))
	h.facing = Vector2.RIGHT
	await tap("attack")
	await frames(40)
	h.hurt(1, Vector2.ZERO)
	await frames(30)
	check("A hit knocks it out of the hands", arena.carried == null and pot.state == "rest")


# --- The Canopy ---

## From the ledge above the boss door into the Heartwood and back, with its amulet.
func heart_room() -> String:
	await walk(here(6.0, 4.6))
	await walk(here(5.8, 1.6))
	if not await _go_door(5.5, 0.4, "EARTH9"):
		return "no way into the Heartwood"
	calm_crows()
	await walk(here(9.8, 5.0))
	if arena.gift != "" or arena.slimes.size() != 1:
		return "no beetle on watch"
	arena.slime_beaten(arena.slimes[0])
	await frames(5)
	await walk(here(9.5, 3.9))
	if arena.gift != "heart":
		return "no amulet"
	await frames(30)
	await tap("jump")
	await frames(70)
	await walk(here(9.5, 5.5))
	if not await _go_door(9.5, 7.6, "EARTH7"):
		return "no way back"
	calm_crows()
	await walk(here(5.8, 4.6))
	return ""


func canopy_route(react: float, early := 6.0, heart := false) -> String:
	var wrong := await play_steps([["walk", 28.8, 12.8], ["run", 29.0, 9.0], ["run", 28.6, 5.2], ["walk", 23.8, 5.0]], react, early)
	if wrong != "":
		return wrong
	var raft: RefCounted = route_raft()
	await until(func(): return raft.at.x > here(21.9, 0).x, 8.0)
	await frames(int(react * 60.0))
	await walk(raft.at)
	await until(func(): return raft.at.x < here(18.1, 0).x, 6.0)
	wrong = await play_steps([["walk", 15.0, 5.0], ["run", 6.4, 5.0]], react, early)
	if wrong == "" and heart:
		wrong = await heart_room()
	return wrong if wrong != "" else await play_steps([["walk", 5.0, 5.0], ["run", 5.0, 9.0], ["run", 3.6, 12.6]], react, early)


func route_raft() -> RefCounted:
	return arena.level.movers.filter(func(m): return arena.level.screen_at(m.home) == arena.screen)[0]


func _canopy() -> void:
	for try in [[0.0, 6.0], [0.1, 2.0], [0.2, 8.0]]:
		await at_earth("EARTH7", 27.5, 12.6, true)
		calm_crows()
		var wrong := await canopy_route(try[0], try[1])
		check("The Canopy can be crossed, waiting %.2f s, jumping %d px early" % try, wrong == "" and hero().hp >= 6, [wrong, hero().hp])
	await frames(180)
	var back := await play_steps([["walk", 4.6, 12.8], ["run", 5.0, 9.0], ["run", 5.6, 5.2], ["run", 13.0, 5.0], ["walk", 15.8, 5.0]], 0.1, 6.0)
	var raft: RefCounted = route_raft()
	if back == "":
		await until(func(): return raft.at.x < here(18.1, 0).x, 8.0)
		await walk(raft.at)
		await until(func(): return raft.at.x > here(21.9, 0).x, 6.0)
		back = await play_steps([["walk", 26.0, 5.0], ["walk", 28.8, 4.8], ["run", 29.0, 9.0], ["run", 28.4, 12.8]], 0.1, 6.0)
	check("  and so can the way back", back == "", back)
	check("Two pots with magic halfway", arena.pots.size() == 2)
	check("Two Moss Slimes on the way", arena.slimes.size() == 2 and arena.slimes.all(func(s): return s is MossSlime))
	# Awake, they keep to their ledges and don't wait where the jumps land.
	var out := 0
	await at_earth("EARTH7", 29.5, 5.4, true)
	for i in 900:
		hero().hp = 6
		hero().safe_t = 1.0
		await frames(1)
		out += arena.slimes.filter(func(s): return not arena.level.is_safe(s.position)).size()
	check("  who never hop off", out == 0, out)
	var hits := 0
	var fell := 0
	for i in 6:
		await at_earth("EARTH7", 28.8, 12.6, true)
		await frames(i * 20)
		var wrong := await play_steps([["run", 29.0, 9.0], ["run", 28.6, 5.2]], 0.1, 6.0)
		fell += int(wrong != "")
		hits += hero().max_hp - hero().hp
	check("The jump up to the first one is fair", hits == 0 and fell == 0, [hits, fell])
	await at_earth("EARTH7", 27.5, 5.0, true)
	arena.lead_with("dani")
	var m: Node2D = arena.slimes.filter(func(s): return s.position.x > here(20, 0).x)[0]
	for i in 900:
		if not arena.slimes.has(m) or hero().fall_t > 0.0:
			break
		var to: Vector2 = m.position - hero().position
		if to.length() < 30.0:
			hero().facing = Vector2.from_angle(snappedf(to.angle(), PI / 4.0))
			await tap("attack")
			await frames(14)
		else:
			await frames(1)
	check("  and Dani can beat it there", not arena.slimes.has(m) and hero().fall_t <= 0.0, hero().hp)


# --- The Giant Tree ---

func at_tree(x: float, y: float) -> Node2D:
	await at_earth("EARTH8", x, y, true)
	arena.level.skip_to_earth("EARTH8")
	hero().hp = hero().max_hp
	hero().safe_t = 0.0
	return arena.tree


func _tree_hits() -> void:
	var t := await at_tree(14.0, 9.0)
	check("The Giant Tree with 40 HP, and the way out shut", t != null and t.hp == 40 and arena.level.solid(here(27.5, 8.5)))
	await until(func(): return t.state == "warn", 4.0)
	check("It warns first", t.state == "warn" and t.state_t > 1.0)
	await until(func(): return t.state == "rise", 5.0)
	check("Standing still, one sweep costs two slots", hero().hp == hero().max_hp - 2, hero().hp)
	for spot in [[14.0, 5.0], [14.0, 7.0], [9.0, 7.0], [14.0, 12.0], [20.0, 11.0], [6.5, 4.6]]:
		for side in [1.0, -1.0]:
			t = await at_tree(spot[0], spot[1])
			t.side = side
			await until(func(): return t.state == "warn" and t.state_t < 0.3, 5.0)
			await jump_sweep(t, 0.12)
			await until(func(): return t.state == "rise", 3.0)
			check("Jumped at %s, side %d, it costs nothing" % [Vector2(spot[0], spot[1]), side], hero().hp == hero().max_hp, hero().hp)
	t = await at_tree(2.0, 13.0)
	await until(func(): return t.state == "rise", 6.0)
	check("The far corner is out of reach", hero().hp == hero().max_hp)


## Jumps this long before the root arrives.
func jump_sweep(t: Node2D, before: float) -> void:
	var speed: float = PI / F.n("tree_sweep")
	for i in 150:
		if not t.state in ["warn", "sweep"]:
			return
		var to: Vector2 = hero().position - t.position - t.BASE
		var a := wrapf(to.angle(), -PI / 2.0, PI * 1.5)
		var lead_in: float = asin(clampf(t.THICK / to.length(), 0.0, 1.0))
		if ((a - t.angle) * t.side - lead_in) / speed + (t.state_t if t.state == "warn" else 0.0) <= before:
			await tap("jump")
			await until(func(): return hero().z <= 0.0, 1.0)
			return
		await frames(1)


func _tree_roots() -> void:
	for who in ["dani", "angela"]:
		var t := await at_tree(14.0, 9.0)
		arena.lead_with(who)
		t._raise()
		await until(func(): return t.state == "roots", 4.0)
		check("Four roots, one of them red", t.roots.size() == 4 and t.roots.filter(func(r): return r.red).size() == 1)
		for red in [false, true]:
			var r: Node2D = t.roots.filter(func(x): return x.red == red)[0]
			hero().position = r.position + Vector2(0, 22)
			hero().facing = Vector2.UP
			var hp: int = t.hp
			await tap("attack")
			await frames(40)
			check("%s strikes %s root" % [who.capitalize(), "the red" if red else "a brown"], (t.hp < hp) == red, [hp, t.hp, say()])
		var gone: Array = t.roots.duplicate()
		await until(func(): return t.state in ["dive", "rest"], 9.0)
		await frames(40)
		check("Then they are gone again", arena.slimes.is_empty() and gone.all(func(r): return not is_instance_valid(r)) and arena.leaving.is_empty())
	var t := await at_tree(14.0, 9.0)
	t._raise()
	await until(func(): return t.state == "roots", 4.0)
	lead_angela()
	hero().mp = 6.0
	hero().position = t.roots[0].position + Vector2(0, 30)
	await cast_thorn()
	check("Rose's Thorn hurts the red root", t.hp == 38, t.hp)
	hero().position = here(14.0, 5.0)
	hero().facing = Vector2.UP
	await tap("attack")
	await frames(30)
	check("The trunk feels nothing, and it says so", t.hp == 38 and say().contains("trunk"), say())


func _second_half() -> void:
	var t := await at_tree(14.0, 9.0)
	t.hp = 20
	var sides := []
	var last := ""
	for i in 900:
		await frames(1)
		hero().hp = 6
		if t.state != last and t.state == "sweep":
			sides.append(t.side)
		last = t.state
		if last == "rise":
			break
	check("From half health two sweeps, one from each side", sides.size() == 2 and sides[0] == -sides[1], sides)
	for who in ["dani", "angela"]:
		t = await at_tree(14.0, 9.0)
		t.hp = 20
		t._raise()
		var red: Node2D = t.roots[0]
		await until(func(): return t.state == "roots", 4.0)
		check("A knot covers the red root", red.red and red.knot == 3)
		arena.lead_with(who)
		hero().mp = 6.0
		if who == "angela":
			hero().spell_i = 0
			hero().position = red.position + Vector2(0, 30)
			await cast_thorn()
			check("Rose's Thorn takes it off at once", red.knot == 0 and t.hp == 20, [red.knot, t.hp])
		else:
			for i in 3:
				hero().position = red.position + Vector2(0, 22)
				hero().facing = Vector2.UP
				await tap("attack")
				await frames(24)
			check("Three strikes do too", red.knot == 0 and t.hp == 20, [red.knot, t.hp])
		hero().position = red.position + Vector2(0, 22)
		hero().facing = Vector2.UP
		await tap("attack")
		await frames(30)
		check("  and then it hurts", t.hp < 20, t.hp)


## Standing still gets hit, walking on or jumping doesn't. Then they come up elsewhere.
func _root_strikes() -> void:
	for how in ["stands", "walks", "jumps"]:
		var lost := 0
		for i in (12 if how == "walks" else 5):
			var t := await at_tree(14.0, 9.7)
			calm_crows()
			t.rounds = 2
			t._raise()
			await until(func(): return t.state == "strike", 8.0)
			hero().hp = 6
			hero().safe_t = 0.0
			var where: Array = t.roots.map(func(r): return r.position)
			if how == "jumps":
				# One jump clears them all.
				await until(func(): return t.roots[0].state == "aim" and t.roots[0].state_t < 0.05, 3.0)
				await tap("jump")
			while t.state == "strike":
				if how == "walks":
					# In a circle, never stopping.
					var turn := Engine.get_physics_frames() / 60.0 * 2.2
					steer_to(here(14.0, 9.0) + Vector2.from_angle(turn) * 55.0, 1.0)
				await frames(1)
			stop()
			lost += 6 - hero().hp
			if how == "stands":
				await until(func(): return t.state == "rise", 3.0)
				var same: int = t.roots.filter(func(r): return where.has(r.position)).size()
				check("  they come up again, in new places", t.roots.size() == 4 and same <= 1, same)
				var hp: int = t.hp
				await until(func(): return t.state == "strike", 8.0)
				await until(func(): return t.state != "strike", 4.0)
				check("  and after the second attack they stand still", t.state == "roots" and t.state_t > 2.15 and t.hp == hp, t.state)
				var from := Engine.get_physics_frames()
				await until(func(): return t.state != "roots", 5.0)
				check("  for two and a quarter seconds, then it rests", t.state == "rest" and absi(Engine.get_physics_frames() - from - 135) < 8, Engine.get_physics_frames() - from)
		if how == "walks":
			check("Whoever keeps walking in a circle is mostly missed, twelve rounds", lost <= 6, lost)
		elif how == "stands":
			check("Standing still, their strikes cost something, but never too much", lost >= 3 and lost <= 5, lost)
		else:
			check("Whoever %s is not hit" % how, lost == 0, lost)


func _tree_lose() -> void:
	F.reset_all()
	F.put("start_at", 41)
	arena.reset()
	await frames(5)
	check("The boss start is inside", arena.screen.id == "EARTH8" and arena.tree != null)
	arena.tree.hp = 12
	hero().safe_t = 0.0
	for i in 2:
		await until(func(): return hero().down_t <= 0.0 and arena.defeat_t <= 0.0, 2.0)
		hero().safe_t = 0.0
		hero().hp = 1
		hero().hurt(2, Vector2.ZERO)
		await frames(30)
		if arena.defeat_t > 0.0 or arena.screen.id != "EARTH8":
			break
	await until(func(): return arena.screen.id == "EARTH7", 6.0)
	await frames(10)
	check("Losing goes back to the Canopy, healed", arena.screen.id == "EARTH7" and arena.level.is_safe(hero().position) and hero().hp == hero().max_hp and arena.tree == null and arena.slimes.all(func(s): return s is MossSlime), arena.screen.id)
	check("The door is open for another try", await _go_door(0.4, 12.5, "EARTH8") and arena.tree.hp == 40)


## Plays the fight: jumps each sweep, then strikes the red root. [won, seconds, slots lost]
func fight_tree(who: String, limit: float, magic := true) -> Array:
	var t: Node2D = arena.tree
	var time := 0.0
	var lost := 0
	arena.lead_with(who)
	while time < limit and is_instance_valid(t) and t.state != "beaten":
		var hp: int = hero().hp
		match t.state:
			"sweep":
				stop()
				await jump_sweep(t, 0.12)
			"roots":
				var red: Array = t.roots.filter(func(r): return r.red)
				if red.is_empty() or not red[0].up():
					stop()
					await frames(1)
					time += 1.0 / 60.0
					continue
				var r: Node2D = red[0]
				var to: Vector2 = r.position - hero().position
				if to.length() > (36.0 if r.knot > 0 and who == "angela" and magic else 24.0):
					steer_to(r.position, 2.0)
					await frames(1)
				elif r.knot > 0 and who == "angela" and magic and hero().mp >= 1.0:
					stop()
					hero().spell_i = 0
					await cast_thorn()
				else:
					stop()
					hero().facing = Vector2.from_angle(snappedf(to.angle(), PI / 4.0))
					await tap("attack")
					await frames(6)
			"strike":
				# Keeps walking around, so no line fits.
				var turn := Engine.get_physics_frames() / 60.0 * 2.2
				steer_to(here(14.0, 9.0) + Vector2.from_angle(turn) * 55.0, 1.0)
				await frames(1)
			_:
				if hero().position.distance_to(here(14.0, 9.0)) > 12.0:
					steer_to(here(14.0, 9.0), 6.0)
				else:
					stop()
				await frames(1)
		lost += maxi(0, hp - hero().hp)
		hero().hp = maxi(hero().hp, 4)
		time = clock_now(time)
	stop()
	await frames(5)
	return [arena.level.tree_beaten, lost]


var fight_from := -1

func clock_now(_time: float) -> float:
	if fight_from < 0:
		fight_from = Engine.get_physics_frames()
	return (Engine.get_physics_frames() - fight_from) / 60.0


func _tree_win() -> void:
	F.reset_all()
	F.put("start_at", 41)
	arena.reset()
	await frames(5)
	fight_from = Engine.get_physics_frames()
	var end := await fight_tree("angela", 360.0)
	print("  Angela's fight: %.0f s, %d slots lost" % [clock_now(0.0), end[1]])
	check("Angela can win", end[0], end)
	check("  and it tells so", arena.dialogue.active)
	await read_all()
	check("  the way out is open", not arena.level.solid(here(27.5, 8.5)) and arena.slimes.is_empty())
	await walk(arena.level.crystal)
	await frames(5)
	check("The crystal can be taken", arena.level.earth_crystal_taken and arena.end_t > 0.0)
	await read_all()
	check("Out to the Canopy", await _go_door(27.6, 8.5, "EARTH7"))
	check("  and the tree stays asleep", await _go_door(0.4, 12.5, "EARTH8") and arena.tree.state == "beaten" and not arena.level.tree_shut and arena.slimes.is_empty())


func _tree_dani() -> void:
	F.reset_all()
	F.put("start_at", 41)
	arena.reset()
	await frames(5)
	fight_from = Engine.get_physics_frames()
	var end := await fight_tree("dani", 360.0)
	print("  Dani's fight: %.0f s, %d slots lost" % [clock_now(0.0), end[1]])
	check("Dani alone can win too", end[0], end)


## The other dungeons keep their own songs and enemies.
func _others() -> void:
	await on("FIRE", 10.5, 5.5)
	check("The Fire Dungeon's song plays there", arena.song == 7)
	await on("EARTH5", 2.0, 4.5)
	check("  and the Earth song here", arena.song == 8)
	arena.reset()
	await frames(3)
	check("  and the road's outside", arena.song == 0, arena.song)


# --- Pictures ---

func on_ice() -> Node2D:
	var h := await on("ICE2", 12.5, 4.5, Vector2.LEFT)
	Input.action_press("move_left")
	await frames(20)
	return h


## Drawings that only show for a moment.
func _art() -> void:
	var look := func(): return HeroSprites.pose(hero())[0]
	for who in ["dani", "angela"]:
		F.reset_all()
		var h := await on_ice()
		check("%s has slipping steps on ice" % who.capitalize(), look.call() == "ice", look.call())
		let_go()
		h = await on("FIRE", 10.5, 5.5, Vector2.LEFT)
		arena.lead_with(who)
		h = hero()
		bombs_ready()
		var from := h.position
		await tap("use_tool")
		check("  bends down to set a bomb", look.call() == "plant" and arena.tool_display.bomb_left > 0.0, look.call())
		Input.action_press("move_left")
		await frames(20)
		check("  and it holds nothing up", h.position.distance_to(from) > 20.0 and look.call() == "walk", [h.position.distance_to(from), look.call()])
		let_go()
	arena.reset()
	arena.stories = true
	await on("FIRE8", 13.5, 10.5, Vector2.UP)
	await until(func(): return arena.challenges.phase == "story", 3.0)
	var c: Node = arena.challenges
	check("Nunes and the Fire Lizard show before the fight", c.phase == "story" and c.picture.visible and c.story.size() == 1 and arena.lizard.state == "appear", c.phase)
	await frames(60)
	await tap("jump")
	await until(func(): return c.phase == "story" and c.story.is_empty(), 2.0)
	check("  A goes on to the second picture", c.phase == "story" and c.story.is_empty(), c.phase)
	var gone := await until(func(): return not c.holds(), 8.0)
	check("  which ends by itself, and the fight starts", gone and not c.picture.visible and not arena.dialogue.active)
	await until(func(): return arena.lizard.state == "circle", 4.0)
	arena._after_defeat()
	await frames(5)
	var door: Array = arena.level.into(arena.level.CROWN_DOOR, "FIRE8")
	hero().position = door[0]
	arena._enter_screen()
	await until(func(): return arena.screen.id == "FIRE8", 3.0)
	await frames(60)
	check("  and they don't come again after a loss", arena.lizard != null and c.phase == "", [arena.screen.id, c.phase])
	arena.stories = false


func _art_shots() -> void:
	for who in ["dani", "angela"]:
		await on_ice()
		arena.lead_with(who)
		Input.action_press("move_left")
		await frames(4)
		await snap("a1_ice_" + who)
		let_go()
		await on("FIRE", 10.5, 5.5, Vector2.RIGHT)
		arena.lead_with(who)
		bombs_ready()
		await tap("use_tool")
		await snap("a2_bomb_" + who)
	await on("FIRE10", 3.5, 5.5)
	await frames(30)
	for i in mini(2, arena.pots.size()):
		arena.break_pot(arena.pots[0 if i == 0 else -1])
	hero().position = arena.pots[0].position + Vector2(30, 0)
	await frames(1)
	await snap("a3_pot_breaks")
	arena.stories = true
	await on("FIRE8", 13.5, 10.5, Vector2.UP)
	await until(func(): return arena.challenges.phase == "story", 3.0)
	await frames(60)
	await snap("a4_story")
	arena.stories = false
	arena.reset()
	var t := await at_tree(14.0, 6.0)
	await frames(30)
	await snap("a5_tree")
	t.hp = 1
	t._raise()
	await until(func(): return t.state == "roots", 5.0)
	t.roots[0].knot = 0
	t.wound(1, t.roots[0].position)
	await read_all()
	hero().position = here(12.0, 6.0)
	await frames(100)
	await snap("a6_asleep")


func _take_shots() -> void:
	DirAccess.make_dir_recursive_absolute("user://shots")
	RenderingServer.render_loop_enabled = false
	F.reset_all()
	arena.reset()
	await frames(40)
	await snap("e01_root_gate")
	await at_earth("EARTH2", 8.5, 5.5)
	await frames(50)
	await snap("e02_hollow_hall")
	await at_earth("EARTH3", 25.2, 10.0)
	await frames(60)
	await snap("e03a_steps_east")
	await at_earth("EARTH3", 13.0, 10.0)
	await frames(30)
	await snap("e03b_leaf_shakes")
	await at_earth("EARTH3", 17.5, 10.0)
	for f in arena.level.leaves:
		f.landed_t = 1.15
	arena.level.leaves[2].landed_t = 2.8
	await frames(1)
	await snap("e03c_leaf_drops")
	await at_earth("EARTH3", 9.0, 3.0)
	await frames(40)
	await snap("e03d_steps_north")
	await at_earth("EARTH4", 6.5, 5.5)
	await frames(50)
	await snap("e04a_shrine")
	await at_earth("EARTH4", 13.6, 3.5, true)
	arena.level.knots[2].cut = false
	arena.level.knots[2].gone = 0.0
	arena.level._lay_earth_floor()
	lead_angela()
	await tap("spell")
	await frames(9)
	await snap("e04b_thorn")
	await at_earth("EARTH4", 8.5, 5.4)
	await walk(here(8.5, 4.6))
	await until(func(): return arena.dialogue.active, 6.0)
	await frames(200)
	await snap("e04c_thorn_picture")
	await at_earth("EARTH5", 10.5, 5.0, true)
	await until(func(): return arena.slimes.any(func(s): return s.state == "tell"), 5.0)
	await frames(20)
	await snap("e05a_den_warning")
	var b := await one_beetle(17.0, 2.5, 8.5, 2.5)
	await until(func(): return b.state == "stun", 6.0)
	await frames(25)
	await snap("e05b_den_stunned")
	arena.slime_beaten(b)
	await frames(30)
	await snap("e05c_den_open")
	await at_earth("EARTH9", 9.5, 5.5, true)
	await frames(50)
	await snap("e09a_heartwood")
	arena.slime_beaten(arena.slimes[0])
	await frames(60)
	await snap("e09b_heart_amulet")
	F.reset_all()
	arena.reset()
	await frames(40)
	await snap("e00a_grove_south")
	await at_earth("EARTH0", 8.5, 6.5)
	await frames(50)
	await snap("e00b_grove_door")
	await at_earth("EARTH6", 11.0, 6.0, true)
	lead_angela()
	arena.slimes[0].position = here(7.0, 7.0)
	arena.slimes[0].take_hit(1, Vector2.ZERO)
	await frames(43)
	await snap("e06a_stones_spores")
	await at_earth("EARTH6", 22.0, 5.5, true)
	await walk(here(22.7, 5.5))
	hero().facing = Vector2.RIGHT
	await tap("attack")
	await frames(40)
	Input.action_press("move_left")
	await frames(6)
	await snap("e06b_pot")
	let_go()
	await at_earth("EARTH6", 11.0, 4.4, true)
	lead_angela()
	arena.stones[0].position = here(10.6, 5.4)
	await tap("spell")
	await frames(14)
	await snap("e06c_buds_open")
	await at_earth("EARTH7", 26.5, 5.0, true)
	await frames(50)
	await snap("e07a_canopy_east")
	await at_earth("EARTH7", 13.0, 5.4, true)
	await frames(50)
	await snap("e07b_canopy_middle")
	await at_earth("EARTH7", 4.0, 12.6, true)
	await frames(50)
	await snap("e07c_canopy_door")
	await at_earth("EARTH7", 6.0, 5.0, true)
	await frames(50)
	await snap("e07d_canopy_doorway")
	var t := await at_tree(14.0, 9.0)
	await until(func(): return t.state == "warn", 4.0)
	await frames(30)
	await snap("e08a_tree_warns")
	await until(func(): return t.state == "sweep", 4.0)
	await frames(26)
	await snap("e08b_tree_sweeps")
	t = await at_tree(14.0, 9.5)
	t._raise()
	await until(func(): return t.state == "roots", 4.0)
	await frames(20)
	await snap("e08c_tree_roots")
	t = await at_tree(12.0, 8.5)
	t.hp = 18
	t._raise()
	await frames(80)
	hero().position = t.roots[0].position + Vector2(26, 8)
	await frames(40)
	await snap("e08d_tree_knot")
	t = await at_tree(14.0, 9.5)
	t.rounds = 2
	t._raise()
	await until(func(): return t.roots[0].state == "strike" and t.roots[0].state_t < 0.17, 5.0)
	await snap("e08f_roots_strike")
	t.hp = 1
	t.roots[0].knot = 0
	t.wound(1, t.roots[0].position)
	await read_all()
	hero().position = here(14.0, 9.0)
	await frames(60)
	await snap("e08e_tree_beaten")
	await _art_shots()
	arena.panel.page = 17
	arena.panel.open()
	await frames(5)
	await snap("e10_sliders")
	arena.panel.active = false
