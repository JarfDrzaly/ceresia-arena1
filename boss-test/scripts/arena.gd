extends Node2D
## Runs the whole test: input map, heroes, slimes, upgrades, camera, pause.
## Everything is ticked from here so pausing and hit-stop stay in one place.

const T = preload("res://scripts/tuning.gd")
const Hero = preload("res://scripts/hero.gd")
const Slime = preload("res://scripts/slime.gd")
const Fx = preload("res://scripts/fx.gd")
const Pickup = preload("res://scripts/pickup.gd")
const Hud = preload("res://scripts/hud.gd")
const Ground = preload("res://scripts/ground.gd")
const Sfx = preload("res://scripts/sfx.gd")
const SelfTest = preload("res://scripts/selftest.gd")
const Dialogue = preload("res://scripts/dialogue.gd")
const Npc = preload("res://scripts/npc.gd")
const ToolDisplay = preload("res://scripts/tool_display.gd")
const LiveChecks = preload("res://scripts/live_tool_checks.gd")


const SIZE := Vector2(640, 384)
const WALL := 18.0
const ROCKS := [Vector3(150, 130, 14), Vector3(490, 130, 14), Vector3(150, 290, 14), Vector3(490, 290, 14)]
const SLIME_HOME := Vector2(420, 210)
const HERO_HOME := Vector2(240, 210)

# Set by the cave before _ready. The defaults are the Arena2.5 test field.
var build := "Arena2.5 field"   # shown on screen and in the window title
var area := SIZE
var rocks: Array = ROCKS
var has_people := true
var can_add_slimes := true
var pickup_spots := [Vector2(270, 108), Vector2(320, 108), Vector2(370, 108)]

var heroes: Array = []
var lead_i := 0
var slimes: Array = []
var effects: Array = []
var pickups: Array = []
var npcs: Array = []
var talk_target: Node2D = null   # the NPC the lead can talk to right now
var rank := 1
var paused := false
var show_damage := true
var hitstop := 0.0
var shake := 0.0
var star_t := 0.0
var respawn_t := 0.0
var defeat_t := 0.0
var cam_nudge := Vector2.ZERO
var damage_log: Array = []   # used by the self-test

var world: Node2D
var fx_layer: Node2D
var cam: Camera2D
var hud: Control
var dialogue: Control
var tool_display: Node2D
var sfx: Node


func _ready() -> void:
	_setup_input()
	get_window().title = "Ceresia - " + build
	add_child(_make_ground())
	tool_display = _make_tools()
	tool_display.arena = self
	add_child(tool_display)
	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)
	fx_layer = Node2D.new()
	add_child(fx_layer)
	cam = Camera2D.new()
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(SIZE.x)
	cam.limit_bottom = int(SIZE.y)
	cam.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 7.0
	add_child(cam)
	sfx = Sfx.new()
	add_child(sfx)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.arena = self
	layer.add_child(hud)
	dialogue = Dialogue.new()
	dialogue.sfx = sfx
	layer.add_child(dialogue)

	for info in (dialogue.data.get("npcs", []) if has_people else []):
		var n: Node2D = Npc.new()
		n.arena = self
		n.setup(info)
		world.add_child(n)
		npcs.append(n)
	for who in ["dani", "angela"]:
		var h: Node2D = Hero.new()
		h.arena = self
		h.who = who
		world.add_child(h)
		heroes.append(h)
	for i in 3:
		var pk: Node2D = Pickup.new()
		pk.arena = self
		pk.kind = ["heart", "magic", "shard"][i]
		pk.position = pickup_spots[i]
		world.add_child(pk)
		pickups.append(pk)
	reset()

	var args := OS.get_cmdline_user_args()
	if args.has("--live-tools-selftest"):
		var live := LiveChecks.new()
		live.arena = self
		add_child(live)
	if args.has("--selftest") or args.has("--shots"):
		var t: Node = SelfTest.new()
		t.arena = self
		t.shots = args.has("--shots")
		add_child(t)


func _make_ground() -> Node2D:
	return Ground.new()


func _make_tools() -> Node2D:
	return ToolDisplay.new()


## Extra HUD drawing, such as the boss bar.
func hud_extra(_hud: Control) -> void:
	pass


func _after_defeat() -> void:
	reset()


func lead() -> Node2D:
	return heroes[lead_i]


func partner() -> Node2D:
	return heroes[1 - lead_i]


