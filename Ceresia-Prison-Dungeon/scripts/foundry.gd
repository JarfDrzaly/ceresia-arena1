extends "res://scripts/arena.gd"
## The Trial Foundry: a level built from data/levels/trial_foundry.txt.
## Combat, spells, tools and the display all come from the Arena2.5 code this extends.
## This file holds what the ground does to a hero: falling, sliding, swimming and wind.

const F = preload("res://scripts/foundry_tuning.gd")
const Level = preload("res://scripts/foundry_level.gd")
const FoundryTools = preload("res://scripts/foundry_tools.gd")
const FoundryPickup = preload("res://scripts/foundry_pickup.gd")
const Panel2 = preload("res://scripts/tuning_panel.gd")
const FoundryChecks = preload("res://scripts/foundry_checks.gd")

const CONTROL_ROWS := [
	["Left stick", "WASD", "Move. Aims each stroke when swimming"],
	["X", "X / J", "Strike. Hold for the strong one"],
	["B", "K", "Cast. Hold Flame Arrows for three"],
	["A", "Space", "Jump. One swimming stroke per tap"],
	["Y", "L", "Change character"],
	["LB / RB", "Q / E", "Choose a spell"],
	["LT", "F", "Next tool"],
	["RT", "R", "Use the tool. Hold to run in Springheels"],
	["View", "F1", "Tuning sliders, and starting over"],
]

# The camera may look this far past the top left corner, so the nook there is not under the bars.
const CORNER := Vector2(100, 80)

var level: Node2D
var panel: Control
var safe_spot := Vector2.ZERO   # the last firm ground the lead stood on
var finished := false
var splash_t := 0.0
var last_gust := false

## The lead's recent path, oldest first. The partner is always at the first entry.
var trail: Array[Dictionary] = []
var last_ability := []
var slip := Vector2.ZERO        # smooths the partner over a platform that moved in between
var aside := Vector2.ZERO       # a step out from behind the lead when both stop in one spot
var hop_wait := 0.0             # a jump on the spot, copied a moment later
var hop_z := 0.0
var hop_v := 0.0


func _init() -> void:
	build = "Trial Foundry 4"
	has_people = false
	auto_slimes = false
	pickup_kinds = []
	var args := OS.get_cmdline_user_args()
	F.keep = not Array(args).any(func(a): return a.ends_with("-selftest") or a.ends_with("-shots"))
	F.load_saved()
	level = _make_level()
	level.load_map()


func _ready() -> void:
	_fit_to_level()
	super._ready()
	cam.limit_left = -int(CORNER.x)
	cam.limit_top = -int(CORNER.y)
	cam.reset_smoothing()
	for info in _things_to_find():
		var p: Node2D = FoundryPickup.new()
		p.arena = self
		p.kind = info[0]
		p.position = info[1]
		world.add_child(p)
		pickups.append(p)
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	panel = Panel2.new()
	panel.arena = self
	layer.add_child(panel)
	var args := OS.get_cmdline_user_args()
	if args.has("--foundry-selftest") or args.has("--foundry-shots"):
		var t := FoundryChecks.new()
		t.arena = self
		t.shots = args.has("--foundry-shots")
		add_child(t)


func _make_level() -> Node2D:
	return Level.new()


func _things_to_find() -> Array:
	return [["mothlight", level.mothlight], ["chest", level.chest]]


func _make_ground() -> Node2D:
	return level


func _make_tools() -> Node2D:
	return FoundryTools.new()


func _fit_to_level() -> void:
	area = level.size()
	rocks = []
	hero_home = level.start
	safe_spot = level.start


## After the tile size changes, everything is measured again.
func rebuild() -> void:
	level.load_map()
	_fit_to_level()
	cam.limit_right = int(area.x)
	cam.limit_bottom = int(area.y)
	for p in pickups:
		p.position = level.chest if p.kind == "chest" else level.mothlight
	reset()


