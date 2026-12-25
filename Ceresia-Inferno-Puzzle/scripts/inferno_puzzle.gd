extends Node2D
## The Inferno mini-game: a matching puzzle against a searcher.
## First go: reach 100 points before the rival, and Dani learns Inferno.
## Second go: last until 300 points while it speeds up, for a crown piece.
## Runs on its own here. The full game can add this scene and listen to `finished`.

signal finished(go: int, won: bool)

const F = preload("res://scripts/puzzle_tuning.gd")
const Board = preload("res://scripts/puzzle_board.gd")
const Rival = preload("res://scripts/puzzle_rival.gd")
const Blocks = preload("res://scripts/block_art.gd")
const Dialogue = preload("res://scripts/dialogue.gd")
const Portraits = preload("res://scripts/portraits.gd")
const Sliders = preload("res://scripts/puzzle_panel.gd")
const Sfx = preload("res://scripts/sfx.gd")
const Checks = preload("res://scripts/puzzle_checks.gd")

const BUILD := "Inferno Puzzle 1"
const CELL := 20.0
const ORIGIN := [Vector2(30, 40), Vector2(330, 40)]    # top left of each board, at the rim
const BOARD_SIZE := Vector2(Board.W * CELL, (Board.H - Board.HIDDEN) * CELL)
const EDGE := Color("f3c64a")
const FILL := Color("2d3050")
const DARK := Color("1d1a2b")
const SOFT_TEXT := Color("cfd6e4")
const REPEAT_DELAY := 0.19
const REPEAT_RATE := 0.055
const THROW := 2                      # junk blocks in each of the second go's steady throws
const STUN := 4.0                     # the rival's time out after overflowing

var mode := "menu"                    # menu, talk, count, play, end, prize
var after_talk := ""
var go := 1
var won := false
var learned := false                  # Inferno
var crown := false
var losses := [0, 0, 0]               # by go
var row := 0
var paused := false
var clock := 0.0
var play_time := 0.0
var mode_t := 0.0
var goal := 100

var boards: Array = []
var rival: Rival
var stun := 0.0
var throw_t := 0.0
var pairs: Array = []
var pair_rng := RandomNumberGenerator.new()
var hold_dir := 0
var hold_t := 0.0
var soft_ready := true                # down must be let go between pairs
var last_pair := 0

var bits: Array = []                  # flying pieces
var labels: Array = []                # floating points
var shake := 0.0
var testing := false                  # the checks press the buttons
var test_input := {}

var ui: Control
var dialogue: Control
var panel: Control
var sfx: Node


func _ready() -> void:
	_setup_input()
	get_window().title = "Ceresia - " + BUILD
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pair_rng.randomize()
	sfx = Sfx.new()
	add_child(sfx)
	var layer := CanvasLayer.new()
	add_child(layer)
	dialogue = Dialogue.new()
	dialogue.sfx = sfx
	layer.add_child(dialogue)
	panel = Sliders.new()
	panel.sfx = sfx
	layer.add_child(panel)
	_new_boards()
	var args := OS.get_cmdline_user_args()
	if args.has("--inferno-selftest") or args.has("--shots"):
		testing = true
		var c: Node = Checks.new()
		c.game = self
		add_child(c)
	else:
		F.restore()


func _setup_input() -> void:
	var keys := {
		"left": [[KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT]],
		"right": [[KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT]],
		"up": [[KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP]],
		"down": [[KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN]],
		"turn": [[KEY_SPACE], [JOY_BUTTON_A]],
		"turn_back": [[KEY_K], [JOY_BUTTON_B]],
		"flip": [[KEY_J], [JOY_BUTTON_X]],
		"drop": [[KEY_L], [JOY_BUTTON_Y]],
		"advance": [[KEY_SPACE, KEY_ENTER, KEY_E], [JOY_BUTTON_A]],
		"back": [[KEY_K], [JOY_BUTTON_B]],
		"pause": [[KEY_ESCAPE], [JOY_BUTTON_START]],
		"tuning": [[KEY_F1, KEY_BACKSPACE], [JOY_BUTTON_BACK]],
	}
	for action in keys:
		if InputMap.has_action(action):
			InputMap.erase_action(action)
		InputMap.add_action(action, 0.5)
		for k in keys[action][0]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(action, e)
		for b in keys[action][1]:
			var e := InputEventJoypadButton.new()
			e.button_index = b
			e.device = -1
			InputMap.action_add_event(action, e)
	for stick in [["left", JOY_AXIS_LEFT_X, -1.0], ["right", JOY_AXIS_LEFT_X, 1.0], ["up", JOY_AXIS_LEFT_Y, -1.0], ["down", JOY_AXIS_LEFT_Y, 1.0]]:
		var e := InputEventJoypadMotion.new()
		e.axis = stick[1]
		e.axis_value = stick[2]
		e.device = -1
		InputMap.action_add_event(stick[0], e)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "play" and not testing:
		paused = true


