extends Node
## Plays the arena through the real input actions and checks the results.
## Run with:  godot --headless --path . -- --selftest
## With --shots instead, it saves pictures to user://shots.

const T = preload("res://scripts/tuning.gd")
const Sprites = preload("res://scripts/hero_sprites.gd")

var arena: Node2D
var shots := false
var failures := 0


func _ready() -> void:
	if shots:
		await _take_shots()
	else:
		await _run_checks()
	get_tree().quit(1 if failures > 0 else 0)


func check(label: String, got: Variant, want: Variant) -> void:
	var ok: bool = got == want
	if not ok:
		failures += 1
	print("%s  %s  (got %s, want %s)" % ["PASS" if ok else "FAIL", label, got, want])


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func hold(action: String, seconds: float) -> void:
	await frames(1)
	Input.action_press(action)
	await frames(maxi(2, int(seconds * 60.0)))
	Input.action_release(action)
	await frames(1)


## Fresh arena with a still, tough slime right in front of the chosen hero.
func stage(who: String, rank := 1, gap := 24.0) -> Node2D:
	arena.reset()
	if who == "angela":
		arena.swap_hero()
	arena.rank = rank
	arena.lead().spell_i = rank - 1
	arena.lead().position = Vector2(300, 220)
	arena.lead().facing = Vector2.RIGHT
	var s: Node2D = arena.slimes[0]
	s.position = Vector2(300 + gap, 220)
	s.ai_off = true
	s.hp = 99
	arena.damage_log.clear()
	await frames(2)
	return s


