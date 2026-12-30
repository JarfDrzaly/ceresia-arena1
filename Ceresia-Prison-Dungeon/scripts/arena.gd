extends Node2D
## Runs the whole test: input map, heroes, slimes, upgrades, camera, pause.
## Everything is ticked from here so pausing and hit-stop stay in one place.

const T = preload("res://scripts/tuning.gd")
const Hero = preload("res://scripts/hero.gd")
const Slime = preload("res://scripts/slime.gd")
const Fx = preload("res://scripts/fx.gd")
const Pickup = preload("res://scripts/pickup.gd")
const Drop = preload("res://scripts/drop.gd")
const Hud = preload("res://scripts/hud.gd")
const Ground = preload("res://scripts/ground.gd")
const Sfx = preload("res://scripts/sfx.gd")
const SelfTest = preload("res://scripts/selftest.gd")
const Dialogue = preload("res://scripts/dialogue.gd")
const Npc = preload("res://scripts/npc.gd")
const ToolDisplay = preload("res://scripts/tool_display.gd")
const LiveChecks = preload("res://scripts/live_tool_checks.gd")

const BUILD := "Arena2.5 pass 9"   # shown on screen and in the window title
const SIZE := Vector2(640, 384)
const WALL := 18.0
const ROCKS := [Vector3(150, 130, 14), Vector3(490, 130, 14), Vector3(150, 290, 14), Vector3(490, 290, 14)]
const SLIME_HOME := Vector2(420, 210)
const HERO_HOME := Vector2(240, 210)

# Set by a level before _ready. The defaults are the Arena2.5 test field.
var build := BUILD
var hit_by := ""                # the kind of effect that hits an enemy right now
var area := SIZE
var rocks: Array = ROCKS
var hero_home := HERO_HOME
var has_people := true
var auto_slimes := true          # one slime at the start, and another when it is beaten
var pause_slimes := true         # X adds one on the pause screen
var ability_t := 1.0             # above 0 while the chosen ability's name shows
var pickup_kinds := [["heart", 270.0], ["magic", 320.0], ["shard", 370.0]]

var heroes: Array = []
var lead_i := 0
var slimes: Array = []
var effects: Array = []
var pickups: Array = []
var drops: Array = []
var gold := 0                    # shared by both heroes
var unlucky := 0                 # kills in a row at critical health without a heart
var npcs: Array = []
var talk_target: Node2D = null   # the NPC the lead can talk to right now
var rank := 1
var paused := false
var show_damage := true
var hitstop := 0.0
var shake := 0.0
var star_t := 0.0
var star_at := Vector2.ZERO      # where Star Volcano burst from, in the world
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
	cam.limit_right = int(area.x)
	cam.limit_bottom = int(area.y)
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
	for p in pickup_kinds:
		var pk: Node2D = Pickup.new()
		pk.arena = self
		pk.kind = p[0]
		pk.position = Vector2(p[1], 108)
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


# --- Places where a level can add its own rules. Arena2.5 uses these as they are. ---

func _make_ground() -> Node2D:
	return Ground.new()


func _make_tools() -> Node2D:
	return ToolDisplay.new()


## Extra HUD drawing, and the list on the pause screen.
func hud_extra(_h: Control) -> void:
	pass


func control_list(rows: Array) -> Array:
	return rows


## Whether this hero has learned this spell.
func spell_open(_who: String, i: int) -> bool:
	return i < rank


## Which spell comes next when turning through them.
func turn_spell(h: Node2D, by: int) -> int:
	return posmod(h.spell_i + by, rank)


## The two lines at the bottom of the pause screen.
func pause_lines() -> Array:
	return ["While paused:  X / J adds a slime", "Y / L turns damage numbers " + ("off" if show_damage else "on")]


## Extra damage from a weapon upgrade. `kind` is "swing" or "heavy".
func weapon_bonus(_who: String, _kind: String) -> int:
	return 0


## True while the lead can't be controlled or swapped, such as during a fall.
func lead_busy() -> bool:
	return false


func step_fall(_h: Node2D, _dt: float) -> void:
	pass


## How long a jump press is remembered.
func jump_memory() -> float:
	return 0.12


## A jump press while swimming.
func stroke(_h: Node2D, _dir: Vector2) -> void:
	pass


## Called as a jump starts, to change it for the ground it leaves.
func leave_ground(_h: Node2D) -> void:
	pass


## How much of normal speed this hero has here.
func speed_scale(_h: Node2D) -> float:
	return 1.0


## How fast the walking pictures go, as a speed. It changes nothing about the movement.
func leg_speed(_h: Node2D, _dir: Vector2, speed: float) -> float:
	return speed


## True where a hero glides instead of stepping.
func sliding(_h: Node2D) -> bool:
	return false