# --- Setting up a round ---

## Both boards get the same pairs in the same order, so luck is shared.
func _pair(i: int) -> Array:
	while pairs.size() <= i:
		var p := [pair_rng.randi_range(0, Board.SHAPES - 1), pair_rng.randi_range(0, Board.SHAPES - 1)]
		if pairs.size() >= 3 and pair_rng.randf() * 100.0 < F.n("bomb_chance"):
			p[pair_rng.randi_range(0, 1)] = Board.BOMB
		pairs.append(p)
	return pairs[i]


func _new_boards() -> void:
	pairs = []
	boards = []
	for i in 2:
		var b := Board.new()
		b.supply = _pair
		b.rng.seed = pair_rng.randi()
		b.fall_time = F.n("fall_start")
		boards.append(b)
	rival = Rival.new()
	rival.board = boards[1]
	rival.rng.seed = pair_rng.randi()
	stun = 0.0
	throw_t = 0.0
	play_time = 0.0
	last_pair = 0
	hold_dir = 0
	bits = []
	labels = []


## How many times the rival has eased off. Only the first go does this, since it opens a dungeon.
func easing() -> int:
	return clampi(losses[1] - int(F.n("ease_after")) + 1, 0, 3) if go == 1 else 0


func begin(which: int, talk := true) -> void:
	go = which
	goal = int(F.n("goal_%d" % go))
	_new_boards()
	var e := easing()
	rival.speed = 1.0 / (1.0 + e * F.n("ease_slow") / 100.0)
	rival.slips = minf(0.9, F.n("rival_slips") / 100.0 + e * 0.12)
	if go == 2:
		rival.speed *= F.n("rival_hard")
	if talk and losses[go] == 0:
		_talk("intro_%d" % go, "count")
	else:
		_enter("count")


func _enter(next: String) -> void:
	mode = next
	mode_t = 0.0
	if mode == "play":
		for b in boards:
			b.start()
		sfx.play("ready")


func _talk(what: String, next: String) -> void:
	after_talk = next
	if dialogue.open(what, "dani"):
		_enter("talk")
	else:
		_enter(next)


func _finish(victory: bool) -> void:
	won = victory
	_enter("end")
	if won:
		sfx.play("solved")
	else:
		losses[go] += 1
		sfx.play("hurt")


# --- Every frame ---

func _physics_process(dt: float) -> void:
	clock += dt
	if panel.active:
		panel.step(dt)
		return
	if paused:
		_step_pause()
		queue_redraw()
		return
	mode_t += dt
	_step_effects(dt)
	match mode:
		"menu":
			_step_menu()
		"talk":
			dialogue.step(dt)
			if not dialogue.active:
				_enter(after_talk)
		"count":
			if _pressed("pause"):
				paused = true
			if int(mode_t / 0.6) != int((mode_t - dt) / 0.6) and mode_t < 1.7:
				sfx.play("tick")
			if mode_t >= 1.8:
				_enter("play")
		"play":
			if _pressed("pause"):
				paused = true
			else:
				_step_play(dt)
		"end":
			if mode_t > 1.6:
				_after_end()
		"prize":
			if mode_t > 0.8 and _pressed("advance"):
				_talk("win_%d" % go, "menu")
	queue_redraw()


func _pressed(action: String) -> bool:
	return Input.is_action_just_pressed(action)


func _step_menu() -> void:
	if _pressed("tuning"):
		panel.open()
	elif _pressed("up") or _pressed("down"):
		row = 1 - row
		sfx.play("tick")
	elif _pressed("drop") and not learned:
		learned = true               # test shortcut, so the second go can be tried right away
		sfx.play("swap")
	elif _pressed("advance"):
		if row == 1 and not learned:
			sfx.play("deny")
		else:
			sfx.play("swap")
			begin(row + 1)


func _step_pause() -> void:
	if _pressed("pause") or _pressed("advance"):
		paused = false
	elif _pressed("flip"):
		paused = false
		begin(go, false)
	elif _pressed("back"):
		paused = false
		_enter("menu")


