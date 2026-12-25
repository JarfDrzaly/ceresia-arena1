extends Node
## Plays the mini-game by itself and checks the rules.
## --selftest runs the checks (add rules or flow for only that half), --shots saves pictures into user://shots.

const F = preload("res://scripts/tilt_tuning.gd")
const Board = preload("res://scripts/tilt_board.gd")
const Rival = preload("res://scripts/tilt_rival.gd")

var game: Node2D
var bad := 0
var total := 0


func _ready() -> void:
	game.seed_n = 7
	if OS.get_cmdline_user_args().has("--shots"):
		await shots()
	else:
		var args := OS.get_cmdline_user_args()
		if not args.has("flow"):
			rules()
		if not args.has("rules"):
			await flow()
		print("%d of %d checks passed" % [total - bad, total])
	get_tree().quit(1 if bad > 0 else 0)


func check(what: String, got: Variant, want: Variant) -> void:
	total += 1
	if got != want:
		bad += 1
		print("FAIL %s: got %s, wanted %s" % [what, got, want])
	else:
		print("ok   " + what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func press(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(2)


func until(mode: String, limit := 12000) -> bool:
	for i in limit:
		if game.mode == mode:
			return true
		if game.dialogue.active and i % 4 == 0:
			game.dialogue._next()
		await get_tree().physics_frame
	return false


func rules() -> void:
	# Rolling rules
	var b := Board.new("race")
	b.pillars.clear()
	b.pos = [Vector2(-40, 0)]
	b.vel = [Vector2.ZERO]
	b.home = [-1]
	b.holes = [Vector2(0, 0)]
	b.filled = [-1]
	b.vel[0] = Vector2(200, 0)
	for i in 30:
		b.step(1.0 / 60.0, Vector2.ZERO)
	check("a fast orb skips over a hole", b.filled[0], -1)
	b.pos[0] = Vector2(-15, 0)
	b.vel[0] = Vector2(50, 0)
	for i in 60:
		b.step(1.0 / 60.0, Vector2.ZERO)
	check("a slow orb drops in", b.filled[0], 0)

	b = Board.new("race")
	b.filled = [0, -1, -1, -1]
	b.home[0] = 0
	b.pos[1] = b.holes[0]
	b.step(1.0 / 60.0, Vector2.ZERO)
	check("a full hole takes no second orb", b.home[1], -1)

	for layout in Board.LAYOUTS:
		b = Board.new(layout)
		check(layout + ": one hole for each orb", b.holes.size(), b.pos.size())
		var clash := false
		for h in b.holes:
			for p in b.pillars:
				if h.distance_to(p) < F.n("orb_size") + b.PILLAR:
					clash = true
		check(layout + ": no pillar blocks a hole", clash, false)
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		var safe := true
		for i in 3600:
			if i % 20 == 0:
				b.vel = b.vel.map(func(v): return v + Vector2.from_angle(rng.randf() * TAU) * 90.0)
			b.step(1.0 / 60.0, Vector2.from_angle(rng.randf() * TAU))
			for p in b.pos:
				if not p.is_finite() or maxf(absf(p.x), absf(p.y)) > b.HALF:
					safe = false
		check(layout + ": orbs stay on the board when shaken for a minute", safe, true)


## From the title to the crown piece.
func flow() -> void:
	check("starts on the title", game.mode, "title")
	await press("move_down")
	await press("advance")
	check("the second try is locked at first", game.mode, "title")
	await press("move_up")
	await press("advance")
	check("the race opens with talk", game.mode, "talk")
	check("reaches play", await until("play"), true)
	check("same board for both", [game.mine.holes, game.mine.pillars], [game.theirs.holes, game.theirs.pillars])
	await press("pause")
	var t: float = game.mine.time
	await frames(20)
	check("pause stops the race", game.mine.time, t)
	await press("pause")
	check("an idle player loses to the rival", await until("card"), true)
	check("the rival needed two rounds", [game.wins, game.rival_wins], [0, 2])
	check("lost", [game.won, game.save["learned"], game.losses], [false, false, 1])
	var hard: float = game.rival_skill()
	game.losses = 2
	check("the rival eases off after two losses", game.rival_skill() < hard, true)
	game.losses = 50
	check("the rival has a slowest pace", is_equal_approx(game.rival_skill(), -0.5), true)
	game.losses = 1

	await press("jump")
	await until("play")
	check("round 1 keeps the first board", game.mine.holes, Board.LAYOUTS["race"]["holes"])
	game.auto_skill = 1.0
	game.autoplay = Rival.new(game.mine, 1.0, 1)
	var from: int = game.turn
	await until("end")
	await until("play")
	check("round 2 uses the next board in turn", game.mine.holes, Board.LAYOUTS[Board.ROTATION[from % 4]]["holes"])
	check("both still share a board", [game.mine.holes, game.mine.pillars], [game.theirs.holes, game.theirs.pillars])
	await until("card")
	var seen := {}
	for i in 4:
		seen[Board.ROTATION[(from + i) % 4]] = true
	check("four boards take turns", seen.size(), 4)
	check("two rounds win it", game.wins, 2)
	check("a good player wins and learns the spell", [game.won, game.save["learned"], game.first_time, game.losses], [true, true, true, 0])
	game.auto_skill = -1.0
	await press("spell")
	check("B goes back to the title", game.mode, "title")
	await press("move_down")
	await press("advance")
	await until("play")
	check("the second try has no rival", [game.kind, game.theirs], ["clock", null])
	await until("card")
	check("time runs out", [game.won, game.spent() >= 45.0, game.spent() < 45.1, game.save["crown"]], [false, true, true, false])
	await press("jump")
	await until("play")
	check("a new go starts on the first board with a full clock", [game.clock_board, game.spent() < 0.1], [0, true])
	game.auto_skill = 1.0
	game.autoplay = Rival.new(game.mine, 1.0, 2)
	await until("end")
	var used: float = game.mine.time
	check("one board is not enough", game.save["crown"], false)
	await until("play")
	check("the second board is a new one", [game.clock_board, game.mine.holes], [1, Board.LAYOUTS["clock2"]["holes"]])
	check("the clock carries over and waits between boards", absf(game.spent() - used) < 0.05, true)
	await until("card")
	check("beating the clock gives the crown piece", [game.won, game.save["crown"], game.first_time], [true, true, true])
	check("both boards count", game.spent() > used + 1.0, true)
	game.auto_skill = -1.0
	await press("jump")
	await until("play")
	game.spent_before = 30.0
	game.clock_board = 1
	await until("card")
	check("time can run out on the second board", [game.won, game.spent() < 45.1], [false, true])
	game.autoplay = null

	await press("tuning")
	check("sliders open", game.panel.active, true)
	await press("spell")
	check("sliders close and the game is where it was", [game.panel.active, game.mode], [false, "card"])


func shots() -> void:
	DirAccess.make_dir_recursive_absolute("user://shots")
	game.clock_t = 0.0
	await frames(5)
	await snap("1-title")
	game.begin("race", true)
	await frames(200)
	await snap("2-talk")
	await until("play")
	game.autoplay = Rival.new(game.mine, 0.6, 4)
	while game.mine.count() < 2 and game.mode == "play":
		await get_tree().physics_frame
	await frames(70)
	await snap("3-race")
	await until("end")
	await frames(18)
	await snap("4-shatter")
	await until("card")
	await snap("5-learned")
	for i in 4:
		game.wins = 1
		game.rival_wins = 0
		game.turn = i
		game._boards("race")
		game._count()
		await frames(20)
		await snap("9-" + Board.ROTATION[i])
	game.begin("clock", false)
	await until("play")
	game.autoplay = Rival.new(game.mine, 0.6, 5)
	while game.mine.count() < 3:
		await get_tree().physics_frame
	await frames(50)
	await snap("6-clock")
	await until("end")
	await until("count")
	await frames(10)
	await snap("6-clock2")
	await until("play")
	game.autoplay = Rival.new(game.mine, 0.6, 5)
	await until("card")
	await snap("7-crown")
	game.panel.open()
	await frames(3)
	await snap("8-sliders")


func snap(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/%s.png" % file)
