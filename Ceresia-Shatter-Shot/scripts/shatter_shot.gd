extends Node2D
## The Shatter Shot mini-game.
## First try: race a searcher. Both tilt the same board, first to fill every hole wins the round.
## Best of three. Round 1 is always the same board, later rounds take turns with four others.
## Second try, once the race is won: no rival, two harder boards, and one clock for both.

const F = preload("res://scripts/tilt_tuning.gd")
const Board = preload("res://scripts/tilt_board.gd")
const Rival = preload("res://scripts/tilt_rival.gd")
const View = preload("res://scripts/board_view.gd")
const Hud = preload("res://scripts/hud_layer.gd")
const Dialogue = preload("res://scripts/dialogue.gd")
const Panel_ = preload("res://scripts/tuning_panel.gd")
const Sfx = preload("res://scripts/sfx.gd")

const BUILD := "Shatter Shot 3"
const PROGRESS := "user://shatter_shot_progress.json"

var mode := "title"              # title, talk, count, play, end, card
var kind := "race"               # race or clock
var pick := 0
var save := {"learned": false, "crown": false}
var turn := 0                    # which rotating board comes next
var test_open := false           # the second try was opened by hand for testing
var losses := 0                  # race losses in a row
var wins := 0
var rival_wins := 0
var clock_board := 0             # 0 or 1: which board of the second try
var spent_before := 0.0          # seconds used on the board before it
var won := false
var first_time := false
var banner := ""
var wait_t := 0.0
var clock_t := 0.0
var paused := false
var after_talk := ""

var mine: RefCounted
var theirs: RefCounted
var rival: RefCounted
var my_view: Node2D
var their_view: Node2D
var hud: Control
var dialogue: Control
var panel: Control
var sfx: Node
var autoplay: RefCounted         # the checks can play for the player
var auto_skill := -1.0
var seed_n := -1


func _ready() -> void:
	get_window().title = "Ceresia - " + BUILD
	var args := OS.get_cmdline_user_args()
	var testing := args.has("--selftest") or args.has("--shots")
	F.keep = not testing
	F.load_saved()
	_setup_input()
	sfx = Sfx.new()
	add_child(sfx)
	my_view = View.new()
	add_child(my_view)
	their_view = View.new()
	their_view.trim = Color("5fb8b0")
	their_view.orb_tint = Color("9a6ff0")
	add_child(their_view)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.game = self
	layer.add_child(hud)
	dialogue = Dialogue.new()
	dialogue.sfx = sfx
	layer.add_child(dialogue)
	panel = Panel_.new()
	panel.arena = self
	layer.add_child(panel)
	if not testing:
		_load_progress()
	to_title()
	if testing:
		var checks: Node = load("res://scripts/shatter_checks.gd").new()
		checks.game = self
		add_child(checks)


func _draw() -> void:
	var view := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, view), Color("243056"))
	for i in 9:
		draw_circle(Vector2(30 + i * 53, 250 + (i % 3) * 8), 46, Color("1c2647"))
	for i in 26:
		draw_circle(Vector2(fmod(i * 97.0, view.x), fmod(i * 53.0, 210.0)), 1.0 + i % 2, Color(0.8, 0.93, 1, 0.25))


func _physics_process(dt: float) -> void:
	clock_t += dt
	_step(dt)
	hud.queue_redraw()


func _step(dt: float) -> void:
	if panel.active:
		panel.step(dt)
		return
	if Input.is_action_just_pressed("tuning") and not dialogue.active:
		panel.open()
		return
	if paused:
		if Input.is_action_just_pressed("pause"):
			paused = false
		elif Input.is_action_just_pressed("spell"):
			to_title()
		return
	match mode:
		"title":
			_title()
		"talk":
			dialogue.step(dt)
			if not dialogue.active:
				_talk_done()
		"count":
			if Input.is_action_just_pressed("pause"):
				paused = true
				return
			var before := ceili(wait_t)
			wait_t -= dt
			if ceili(wait_t) != before:
				sfx.play("tick" if wait_t > 0.0 else "ready")
			if wait_t <= 0.0:
				mode = "play"
		"play":
			if Input.is_action_just_pressed("pause"):
				paused = true
				return
			_play(dt)
		"end":
			my_view.step(dt)
			their_view.step(dt)
			wait_t -= dt
			if wait_t <= 0.0:
				_end_done()
		"card":
			if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("attack"):
				begin(kind, false)
			elif Input.is_action_just_pressed("spell"):
				to_title()