func _run_checks() -> void:
	await frames(5)
	await stage("dani")
	await hold("attack", 0.05)
	await frames(40)
	check("Dani tap", arena.damage_log, [1])
	var s := await stage("dani")
	await hold("attack", 0.8)
	s.position = arena.lead().position + Vector2(24, 0)
	await frames(50)
	check("Dani tap then charged", arena.damage_log, [1, 2])
	await stage("angela")
	await hold("attack", 0.05)
	await frames(60)
	check("Angela tap", arena.damage_log, [2])
	s = await stage("angela")
	await hold("attack", 1.0)
	s.position = arena.lead().position + Vector2(24, 0)
	await frames(70)
	check("Angela tap then slam", arena.damage_log, [2, 4])
	await stage("dani", 1, -24.0)
	await hold("attack", 0.05)
	await frames(40)
	check("Swing misses behind", arena.damage_log, [])

	# Facing right, with the slime at every angle that should be forgiving.
	for who in ["dani", "angela"]:
		for at in [Vector2(25, 25), Vector2(25, -25), Vector2(30, 30), Vector2(12, 30), Vector2(12, -30)]:
			s = await stage(who)
			s.position = arena.lead().position + at
			await hold("attack", 0.05)
			await frames(60)
			check("%s diagonal tap %s" % [who, at], arena.damage_log, [1 if who == "dani" else 2])
	s = await stage("dani")
	s.position = arena.lead().position + Vector2(45, 45)
	await hold("attack", 0.05)
	await frames(40)
	check("Far diagonal still misses", arena.damage_log, [])

	await stage("dani", 1, 300.0)
	Input.action_press("move_right")
	await frames(20)
	Input.action_release("move_right")
	Input.action_press("move_left")
	await frames(2)
	check("Reverses right away", arena.lead().vel.x < -100.0, true)
	Input.action_release("move_left")
	await frames(6)
	check("Stops right away", arena.lead().vel, Vector2.ZERO)
	Input.action_press("move_right")
	Input.action_press("move_down")
	await frames(10)
	Input.action_release("move_down")
	await frames(2)
	Input.action_release("move_right")
	await frames(6)
	check("Keeps facing diagonally after letting go", arena.lead().facing.y > 0.5, true)

	await stage("dani", 1, 80.0)
	await hold("spell", 0.05)
	await frames(90)
	check("Flame Arrows tap", arena.damage_log, [1])
	await stage("dani", 1, 80.0)
	await hold("spell", 0.7)
	await frames(120)
	check("Flame Arrows held", arena.damage_log, [1, 1, 1])
	await stage("dani", 2, 50.0)
	await hold("spell", 0.05)
	await frames(60)
	check("Inferno past hammer range", arena.damage_log, [3])
	await stage("dani", 2, 90.0)
	await hold("spell", 0.05)
	await frames(60)
	check("Inferno out of range", arena.damage_log, [])
	await stage("dani", 3, -120.0)
	await hold("spell", 0.05)
	await frames(90)
	check("Star Volcano hits behind", arena.damage_log, [5])
	await stage("angela", 1, -35.0)
	await hold("spell", 0.05)
	await frames(60)
	check("Rose Thorn hits behind", arena.damage_log, [2])
	s = await stage("angela", 2, 60.0)
	var s2: Node2D = arena.spawn_slime(Vector2(430, 220))
	s2.ai_off = true
	s2.hp = 99
	await hold("spell", 0.05)
	await frames(60)
	check("Shatter Shot goes through two", arena.damage_log, [3, 3])
	check("Shatter Shot freezes", s.frozen_t > 0.0, true)
	await stage("angela", 3, 100.0)
	await hold("spell", 0.05)
	await frames(90)
	check("Ice Prowler in front", arena.damage_log, [5])
	await stage("angela", 3, -60.0)
	await hold("spell", 0.05)
	await frames(90)
	check("Ice Prowler not behind", arena.damage_log, [])

	await stage("dani", 1, 200.0)
	arena.lead().mp = 0.0
	await hold("spell", 0.05)
	await frames(60)
	check("No magic, no spell", arena.effects.size(), 0)

	await stage("dani", 1, 200.0)
	var spot: Vector2 = arena.lead().position
	await hold("swap", 0.05)
	check("Swap gives Angela", arena.lead().who, "angela")
	check("Swap keeps your spot", arena.lead().position.distance_to(spot) < 1.0, true)
	var partner: Node2D = arena.partner()
	partner.hurt(1, Vector2.ZERO)
	check("Partner can't be hurt", partner.hp, T.START_HP)

	await stage("dani", 1, 200.0)
	arena.lead().position = Vector2(60, 220)
	Input.action_press("move_right")
	await frames(15)
	var early: float = arena.lead().vel.length()
	await frames(60)
	var late: float = arena.lead().vel.length()
	Input.action_release("move_right")
	check("Holding a direction speeds up", late > early * 1.15, true)

	await stage("dani", 1, 250.0)
	for p in arena.pickups:
		arena.lead().position = p.position
		await frames(10)
		check("Found %s: holds it up while the world waits" % p.kind, [arena.lead().found_t > 0.0, Sprites.pose(arena.lead())[0]], [true, "found"])
		await frames(int(T.FOUND_TIME * 60))
	var d: Node2D = arena.heroes[0]
	check("Health amulet adds one slot", d.max_hp, T.START_HP + 1)
	check("Magic amulet adds one slot", d.max_mp, T.START_MP + 1)
	check("Shard unlocks spell 2", [arena.rank, d.spell_i, arena.heroes[1].spell_i], [2, 1, 1])
	check("Jewels only help who took them", arena.heroes[1].max_hp, T.START_HP)
	arena.lead().position = arena.pickups[2].position + Vector2(0, 60)
	await frames(int(T.PICKUP_RESPAWN * 60) + 10)
	arena.lead().position = arena.pickups[2].position
	await frames(10)
	check("Shard returns, unlocks spell 3", arena.rank, 3)
	await frames(int(T.FOUND_TIME * 60))
	await hold("spell_next", 0.05)
	check("RB wraps to spell 1", d.spell_i, 0)

	s = await stage("dani", 1, 60.0)
	s.ai_off = false
	var saw_tell := false
	for i in 900:
		await frames(1)
		saw_tell = saw_tell or s.state == "tell"
		if arena.lead().hp < T.START_HP:
			break
	check("Slime warns before attacking", saw_tell, true)
	check("Slime hit costs one heart", arena.lead().hp, T.START_HP - 1)

	s = await stage("dani", 1, 40.0)
	await hold("jump", 0.05)
	await frames(8)
	s.ai_off = false
	s.state_t = 5.0
	s.position = arena.lead().position
	await frames(2)
	check("Jumping clears the slime", arena.lead().hp, T.START_HP)

	s = await stage("angela")
	s.hp = 1
	await hold("attack", 0.05)
	await frames(60)
	check("Slime is beaten", arena.slimes.size(), 0)
	await frames(int(T.SLIME_RESPAWN * 60))
	check("Slime comes back", arena.slimes.size(), 1)

	await stage("dani", 1, 250.0)
	arena.lead().hp = 1
	arena.lead().hurt(1, Vector2.ZERO)
	await frames(10)
	check("Fainting hands over to Angela", arena.lead().who, "angela")
	await hold("swap", 0.05)
	check("Can't swap to a fainted hero", arena.lead().who, "angela")
	arena.lead().safe_t = 0.0
	arena.lead().hp = 1
	arena.lead().hurt(1, Vector2.ZERO)
	await frames(150)
	check("Both down restarts the test", [arena.lead().who, arena.lead().hp], ["dani", T.START_HP])

	await hold("pause", 0.05)
	check("Pause works", arena.paused, true)
	await hold("pause", 0.05)
	check("Unpause works", arena.paused, false)
	await _sprite_checks()
	await _drop_checks()
	await _dialogue_checks()
	print("Finished with %d failure(s)." % failures)


