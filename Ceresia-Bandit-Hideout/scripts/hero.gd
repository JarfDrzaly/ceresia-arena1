extends Node2D
## Dani or Angela. The lead is player controlled, the partner follows and can't be hurt.

const T = preload("res://scripts/tuning.gd")
const Sprites = preload("res://scripts/hero_sprites.gd")
const Pickup = preload("res://scripts/pickup.gd")
const RADIUS := 6.0

var arena: Node2D
var who := "dani"
var facing := Vector2.RIGHT
var aim := Vector2.RIGHT      # where the current attack points, after aim assist
var grace_t := 0.0
var vel := Vector2.ZERO
var z := 0.0
var vz := 0.0
var max_hp := T.START_HP
var hp := T.START_HP
var max_mp := T.START_MP
var mp := float(T.START_MP)
var spell_i := 0
var safe_t := 0.0
var hurt_t := 0.0
var down_t := 0.0
var run_t := 0.0
var walk_t := 0.0
var plant_t := 0.0               # setting down a bomb. Only a picture, it holds nothing up.
var last_walk := 0.0
var moving := false         # walked since the last tick, for the pictures
var found_t := 0.0          # holding up something just found
var found_kind := ""

var carry := ""           # picture only: "", "lift", "hold", "set_down" or "throw". See carry_sprites.gd
var carry_t := 0.0
var action := ""          # "", "swing", "heavy" or "cast"
var action_t := 0.0
var already_hit: Array = []
var charging := false
var charge_t := 0.0
var heavy_ready := false
var spell_charging := false
var spell_charge_t := 0.0
var attack_buffer := 0.0
var spell_buffer := 0.0
var jump_buffer := 0.0

# What a level with its own ground keeps track of here. Arena2.5 leaves these alone.
var surface := ""            # the map character underfoot, or "deck" on a platform
var deck: RefCounted = null  # the moving platform being stood on
var air_deck: RefCounted = null  # the platform this jump left, whose motion carries on
var air_ice := false         # jumped off ice, so it still steers like ice
var air_mult := 1.0          # speed in the air, changed by jumping off resin
var footing := true          # walked here, so a toe over an edge is fine. Not after a jump
var edge_t := 0.0            # time left to jump after stepping off an edge
var airborne := false        # was in the air last tick
var stuck_t := 0.0           # feet held by resin after landing on it
var swimming := false
var swim_t := 0.0
var fall_t := 0.0
var fall_to := Vector2.ZERO


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func restart(at: Vector2) -> void:
	position = at
	facing = Vector2.RIGHT
	z = 0.0
	vz = 0.0
	max_hp = T.START_HP
	hp = max_hp
	max_mp = T.START_MP
	mp = float(max_mp)
	spell_i = 0
	safe_t = 0.0
	hurt_t = 0.0
	down_t = 0.0
	found_t = 0.0
	clear_ground()
	cancel()


func clear_ground() -> void:
	surface = ""
	deck = null
	air_deck = null
	air_ice = false
	air_mult = 1.0
	footing = true
	edge_t = 0.0
	airborne = false
	stuck_t = 0.0
	swimming = false
	fall_t = 0.0
	modulate.a = 1.0


func cancel() -> void:
	action = ""
	plant_t = 0.0
	carry = ""
	charging = false
	charge_t = 0.0
	heavy_ready = false
	spell_charging = false
	spell_charge_t = 0.0
	attack_buffer = 0.0
	spell_buffer = 0.0
	jump_buffer = 0.0
	vel = Vector2.ZERO
	run_t = 0.0


## Remembers button presses for a moment so none are lost during hit-stop or recovery.
func poll() -> void:
	if Input.is_action_just_pressed("attack"):
		attack_buffer = 0.18
	if Input.is_action_just_pressed("spell"):
		spell_buffer = 0.18
	if Input.is_action_just_pressed("jump"):
		jump_buffer = arena.jump_memory()
	if Input.is_action_just_pressed("spell_next"):
		_cycle(1)
	if Input.is_action_just_pressed("spell_prev"):
		_cycle(-1)


func _cycle(step: int) -> void:
	spell_i = arena.turn_spell(self, step)
	spell_charging = false
	arena.sfx.play("tick")


