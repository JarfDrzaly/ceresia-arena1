extends Node2D
## Runs the carriage ride: input, the two rides, bandits, arrows, winning and losing.

const T = preload("res://scripts/tuning.gd")
const Sfx = preload("res://scripts/sfx.gd")
const Road = preload("res://scripts/road.gd")
const Carriage = preload("res://scripts/carriage.gd")
const Bandit = preload("res://scripts/bandit.gd")
const Effect = preload("res://scripts/effect.gd")
const Hud = preload("res://scripts/hud.gd")
const Checks = preload("res://scripts/checks.gd")

const BUILD := "Carriage Ride 3"    # shown on screen and in the window title
var save_path := "user://carriage_ride.cfg"
const CARRIAGE := Vector2(215, 166)
# Where bandits hold on, measured from the carriage.
const SLOTS := [Vector2(-66, -14), Vector2(-66, 16), Vector2(-28, -24), Vector2(-28, 24), Vector2(14, -24), Vector2(14, 24), Vector2(56, -28), Vector2(56, 28)]

var phase := "title"       # title, count, ride, won or lost
var second := false        # false: first go, true: the 20 bandit go
var choice := 0
var unlocked := false
var saving := true
var paused := false
var new_unlock := false
var crown := false         # the crown piece has been won
var crown_now := false     # this ride was fast enough for it
var new_crown := false

var t_left := T.RIDE_TIME
var hp := T.CARRIAGE_HP
var beaten := 0
var count_t := 0.0
var end_t := 0.0
var spawn_t := 0.0
var traveled := 0.0
var hitstop := 0.0
var shake := 0.0

var aim := Vector2.RIGHT
var charging := false
var charge_t := 0.0
var wait_t := 0.0
var shot_log: Array = []   # used by the checks

var bandits: Array = []
var effects: Array = []
var road: Node2D
var world: Node2D
var carriage: Node2D
var fx_layer: Node2D
var hud: Control
var sfx: Node


func _ready() -> void:
	_setup_input()
	get_window().title = "Ceresia - " + BUILD
	road = Road.new()
	road.ride = self
	add_child(road)
	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)
	carriage = Carriage.new()
	carriage.ride = self
	carriage.position = CARRIAGE
	world.add_child(carriage)
	fx_layer = Node2D.new()
	add_child(fx_layer)
	sfx = Sfx.new()
	add_child(sfx)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.ride = self
	layer.add_child(hud)

	var args := OS.get_cmdline_user_args()
	if args.has("--checks") or args.has("--shots"):
		saving = false
		var c: Node = Checks.new()
		c.ride = self
		c.shots = args.has("--shots")
		add_child(c)
		return
	load_progress()
	choice = 1 if unlocked else 0


func load_progress() -> void:
	var file := ConfigFile.new()
	if file.load(save_path) == OK:
		unlocked = file.get_value("ride", "second_open", false)
		crown = file.get_value("ride", "crown", false)


func to_title() -> void:
	_clear()
	phase = "title"
	paused = false
	t_left = T.RIDE_TIME
	hp = T.CARRIAGE_HP
	choice = 1 if unlocked else 0


func start(as_second: bool) -> void:
	_clear()
	second = as_second
	phase = "count"
	paused = false
	new_unlock = false
	crown_now = false
	new_crown = false
	count_t = 3.0
	t_left = T.RIDE_TIME
	hp = T.CARRIAGE_HP
	beaten = 0
	spawn_t = T.FIRST_BANDIT
	aim = Vector2.RIGHT
	charging = false
	charge_t = 0.0
	wait_t = 0.0
	hitstop = 0.0
	shake = 0.0


func _clear() -> void:
	for x in bandits + effects:
		x.queue_free()
	bandits.clear()
	effects.clear()


func _physics_process(dt: float) -> void:
	if Input.is_action_just_pressed("restart"):
		to_title()
	match phase:
		"title":
			if Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("move_down"):
				choice = 1 - choice
				sfx.play("tick")
			if Input.is_action_just_pressed("accept"):
				if choice == 1 and not unlocked:
					sfx.play("deny")
				else:
					sfx.play("ready")
					start(choice == 1)
		"won", "lost":
			if end_t > 1.0 and Input.is_action_just_pressed("accept"):
				# A win moves on to the second go, a loss tries the same one again.
				sfx.play("ready")
				start(second or phase == "won")
				return
		_:
			if Input.is_action_just_pressed("pause"):
				paused = not paused
				sfx.play("tick")
	if not paused:
		step(dt, Input.get_vector("move_left", "move_right", "move_up", "move_down", 0.35), Input.is_action_pressed("shoot"))
	position = Vector2(randf_range(-shake, shake), randf_range(-shake, shake)).round() if not paused else Vector2.ZERO
	road.queue_redraw()
	carriage.queue_redraw()
	fx_layer.queue_redraw()
	hud.queue_redraw()


## One moment of the ride. The checks call this directly with their own aim and button.
func step(dt: float, stick: Vector2, held: bool) -> void:
	shake = move_toward(shake, 0.0, dt * 14.0)
	carriage.flash_t = maxf(0.0, carriage.flash_t - dt)
	if hitstop > 0.0:
		hitstop -= dt
		return
	if phase != "lost":
		traveled += T.SCROLL * dt
	if stick != Vector2.ZERO:
		aim = stick.normalized()
	for e in effects.duplicate():
		e.tick(dt)
		if e.dead:
			effects.erase(e)
			e.queue_free()
	match phase:
		"count":
			var before := ceili(count_t)
			count_t -= dt
			if ceili(count_t) != before:
				sfx.play("tick" if count_t > 0.0 else "ready")
			if count_t <= 0.0:
				phase = "ride"
		"ride":
			_shoot(dt, held)
			for b in bandits.duplicate():
				b.tick(dt)
			if phase != "ride":
				return
			_spawn(dt)
			var before := ceili(t_left)
			t_left = maxf(0.0, t_left - dt)
			if t_left <= 10.0 and ceili(t_left) != before and t_left > 0.0:
				sfx.play("tick")
			if t_left <= 0.0:
				_finish(not second)
		"won", "lost":
			end_t += dt