func _after_end() -> void:
	finished.emit(go, won)
	row = go - 1
	if not won:
		_talk("lose_%d" % go, "menu")
		return
	if go == 1:
		learned = true
		row = 1
	else:
		crown = true
	sfx.play("upgrade")
	_enter("prize")


func _step_play(dt: float) -> void:
	play_time += dt
	var me: Board = boards[0]
	var them: Board = boards[1]
	var ramp := clampf(me.score / float(goal), 0.0, 1.0)
	if go == 2:
		# Waiting around doesn't help: it speeds up with time as well, and junk keeps coming.
		ramp = maxf(ramp, minf(1.0, play_time / F.n("ramp_2")))
		throw_t += dt
		if throw_t >= F.n("throw_2"):
			throw_t = 0.0
			me.pending += THROW
	me.fall_time = lerpf(F.n("fall_start"), F.n("fall_end_%d" % go), ramp)
	them.fall_time = F.n("fall_start")
	me.step(dt, test_input if testing else _player_input(dt))
	if stun > 0.0:
		stun -= dt
		if stun <= 0.0:
			them.clear()
			them.start()
	else:
		them.step(dt, rival.step(dt))
	for i in 2:
		boards[1 - i].pending += boards[i].attack
		boards[i].attack = 0
		_show_events(i)
	if me.score >= goal:
		_finish(true)
	elif me.phase == "over":
		_finish(false)
	elif go == 1 and them.score >= goal:
		_finish(false)
	elif them.phase == "over" and stun <= 0.0:
		stun = STUN


func _player_input(dt: float) -> Dictionary:
	var me: Board = boards[0]
	if me.pair_i != last_pair:
		last_pair = me.pair_i
		soft_ready = not Input.is_action_pressed("down")
	var down := Input.get_action_strength("down")
	var side := Input.get_axis("left", "right")
	if down < 0.5:
		soft_ready = true
	# A stick pushed mostly sideways shouldn't also drop the pair, and the other way round.
	var dir := 0
	if absf(side) >= 0.5 and absf(side) >= down * 0.8:
		dir = 1 if side > 0.0 else -1
	var move := 0
	if dir != hold_dir:
		hold_dir = dir
		hold_t = REPEAT_DELAY
		move = dir
	elif dir != 0:
		hold_t -= dt
		if hold_t <= 0.0:
			hold_t += REPEAT_RATE
			move = dir
	return {
		"move": move,
		"turn": int(_pressed("turn")) - int(_pressed("turn_back")),
		"flip": _pressed("flip"),
		"hard": _pressed("drop"),
		"soft": soft_ready and down >= 0.5 and down > absf(side),
	}


# --- Sounds and effects ---

func cell_at(i: int, c: Vector2) -> Vector2:
	return ORIGIN[i] + (c - Vector2(0, Board.HIDDEN)) * CELL


func _show_events(i: int) -> void:
	for e in boards[i].events:
		var mine: bool = i == 0
		match e["kind"]:
			"turn", "move":
				if mine:
					sfx.play("tick")
			"land":
				if mine:
					sfx.play("hit")
			"match":
				if mine:
					sfx.play("coin" if e["chain"] == 1 else "ready")
			"junk":
				sfx.play("slam")
				if mine:
					shake = 4.0
			"over":
				sfx.play("splat")
			"clear":
				var middle := Vector2.ZERO
				for k in e["cells"].size():
					var c: int = e["cells"][k]
					var p := cell_at(i, Vector2(c % Board.W, c / Board.W)) + Vector2(CELL, CELL) / 2.0
					middle += p / e["cells"].size()
					for n in 4:
						bits.append({"at": p, "v": Vector2(randf_range(-70, 70), randf_range(-110, 10)), "t": 0.5, "c": Blocks.TILE[e["kinds"][k]].lightened(0.25)})
				var text := "+%d" % e["points"]
				if e["chain"] > 1:
					text = "Chain x%d  " % e["chain"] + text
				labels.append({"at": middle, "text": text, "t": 1.1, "big": e["chain"] > 1})
				if not e["blasts"].is_empty():
					sfx.play("fire")
					shake = 7.0 if mine else 3.0
				elif mine:
					sfx.play("heal")
	boards[i].events.clear()


func _step_effects(dt: float) -> void:
	shake = maxf(0.0, shake - dt * 18.0)
	position = Vector2(randf_range(-shake, shake), randf_range(-shake, shake)) * 0.5
	for b in bits:
		b["t"] -= dt
		b["v"].y += 320.0 * dt
		b["at"] += b["v"] * dt
	bits = bits.filter(func(b): return b["t"] > 0.0)
	for l in labels:
		l["t"] -= dt
		l["at"].y -= 16.0 * dt
	labels = labels.filter(func(l): return l["t"] > 0.0)