## Puts the arena back to its starting state, upgrades included.
func reset() -> void:
	for s in slimes:
		s.queue_free()
	slimes.clear()
	for e in effects:
		e.queue_free()
	effects.clear()
	rank = 1
	lead_i = 0
	hitstop = 0.0
	star_t = 0.0
	respawn_t = 0.0
	defeat_t = 0.0
	cam_nudge = Vector2.ZERO
	dialogue.close()
	tool_display.reset()
	talk_target = null
	heroes[0].restart(HERO_HOME)
	heroes[1].restart(HERO_HOME + Vector2(-26, 0))
	for p in pickups:
		p.restart()
	spawn_slime(SLIME_HOME)
	cam.position = lead().position
	cam.reset_smoothing()


func spawn_slime(at: Vector2) -> Node2D:
	var s: Node2D = Slime.new()
	s.arena = self
	s.position = at
	world.add_child(s)
	slimes.append(s)
	return s


func add_fx(kind: String, at: Vector2, opts := {}) -> Node2D:
	var f: Node2D = Fx.new()
	f.arena = self
	f.kind = kind
	f.position = at
	for k in opts:
		f.set(k, opts[k])
	fx_layer.add_child(f)
	effects.append(f)
	return f


func screen_rect() -> Rect2:
	var view := get_viewport_rect().size
	return Rect2(cam.get_screen_center_position() - view / 2.0, view)


## Keeps a circle inside the walls and outside the rocks.
func collide(p: Vector2, r: float) -> Vector2:
	for rock in rocks:
		var c := Vector2(rock.x, rock.y)
		var away := p - c
		var gap: float = rock.z + r
		if away.length() < gap:
			p = c + (away.normalized() if away.length() > 0.01 else Vector2.DOWN) * gap
	for n in npcs:
		var away: Vector2 = p - n.position
		var gap: float = Npc.RADIUS + r
		if away.length() < gap:
			p = n.position + (away.normalized() if away.length() > 0.01 else Vector2.DOWN) * gap
	return p.clamp(Vector2(WALL + r, WALL + r), area - Vector2(WALL + r, WALL + r))


func swap_hero() -> void:
	var other := partner()
	if other.down_t > 0.0:
		sfx.play("deny")
		return
	var old := lead()
	old.cancel()
	other.cancel()
	var spot := old.position
	old.position = other.position
	other.position = spot
	other.facing = old.facing
	other.safe_t = maxf(other.safe_t, old.safe_t)
	other.z = old.z
	other.vz = old.vz
	old.z = 0.0
	old.vz = 0.0
	lead_i = 1 - lead_i
	add_fx("puff", spot + Vector2(0, -12), {"tint": Color(1, 0.95, 0.6)})
	sfx.play("swap")


func hero_fainted() -> void:
	if partner().down_t <= 0.0:
		swap_hero()
		lead().safe_t = 1.5
	else:
		defeat_t = 2.0


func slime_beaten(s: Node2D) -> void:
	slimes.erase(s)
	add_fx("splat", s.position)
	s.queue_free()
	sfx.play("splat")
	if slimes.is_empty():
		respawn_t = T.SLIME_RESPAWN


func take_upgrade(kind: String) -> bool:
	var h := lead()
	match kind:
		"heart":
			if h.max_hp >= T.MAX_HP:
				return false
			h.max_hp += T.JEWEL_BONUS
			h.hp = h.max_hp
		"magic":
			if h.max_mp >= T.MAX_MP:
				return false
			h.max_mp += T.JEWEL_BONUS
			h.mp = float(h.max_mp)
		"shard":
			if rank >= 3:
				return false
			rank += 1
			for x in heroes:
				x.spell_i = rank - 1
				x.mp = float(x.max_mp)
	add_fx("upgrade", h.position)
	sfx.play("upgrade")
	return true


func upgrade_maxed(kind: String) -> bool:
	match kind:
		"heart": return heroes[0].max_hp >= T.MAX_HP and heroes[1].max_hp >= T.MAX_HP
		"magic": return heroes[0].max_mp >= T.MAX_MP and heroes[1].max_mp >= T.MAX_MP
	return rank >= 3


func _physics_process(dt: float) -> void:
	# While someone is talking the world holds still and only the box runs.
	if dialogue.active:
		dialogue.step(dt)
		hud.queue_redraw()
		return
	if Input.is_action_just_pressed("pause"):
		paused = not paused
	elif paused:
		if Input.is_action_just_pressed("swap"):
			show_damage = not show_damage
		if Input.is_action_just_pressed("attack") and can_add_slimes and slimes.size() < 6:
			spawn_slime(collide(SLIME_HOME + Vector2(randf_range(-60, 60), randf_range(-60, 60)), T.SLIME_RADIUS))
			sfx.play("swap")
	if Input.is_action_just_pressed("restart"):
		paused = false
		reset()
	if paused:
		hud.queue_redraw()
		return

	# Near someone, X talks instead of striking.
	talk_target = _find_talk_target()
	if talk_target and Input.is_action_just_pressed("talk"):
		start_talk(talk_target)
		hud.queue_redraw()
		return
	if Input.is_action_just_pressed("use_tool") and hitstop <= 0 and defeat_t <= 0 and lead().action == "" and lead().hurt_t <= 0:
		tool_display.activate()
	lead().poll()
	if hitstop > 0.0:
		hitstop -= dt
	elif defeat_t > 0.0:
		defeat_t -= dt
		if defeat_t <= 0.0:
			_after_defeat()
	else:
		_tick_world(dt)
	_tick_camera(dt)
	hud.queue_redraw()