func _common(dt: float) -> void:
	moving = walk_t - last_walk > 0.002   # ignores the last creep of a partner settling
	last_walk = walk_t
	safe_t = maxf(0.0, safe_t - dt)
	hurt_t = maxf(0.0, hurt_t - dt)
	plant_t = maxf(0.0, plant_t - dt)
	if down_t > 0.0:
		down_t -= dt
		if down_t <= 0.0:
			hp = ceili(max_hp / 2.0)
	if z > 0.0 or vz > 0.0:
		vz -= T.GRAVITY * dt
		z = maxf(0.0, z + vz * dt)
		if z == 0.0:
			vz = 0.0
	queue_redraw()


func tick_partner(dt: float) -> void:
	_common(dt)
	if arena.partner_follow(self, dt):
		return
	if down_t > 0.0:
		return
	var to: Vector2 = arena.lead().position - position
	var dist := to.length()
	if dist > 26.0:
		var step := minf((dist - 26.0) * 6.0, T.RUN_SPEED * 1.15)
		position = arena.collide(position + to.normalized() * step * dt, RADIUS)
		facing = Vector2.from_angle(snappedf(to.angle(), PI / 4.0))
		walk_t += dt * step / 60.0


func tick_lead(dt: float) -> void:
	_common(dt)
	attack_buffer -= dt
	spell_buffer -= dt
	jump_buffer -= dt

	if fall_t > 0.0:
		arena.step_fall(self, dt)
		return
	if hurt_t > 0.0:
		vel = vel.move_toward(Vector2.ZERO, 500.0 * dt)
		position = arena.collide(position + vel * dt, RADIUS)
		return

	if arena.tool_display.hooking():
		attack_buffer = 0.0
		spell_buffer = 0.0
		jump_buffer = 0.0
		vel = Vector2.ZERO
		return
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down", 0.3)
	if dir != Vector2.ZERO:
		dir = Vector2.from_angle(snappedf(dir.angle(), PI / 4.0))
	_move(dir, dt)
	if swimming:
		if jump_buffer > 0.0:
			jump_buffer = 0.0
			arena.stroke(self, dir)
	elif jump_buffer > 0.0 and z == 0.0 and action == "":
		jump_buffer = 0.0
		vz = T.JUMP_VELOCITY + arena.tool_display.jump_bonus()
		z = 0.01
		arena.leave_ground(self)
		arena.sfx.play("jump")
	_weapon(dt)
	_magic(dt)


func _move(dir: Vector2, dt: float) -> void:
	if arena.tool_display.step_run(self,dt):
		run_t = 0.0
		return
	if dir != Vector2.ZERO:
		run_t += dt
		# Letting go of a diagonal rarely happens on both axes at once, so hold it briefly.
		var off_diagonal := absf(facing.x * facing.y) > 0.1 and absf(dir.x * dir.y) < 0.1 and facing.dot(dir) > 0.5
		grace_t = grace_t + dt if off_diagonal else 0.0
		if action == "" and (not off_diagonal or grace_t >= T.DIAGONAL_GRACE):
			facing = dir
	else:
		run_t = 0.0
		grace_t = 0.0
	var speed := lerpf(T.WALK_SPEED, T.RUN_SPEED, clampf((run_t - T.RUN_DELAY) / T.RUN_BUILDUP, 0.0, 1.0))
	if action == "swing" or action == "heavy":
		speed *= T.WEAPONS[who][action]["move"]
		run_t = 0.0
	elif action == "cast":
		speed = 0.0
	elif (charging and charge_t > 0.2) or spell_charging:
		speed = T.WALK_SPEED * 0.65
		run_t = 0.0
	vel = arena.steer(self, dir, speed, dt)
	var step: Vector2 = arena.collide(position + vel * dt, RADIUS)
	position = arena.tool_display.allow_step(position, step, z > 0.0)
	var pace: float = arena.leg_speed(self, dir, vel.length())
	walk_t = walk_t + pace * dt / 60.0 if pace > 5.0 and not (dir == Vector2.ZERO and arena.sliding(self)) else 0.0