# --- Drawing ---

func _draw() -> void:
	_draw_room()
	if mode == "menu":
		_draw_menu()
		return
	for i in 2:
		_draw_board(i)
	_draw_middle()
	for b in bits:
		draw_rect(Rect2(b["at"] - Vector2(1.5, 1.5), Vector2(3, 3)), Color(b["c"], clampf(b["t"] * 4.0, 0.0, 1.0)))
	for l in labels:
		_text(l["at"] + Vector2(-60, 0), l["text"], 13 if l["big"] else 11, EDGE if l["big"] else Color.WHITE, 120)
	match mode:
		"count":
			var left := 3 - int(mode_t / 0.6)
			_text(Vector2(ORIGIN[0].x, 150), str(maxi(left, 1)), 40, EDGE, BOARD_SIZE.x)
			_text(Vector2(ORIGIN[1].x, 150), str(maxi(left, 1)), 40, EDGE, BOARD_SIZE.x)
		"end":
			_text(Vector2(0, 140), ("%d points!" % goal) if won else "Overflow!" if boards[0].phase == "over" else "The rival got there first!", 26, EDGE if won else Color("ff9a8a"), 480)
		"prize":
			_draw_prize()
	if paused:
		_draw_pause()


func _draw_room() -> void:
	draw_rect(Rect2(-10, -10, 500, 290), Color("241c2e"))
	for y in 10:
		for x in 14:
			var r := Rect2(x * 40 - 30 + (y % 2) * 20, y * 29 - 6, 38, 27)
			draw_rect(r, Color("2d2338") if (x * 7 + y * 3) % 5 else Color("33283f"))
	# Embers drift up behind the boards.
	for i in 16:
		var t := fposmod(clock * (0.06 + 0.01 * (i % 5)) + i * 0.37, 1.0)
		var at := Vector2(fposmod(i * 97.0, 480.0) + sin(clock + i) * 6.0, 275.0 - t * 290.0)
		draw_circle(at, 1.2 + (i % 3) * 0.5, Color(1.0, 0.55, 0.2, 0.5 * (1.0 - t)))


func _draw_board(i: int) -> void:
	var b: Board = boards[i]
	var o: Vector2 = ORIGIN[i]
	var danger: bool = b.height() >= Board.H - Board.HIDDEN - 2
	var edge := EDGE if i == 0 else Color("b5523f")
	if danger and fmod(clock, 0.5) < 0.25:
		edge = Color("ff5a4a")
	draw_rect(Rect2(o, BOARD_SIZE).grow(4), DARK)
	draw_rect(Rect2(o, BOARD_SIZE).grow(3), edge)
	draw_rect(Rect2(o, BOARD_SIZE).grow(1), DARK)
	for x in Board.W:
		draw_rect(Rect2(o + Vector2(x * CELL, 0), Vector2(CELL, BOARD_SIZE.y)), Color("1f2136") if x % 2 else Color("252842"))
	for x in range(6, int(BOARD_SIZE.x), 12):
		draw_line(o + Vector2(x - 3, 0), o + Vector2(x + 3, 0), Color(1, 0.35, 0.3, 0.8), 1.5)

	for y in Board.H:
		for x in Board.W:
			var c := Board.idx(x, y)
			if b.cells[c] == Board.EMPTY:
				continue
			var glow := 0.0
			if b.phase == "flash" and b.gone.has(c):
				glow = 0.35 + 0.35 * sin(b.flash_t * 45.0)
			Blocks.block(self, Rect2(cell_at(i, Vector2(x, y - b.rise[c])), Vector2(CELL, CELL)), b.cells[c], glow, clock)
	if b.phase == "flash":
		for c in b.blasts:
			var k: float = 1.0 - b.flash_t / Board.FLASH_TIME
			var p := cell_at(i, Vector2(c % Board.W, c / Board.W)) + Vector2(CELL, CELL) / 2.0
			draw_circle(p, 34.0 * k, Color(1, 0.5, 0.15, 0.55 * (1.0 - k * 0.6)))
			draw_arc(p, 34.0 * k, 0, TAU, 28, Color("ffe27a"), 2.0)

	if b.phase == "fall":
		if i == 0:
			for l in b.landing():
				var r := Rect2(cell_at(i, Vector2(l[0])), Vector2(CELL, CELL)).grow(-2)
				if l[0].y >= Board.HIDDEN:
					draw_rect(r, Color(Blocks.TILE[l[1]].lightened(0.3), 0.8), false, 1.5)
		for n in 2:
			var c: Vector2 = b.drawn + (Vector2(Board.SIDES[b.side]) if n == 1 else Vector2.ZERO)
			Blocks.block(self, Rect2(cell_at(i, c), Vector2(CELL, CELL)), b.pair[n], 0.0, clock)

	# Junk on its way, stacked beside the board.
	for n in mini(b.pending, 12):
		Blocks.block(self, Rect2(Vector2(o.x - 18 if i == 0 else o.x + BOARD_SIZE.x + 6, 246 - n * 14), Vector2(12, 12)), Board.JUNK)
	if i == 1 and stun > 0.0:
		draw_rect(Rect2(o, BOARD_SIZE), Color(0, 0, 0, 0.6))
		_text(o + Vector2(0, 105), "Overflow!", 14, Color("ff9a8a"), BOARD_SIZE.x)
		_text(o + Vector2(0, 122), "Back in %d" % ceili(stun), 10, Color.WHITE, BOARD_SIZE.x)