func reset() -> void:
	super.reset()
	finished = false
	safe_spot = hero_home
	_rejoin()
	heroes[1].modulate.a = 1.0
	rank = int(F.n("start_rank"))


## Both heroes down: they get up together on the last firm ground, not at the start.
func _after_defeat() -> void:
	for h in heroes:
		h.down_t = 0.0
		h.hurt_t = 0.0
		h.hp = h.max_hp
		h.safe_t = 1.5
		h.position = safe_spot
		h.clear_ground()
		h.cancel()
	_rejoin()


func control_list(_rows: Array) -> Array:
	return CONTROL_ROWS


func slime_spot() -> Vector2:
	return safe_spot + Vector2(50, 0)


# --- Walls. Enemies also treat pits and deep water as walls. ---

func collide(p: Vector2, r: float) -> Vector2:
	return level.push_out(p, r)


func collide_enemy(p: Vector2, r: float) -> Vector2:
	return level.push_out(p, r, Level.PIT + Level.DEEP)


func _open_spot(at: Vector2) -> Vector2:
	for ring in range(0, 10):
		for i in 8:
			var p := at + Vector2.from_angle(i * TAU / 8.0) * ring * 8.0
			if level.is_safe(p):
				return collide(p, 6.0)
	return at


# --- One tick of the level around the Arena2.5 tick ---

func _physics_process(dt: float) -> void:
	if panel.active:
		panel.step(dt)
		return
	if Input.is_action_just_pressed("tuning") and not dialogue.active and lead().found_t <= 0.0:
		paused = false
		panel.open()
		return
	if not paused and defeat_t <= 0.0 and not lead_busy() and Input.is_action_just_pressed("swap_item"):
		tool_display.cycle()
	super._physics_process(dt)
	# The ability's name shows for a moment after turning to it.
	ability_t -= dt
	if last_ability != [lead_i, lead().spell_i]:
		last_ability = [lead_i, lead().spell_i]
		ability_t = 1.5


func _tick_world(dt: float) -> void:
	level.step(dt)
	lead().stuck_t -= dt
	_feel(lead())
	_jump_first(lead())
	super._tick_world(dt)
	_settle(lead(), dt)
	_record(lead())
	_hear_wind()


func jump_memory() -> float:
	return F.n("jump_buffer")


## A jump press wins over strikes, casting and tools, so it is never swallowed.
## Only being hurt, falling and being reeled along the Latchline still come first.
func _jump_first(h: Node2D) -> void:
	if h.jump_buffer <= 0.0 or h.z > 0.0 or h.swimming or h.hurt_t > 0.0 or h.fall_t > 0.0 or tool_display.hook_phase == "reel":
		return
	h.action = ""
	tool_display.let_go_for_jump(h)


## Before moving: ride the platform, then note what is underfoot.
func _feel(h: Node2D) -> void:
	if h.fall_t > 0.0 or h.z > 0.0:
		return
	if h.deck and not tool_display.hooking():
		h.position = collide(h.deck.carry(h.position), h.RADIUS)
	h.deck = level.deck_at(h.position)
	if not h.deck and level.is_pit(h.position):
		_hold_on(h)
		return   # just past an edge: a jump still counts as leaving the ground behind
	h.surface = "deck" if h.deck else level.at(h.position)
	h.air_ice = false
	h.air_mult = 1.0
	_set_swimming(h, level.is_deep(h.position) and not tool_display.running() and not tool_display.hooking())