func _tick_world(dt: float) -> void:
	if Input.is_action_just_pressed("swap") and not tool_display.hooking() and not tool_display.running():
		swap_hero()
	lead().tick_lead(dt)
	partner().tick_partner(dt)
	for s in slimes.duplicate():
		s.tick(dt)
	for e in effects.duplicate():
		e.tick(dt)
		if e.dead:
			effects.erase(e)
			e.queue_free()
	for p in pickups:
		if p.visible:
			p.tick(dt)
	for n in npcs:
		n.tick(dt)
	tool_display.tick(dt)
	star_t = maxf(0.0, star_t - dt)
	if slimes.is_empty() and can_add_slimes:
		respawn_t -= dt
		if respawn_t <= 0.0:
			spawn_slime(SLIME_HOME)
			add_fx("puff", SLIME_HOME, {"tint": Color(0.6, 0.9, 1)})


## The closest NPC in reach, when the lead is free to talk.
func _find_talk_target() -> Node2D:
	var h := lead()
	if tool_display.hooking() or tool_display.running() or hitstop > 0.0 or defeat_t > 0.0 or h.z > 0.0 or h.action != "" or h.hurt_t > 0.0 or h.down_t > 0.0:
		return null
	var best: Node2D = null
	var best_d := T.TALK_RANGE
	for n in npcs:
		var d: float = n.position.distance_to(h.position)
		if d <= best_d:
			best = n
			best_d = d
	return best


func start_talk(n: Node2D) -> void:
	var h := lead()
	h.cancel()
	partner().cancel()
	h.facing = Vector2.from_angle(snappedf((n.position - h.position).angle(), PI / 4.0))
	if dialogue.open(n.conversation, h.who):
		sfx.play("tick")


func _tick_camera(dt: float) -> void:
	var look := Input.get_vector("look_left", "look_right", "look_up", "look_down", 0.3)
	cam_nudge = (cam_nudge + look * T.CAMERA_NUDGE_SPEED * dt).limit_length(T.CAMERA_NUDGE_MAX)
	if Input.is_action_just_pressed("look_reset"):
		cam_nudge = Vector2.ZERO
	cam.position = lead().position + cam_nudge
	shake = move_toward(shake, 0.0, dt * 14.0)
	cam.offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _setup_input() -> void:
	_bind("move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_bind("move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_bind("move_up", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], JOY_AXIS_LEFT_Y, -1.0)
	_bind("move_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	_bind("look_left", [], [], JOY_AXIS_RIGHT_X, -1.0)
	_bind("look_right", [], [], JOY_AXIS_RIGHT_X, 1.0)
	_bind("look_up", [], [], JOY_AXIS_RIGHT_Y, -1.0)
	_bind("look_down", [], [], JOY_AXIS_RIGHT_Y, 1.0)
	_bind("look_reset", [KEY_C], [JOY_BUTTON_RIGHT_STICK])
	_bind("attack", [KEY_J, KEY_X], [JOY_BUTTON_X])
	_bind("spell", [KEY_K], [JOY_BUTTON_B])
	_bind("jump", [KEY_SPACE], [JOY_BUTTON_A])
	_bind("swap", [KEY_L, KEY_TAB], [JOY_BUTTON_Y])
	_bind("spell_prev", [KEY_Q], [JOY_BUTTON_LEFT_SHOULDER])
	_bind("spell_next", [KEY_E], [JOY_BUTTON_RIGHT_SHOULDER])
	_bind("pause", [KEY_ESCAPE, KEY_ENTER], [JOY_BUTTON_START])
	_bind("restart", [KEY_BACKSPACE], [JOY_BUTTON_BACK])
	_bind("use_tool", [KEY_R], [], JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_bind("swap_item", [KEY_F], [], JOY_AXIS_TRIGGER_LEFT, 1.0)
	# X strikes away from NPCs and talks/advances when close. A only jumps outside dialogue.
	_bind("talk", [KEY_X, KEY_J], [JOY_BUTTON_X])
	_bind("advance", [KEY_X, KEY_J, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E], [JOY_BUTTON_X, JOY_BUTTON_A])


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