func _weapon(dt: float) -> void:
	if action == "swing" or action == "heavy":
		var w: Dictionary = T.WEAPONS[who][action]
		var before := action_t
		action_t += dt
		if before < w["startup"] and action_t >= w["startup"]:
			arena.sfx.play("slam" if w.has("radius") else "swing")
			if w.has("radius"):
				arena.add_fx("slam", position + aim * 26.0, {"size": w["radius"]})
				arena.shake = 3.0
		if action_t >= w["startup"] and action_t < w["startup"] + w["active"] + dt:
			_strike(w)
		if action_t >= w["startup"] + w["active"] + w["recover"]:
			action = ""

	if attack_buffer > 0.0 and action == "":
		attack_buffer = 0.0
		_begin("swing")
		charging = not swimming   # only regular strikes work in the water
		charge_t = 0.0
	if charging:
		var need: float = T.WEAPONS[who]["charge_time"]
		if Input.is_action_pressed("attack"):
			if charge_t < need and charge_t + dt >= need:
				arena.sfx.play("ready")
			charge_t += dt
		else:
			heavy_ready = charge_t >= need
			charging = false
	if heavy_ready and action == "":
		heavy_ready = false
		_begin("heavy")


func _begin(kind: String) -> void:
	action = kind
	action_t = 0.0
	already_hit.clear()
	aim = facing
	if kind == "cast":
		return
	var w: Dictionary = T.WEAPONS[who][kind]
	var best := INF
	for s in arena.slimes:
		var to: Vector2 = s.position - position
		if to.length() < best and to.length() <= _reach_to(w, to) * 1.15 and absf(facing.angle_to(to)) <= deg_to_rad(w["assist"]):
			best = to.length()
			aim = to.normalized()
	if best < INF:
		facing = Vector2.from_angle(snappedf(aim.angle(), PI / 4.0))


## How far an attack reaches toward `to`, including the diagonal leeway.
func _reach_to(w: Dictionary, to: Vector2) -> float:
	return w["reach"] * (1.0 + w["diagonal"] * absf(sin(2.0 * to.angle()))) + T.SLIME_RADIUS


func _strike(w: Dictionary) -> void:
	for s in arena.slimes.duplicate():
		if already_hit.has(s):
			continue
		var hit := false
		if w.has("radius"):
			hit = s.position.distance_to(position + aim * 26.0) <= w["radius"] + T.SLIME_RADIUS
		else:
			var to: Vector2 = s.position - position
			var in_arc := absf(aim.angle_to(to)) <= deg_to_rad(w["arc"])
			hit = to.length() <= _reach_to(w, to) and (in_arc or to.length() < 12.0)
		if hit:
			already_hit.append(s)
			var push: Vector2 = (s.position - position).normalized()
			s.take_hit(w["damage"] + arena.weapon_bonus(who, action), push * w["knock"])


func _magic(dt: float) -> void:
	if swimming:
		if spell_buffer > 0.0:
			spell_buffer = 0.0
			arena.sfx.play("deny")
		return
	if action == "cast":
		action_t += dt
		if action_t >= T.CAST_TIME:
			action = ""
	if spell_charging:
		spell_charge_t += dt
		if spell_charge_t >= T.ARROW_CHARGE and spell_charge_t - dt < T.ARROW_CHARGE:
			arena.sfx.play("ready")
		if not Input.is_action_pressed("spell") and action == "":
			spell_charging = false
			_cast(3 if spell_charge_t >= T.ARROW_CHARGE else 1)
		return
	if spell_buffer > 0.0 and action == "":
		spell_buffer = 0.0
		charging = false
		var spell: Dictionary = T.SPELLS[who][spell_i]
		if mp < spell["cost"]:
			arena.sfx.play("deny")
		elif spell["id"] == "arrow":
			spell_charging = true
			spell_charge_t = 0.0
		else:
			_cast(1)


func _cast(count: int) -> void:
	var spell: Dictionary = T.SPELLS[who][spell_i]
	mp -= spell["cost"]
	_begin("cast")
	var opts := {"dir": facing, "damage": spell["damage"], "freeze": spell.get("freeze", 0.0)}
	var id: String = spell["id"]
	if id == "arrow":
		for i in count:
			var o := opts.duplicate()
			o["dir"] = facing.rotated((i - (count - 1) / 2.0) * 0.6)
			o["delay"] = i * 0.07
			arena.add_fx("arrow", position + facing * 10.0 + Vector2(0, -10), o)
	elif id == "volcano":
		arena.star_t = 1.1
		arena.star_at = position + Vector2(0, -14)
		arena.add_fx("volcano", position, opts)
	elif id == "thorn":
		arena.add_fx("thorn", position, opts)
	else:
		arena.add_fx(id, position + facing * 6.0, opts)
	arena.sfx.play("ice" if id == "shatter" or id == "prowler" else "fire")