## After moving: wind and current, then falling, splashing and the spot to come back to.
func _settle(h: Node2D, dt: float) -> void:
	if h.fall_t > 0.0 or h.down_t > 0.0 or tool_display.hooking():
		return
	var push: Vector2 = level.wind_push(h.position)
	if h.z > 0.0:
		# A jump from a platform keeps moving with it, so hopping in place lands in place.
		if h.air_deck:
			push += (h.air_deck.at - h.air_deck.last_at) / dt * F.n("carry_jump")
	else:
		h.air_deck = null
		if level.at(h.position) == ">":
			push.x += F.n("current_speed") * (F.n("run_current") if tool_display.running() else 1.0)
	if push != Vector2.ZERO:
		h.position = collide(h.position + push * dt, h.RADIUS)
	if h.z > 0.0:
		h.airborne = true
		return
	if h.airborne:
		h.airborne = false
		if level.at(h.position) == "%":
			h.stuck_t = F.n("resin_stick")
	h.deck = level.deck_at(h.position)
	if level.is_pit(h.position) and not h.deck:
		h.edge_t -= dt
		if not _hold_on(h) and h.edge_t <= 0.0:
			start_fall(h)
		return
	h.footing = true
	h.edge_t = F.n("coyote")
	if level.is_deep(h.position):
		if tool_display.running() and tool_display.run_speed < F.n("run_threshold"):
			tool_display.stop_run(h)
		_set_swimming(h, not tool_display.running())
	elif level.is_safe(h.position):
		safe_spot = level.middle(level.cell_of(h.position))
	if h.swimming:
		h.swim_t += dt * clampf(h.vel.length() / 60.0, 0.35, 1.6)
	_splash(h, dt)


func _splash(h: Node2D, dt: float) -> void:
	splash_t -= dt
	if splash_t > 0.0 or h.vel.length() < 20.0:
		return
	if level.at(h.position) == "," or level.is_deep(h.position):
		splash_t = 0.12 if tool_display.running() else 0.28
		add_fx("ripple", h.position, {"size": 9.0})


func _hear_wind() -> void:
	var lane := -1
	for i in level.lanes.size():
		var r: Rect2i = level.lanes[i]
		if Rect2(Vector2(r.position) * level.tile, Vector2(r.size) * level.tile).grow(level.tile * 3.0).has_point(lead().position):
			lane = i
	var gust: bool = lane >= 0 and level.wind(lane)[0] == "gust"
	if gust and not last_gust:
		sfx.play("gust")
	last_gust = gust


# --- Falling ---

## Ground or a platform within the edge leeway of this spot, or INF. Walls don't count.
func foothold(p: Vector2, avoid := "") -> Vector2:
	var r := F.n("edge_room")
	for i in 8 if r > 0.0 else 0:
		var q := p + Vector2.from_angle(i * PI / 4.0) * r
		if level.deck_at(q) or not (level.PIT + level.DEEP + level.SOLID + avoid).contains(level.at(q)):
			return q
	return Vector2.INF


## Someone who walked a little past an edge stays up, and rides along if it is a platform's.
## Landing there after a jump doesn't count, so no gap gets easier to cross.
func _hold_on(h: Node2D) -> bool:
	if h.hurt_t > 0.0:
		h.footing = false   # a hit still knocks them off
	var spot := foothold(h.position) if h.footing else Vector2.INF
	if spot == Vector2.INF:
		return false
	h.deck = level.deck_at(spot)
	return true


func start_fall(h: Node2D) -> void:
	if tool_display.running():
		tool_display.stop_run(h)
	h.cancel()
	h.hurt_t = 0.0
	h.air_deck = null
	h.fall_t = F.n("fall_time")
	h.fall_to = level.middle(level.cell_of(h.position))
	sfx.play("splat")


func fall_progress(h: Node2D) -> float:
	return 1.0 - h.fall_t / F.n("fall_time")