## For the picture only.
func on_ice(h: Node2D) -> bool:
	return sliding(h)


## The hero's next velocity. Turning keeps your speed and takes no time. Only
## starting and stopping ramp.
func steer(h: Node2D, dir: Vector2, speed: float, dt: float) -> Vector2:
	if dir != Vector2.ZERO:
		return dir * move_toward(h.vel.length(), speed, T.ACCEL * dt)
	return h.vel.move_toward(Vector2.ZERO, T.FRICTION * dt)


## True when the level moves the partner its own way.
func partner_follow(_h: Node2D, _dt: float) -> bool:
	return false


## Enemies may be kept out of places heroes can go.
func collide_enemy(p: Vector2, r: float) -> Vector2:
	return collide(p, r)


func slime_spot() -> Vector2:
	return SLIME_HOME + Vector2(randf_range(-60, 60), randf_range(-60, 60))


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
	for d in drops:
		d.queue_free()
	drops.clear()
	gold = 0
	unlucky = 0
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
	heroes[0].restart(hero_home)
	heroes[1].restart(hero_home + Vector2(-26, 0))
	for p in pickups:
		p.restart()
	if auto_slimes:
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


## What Flame Arrows fly at. A level can add things that aren't enemies.
func arrow_targets() -> Array:
	return slimes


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
	roll_drop(s.position)
	s.queue_free()
	sfx.play("splat")
	if slimes.is_empty():
		respawn_t = T.SLIME_RESPAWN


## Decides what a beaten enemy leaves, from what the hero in front needs.
func roll_drop(at: Vector2) -> void:
	var kind := Drop.pick(Drop.weights(lead()), randf())
	if Drop.health_band(lead()) != "critical":
		unlucky = 0
	elif unlucky >= T.DROP_UNLUCKY:
		kind = "health"
	if kind == "health":
		unlucky = 0
	elif Drop.health_band(lead()) == "critical":
		unlucky += 1
	if kind != "nothing":
		spawn_drop(kind, at)


func spawn_drop(kind: String, at: Vector2) -> Node2D:
	var d: Node2D = Drop.new()
	d.arena = self
	d.kind = kind
	match kind:
		"gold": d.amount = randi_range(T.GOLD_MIN, T.GOLD_MAX)
		"health": d.amount = T.DROP_HEALTH
		"magic": d.amount = T.DROP_MAGIC
	d.position = _open_spot(at)
	world.add_child(d)
	drops.append(d)
	return d


## Enemies can be beaten over the pit or the fragile floor, where nobody can stand.
func _open_spot(at: Vector2) -> Vector2:
	for ring in range(0, 8):
		for i in 8:
			var p := collide(at + Vector2.from_angle(i * TAU / 8.0) * ring * 8.0, 6.0)
			if not tool_display.blocked(p):
				return p
	return at


## False leaves the drop on the ground, so a full hero can swap and let the other take it.
func collect_drop(kind: String, amount: int) -> bool:
	var h := lead()
	match kind:
		"gold":
			gold += amount
		"health":
			if h.hp >= h.max_hp or h.down_t > 0.0:
				return false
			h.hp = mini(h.max_hp, h.hp + amount)
		"magic":
			if h.mp >= h.max_mp:
				return false
			h.mp = minf(h.max_mp, h.mp + amount)
	add_fx("popup", h.position + Vector2(0, -26), {"text": "+%d" % amount})
	sfx.play("coin" if kind == "gold" else "heal")
	return true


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
	h.found_t = T.FOUND_TIME
	h.found_kind = kind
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
	if not paused and lead().found_t > 0.0:
		# Everything waits while a hero holds up what they found.
		lead().found_t -= dt
		for e in effects:
			if e.kind == "upgrade" and not e.dead:
				e.tick(dt)
		lead().queue_redraw()
		hud.queue_redraw()
		return
	if Input.is_action_just_pressed("pause"):
		paused = not paused
	elif paused:
		if Input.is_action_just_pressed("swap"):
			show_damage = not show_damage
		if Input.is_action_just_pressed("attack") and pause_slimes and slimes.size() < 6:
			spawn_slime(collide_enemy(slime_spot(), T.SLIME_RADIUS))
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
	if Input.is_action_just_pressed("use_tool") and hitstop <= 0 and defeat_t <= 0 and lead().action == "" and lead().hurt_t <= 0 and not lead_busy():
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
	if Input.is_action_just_pressed("swap") and not tool_display.hooking() and not tool_display.running() and not lead_busy():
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
		p.tick(dt)
	for d in drops.duplicate():
		d.tick(dt)
		if d.dead:
			drops.erase(d)
			d.queue_free()
	for n in npcs:
		n.tick(dt)
	tool_display.tick(dt)
	star_t = maxf(0.0, star_t - dt)
	if auto_slimes and slimes.is_empty():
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
