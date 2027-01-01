extends Node2D
## The Shatter Shot mini-game.
## This is Shatter Shot 3 without its title screen and talking. challenges.gd starts it with
## begin() and gives out the prize.
## First try: race Rime. Both tilt the same board, first to fill every hole wins the round.
## Best of three. Round 1 is always the same board, later rounds take turns with four others.
## Second try, once the race is won: no rival, two harder boards, and one clock for both.

signal finished(won: bool)
signal left                      # given up from the pause screen

const F = preload("res://scripts/shatter/tilt_tuning.gd")
const Board = preload("res://scripts/shatter/tilt_board.gd")
const Rival = preload("res://scripts/shatter/tilt_rival.gd")
const View = preload("res://scripts/shatter/board_view.gd")
const Hud = preload("res://scripts/shatter/hud_layer.gd")
const Panel_ = preload("res://scripts/shatter/tuning_panel.gd")
const Sfx = preload("res://scripts/sfx.gd")

var mode := "wait"               # wait, count, play, end
var kind := "race"               # race or clock
var turn := 0                    # which rotating board comes next
var losses := 0                  # race losses in a row
var wins := 0
var rival_wins := 0
var clock_board := 0             # 0 or 1: which board of the second try
var spent_before := 0.0          # seconds used on the board before it
var won := false
var banner := ""
var wait_t := 0.0
var clock_t := 0.0
var paused := false

var mine: RefCounted
var theirs: RefCounted
var rival: RefCounted
var my_view: Node2D
var their_view: Node2D
var hud: Control
var panel: Control
var sfx: Node
var autoplay: RefCounted         # the checks can play for the player
var auto_skill := -1.0
var seed_n := -1


func _ready() -> void:
	F.load_saved()
	sfx = Sfx.new()
	add_child(sfx)
	my_view = View.new()
	add_child(my_view)
	their_view = View.new()
	their_view.trim = Color("5fb8b0")
	their_view.orb_tint = Color("9a6ff0")
	add_child(their_view)
	var layer := CanvasLayer.new()
	layer.layer = get_parent().layer + 1
	add_child(layer)
	hud = Hud.new()
	hud.game = self
	layer.add_child(hud)
	panel = Panel_.new()
	panel.arena = self
	layer.add_child(panel)
	_boards("race")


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
	if Input.is_action_just_pressed("tuning") and mode != "wait":
		panel.open()
		return
	if paused:
		if Input.is_action_just_pressed("pause"):
			paused = false
		elif Input.is_action_just_pressed("spell"):
			paused = false
			mode = "wait"
			left.emit()
		return
	match mode:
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


func begin(what: String) -> void:
	kind = what
	wins = 0
	rival_wins = 0
	clock_board = 0
	spent_before = 0.0
	_boards(kind)
	_count()


## From the sliders' "start over".
func start_over() -> void:
	paused = false
	begin(kind)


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
	mode = "wait"
	finished.emit(won)


func face() -> String:
	if mode == "end":
		return "A_happy" if won else "A_worried"
	return "A_determined"


func rime_face() -> String:
	if mode == "end":
		return "S2_worried" if won else "S2_happy"
	return "S2"