func step_fall(h: Node2D, dt: float) -> void:
	h.attack_buffer = 0.0
	h.spell_buffer = 0.0
	h.jump_buffer = 0.0
	# The art slides to the middle of the pit during its first two pictures.
	if fall_progress(h) < 0.3:
		h.position = h.position.move_toward(h.fall_to, 90.0 * dt)
	h.fall_t -= dt
	if h.fall_t > 0.0:
		return
	h.clear_ground()
	h.position = safe_spot
	h.vel = Vector2.ZERO
	var damage := fall_cost()
	if damage > 0:
		h.hp = maxi(0, h.hp - damage)
		add_fx("popup", h.position + Vector2(0, -26), {"text": "-%d" % damage})
	h.safe_t = T.HURT_SAFE_TIME
	sfx.play("hurt")
	if h.hp == 0:
		h.down_t = T.DOWN_TIME
		hero_fainted()
	_rejoin()


func fall_cost() -> int:
	return int(F.n("fall_damage"))


func lead_busy() -> bool:
	return lead().fall_t > 0.0


# --- Changing who leads keeps the ground under them ---

func swap_hero() -> void:
	var old := lead()
	super.swap_hero()
	var now := lead()
	if now == old:
		return
	now.surface = old.surface
	now.deck = old.deck
	now.air_deck = old.air_deck
	now.air_ice = old.air_ice
	now.air_mult = old.air_mult
	now.edge_t = old.edge_t
	now.footing = old.footing
	now.airborne = old.airborne
	now.stuck_t = old.stuck_t
	now.swimming = old.swimming
	now.fall_t = 0.0
	now.modulate.a = 1.0
	old.clear_ground()


# --- Moving on each kind of ground ---

func speed_scale(h: Node2D) -> float:
	if h.z > 0.0:
		# Once past the edge of the resin, the rest of the jump is a full leap.
		if h.surface == "%" and level.at(h.position) != "%":
			return F.n("resin_leap") / sqrt(F.n("resin_jump_height"))
		return h.air_mult
	match h.surface:
		"%": return F.n("resin_speed")
		",": return F.n("shallow_speed")
	return 1.0


## The one behind isn't steered by the ice, but stands on it just as carefully.
func on_ice(h: Node2D) -> bool:
	return sliding(h) or (h != lead() and h.z <= 0.0 and level.at(h.position) == "=")


func sliding(h: Node2D) -> bool:
	return h.swimming or h.air_ice or (h.z <= 0.0 and h.surface == "=")


func steer(h: Node2D, dir: Vector2, speed: float, dt: float) -> Vector2:
	if h.swimming:
		var v: Vector2 = h.vel.move_toward(Vector2.ZERO, F.n("swim_brake") * dt) + dir * F.n("swim_paddle") * dt
		return v.limit_length(F.n("swim_top"))
	if sliding(h):
		if dir != Vector2.ZERO:
			return h.vel.move_toward(dir * speed, F.n("ice_accel") * dt)
		return h.vel if h.z > 0.0 else h.vel.move_toward(Vector2.ZERO, F.n("ice_brake") * dt)
	if h.z <= 0.0 and h.surface == "%" and h.stuck_t > 0.0:
		return Vector2.ZERO
	var want := speed * speed_scale(h)
	if h.z <= 0.0 and h.surface == "%" and dir != Vector2.ZERO and h.vel.length() < want:
		return dir * move_toward(h.vel.length(), want, F.n("resin_accel") * dt)
	return super.steer(h, dir, want, dt)


func leave_ground(h: Node2D) -> void:
	h.air_deck = null
	if h.airborne:
		# Jumping on the very tick of landing: this is new ground, not where the last jump began.
		h.deck = level.deck_at(h.position)
		h.surface = "deck" if h.deck else level.at(h.position)
		h.air_ice = false
		h.air_mult = 1.0
	h.footing = false
	h.edge_t = 0.0   # landing over a pit falls at once, with no second chance
	match h.surface:
		"=":
			h.air_ice = true
		"%":
			# Less height means less time in the air, so the speed makes up the rest of the distance.
			# A jump always fires, but one with the feet still stuck barely travels, so hopping
			# never beats walking. A leap off the edge still clears the pit.
			var lift := sqrt(F.n("resin_jump_height"))
			var edge: bool = level.at(h.position + h.facing * level.tile) != "%"
			h.vz *= lift
			h.air_mult = F.n("resin_leap" if edge else "resin_stuck_hop" if h.airborne or h.stuck_t > 0.0 else "resin_jump_distance") / lift
		"deck":
			h.air_deck = h.deck
	if h.vel.length() < 30.0:
		hop_wait = 0.1
		hop_v = h.vz