func _title() -> void:
	if Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("move_down"):
		pick = 1 - pick
		sfx.play("tick")
	if Input.is_action_just_pressed("swap"):
		test_open = true
		sfx.play("swap")
	if Input.is_action_just_pressed("restart"):
		save = {"learned": false, "crown": false}
		test_open = false
		losses = 0
		_save_progress()
		sfx.play("deny")
	if Input.is_action_just_pressed("advance"):
		if pick == 1 and not clock_open():
			sfx.play("deny")
		else:
			begin("race" if pick == 0 else "clock", true)


func clock_open() -> bool:
	return save["learned"] or test_open


func to_title() -> void:
	mode = "title"
	paused = false
	clock_board = 0
	spent_before = 0.0
	wins = 0
	rival_wins = 0
	_boards("race")


## Starts a try. With `talk`, the searchers speak first.
func begin(what: String, talk: bool) -> void:
	kind = what
	pick = 0 if what == "race" else 1
	wins = 0
	rival_wins = 0
	clock_board = 0
	spent_before = 0.0
	_boards(kind)
	if talk:
		_talk(kind + "_intro", "count")
	else:
		_count()


## From the sliders' "start over".
func start_over() -> void:
	paused = false
	if mode in ["count", "play", "end", "card"]:
		begin(kind, false)


## Seconds used so far, over both boards of the second try.
func spent() -> float:
	return spent_before + mine.time


func round_now() -> int:
	return wins + rival_wins + 1


func _boards(what: String) -> void:
	kind = what
	var layout := what
	if what == "clock" and clock_board == 1:
		layout = "clock2"
	if what == "race" and round_now() > 1:
		layout = Board.ROTATION[turn % Board.ROTATION.size()]
		turn += 1
		_save_progress()
	mine = Board.new(layout)
	autoplay = Rival.new(mine, auto_skill, seed_n) if auto_skill >= 0.0 else null
	my_view.show_board(mine)
	theirs = null
	rival = null
	their_view.visible = what == "race"
	my_view.position = Vector2(116, 150) if what == "race" else Vector2(240, 150)
	if what == "race":
		theirs = Board.new(layout)
		rival = Rival.new(theirs, rival_skill(), seed_n)
		their_view.position = Vector2(364, 150)
		their_view.show_board(theirs)


## The rival drops a little after every loss past the first few in a row.
func rival_skill() -> float:
	var over := maxi(losses - int(F.n("ease_after")) + 1, 0)
	return maxf(F.n("skill") - over * F.n("ease_step"), minf(-0.5, F.n("skill")))


func _count() -> void:
	mode = "count"
	wait_t = 3.0
	sfx.play("tick")


func _play(dt: float) -> void:
	var stick := Input.get_vector("move_left", "move_right", "move_up", "move_down", 0.12)
	if autoplay:
		stick = autoplay.think(dt)
	mine.step(dt, stick)
	_events(mine, my_view, "drop")
	my_view.step(dt)
	if kind == "race":
		theirs.step(dt, rival.think(dt))
		_events(theirs, their_view, "rival_drop")
		their_view.step(dt)
	# A dead heat goes to the player.
	if mine.done():
		_finish(true)
	elif kind == "race" and theirs.done():
		_finish(false)
	elif kind == "clock" and spent() >= F.n("clock"):
		_finish(false)


