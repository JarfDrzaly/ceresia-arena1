extends Node
## Plays the ride by itself to check the rules and get a feel for the difficulty.
## Add "--part=rules", "--part=first" or "--part=second" to run one part, so parts can run side by side.
## Run with "-- --checks", or "-- --shots" to save pictures into user://shots.

const T = preload("res://scripts/tuning.gd")
const DT := 1.0 / 60.0

var ride: Node2D
var shots := false
var failed := 0


func check(what: String, got: Variant, want: Variant) -> void:
	var ok: bool = got == want
	if not ok:
		failed += 1
	print(("PASS  " if ok else "FAIL  ") + what + ("" if ok else "  got %s, wanted %s" % [got, want]))


func _ready() -> void:
	ride.set_physics_process(false)
	seed(5)
	await get_tree().process_frame
	if shots:
		await _pictures()
	else:
		var args := OS.get_cmdline_user_args()
		var part := ""
		for a in args:
			if a.begins_with("--part="):
				part = a.trim_prefix("--part=")
		if part == "" or part == "rules":
			await _rules()
		if part != "rules":
			_players([false, true] if part == "" else [part == "second"])
		print("DONE, %d failed" % failed)
	get_tree().quit(1 if failed else 0)


## Plays one ride. `every` is seconds between shots, `slop` is how far off the aim is.
func play(second: bool, every: float, slop: float, until := 0.0) -> Dictionary:
	ride.start(second)
	var stick := Vector2.RIGHT
	var held := false
	var next := 0.0
	var worst := T.CARRIAGE_HP
	while ride.phase == "count" or (ride.phase == "ride" and ride.t_left > until):
		next -= DT
		held = false
		if every > 0.0 and ride.phase == "ride" and next <= 0.0 and not ride.bandits.is_empty():
			# Goes for whoever is closest to Dani and already on screen.
			var pick: Node2D = null
			for b in ride.bandits:
				if b.position.x > 5 and b.position.x < 475 and (pick == null or b.body().distance_to(ride.hand()) < pick.body().distance_to(ride.hand())):
					pick = b
			if pick:
				stick = (pick.body() - ride.hand()).normalized().rotated(randfn(0.0, slop))
				held = true
				next = every
		ride.step(DT, stick, held)
		worst = mini(worst, ride.hp)
	return {"phase": ride.phase, "beaten": ride.beaten, "hp": ride.hp, "left": ride.t_left}


## Beats the 20th bandit of the second ride at an exact time.
func _last_bandit(left: float, had_crown := false) -> void:
	ride.start(true)
	ride.crown = had_crown
	ride.phase = "ride"
	ride.beaten = T.BANDIT_GOAL - 1
	ride.t_left = left
	ride.add_bandit(1, false, true).take_hit(1, Vector2.LEFT)