# --- Swimming ---

func stroke(h: Node2D, dir: Vector2) -> void:
	if dir == Vector2.ZERO:
		return
	h.vel = (h.vel + dir * F.n("swim_stroke")).limit_length(F.n("swim_top"))
	add_fx("ripple", h.position - dir * 8.0, {"size": 13.0})
	sfx.play("stroke")


func _set_swimming(h: Node2D, on: bool) -> void:
	if on == h.swimming:
		return
	h.swimming = on
	if not on:
		return
	h.vel = h.vel.limit_length(F.n("swim_top"))
	h.run_t = 0.0
	h.charging = false
	h.heavy_ready = false
	h.spell_charging = false
	h.spell_buffer = 0.0
	if h.action != "swing":
		h.action = ""
	tool_display.enter_water()
	add_fx("ripple", h.position, {"size": 18.0})
	sfx.play("splash")


# --- The partner walks the lead's own path a step behind, jumps included ---

const FOLLOW_GAP := 22.0

func _note(h: Node2D) -> Dictionary:
	var deck: RefCounted = level.deck_at(h.position) if h.z <= 0.0 else null
	return {
		"deck": deck,
		# On a platform the spot is kept in the platform's own terms, so it moves along.
		"at": (h.position - deck.at).rotated(-deck.turn) if deck else h.position,
		"z": h.z, "vz": h.vz, "facing": h.facing, "swim": h.swimming, "far": 0.0,
		# Somewhere the partner can stop and wait.
		"rest": h.z <= 0.0 and (deck != null or not level.is_pit(h.position)),
	}


func _place(s: Dictionary) -> Vector2:
	return s["deck"].at + s["at"].rotated(s["deck"].turn) if s["deck"] else s["at"]


func _record(h: Node2D) -> void:
	if h.fall_t > 0.0 or h.down_t > 0.0 or trail.is_empty():
		return
	var last := trail[-1]
	var now := _note(h)
	var step := _place(last).distance_to(h.position)
	if step > 40.0:
		_rejoin()
		return
	if step < 0.05 and last["z"] == now["z"] and last["deck"] == now["deck"] and last["swim"] == now["swim"]:
		return
	now["far"] = last["far"] + step
	trail.append(now)
	if now["z"] <= 0.0 and last["z"] > 0.0:
		_forget_hop()


## A jump that went nowhere was already copied on the spot, so it leaves the path.
func _forget_hop() -> void:
	var i := trail.size() - 2
	while i > 0 and trail[i]["z"] > 0.0:
		if level.is_pit(_place(trail[i])) and trail[-1]["deck"] == null:
			return
		i -= 1
	if trail[i]["z"] <= 0.0 and trail[-1]["far"] - trail[i]["far"] < 12.0:
		trail = trail.slice(0, i + 1) + trail.slice(-1)


## Starts the path again with the partner beside the lead, such as after a fall.
func _rejoin() -> void:
	var p := partner()
	p.position = _beside(lead())
	p.z = 0.0
	p.vz = 0.0
	p.facing = lead().facing
	p.modulate.a = 0.0
	slip = Vector2.ZERO
	aside = Vector2.ZERO
	hop_wait = 0.0
	hop_z = 0.0
	hop_v = 0.0
	trail.clear()
	trail.append(_note(p))
	trail.append(_note(lead()))
	trail[1]["far"] = p.position.distance_to(lead().position)