func _shoot(dt: float, held: bool) -> void:
	wait_t = maxf(0.0, wait_t - dt)
	if held:
		if not charging and wait_t <= 0.0:
			charging = true
			charge_t = 0.0
		elif charging:
			if charge_t < T.ARROW_CHARGE and charge_t + dt >= T.ARROW_CHARGE:
				sfx.play("ready")
			charge_t += dt
	elif charging:
		charging = false
		wait_t = T.SHOT_WAIT
		var count := 3 if charge_t >= T.ARROW_CHARGE else 1
		charge_t = 0.0
		shot_log.append(count)
		for i in count:
			var e := add_effect("arrow", hand())
			e.dir = aim.rotated((i - (count - 1) / 2.0) * T.ARROW_SPREAD)
			e.position += e.dir * 10.0
		sfx.play("fire")


func hand() -> Vector2:
	return CARRIAGE + Carriage.HAND


## The bandit closest to where an arrow is already heading, within `most` radians.
func best_target(from: Vector2, dir: Vector2, most: float) -> Node2D:
	var best: Node2D = null
	for b in bandits:
		var off := absf(dir.angle_to(b.body() - from))
		if off < most:
			most = off
			best = b
	return best


func _spawn(dt: float) -> void:
	var plan: Dictionary = T.SECOND if second else T.FIRST
	spawn_t -= dt
	if bandits.size() < plan["least"]:
		spawn_t = minf(spawn_t, T.REFILL)
	if spawn_t > 0.0 or bandits.size() >= plan["most"]:
		return
	var gone := T.RIDE_TIME - t_left
	spawn_t = lerpf(plan["every"][0], plan["every"][1], gone / T.RIDE_TIME) * randf_range(0.85, 1.15)
	var free := range(SLOTS.size())
	for b in bandits:
		free.erase(b.slot)
	add_bandit(free.pick_random(), gone >= plan["brutes_from"] and randf() < plan["brutes"], randf() < 0.6)


func add_bandit(slot: int, big: bool, from_left: bool) -> Node2D:
	var b: Node2D = Bandit.new()
	b.ride = self
	b.pace = (T.SECOND if second else T.FIRST)["speed"]
	b.setup(slot, big, from_left)
	world.add_child(b)
	bandits.append(b)
	return b


func add_effect(kind: String, at: Vector2) -> Node2D:
	var e: Node2D = Effect.new()
	e.ride = self
	e.kind = kind
	e.position = at
	fx_layer.add_child(e)
	effects.append(e)
	return e


func bandit_beaten(b: Node2D) -> void:
	bandits.erase(b)
	add_effect("boom", b.body())
	var f := add_effect("fallen", b.position)
	f.big = b.big
	f.coat = b.coat
	f.dir = Vector2(0, b.position.y - CARRIAGE.y)
	b.queue_free()
	sfx.play("splat")
	hitstop = 0.04
	shake = maxf(shake, 2.0)
	beaten += 1
	if second and phase == "ride" and beaten >= T.BANDIT_GOAL:
		_finish(true)


func hurt_carriage(amount: int, from: Vector2) -> void:
	if phase != "ride":
		return
	hp = maxi(0, hp - amount)
	carriage.flash_t = 0.14
	shake = 3.0
	sfx.play("slam")
	add_effect("chips", (from + CARRIAGE) / 2.0 + Vector2(0, -20))
	if hp == 0:
		_finish(false)


func _finish(won: bool) -> void:
	phase = "won" if won else "lost"
	end_t = 0.0
	charging = false
	sfx.play("upgrade" if won else "hurt")
	if won:
		for b in bandits:
			var f := add_effect("fallen", b.position)
			f.big = b.big
			f.coat = b.coat
			f.dir = Vector2(0, b.position.y - CARRIAGE.y)
			b.queue_free()
		bandits.clear()
		new_unlock = not unlocked
		unlocked = true
		crown_now = second and t_left >= T.CROWN_LEFT
		new_crown = crown_now and not crown
		crown = crown or crown_now
		if saving and (new_unlock or new_crown):
			var file := ConfigFile.new()
			file.set_value("ride", "second_open", unlocked)
			file.set_value("ride", "crown", crown)
			file.save(save_path)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _setup_input() -> void:
	_bind("move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_bind("move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_bind("move_up", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], JOY_AXIS_LEFT_Y, -1.0)
	_bind("move_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	_bind("shoot", [KEY_K, KEY_J, KEY_X], [JOY_BUTTON_B, JOY_BUTTON_X])
	_bind("accept", [KEY_SPACE, KEY_ENTER, KEY_K, KEY_J], [JOY_BUTTON_A])
	_bind("pause", [KEY_ESCAPE], [JOY_BUTTON_START])
	_bind("restart", [KEY_BACKSPACE], [JOY_BUTTON_BACK])


func _bind(action: String, keys: Array, buttons: Array, axis := -1, axis_value := 0.0) -> void:
	InputMap.add_action(action, 0.3)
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