func _events(b: RefCounted, view: Node2D, drop_sound: String) -> void:
	for e in b.events:
		if e[0] == "drop":
			view.sparks.append([e[1], 0.45])
			sfx.play(drop_sound)
		elif b == mine:
			sfx.play("knock")
	b.events.clear()


func _finish(player_won: bool) -> void:
	mode = "end"
	wait_t = 1.7
	won = player_won
	if won:
		wins += 1
		my_view.shatter()
		sfx.play("crack")
		sfx.play("solved")
	else:
		rival_wins += 1
		sfx.play("lost")
		if kind == "race":
			their_view.shatter()
	banner = "All in!" if won else "Time's up"
	if kind == "clock" and won and clock_board == 0:
		banner = "One more!"
		wait_t = 1.0
	if kind == "race" and F.n("race_wins") > 1.0:
		banner = "Round won!" if won else "Round lost"


func _end_done() -> void:
	if kind == "clock" and won and clock_board == 0:
		# The clock waits while the next board comes up.
		spent_before = mine.time
		clock_board = 1
		_boards(kind)
		_count()
		wait_t = 1.5
		return
	var need := int(F.n("race_wins"))
	if kind == "race" and maxi(wins, rival_wins) < need:
		_boards(kind)
		_count()
		return
	first_time = false
	if won:
		var prize := "learned" if kind == "race" else "crown"
		first_time = not save[prize]
		save[prize] = true
		_save_progress()
	var line := kind + ("_won" if won else "_lost")
	if kind == "race":
		var before := rival_skill()
		losses = 0 if won else losses + 1
		if not won and rival_skill() < before:
			line = "race_eased"
	_talk(line, "card")


func _talk(conversation: String, then: String) -> void:
	after_talk = then
	mode = "talk"
	dialogue.open(conversation, "angela")


func _talk_done() -> void:
	if after_talk == "count":
		_count()
	else:
		mode = "card"
		if won:
			sfx.play("upgrade")


func face() -> String:
	if mode in ["end", "card"] or (mode == "talk" and after_talk == "card"):
		return "A_happy" if won else "A_worried"
	return "A_determined"


func _load_progress() -> void:
	if FileAccess.file_exists(PROGRESS):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PROGRESS))
		if data is Dictionary:
			for key in save:
				save[key] = bool(data.get(key, false))
			turn = int(data.get("turn", 0))


func _save_progress() -> void:
	if not F.keep:
		return
	var f := FileAccess.open(PROGRESS, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(save.merged({"turn": turn})))


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _setup_input() -> void:
	_bind("move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_bind("move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_bind("move_up", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], JOY_AXIS_LEFT_Y, -1.0)
	_bind("move_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	_bind("attack", [KEY_J, KEY_X], [JOY_BUTTON_X])
	_bind("spell", [KEY_K], [JOY_BUTTON_B])
	_bind("jump", [KEY_SPACE], [JOY_BUTTON_A])
	_bind("swap", [KEY_L], [JOY_BUTTON_Y])
	_bind("spell_prev", [KEY_Q], [JOY_BUTTON_LEFT_SHOULDER])
	_bind("spell_next", [KEY_E], [JOY_BUTTON_RIGHT_SHOULDER])
	_bind("pause", [KEY_ESCAPE, KEY_ENTER], [JOY_BUTTON_START])
	_bind("restart", [KEY_BACKSPACE], [])
	_bind("tuning", [KEY_F1], [JOY_BUTTON_BACK])
	_bind("advance", [KEY_X, KEY_J, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE], [JOY_BUTTON_X, JOY_BUTTON_A])


func _bind(action: String, keys: Array, buttons: Array, axis := -1, axis_value := 0.0) -> void:
	# The boards read the stick with their own small dead zone; menus use this one.
	InputMap.add_action(action, 0.5)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)
	for b in buttons:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.device = -1
		InputMap.action_add_event(action, e)
	if axis >= 0:
		var e := InputEventJoypadMotion.new()
		e.axis = axis as JoyAxis
		e.axis_value = axis_value
		e.device = -1
		InputMap.action_add_event(action, e)