func _face(r: Rect2, id: String) -> void:
	_box(r)
	var tex := Portraits.texture(id)
	if tex:
		draw_texture_rect(tex, r.grow(-2), false)
		return
	var info: Dictionary = dialogue.data["portraits"][id]
	draw_rect(r.grow(-2), Color(info["color"]))
	_text(Vector2(r.position.x, r.get_center().y + 8), info["letter"], 22, Color.WHITE, r.size.x)


func _dani_face() -> String:
	if mode == "end" or mode == "prize":
		return "D_happy" if won else "D_worried"
	if boards[0].height() >= Board.H - Board.HIDDEN - 3:
		return "D_worried"
	if boards[0].chain >= 2:
		return "D_happy"
	return "D_determined" if boards[0].score >= goal * 0.7 else "D"


func _draw_middle() -> void:
	var me: Board = boards[0]
	var them: Board = boards[1]
	_text(Vector2(160, 18), "First to %d" % goal if go == 1 else "Last until %d" % goal, 12, EDGE, 160)
	_face(Rect2(164, 28, 44, 44), _dani_face())
	_face(Rect2(272, 28, 44, 44), "S1")
	_text(Vector2(208, 54), "vs", 10, SOFT_TEXT, 64)
	_score(Vector2(164, 78), me.score, "Dani", EDGE)
	_score(Vector2(252, 78), them.score, "Searcher 1", Color("e07a5a"))

	_box(Rect2(210, 126, 60, 66))
	_text(Vector2(210, 139), "Next", 9, SOFT_TEXT, 60)
	if mode != "count":
		var next := _pair(me.pair_i)
		Blocks.block(self, Rect2(230, 145, CELL, CELL), next[1], 0.0, clock)
		Blocks.block(self, Rect2(230, 165, CELL, CELL), next[0], 0.0, clock)
	_text(Vector2(160, 210), "A / B  turn     X  flip", 9, SOFT_TEXT, 160)
	_text(Vector2(160, 223), "Down  faster     Y  drop", 9, SOFT_TEXT, 160)
	_text(Vector2(160, 243), "Cover a bomb on every side", 8, SOFT_TEXT, 160)
	_text(Vector2(160, 253), "to set it off", 8, SOFT_TEXT, 160)


func _score(at: Vector2, value: int, who: String, tint: Color) -> void:
	_box(Rect2(at, Vector2(64, 40)))
	_text(at + Vector2(0, 11), who, 8, SOFT_TEXT, 64)
	_text(at + Vector2(0, 28), str(value), 16, Color.WHITE, 64)
	draw_rect(Rect2(at + Vector2(5, 32), Vector2(54, 4)), DARK)
	draw_rect(Rect2(at + Vector2(5, 32), Vector2(54.0 * clampf(value / float(goal), 0.0, 1.0), 4)), tint)