func hurt(amount: int, push: Vector2) -> void:
	if safe_t > 0.0 or down_t > 0.0 or self != arena.lead():
		return
	cancel()
	hp = maxi(0, hp - amount)
	safe_t = T.HURT_SAFE_TIME
	hurt_t = 0.22
	vel = push
	arena.hitstop = 0.06
	arena.shake = 2.5
	arena.sfx.play("hurt")
	if hp == 0:
		down_t = T.DOWN_TIME
		arena.hero_fainted()


func _draw() -> void:
	if fall_t > 0.0:
		Sprites.draw_fall(self, who, arena.fall_progress(self))
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	if swimming:
		draw_arc(Vector2(0, -4), 13.0 + sin(swim_t * 5.0) * 1.5, 0, TAU, 28, Color(1, 1, 1, 0.4), 1.5)
	else:
		draw_circle(Vector2.ZERO, 8.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	if safe_t > 0.0 and hurt_t <= 0.0 and fmod(safe_t, 0.16) < 0.07:
		return
	if down_t > 0.0:
		draw_set_transform(Vector2(12, -3), -PI / 2.0)
		Sprites.draw(self, who, Sprites.pose(self))
		draw_set_transform(Vector2.ZERO)
		return

	var up := Vector2(0, -z)
	var arc_behind := facing.y < -0.1
	if arc_behind:
		_draw_arc(up)
	var look := Sprites.pose(self)
	if swimming and look[0] != "swim" and look[0] != "found":
		# Strikes and hits have no swimming picture, so the legs stay under the water.
		Sprites.draw(self, who, look, up, Sprites.WAIST)
		if who == "angela":
			Sprites.draw_floaty(self)
	else:
		Sprites.draw(self, who, look, up)
	if not arc_behind:
		_draw_arc(up)
	if found_t > 0.0 and found_t < T.FOUND_TIME - 0.2:
		Pickup.draw_prize(self, found_kind, Sprites.FOUND_ITEM * T.HERO_SCALE, 0.0)
	if self == arena.lead():
		_draw_charge(up)


## The gold crescent of a charged swing. Regular strikes show only the sprite.
func _draw_arc(up: Vector2) -> void:
	if action != "heavy":
		return
	var w: Dictionary = T.WEAPONS[who][action]
	if w.has("radius"):
		return
	var hand := up + Vector2(0, -10)
	var p := clampf((action_t - w["startup"]) / w["active"], 0.0, 1.0)
	var base := aim.angle()

	var half := deg_to_rad(w["arc"])
	var a := base - half + p * half * 2.0
	if action_t >= w["startup"]:
		var fade := 1.0 - clampf((action_t - w["startup"] - w["active"]) / w["recover"], 0.0, 1.0)
		var pts := PackedVector2Array()
		var steps := 12
		for i in steps + 1:
			pts.append(hand + Vector2.from_angle(lerpf(base - half, a, i / float(steps))) * w["reach"])
		for i in range(steps, -1, -1):
			var grow := i / float(steps)
			pts.append(hand + Vector2.from_angle(lerpf(base - half, a, grow)) * (w["reach"] - 1.0 - 9.0 * grow))
		if p > 0.05:
			var tint := Color(1, 0.85, 0.4, 0.95 * fade)
			draw_colored_polygon(pts, tint)



func _draw_charge(up: Vector2) -> void:
	var amount := 0.0
	var tint := Color(1, 1, 1)
	if charging and charge_t > 0.2:
		amount = clampf(charge_t / T.WEAPONS[who]["charge_time"], 0.0, 1.0)
	elif spell_charging:
		amount = clampf(spell_charge_t / T.ARROW_CHARGE, 0.0, 1.0)
		tint = Color(1, 0.6, 0.25)
	if amount <= 0.0:
		return
	var c := up + Vector2(0, -17)
	if amount >= 1.0:
		var pulse := 23.0 + sin(Time.get_ticks_msec() * 0.02) * 2.0
		draw_arc(c, pulse, 0, TAU, 28, Color(1, 0.9, 0.4), 2.0)
	else:
		draw_arc(c, 23.0, -PI / 2.0, -PI / 2.0 + TAU * amount, 28, tint, 1.5)