## The right picture for each thing a hero does, in all eight directions.
func _sprite_checks() -> void:
	var dirs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(1, -1), Vector2(0, -1), Vector2(-1, -1), Vector2(-1, 0), Vector2(-1, 1)]
	check("Eight facings match the sheet order", dirs.map(func(d): return Sprites.facing_row(d.normalized())), range(8))
	for who in ["dani", "angela"]:
		await stage(who, 1, 200.0)
		var h: Node2D = arena.lead()
		h.facing = Vector2.DOWN
		check(who + " stands", Sprites.pose(h), ["idle", 0, 0])
		Input.action_press("move_right")
		var steps := {}
		for i in 40:
			await frames(1)
			if Sprites.pose(h)[0] == "walk":
				steps[Sprites.pose(h)[2]] = true
		check(who + " walks through all four steps", steps.size(), 4)
		Input.action_release("move_right")
		await frames(60)
		check(who + " and partner stop walking", [h.moving, arena.partner().moving], [false, false])
		for act in [["jump", "jump", 60], ["attack", "strike", 60]]:
			var seen := {}
			Input.action_press(act[0])
			await frames(3)
			Input.action_release(act[0])
			for i in act[2]:
				var p: Array = Sprites.pose(h)
				if p[0] == act[1]:
					seen[p[2]] = true
				await frames(1)
			check("%s %s pictures play" % [who, act[1]], seen.size() >= 3, true)
		h.hurt(1, Vector2.ZERO)
		check(who + " hurt", Sprites.pose(h)[0], "hurt")


## Percent of each result over a thousand evenly spaced rolls: nothing, gold, heart, gem.
func _odds(h: Node2D, hp: int, max_hp: int, mp: float) -> Array:
	h.hp = hp
	h.max_hp = max_hp
	h.mp = mp
	var got := {"nothing": 0, "gold": 0, "health": 0, "magic": 0}
	var w: Dictionary = arena.Drop.weights(h)
	for i in 1000:
		got[arena.Drop.pick(w, i / 1000.0)] += 1
	return got.values().map(func(n): return roundi(n / 10.0))


