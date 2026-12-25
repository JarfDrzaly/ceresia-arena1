extends Node
## Checks for the Inferno puzzle.
##   godot --headless --fixed-fps 60 --path . -- --inferno-selftest
##   godot --fixed-fps 60 --path . -- --shots      (saves pictures to user://shots)

const F = preload("res://scripts/puzzle_tuning.gd")
const Board = preload("res://scripts/puzzle_board.gd")
const Rival = preload("res://scripts/puzzle_rival.gd")

const DT := 1.0 / 60.0

var game: Node2D
var failed := 0
var passed := 0


func ok(what: String, good: bool, detail := "") -> void:
	if good:
		passed += 1
	else:
		failed += 1
	print(("ok    " if good else "FAIL  ") + what + ("" if detail == "" else "  [" + detail + "]"))


func _ready() -> void:
	F.values.clear()
	if OS.get_cmdline_user_args().has("--shots"):
		await _shots()
	else:
		# --rules, --pace or --flow runs one part, so they can run side by side.
		var args := OS.get_cmdline_user_args()
		var all := not (args.has("--rules") or args.has("--pace") or args.has("--flow") or args.has("--buttons"))
		if all or args.has("--rules"):
			_rules()
			_falling()
			_junk()
		if all or args.has("--pace"):
			_rival_pace()
		if all or args.has("--flow"):
			await _flow()
		if all or args.has("--buttons"):
			await _buttons()
		print("%d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


## Rows from the bottom up. s d c g v = shapes, b = bomb, j = junk, . = empty.
func grid(rows: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(Board.W * Board.H)
	out.fill(Board.EMPTY)
	for r in rows.size():
		for x in Board.W:
			out[Board.idx(x, Board.H - 1 - r)] = "sdcgvbj".find(rows[r][x])
	return out


func _rules() -> void:
	ok("two alike stay", Board.find(grid(["ssd..."]))["gone"].is_empty())
	ok("three in a row clear", Board.find(grid(["sssd.."]))["points"] == 3)
	ok("a corner of three clears", Board.find(grid(["ssd...", "sd...."]))["points"] == 3)
	ok("diagonal does not count", Board.find(grid(["sdscdc", "dsdgcg"]))["gone"].is_empty())
	var j := Board.find(grid(["sssj.j"]))
	ok("junk beside a match goes, for no points", j["points"] == 3 and j["gone"].size() == 4)
	ok("open bomb waits", Board.find(grid(["sbd..."]))["gone"].is_empty())
	var b := Board.find(grid(["sbd...", "cg...."]))
	ok("covered bomb clears everything around it", b["blasts"].size() == 1 and b["points"] == 5, str(b))
	ok("corner bomb needs two blocks", Board.find(grid(["bd....", "g....."]))["blasts"].size() == 1)
	ok("one bomb sets off another", Board.find(grid(["sbdgc.", "cgb..."]))["blasts"].size() == 2)
	var g := grid(["......", "s....."])
	Board.gravity(g)
	ok("blocks fall", g[Board.idx(0, Board.H - 1)] == 0)


func _board(list: Array) -> Board:
	var b := Board.new()
	b.supply = func(i): return list[i % list.size()]
	return b


func _run(b: Board, input: Dictionary, seconds: float) -> void:
	for i in int(seconds / DT):
		b.step(DT, input)


func _falling() -> void:
	var b := _board([[0, 1], [2, 3]])
	b.start()
	b.step(DT, {"move": -1})
	b.step(DT, {"move": -1})
	b.step(DT, {"move": -1})
	ok("the wall stops a pair", b.at.x == 0)
	b.step(DT, {"turn": -1})
	ok("turning at the wall steps away from it", b.side == 3 and b.at.x == 1, "%d %s" % [b.side, b.at])
	b.step(DT, {"flip": true})
	ok("flip swaps the blocks", b.pair == [1, 0])
	var spots := b.landing()
	b.step(DT, {"hard": true})
	var good := true
	for s in spots:
		good = good and b.cells[Board.idx(s[0].x, s[0].y)] == s[1]
	ok("the outline shows where blocks land", good)
	_run(b, {}, 1.0)
	ok("the next pair comes", b.phase == "fall" and b.pair_i == 2)
	b = _board([[0, 1]])
	b.start()
	_run(b, {}, 0.8 * 11 + 0.2)
	ok("a pair left alone reaches the floor", b.at.y == Board.H - 1, str(b.at))
	_run(b, {}, 1.0)
	ok("and then locks", b.pair_i == 2)
	# One block wide gap: turning goes all the way over.
	b = _board([[0, 1]])
	b.start()
	for y in range(3, Board.H):
		b.cells[Board.idx(1, y)] = 6
		b.cells[Board.idx(3, y)] = 6
	b.at.y = 6
	b.step(DT, {"turn": 1})
	ok("turning works in a narrow gap", b.side == 2, str(b.side))
	# Chain: clearing the drops lets the stars meet.
	b = _board([[1, 3]])
	b.cells = grid(["ddsc..", "s.s..."])
	b.start()
	b.cells = grid(["ssdd..", "ccs..."])
	b.pair = [1, 3]
	b.at = Vector2i(4, 1)
	b.step(DT, {"hard": true})
	_run(b, {}, 2.0)
	ok("a chain counts double", b.score == 9 and b.best_chain == 2, "score %d chain %d" % [b.score, b.best_chain])
	b = _board([[0, 1]])
	b.start()
	for i in 200:
		b.step(DT * 4, {"hard": true})
		if b.phase == "over":
			break
	ok("a full board overflows", b.phase == "over")


func _junk() -> void:
	var b := _board([[0, 1], [2, 3]])
	b.pending = 9
	b.start()
	b.step(DT, {"hard": true})
	_run(b, {}, 1.5)
	var count := 0
	for c in b.cells:
		count += int(c == Board.JUNK)
	ok("junk lands six at a time", count == 6 and b.pending == 3, "%d down, %d waiting" % [count, b.pending])
	b = _board([[0, 1]])
	b.pending = 2
	b.turn_points = 24
	b._send()
	ok("a good move cancels junk first", b.pending == 0 and b.attack == 2)
	# Nearly full board: junk alone must not end it.
	b = _board([[0, 1]])
	for y in range(Board.HIDDEN, Board.H):
		for x in Board.W:
			if x != 5:
				b.cells[Board.idx(x, y)] = (x + y * 2) % 5
	b.pending = 30
	b._drop_junk()
	ok("junk skips full columns", b.cells[Board.idx(0, 0)] == Board.EMPTY)


## How long the rival takes to reach 100 alone, at each easing.
func _rival_pace() -> void:
	var averages: Array = []
	for ease in 4:
		var total := 0.0
		var spread: Array = []
		var overs := 0
		for run in 30:
			game.pair_rng.seed = 1000 + run
			game.losses[1] = 0 if ease == 0 else int(F.n("ease_after")) + ease - 1
			game.begin(1, false)
			var b: Board = game.boards[1]
			b.start()
			var t := 0.0
			while b.score < 100 and t < 900.0:
				t += DT
				b.step(DT, game.rival.step(DT))
				b.events.clear()
				if b.phase == "over":
					overs += 1
					b.clear()
					b.start()
					t += game.STUN
			total += t
			spread.append(int(t))
		spread.sort()
		averages.append(total / 30.0)
		print("rival easing %d: 100 points in %.0f s on average, %d to %d, %d overflows" % [ease, total / 30.0, spread[0], spread[-1], overs])
	ok("each easing makes the rival slower", averages[0] < averages[1] and averages[1] < averages[2] and averages[2] < averages[3])
	game.losses[1] = 0


## Lets a second brain play for Dani, through the real game.
func _play(go: int, speed: float, slips: float, limit := 900.0) -> void:
	game.begin(go, false)
	game._enter("play")
	var brain := Rival.new()
	brain.board = game.boards[0]
	brain.speed = speed
	brain.slips = slips
	brain.rng.seed = 5
	var t := 0.0
	while game.mode == "play" and t < limit:
		t += DT
		game.test_input = brain.step(DT)
		game._physics_process(DT)
	game.test_input = {}


func _flow() -> void:
	var ends: Array = []
	game.finished.connect(func(go, won): ends.append([go, won]))
	game.pair_rng.seed = 7
	_play(1, 0.2, 0.9)
	ok("a slow player loses the first go", game.mode == "end" and not game.won, "%d to %d" % [game.boards[0].score, game.boards[1].score])
	for i in 200:
		game._physics_process(DT)
	ok("losing leads to a line of talk, and no Inferno", game.mode == "talk" and not game.learned)
	game.dialogue.close()
	game._physics_process(DT)
	ok("then back to the menu", game.mode == "menu")
	_play(1, 0.2, 0.9)
	game.begin(1, false)
	ok("two losses ease the rival off", game.losses[1] == 2 and game.easing() == 1 and game.rival.speed < 1.0)
	game.pair_rng.seed = 7
	_play(1, 4.0, 0.0)
	ok("a quick player wins the first go", game.won, "%d to %d in %.0f s" % [game.boards[0].score, game.boards[1].score, game.play_time])
	for i in 120:
		game._physics_process(DT)
	ok("winning teaches Inferno", game.learned and game.mode == "prize" and ends[-1] == [1, true])
	var wins := 0
	var times := 0.0
	# The first five runs are a strong player, the rest an ordinary one.
	for run in 10:
		game.pair_rng.seed = 40 + run
		_play(2, 3.0 if run < 5 else 1.2, 0.05 if run < 5 else 0.25)
		wins += int(game.won)
		times += game.play_time
		print("second go, run %d: %s, %d points in %.0f s, rival %d" % [run, "won" if game.won else "lost", game.boards[0].score, game.play_time, game.boards[1].score])
	ok("a strong player can win the second go", wins > 0, "%d of 10, %.0f s on average" % [wins, times / 10.0])
	game.pair_rng.seed = 3
	game.begin(2, false)
	game._enter("play")
	game.boards[1].score = 300
	game._physics_process(DT)
	ok("the rival's points can't end the second go", game.mode == "play")
	game.boards[1].phase = "over"
	game._physics_process(DT)
	ok("a rival who overflows sits out", game.stun > 0.0)
	for i in 260:
		game._physics_process(DT)
	ok("and comes back", game.stun <= 0.0 and game.boards[1].phase != "over")
	game.boards[0].pending = 0
	game.boards[0].phase = "wait"
	for i in 60 * 12:
		game._physics_process(DT)
	ok("junk keeps coming in the second go", game.boards[0].pending >= 2)
	game.boards[0].score = 300
	game._physics_process(DT)
	for i in 120:
		game._physics_process(DT)
	ok("winning the second go gives a crown piece", game.crown)
	await get_tree().process_frame


func _event(e: InputEvent, frames := 3) -> void:
	Input.parse_input_event(e)
	for i in frames:
		await get_tree().physics_frame


func _tap(button: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		await _event(e)


func _stick(axis: int, value: float, frames: int) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	await _event(e, frames)


## Real controller events, from the menu into a game.
func _buttons() -> void:
	game.testing = false
	game._enter("menu")
	game.row = 0
	game.losses = [0, 0, 0]
	game.learned = false
	await _tap(JOY_BUTTON_DPAD_DOWN)
	await _tap(JOY_BUTTON_A)
	ok("the second go is shut at first", game.mode == "menu" and game.row == 1)
	await _tap(JOY_BUTTON_DPAD_UP)
	await _tap(JOY_BUTTON_A)
	ok("A starts the first go", game.mode == "talk")
	for i in 20:
		if game.mode == "talk":
			await _tap(JOY_BUTTON_A)
	for i in 130:
		await get_tree().physics_frame
	var b: Board = game.boards[0]
	ok("play starts after the talk and the count", game.mode == "play" and b.phase == "fall")
	b.fall_time = 9.0
	await _tap(JOY_BUTTON_A)
	ok("A turns the pair", b.side == 1, str(b.side))
	await _tap(JOY_BUTTON_B)
	ok("B turns it back", b.side == 0)
	var before := b.pair.duplicate()
	before.reverse()
	await _tap(JOY_BUTTON_X)
	ok("X flips it", b.pair == before)
	await _stick(JOY_AXIS_LEFT_X, -1.0, 4)
	ok("a stick nudge moves one step", b.at.x == 1, str(b.at))
	await _stick(JOY_AXIS_LEFT_X, -1.0, 20)
	await _stick(JOY_AXIS_LEFT_X, 0.0, 3)
	ok("holding it slides to the wall", b.at.x == 0)
	var y := b.at.y
	await _stick(JOY_AXIS_LEFT_Y, 1.0, 12)
	await _stick(JOY_AXIS_LEFT_Y, 0.0, 3)
	ok("down falls faster", b.at.y >= y + 3, "%d to %d" % [y, b.at.y])
	await _tap(JOY_BUTTON_START)
	ok("Menu pauses", game.paused)
	await _tap(JOY_BUTTON_START)
	ok("and resumes", not game.paused)
	var n := b.pair_i
	await _tap(JOY_BUTTON_Y)
	ok("Y drops it", b.phase != "fall" or b.pair_i > n)
	game.testing = true


# --- Pictures ---

func _snap(file: String) -> void:
	game.queue_redraw()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://shots")
	get_viewport().get_texture().get_image().save_png("user://shots/" + file + ".png")


func _shots() -> void:
	game.set_physics_process(false)
	await _snap("1-menu")
	game.pair_rng.seed = 11
	game.begin(1)
	game.dialogue.shown = 999.0
	game.dialogue.queue_redraw()
	await _snap("2-talk")
	game.dialogue.close()
	game.pair_rng.seed = 11
	_play(1, 1.1, 0.45, 60.0)
	await _snap("3-play")
	# Then wait for a bomb to go off on Dani's side.
	var brain := Rival.new()
	brain.board = game.boards[0]
	brain.slips = 0.3
	for i in 60 * 120:
		game.test_input = brain.step(DT)
		game._physics_process(DT)
		if game.mode != "play" or (game.boards[0].phase == "flash" and not game.boards[0].blasts.is_empty() and game.boards[0].flash_t < 0.2):
			break
	await _snap("4-bomb")
	game.go = 1
	game.won = true
	game._after_end()
	game.mode_t = 1.5
	await _snap("5-inferno")
	game.go = 2
	game._after_end()
	game.mode_t = 1.5
	await _snap("6-crown")
	game._enter("menu")
	game.panel.open()
	await _snap("7-tuning")
	game.panel.close()
	game.begin(1, false)
	game.paused = true
	await _snap("8-pause")
	print("Saved to " + ProjectSettings.globalize_path("user://shots"))