func partner_follow(h: Node2D, dt: float) -> bool:
	if trail.is_empty():
		return true
	var boss := lead()
	var down: bool = h.down_t > 0.0
	if trail.size() > 240 or (down and h.position.distance_to(boss.position) > level.tile * 5.0):
		if boss.z <= 0.0 and boss.fall_t <= 0.0:
			_rejoin()
	var was := trail[0]
	var walked := false
	for i in (2 if trail.size() > 45 else 1):
		if not down and trail.size() > 1 and (trail[-1]["far"] - trail[0]["far"] > FOLLOW_GAP or not trail[0]["rest"]):
			trail.pop_front()
			walked = true
	var s := trail[0]
	var spot := _place(s)
	if s["deck"] != was["deck"]:
		slip = (h.position - spot).limit_length(20.0)
	slip = slip.move_toward(Vector2.ZERO, 60.0 * dt)
	var step := Vector2.ZERO
	if s["rest"] and boss.z <= 0.0 and boss.fall_t <= 0.0 and spot.distance_to(boss.position) < 14.0:
		step = _beside(boss) - spot
	aside = aside.move_toward(step, 90.0 * dt)
	h.position = spot + slip + aside
	h.facing = s["facing"]
	h.swimming = s["swim"]
	h.swim_t += dt
	_hop(dt, s)
	h.z = maxf(s["z"], hop_z)
	h.vz = s["vz"] if s["z"] >= hop_z else hop_v
	if walked and h.z <= 0.0:
		h.walk_t += dt * leg_speed(h, h.facing, 108.0) / 60.0
	# If the lead misses a jump the partner was copying, both go and both come back.
	var lost: bool = boss.fall_t > 0.0 and not s["rest"]
	h.modulate.a = move_toward(h.modulate.a, 0.0 if lost else 1.0, dt * 8.0)
	return true


func _hop(dt: float, s: Dictionary) -> void:
	if hop_wait > 0.0:
		hop_wait -= dt
		if hop_wait <= 0.0 and s["rest"] and not s["swim"]:
			hop_z = 0.01
	elif hop_z > 0.0:
		hop_v -= T.GRAVITY * dt
		hop_z = maxf(0.0, hop_z + hop_v * dt)

## A free spot a step away, behind the hero if there is one. On cramped ground the
## partner shares the spot, just behind so the hero in front stays visible.
func _beside(h: Node2D) -> Vector2:
	for reach in [22.0, 13.0]:
		for turn in [PI, PI * 0.75, -PI * 0.75, PI / 2.0, -PI / 2.0, PI / 4.0, -PI / 4.0]:
			var p: Vector2 = h.position + h.facing.rotated(turn) * reach
			if (not level.is_pit(p) or level.deck_at(p)) and level.push_out(p, h.RADIUS) == p:
				return p
	return h.position - Vector2(0, 1)


# --- Tools, pickups and the display ---

func find_mothlight() -> void:
	tool_display.upgrade(3)
	add_fx("upgrade", lead().position)
	lead().found_t = T.FOUND_TIME
	lead().found_kind = "mothlight"
	sfx.play("upgrade")


func hud_extra(h: Control) -> void:
	tool_display.draw_slot(h, Vector2(77, 55))
	if finished and lead().found_t <= 0.0:
		h._label(Vector2(0, 84), "Trial complete!", 18, HORIZONTAL_ALIGNMENT_CENTER, 480)
		h._label(Vector2(0, 98), "View / F1, then Menu / Enter: play it again", 8, HORIZONTAL_ALIGNMENT_CENTER, 480)


func _setup_input() -> void:
	super._setup_input()
	_bind("swap_item", [KEY_F], [], JOY_AXIS_TRIGGER_LEFT, 1.0)
	_bind("tuning", [KEY_F1], [JOY_BUTTON_BACK])
	# View opens the sliders here, so only Backspace still starts over directly.
	InputMap.erase_action("restart")
	_bind("restart", [KEY_BACKSPACE], [])