func _drop_checks() -> void:
	await stage("dani", 1, 250.0)
	var h: Node2D = arena.lead()
	for row in [
		["full", 6, 6, 6.0, [60, 40, 0, 0]], ["moderate, 5 of 6", 5, 6, 6.0, [45, 40, 15, 0]], ["moderate, 4 of 6", 4, 6, 6.0, [45, 40, 15, 0]],
		["low, 3 of 6", 3, 6, 6.0, [30, 30, 40, 0]], ["low, 2 of 6", 2, 6, 6.0, [30, 30, 40, 0]], ["critical, 1 of 6", 1, 6, 6.0, [20, 20, 60, 0]],
		["critical, 3 of 12", 3, 12, 6.0, [20, 20, 60, 0]], ["low, 4 of 12", 4, 12, 6.0, [30, 30, 40, 0]],
		["full, magic over half", 6, 6, 4.0, [60, 40, 0, 0]], ["full, low magic", 6, 6, 3.9, [45, 40, 0, 15]],
		["moderate, low magic", 5, 6, 1.0, [30, 40, 15, 15]], ["both low", 2, 6, 1.0, [15, 30, 40, 15]], ["critical, no magic", 1, 6, 0.0, [5, 20, 60, 15]],
	]:
		check("Drop odds: " + row[0], _odds(h, row[1], row[2], row[3]), row[4])

	# At critical, the longest run of kills without a heart is two.
	await stage("dani", 1, 250.0)
	h = arena.lead()
	h.hp = 1
	var run := 0
	var longest := 0
	for i in 300:
		var before: int = arena.drops.size()
		arena.roll_drop(Vector2(520, 220))
		var heart: bool = arena.drops.size() > before and arena.drops[-1].kind == "health"
		run = 0 if heart else run + 1
		longest = maxi(longest, run)
	check("Critical never goes three kills without a heart", longest, T.DROP_UNLUCKY)
	# Real kills: something must fall, and never a heart or gem at full.
	await stage("dani", 1, 250.0)
	var kinds := {}
	for i in 60:
		var s: Node2D = arena.spawn_slime(Vector2(520, 220))
		s.ai_off = true
		arena.slime_beaten(s)
	for d in arena.drops:
		kinds[d.kind] = true
	check("Beaten slimes drop only gold at full", [kinds.keys(), arena.drops.size() < 60], [["gold"], true])

	for at in [Vector2(297, 139), Vector2(413, 129), Vector2(150, 130), Vector2(20, 20)]:
		var d: Node2D = arena.spawn_drop("gold", at)
		check("Drop at %s can be reached" % at, not arena.tool_display.blocked(d.position) and arena.collide(d.position, 6.0).distance_to(d.position) < 0.1, true)

	await stage("dani", 1, 250.0)
	h = arena.lead()
	var coin: Node2D = arena.spawn_drop("gold", h.position)
	var worth: int = coin.amount
	await frames(40)
	check("Touching gold counts it", [arena.gold, arena.drops.size()], [worth, 0])
	await hold("swap", 0.05)
	check("Gold is shared after a swap", arena.gold, worth)
	await hold("swap", 0.05)
	arena.spawn_drop("health", h.position)
	await frames(40)
	check("A full hero leaves a heart on the ground", arena.drops.size(), 1)
	h.hp = 1
	await frames(3)
	check("A hurt hero picks it up", [h.hp, arena.drops.size()], [1 + T.DROP_HEALTH, 0])
	h.mp = 0.0
	arena.spawn_drop("magic", h.position)
	await frames(40)
	check("A gem refills two slots of magic", [h.mp, arena.drops.size()], [float(T.DROP_MAGIC), 0])
	arena.partner().mp = 1.0
	await frames(300)
	check("Magic never refills on its own", [h.mp, arena.partner().mp], [float(T.DROP_MAGIC), 1.0])
	arena.spawn_drop("gold", h.position + Vector2(0, 80))
	await frames(int(T.DROP_LIFE * 60) + 5)
	check("Drops disappear in time", arena.drops.size(), 0)
	arena.spawn_drop("gold", h.position + Vector2(0, 80))
	arena.gold = 7
	arena.reset()
	check("Starting over clears gold and drops", [arena.gold, arena.drops.size()], [0, 0])


## Presses A the way a real A press does: it is jump, talk and next line at once.
func press_a() -> void:
	await frames(1)
	for a in ["jump", "talk", "advance"]:
		Input.action_press(a)
	await frames(3)
	for a in ["jump", "talk", "advance"]:
		Input.action_release(a)
	await frames(1)


func npc(id: String) -> Node2D:
	for n in arena.npcs:
		if n.id == id:
			return n
	return null


## Stands the lead next to an NPC, with a live slime somewhere else.
func stand_by(id: String, who := "dani") -> Node2D:
	arena.reset()
	if who == "angela":
		arena.swap_hero()
	var n := npc(id)
	arena.lead().position = n.position + Vector2(20, 0)
	await frames(3)
	return n


func _dialogue_checks() -> void:
	var d: Control = arena.dialogue
	check("Two NPCs from dialogue.json", [npc("pnpc") != null, npc("rnpc") != null], [true, true])
	arena.reset()
	for id in ["pnpc", "rnpc"]:
		check("%s is away from the slime" % id, npc(id).position.distance_to(arena.slimes[0].position) > T.SLIME_NOTICE * 2.0, true)
	var want := {
		"pnpc_test": [["PNPC", "P", "this is a test."], ["Dani", "D", "test you say?"], ["Angela", "A", "what are you talking about"]],
		"rnpc_test": [["RNPC", "", "I don't have a portrait."], ["Dani", "D", "good because you're not an key character."],
			["Angela", "A", "that's odd coming from you especially Dani."]],
	}

	await stand_by("rnpc", "dani")
	arena.lead().position = npc("rnpc").position + Vector2(80, 0)
	await frames(2)
	check("No A prompt when far away", arena.talk_target, null)
	await press_a()
	check("A still jumps when nobody is near", arena.lead().z > 0.0 or arena.lead().vz != 0.0, true)
	await frames(60)

	for id in ["pnpc", "rnpc"]:
		var n: Node2D = await stand_by(id)
		check("%s: A prompt when close" % id, arena.talk_target == n, true)
		await press_a()
		check("%s: A opens the box" % id, d.active, true)
		check("%s: talking doesn't jump" % id, arena.lead().z, 0.0)
		check("%s: text types out" % id, d.typing(), true)
		var got := []
		for i in want[n.conversation].size():
			if d.typing():
				await press_a()
				check("%s line %d: A shows the whole line" % [id, i + 1], d.typing(), false)
			got.append([d.speaker(), d.portrait_id(), d.full_text()])
			if i == 0:
				var s: Node2D = arena.slimes[0]
				var spot: Vector2 = s.position
				var hp: int = arena.lead().hp
				await frames(90)
				check("%s: world holds still while talking" % id, [s.position, arena.lead().hp], [spot, hp])
			await press_a()
		check("%s: lines, speakers and portraits" % id, got, want[n.conversation])
		check("%s: box closes after the last line" % id, d.active, false)
		await frames(10)
		check("%s: closing doesn't jump" % id, arena.lead().z, 0.0)

	check("Same lines with Angela in front", d.lines_for("pnpc_test", "angela"), d.lines_for("pnpc_test", "dani"))
	await stand_by("pnpc")
	await press_a()
	await press_a()
	# Enter is both pause and next line. In the box it only moves the text on.
	await frames(1)
	Input.action_press("advance")
	Input.action_press("pause")
	await frames(3)
	Input.action_release("advance")
	Input.action_release("pause")
	await frames(3)
	check("Enter in the box moves on without pausing", [d.index, arena.paused], [1, false])
	d.close()