func _draw_menu() -> void:
	for i in 7:
		Blocks.block(self, Rect2(142 + i * 28, 20 + sin(clock * 2.0 + i * 0.8) * 3.0, 24, 24), i, 0.0, clock)
	_text(Vector2(0, 74), "The Inferno puzzle", 22, EDGE, 480)
	var goes := [
		["First go: reach %d points first" % int(F.n("goal_1")), "Inferno learned" if learned else "Win to learn Inferno"],
		["Second go: last until %d points" % int(F.n("goal_2")), "Crown piece won" if crown else "Win a crown piece" if learned else "Win the first go to open this"],
	]
	for i in 2:
		var r := Rect2(100, 90 + i * 42, 280, 36)
		_box(r, EDGE if i == row else Color("5c607a"))
		var shut: bool = i == 1 and not learned
		_text(r.position + Vector2(46, 15), goes[i][0], 12, Color("8d92a8") if shut else Color.WHITE)
		_text(r.position + Vector2(46, 28), goes[i][1], 9, SOFT_TEXT)
		if i == 0:
			Blocks.flame(self, r.position + Vector2(24, 21), 0.9, clock)
		else:
			Blocks.crown_piece(self, r.position + Vector2(24, 19), 1.1)
			if shut:
				draw_rect(Rect2(r.position + Vector2(8, 4), Vector2(32, 28)), Color(0.18, 0.19, 0.31, 0.7))
	_text(Vector2(0, 190), "Touch three or more of the same shape to clear them. Chains are worth more.", 9, Color.WHITE, 480)
	_text(Vector2(0, 203), "Stick or D-pad: move     A / B: turn     X: flip     Down: faster     Y: drop", 9, SOFT_TEXT, 480)
	_text(Vector2(0, 215), "Keyboard: WASD or arrows, Space / K, J, L", 9, SOFT_TEXT, 480)
	var note := "Up / Down and A: choose     View / F1: tuning sliders"
	if not learned:
		note += "     Y / L: open the second go (test only)"
	_text(Vector2(0, 238), note, 8, SOFT_TEXT, 480)
	_text(Vector2(8, 264), "Losses in the first go: %d" % losses[1] + ("   (rival eased off x%d)" % clampi(losses[1] - int(F.n("ease_after")) + 1, 0, 3) if losses[1] >= F.n("ease_after") else ""), 8, SOFT_TEXT)
	_text(Vector2(372, 264), BUILD, 8, SOFT_TEXT, 100, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_prize() -> void:
	draw_rect(Rect2(-10, -10, 500, 290), Color(0.05, 0.03, 0.08, 0.88))
	var pop := minf(1.0, mode_t * 3.0)
	for i in 12:
		var a := i * TAU / 12.0 + clock * 0.4
		draw_colored_polygon(PackedVector2Array([Vector2(240, 105), Vector2(240, 105) + Vector2.from_angle(a - 0.09) * 90.0 * pop, Vector2(240, 105) + Vector2.from_angle(a + 0.09) * 90.0 * pop]), Color(1, 0.75, 0.3, 0.16))
	if go == 1:
		Blocks.flame(self, Vector2(240, 112), 2.6 * pop, clock)
		_text(Vector2(0, 185), "Dani learned Inferno!", 24, EDGE, 480)
	else:
		Blocks.crown_piece(self, Vector2(240, 106), 3.0 * pop)
		_text(Vector2(0, 185), "You won a crown piece!", 24, EDGE, 480)
	_text(Vector2(0, 205), "Time %d:%02d     Best chain x%d" % [int(play_time) / 60, int(play_time) % 60, boards[0].best_chain], 10, Color.WHITE, 480)
	if mode_t > 0.8:
		_text(Vector2(0, 228), "A / Space", 9, SOFT_TEXT, 480)


func _draw_pause() -> void:
	# The boards are covered so pausing can't be used to plan ahead.
	draw_rect(Rect2(-10, -10, 500, 290), Color(0.05, 0.05, 0.12, 0.96))
	_box(Rect2(130, 78, 220, 112))
	_text(Vector2(130, 100), "Paused", 16, EDGE, 220)
	_text(Vector2(130, 124), "Menu / Esc / A: keep playing", 10, Color.WHITE, 220)
	_text(Vector2(130, 142), "X / J: start this go over", 10, Color.WHITE, 220)
	_text(Vector2(130, 160), "B / K: back to the menu", 10, Color.WHITE, 220)


func _box(r: Rect2, edge := EDGE) -> void:
	draw_rect(r.grow(1.5), DARK)
	draw_rect(r, edge)
	draw_rect(r.grow(-1.5), FILL)


## With a width, the text is centered in it.
func _text(at: Vector2, line: String, size_px: int, tint: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var font := ThemeDB.fallback_font
	var how := align if width > 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	draw_string_outline(font, at, line, how, width, size_px, 3, DARK)
	draw_string(font, at, line, how, width, size_px, tint)