func _rules() -> void:
	check("second ride starts locked", ride.unlocked, false)
	var idle := play(false, 0.0, 0.0)
	check("nobody shooting loses", [idle["phase"], idle["hp"]], ["lost", 0])
	print("      carriage lasted %.0f seconds" % (T.RIDE_TIME - idle["left"]))
	check("losing keeps the second ride locked", ride.unlocked, false)

	var good := play(false, 0.5, 0.05)
	check("good player wins the first ride at 90 seconds", [good["phase"], good["left"]], ["won", 0.0])
	check("winning opens the second ride", ride.unlocked, true)
	var fast := play(true, 0.5, 0.05)
	check("good player wins the second ride on the 20th bandit", [fast["phase"], fast["beaten"]], ["won", 20])

	check("finishing with 45 seconds left gives the crown piece", [fast["left"] >= 45.0, ride.crown, ride.new_crown], [true, true, true])
	for left in [45.0, 44.9]:
		_last_bandit(left)
		check("20th bandit with %.1f left" % left, [ride.phase, ride.crown], ["won", left >= 45.0])
	_last_bandit(20.0, true)
	check("a slower win keeps a crown piece already won", [ride.crown, ride.crown_now], [true, false])
	play(false, 0.5, 0.05)
	check("the first ride never gives one", ride.crown_now, false)

	# Saved progress, in a file of its own so the player's isn't touched.
	ride.save_path = "user://checks_only.cfg"
	ride.saving = true
	_last_bandit(60.0)
	ride.saving = false
	ride.crown = false
	ride.unlocked = false
	ride.load_progress()
	check("the crown piece and second ride are remembered", [ride.crown, ride.unlocked], [true, true])
	DirAccess.remove_absolute("user://checks_only.cfg")

	# Time running out short of 20 is a loss on the second ride.
	ride.start(true)
	ride.phase = "ride"
	ride.t_left = 0.05
	for i in 6:
		ride.step(DT, Vector2.ZERO, false)
	check("second ride is lost when time runs out", [ride.phase, ride.hp], ["lost", T.CARRIAGE_HP])

	# Taps and holds.
	ride.start(false)
	ride.phase = "ride"
	ride.spawn_t = 99.0
	ride.shot_log.clear()
	for i in 80:
		ride.step(DT, Vector2.UP, i < 3 or (i > 25 and i < 62))
	check("tap shoots one, hold shoots three", ride.shot_log, [1, 3])

	# A brute takes a full charged shot.
	ride.start(false)
	ride.phase = "ride"
	ride.spawn_t = 99.0
	var b: Node2D = ride.add_bandit(1, true, true)
	b.position = b._home()
	b.state = "grab"
	b.state_t = 99.0
	for i in 100:
		ride.step(DT, (b.body() - ride.hand()) if is_instance_valid(b) and not b.is_queued_for_deletion() else Vector2.ZERO, i < 35)
	check("one charged shot beats a brute up close", ride.beaten, 1)

	# The real buttons, through the real input map.
	ride.to_title()
	ride.unlocked = false
	ride.choice = 0
	ride.set_physics_process(true)
	await _press(JOY_BUTTON_DPAD_DOWN)
	check("d-pad picks the second ride", ride.choice, 1)
	await _press(JOY_BUTTON_A)
	check("locked ride won't start", ride.phase, "title")
	await _press(JOY_BUTTON_DPAD_UP)
	await _press(JOY_BUTTON_A)
	check("A starts the first ride", [ride.phase, ride.second], ["count", false])
	ride.count_t = 0.01
	ride.shot_log.clear()
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = -1.0
	Input.parse_input_event(stick)
	await _frames(4)
	await _press(JOY_BUTTON_B)
	await _frames(20)
	await _press(JOY_BUTTON_X)
	check("left stick aims left", ride.aim.x < -0.9, true)
	check("B and X both shoot", ride.shot_log, [1, 1])
	await _press(JOY_BUTTON_START)
	var was: float = ride.t_left
	await _frames(10)
	check("Menu pauses the clock", [ride.paused, ride.t_left], [true, was])
	await _press(JOY_BUTTON_BACK)
	check("View goes back to the title", [ride.phase, ride.paused], ["title", false])
	ride.set_physics_process(false)


func _press(button: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(3)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Many rides by made-up players, to see roughly how hard each ride is.
func _players(rides: Array) -> void:
	for p in [["slow and shaky", 1.6, 0.4], ["new player", 1.1, 0.28], ["average", 0.8, 0.18], ["good", 0.5, 0.08]]:
		for second in rides:
			var wins := 0
			var hp := 0.0
			var beat := 0.0
			var left := 0.0
			for i in 20:
				var r := play(second, p[1], p[2])
				wins += 1 if r["phase"] == "won" else 0
				hp += r["hp"] / 20.0
				beat += r["beaten"] / 20.0
				if r["phase"] == "won":
					left += r["left"]
			print("%-15s %s ride: %2d of 20 won, health left %.1f, bandits %.1f, time left on wins %.1f" % [p[0], "second" if second else "first ", wins, hp, beat, left / maxi(wins, 1)])


func _pictures() -> void:
	DirAccess.make_dir_recursive_absolute("user://shots")
	await _snap("title")
	play(false, 1.3, 0.3, 45.0)
	await _snap("first")
	play(true, 1.3, 0.3, 40.0)
	ride.charging = true
	ride.charge_t = 0.6
	await _snap("second")
	play(true, 0.4, 0.05, 70.0)
	await _snap("crown_clock")
	for left in [52.0, 30.0]:
		_last_bandit(left)
		for i in 80:
			ride.step(DT, Vector2.ZERO, false)
		await _snap("crown_won" if left > 45.0 else "crown_missed")
	ride.crown = true
	ride.to_title()
	await _snap("crown_title")
	play(false, 0.4, 0.05, 6.0)
	await _snap("harbor")
	play(false, 0.4, 0.05)
	for i in 80:
		ride.step(DT, Vector2.ZERO, false)
	await _snap("won")
	play(false, 0.0, 0.0)
	for i in 80:
		ride.step(DT, Vector2.ZERO, false)
	await _snap("lost")


func _snap(id: String) -> void:
	for n in [ride.road, ride.carriage, ride.hud] + ride.bandits + ride.effects:
		n.queue_redraw()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/%s.png" % id)