func snap(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/%s.png" % file)


func _take_shots() -> void:
	DirAccess.make_dir_recursive_absolute("user://shots")
	await frames(40)
	await snap("01_start")
	await stage("dani")
	Input.action_press("attack")
	await frames(9)
	await snap("02_dani_swing")
	Input.action_release("attack")
	await stage("angela")
	Input.action_press("attack")
	await frames(58)
	Input.action_release("attack")
	await frames(21)
	await snap("03_angela_slam")
	for spell in [["dani", 1, 90.0, 24], ["dani", 2, 45.0, 14], ["dani", 3, 90.0, 32], ["angela", 1, 35.0, 18], ["angela", 2, 90.0, 18], ["angela", 3, 130.0, 24]]:
		await stage(spell[0], spell[1], spell[2])
		await hold("spell", 0.6 if spell[0] == "dani" and spell[1] == 1 else 0.05)
		await frames(spell[3])
		await snap("04_%s_spell%d" % [spell[0], spell[1]])
	arena.reset()
	arena.lead().position = Vector2(320, 160)
	arena.lead().facing = Vector2.UP
	arena.partner().position = Vector2(345, 160)
	arena.partner().facing = Vector2.DOWN
	await frames(60)
	await snap("05_facings")
	var s := await stage("dani", 2, 60.0)
	s.ai_off = false
	s.state = "tell"
	s.state_t = T.SLIME_TELL
	await frames(20)
	await snap("05_slime_warning")
	await stand_by("pnpc")
	await frames(40)
	await snap("07_talk_prompt")
	await press_a()
	await frames(40)
	await snap("08_dialogue_portrait")
	await stand_by("rnpc")
	await frames(40)
	await press_a()
	await frames(60)
	await snap("09_dialogue_no_portrait")
	await press_a()
	await frames(60)
	await snap("10_dialogue_dani_line")
	arena.dialogue.close()
	for who in ["dani", "angela"]:
		for i in 8:
			await stage(who, 1, 200.0)
			var f: Node2D = arena.lead()
			f.facing = Vector2.from_angle(PI / 2.0 - i * PI / 4.0)
			await hold("attack", 0.05)
			await frames(1 if who == "dani" else 10)
			await snap("12_strike_%s_%d" % [who, i])
		await stage(who, 1, 200.0)
		await hold("jump", 0.05)
		await frames(10)
		await snap("13_jump_" + who)
		await stage(who, 1, 200.0)
		arena.take_upgrade("heart")
		await frames(25)
		await snap("14_found_" + who)
		await stage(who, 1, 200.0)
		arena.lead().hurt(4, Vector2(100, 0))
		await frames(8)
		await snap("15_hurt_" + who)
	for who in ["dani", "angela"]:
		await stage(who, 3, 70.0)
		arena.gold = 254
		var h: Node2D = arena.lead()
		h.max_hp = 12 if who == "angela" else 7
		h.hp = 9 if who == "angela" else 4
		h.max_mp = 12 if who == "angela" else 6
		h.mp = 5.0
		for i in 3:
			arena.spawn_drop(["gold", "health", "magic"][i], h.position + Vector2(-30 + i * 30, 35))
		await frames(40)
		await snap("11_hud_drops_" + who)
	arena.paused = true
	await frames(3)
	await snap("06_pause")
