extends Node2D
## Temporary tool fixtures and shared party selection in the actual Arena2 field.

const NAMES := ["Popstone Bombs","Latchline","Springheels","Mothlight Lantern"]
const COLORS := [Color("#f69770"),Color("#8edade"),Color("#f2cb6f"),Color("#a7a7fb")]
const ICONS := [preload("res://art/items/popstone-bomb.png"),preload("res://art/items/latchline.png"),preload("res://art/items/springheels.png"),preload("res://art/items/mothlight-lantern.png")]
const CRACK := Rect2(205,118,22,14)
const GAP := Rect2(290,119,15,40)
const ANCHORS := [Vector2(318,132),Vector2(342,155)]
const DUMMY_HOME := Vector2(354,132)
const FRAGILE := Rect2(390,122,47,14)
const RAMP := Rect2(441,111,21,39)
const TRAIL := Vector2(531,119)
const SECRETS := [Vector2(549,115),Vector2(572,117),Vector2(592,111)]
const SECRET_NAMES := ["Gold","Health amulet","Magic amulet"]
const BOMB_FUSE := 2.4
const THROW_TIME := 0.35
const RUN_SPEED := 195.0
const RUN_ACCEL := 900.0
const RUN_WINDUP := 0.3       # feet kick up dust in place before the dash
const RUN_BONK := 110.0       # bounce back after dashing into something solid
const RUN_TURN := TAU          # steering, in radians per second: a quarter turn takes 0.25 s
const HOOK_CAST_SPEED := 220.0
const HOOK_REEL_SPEED := 140.0
# From beside a left rock, base reaches the middle and plus reaches the right rock.
const HOOK_REACH := 170.0
const HOOK_REACH_PLUS := 340.0
const HOOK_RAMP := 90.0        # the chain gains its starting speed again every this many pixels
const HOOK_RAMP_MAX := 3.0
const HOOK_STUN := 1.5
const HOOK_STUN_PLUS := 3.0
const SECRET_COLORS := [Color("#f5cf64"),Color("#ee8eaa"),Color("#92ceff")]
const T = preload("res://scripts/tuning.gd")
const Pictures = preload("res://scripts/pictures.gd")
var has_fixtures := true          # the Arena2.5 stands, wall, gap, strip, target and secrets
var anchors: Array = ANCHORS
var arena: Node2D
var selected := Vector2i(-1,0)
var contacted := Vector2i(-1,0)
var bombs := 0
var wall_open := false
var bomb_left := 0.0
var bomb_pos := Vector2.ZERO
var bomb_carry := false
var throw_left := 0.0
var throw_origin := Vector2.ZERO
var throw_target := Vector2.ZERO
var run_active := false
var run_speed := 0.0
var run_dir := Vector2.ZERO
var run_safe := Vector2.ZERO
var run_grace := 0.0
var run_want := Vector2.ZERO
var run_wind := 0.0
var hook_phase := ""
var hook_kind := ""
var hook_end := Vector2.ZERO
var hook_tip := Vector2.ZERO
var hook_start := Vector2.ZERO
var hook_plus := false
var hook_enemy: Node2D
var hook_hero: Node2D
var hook_pull_to := Vector2.ZERO
var hook_from := Vector2.ZERO
var hook_best := 0.0
var hook_stall := 0.0
var dummy := DUMMY_HOME
var stun := 0.0
var lantern := false
var collected: Array[bool] = [false,false,false]
var cooldown := 0.0
var fx_time := 0.0
var fx_target := Vector2.ZERO
var fx_kind := -1
var age := 0.0
var notice := ""
var notice_t := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func stand(i: int, plus: bool) -> Vector2:
	return Vector2(211 + i * 88 + (29 if plus else 0), 74)

func closest(p: Vector2, radius: float = 19.0) -> Vector2i:
	var best := Vector2i(-1,0)
	for i in NAMES.size():
		for v in 2:
			var d := p.distance_to(stand(i,v == 1))
			if d <= radius:
				radius = d
				best = Vector2i(i,v)
	return best

func reset() -> void:
	selected = Vector2i(-1,0)
	contacted = Vector2i(-1,0)
	bombs = 0
	wall_open = false
	bomb_left = 0.0
	bomb_carry = false
	throw_left = 0.0
	run_active = false
	run_speed = 0.0
	hook_phase = ""
	hook_hero = null
	hook_enemy = null
	dummy = DUMMY_HOME
	stun = 0.0
	lantern = false
	collected = [false,false,false]
	cooldown = 0.0
	fx_time = 0.0
	notice = ""
	notice_t = 0.0
	age = 0.0
	queue_redraw()

func tick(dt: float) -> void:
	age += dt
	cooldown = maxf(cooldown-dt,0)
	stun = maxf(stun-dt,0)
	fx_time = maxf(fx_time-dt,0)
	notice_t = maxf(notice_t-dt,0)
	var hero: Node2D = arena.lead()
	step_bomb(dt,hero)
	step_hook(dt)
	if hero.hurt_t > 0.0 and running():
		stop_run(hero)
	var touching := closest(hero.position, 12.0) if hero.z <= 0.0 and not hooking() else Vector2i(-1,0)
	if touching != contacted:
		contacted = touching
		if touching.x >= 0:
			equip(touching)
	if lantern and has_fixtures:
		for i in SECRETS.size():
			if not collected[i] and reveal(SECRETS[i]) and hero.position.distance_to(SECRETS[i]) < 10:
				collected[i] = true
				if i == 0: arena.collect_drop("gold", T.SECRET_GOLD)
				if i == 1: arena.take_upgrade("heart")
				if i == 2: arena.take_upgrade("magic")
				report("Found " + SECRET_NAMES[i] + ".")
	queue_redraw()

func report(line: String) -> void:
	notice = line
	notice_t = 2.4

func status() -> String:
	if notice_t > 0: return notice
	if selected.x < 0: return "Walk onto a tool stand to equip it."
	if selected.x == 2: return "Hold R / RT to dash. A / Space jumps." + (" Steer to turn." if selected.y == 1 else "")
	if selected.x == 0 and bomb_carry: return "R / RT: throw the bomb. The fuse is still running."
	if selected == Vector2i(0,1) and bomb_left > 0 and throw_left <= 0 and arena.lead().position.distance_to(bomb_pos) <= 19.0:
		return "R / RT: pick up the lit bomb."
	var suffix := "  %d/%d" % [bombs,capacity()] if selected.x == 0 else ""
	return "R / RT: " + NAMES[selected.x] + (" +" if selected.y == 1 else "") + suffix

func equip(which: Vector2i) -> void:
	if which != Vector2i(0,1): bomb_carry = false
	if which.x != 2 and running(): stop_run(arena.lead())
	selected = which
	cooldown = 0.0
	lantern = false
	bombs = capacity() if selected.x == 0 else 0
	report(NAMES[selected.x] + (" + equipped." if selected.y == 1 else " equipped.") + (" Hold R / RT to run." if selected.x == 2 else " R / RT to use."))

func capacity() -> int:
	return 5 if selected.y == 1 else 3

func radius() -> float:
	return 70.0 if selected.y == 1 else 40.0

func center() -> Vector2:
	return (arena.lead().position + arena.partner().position) * 0.5

func reveal(p: Vector2) -> bool:
	return lantern and center().distance_to(p) <= radius()

func blocked(p: Vector2, airborne: bool = false) -> bool:
	return has_fixtures and ((not wall_open and CRACK.grow(2).has_point(p)) or GAP.grow(1).has_point(p) or (not airborne and FRAGILE.grow(1).has_point(p)))

func on_strip(p: Vector2) -> bool:
	return has_fixtures and FRAGILE.grow(1).has_point(p)

func allow_step(origin: Vector2, target: Vector2, airborne: bool) -> Vector2:
	return origin if blocked(target,airborne) and not blocked(origin,airborne) else target

func step_bomb(dt: float, hero: Node2D) -> void:
	if bomb_left <= 0.0:
		return
	if bomb_carry:
		bomb_pos = hero.position + hero.facing * 9.0
	elif throw_left > 0.0:
		throw_left = maxf(throw_left - dt, 0.0)
		bomb_pos = throw_origin.lerp(throw_target,1.0-throw_left/THROW_TIME)
	bomb_left = maxf(bomb_left - dt,0.0)
	if bomb_left > 0.0:
		return
	bomb_carry = false
	throw_left = 0.0
	fx_target = bomb_pos
	fx_kind = 0
	fx_time = 0.35
	if has_fixtures and CRACK.grow(16).has_point(bomb_pos): wall_open = true
	for slime in arena.slimes.duplicate():
		if blast_hits(slime):
			slime.take_hit(blast_damage(),bomb_pos.direction_to(slime.position)*75.0)
	report("Popstone Bombs: %d/%d left." % [bombs,capacity()] if selected.x==0 else "Popstone bomb went off.")

func blast_hits(slime: Node2D) -> bool:
	return slime.position.distance_to(bomb_pos) < blast_reach()

func blast_reach() -> float:
	return 22.0

func blast_damage() -> int:
	return 2

func use_bomb(hero: Node2D, dir: Vector2, plus: bool) -> void:
	if bomb_left > 0.0:
		if plus and bomb_carry:
			bomb_carry = false
			throw_origin = bomb_pos
			throw_target = throw_origin
			for i in range(1,14):
				var p := throw_origin + dir * (i*4.0)
				if blocked(p,true) or arena.collide(p,4.0).distance_to(p) > 1.0: break
				throw_target = p
			throw_left = THROW_TIME
			report("Bomb thrown. Same fuse.")
		elif plus and throw_left <= 0.0 and hero.position.distance_to(bomb_pos) <= 19.0:
			bomb_carry = true
			report("Bomb picked up. R / RT to throw.")
		else:
			report("One bomb at a time. Let the fuse run.")
		return
	if bombs <= 0:
		report("Pouch empty. Step off and back onto a bomb stand.")
		return
	bombs -= 1
	var p: Vector2 = hero.position + dir*6.0
	bomb_pos = arena.collide(p,4.0)
	if blocked(bomb_pos,true): bomb_pos = hero.position
	bomb_left = BOMB_FUSE
	report("Bomb placed. Step back." if not plus else "Bomb placed. R / RT again to lift it.")

func running() -> bool:
	return run_active

func jump_bonus() -> float:
	return 38.0 if selected == Vector2i(2,1) else 0.0

func start_run(hero: Node2D, dir: Vector2) -> void:
	if running() or hooking() or hero.z > 0.0: return
	run_dir = dir if dir != Vector2.ZERO else Vector2.DOWN
	run_safe = hero.position
	run_speed = 60.0
	run_wind = RUN_WINDUP
	run_grace = 0.0
	run_want = run_dir
	run_active = true
	report("Dashing. Release R / RT to stop.")

func stop_run(hero: Node2D) -> void:
	run_active = false
	run_speed = 0.0
	if on_strip(hero.position): hero.position = run_safe
	hero.vel = Vector2.ZERO
	hero.grace_t = 0.0

## Same eight directions as walking, but the run curves toward them instead of
## snapping. Speed is kept, and neutral keeps the heading.
func steer_run(dt: float) -> void:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down", 0.3)
	if dir == Vector2.ZERO:
		run_grace = 0.0
		return
	dir = Vector2.from_angle(snappedf(dir.angle(), PI / 4.0))
	# Same leeway as walking, so letting go of a diagonal does not bend the run.
	var off_diagonal := absf(run_want.x * run_want.y) > 0.1 and absf(dir.x * dir.y) < 0.1 and run_want.dot(dir) > 0.5
	run_grace = run_grace + dt if off_diagonal else 0.0
	if not off_diagonal or run_grace >= T.DIAGONAL_GRACE:
		run_want = dir
	run_dir = Vector2.from_angle(rotate_toward(run_dir.angle(), run_want.angle(), RUN_TURN * dt))

## Runs on the spot. The stick picks the direction the dash will start in.
func wind_up(hero: Node2D, dt: float) -> void:
	run_wind -= dt
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down", 0.3)
	if dir != Vector2.ZERO:
		run_dir = Vector2.from_angle(snappedf(dir.angle(), PI / 4.0))
		run_want = run_dir
	hero.facing = Vector2.from_angle(snappedf(run_dir.angle(), PI / 4.0))
	hero.vel = Vector2.ZERO
	hero.jump_buffer = 0.0
	hero.walk_t += dt*4.5

func step_run(hero: Node2D, dt: float) -> bool:
	if not running(): return false
	var held := Input.is_action_pressed("use_tool")
	# Releasing in mid-air or over the fragile strip carries on to safe ground first.
	if not held and hero.z <= 0.0 and not on_strip(hero.position):
		stop_run(hero)
		return false
	if run_wind > 0.0:
		wind_up(hero, dt)
		return true
	# Both versions can jump mid-dash. Only plus steers.
	if held and selected.y == 1: steer_run(dt)
	hero.facing = Vector2.from_angle(snappedf(run_dir.angle(), PI / 4.0))
	run_speed = move_toward(run_speed,RUN_SPEED*arena.speed_scale(hero),RUN_ACCEL*dt)
	var proposed: Vector2 = hero.position + run_dir*run_speed*dt
	var next: Vector2 = arena.collide(proposed,7)
	# Brushing past a wall or rock slides along it. Running into one stops.
	if blocked(next,true) or proposed.distance_to(next) > maxf(1.0, run_speed*dt*0.6):
		var fast := run_speed > 150.0
		stop_run(hero)
		if fast:
			hero.vel = -run_dir*RUN_BONK
			hero.hurt_t = 0.2
			arena.shake = 2.5
			arena.sfx.play("hit")
			report("Bonk!")
		return true
	hero.position = next
	hero.vel = run_dir*run_speed
	hero.walk_t += run_speed*dt/55.0
	if not on_strip(next): run_safe = next
	if not held and hero.z <= 0.0 and not on_strip(next):
		stop_run(hero)
	return true

func hooking() -> bool:
	return not hook_phase.is_empty()

func start_hook(hero: Node2D, dir: Vector2, plus: bool) -> void:
	if hooking() or running() or hero.z > 0.0: return
	hook_hero = hero
	hook_hero.vel = Vector2.ZERO
	hook_plus = plus
	hook_start = hero.position
	hook_tip = hook_start
	var reach := HOOK_REACH_PLUS if plus else HOOK_REACH
	reach = hook_clear(hook_start, dir, reach)
	hook_end = hook_start + dir * reach
	hook_from = hook_start
	hook_kind = ""
	hook_enemy = null
	var candidates: Array[Array] = []
	for anchor in anchors:
		candidates.append([anchor,"ring",null,10.0])
	if has_fixtures: candidates.append([dummy,"dummy",null,10.0])
	for enemy in arena.slimes:
		candidates.append([enemy.position,"enemy",enemy,12.0])
	var best := reach + 1.0
	for entry in candidates:
		var p: Vector2 = entry[0]
		var delta := p - hook_start
		var along := delta.dot(dir)
		if along <= 8.0 or along >= best or absf(delta.cross(dir)) > entry[3]: continue
		best = along
		hook_end = p
		hook_kind = entry[1]
		hook_enemy = entry[2]
	hook_phase = "fire"
	report("Latchline out…")

## How far the chain can go before a wall, rock or person stops it.
func hook_clear(from: Vector2, dir: Vector2, reach: float) -> float:
	var d := 0.0
	while d < reach:
		var p := from + dir * (d + 2.0)
		if not Rect2(21,21,598,342).has_point(p): return d
		for rock in arena.ROCKS:
			if p.distance_to(Vector2(rock.x,rock.y)) < rock.z: return d
		for n in arena.npcs:
			if p.distance_to(n.position) < n.RADIUS: return d
		d += 2.0
	return reach

## Short casts keep their old pace. Long ones speed up so nobody waits on the chain.
func hook_speed(base: float, at: Vector2) -> float:
	return base * minf(1.0 + at.distance_to(hook_from)/HOOK_RAMP, HOOK_RAMP_MAX)

func step_hook(dt: float) -> void:
	if not hooking(): return
	if not is_instance_valid(hook_hero):
		hook_phase = ""
		return
	match hook_phase:
		"fire":
			# A long cast takes a moment, so it follows an enemy that shifts a little.
			if hook_kind == "enemy" and is_instance_valid(hook_enemy) and hook_enemy.position.distance_to(hook_end) < 14.0:
				hook_end = hook_enemy.position
			hook_tip = hook_tip.move_toward(hook_end,hook_speed(HOOK_CAST_SPEED,hook_tip)*dt)
			if hook_tip.distance_squared_to(hook_end) > 0.01: return
			if hook_kind == "ring":
				hook_phase = "reel"
				report("Latched! Reeling in.")
				return
			var valid_enemy := is_instance_valid(hook_enemy) and hook_enemy.position.distance_to(hook_end) < 14.0
			if hook_kind == "dummy" or valid_enemy:
				var duration := HOOK_STUN_PLUS if hook_plus else HOOK_STUN
				if valid_enemy:
					hook_enemy.knock = Vector2.ZERO
					hook_enemy.frozen_t = maxf(hook_enemy.frozen_t,duration)
				else: stun = duration
				if hook_plus:
					hook_pull_to = arena.collide(hook_start + hook_start.direction_to(hook_end)*18.0,7)
					hook_phase = "pull"
					hook_from = hook_end
					hook_best = INF
					hook_stall = 0.0
					report("Pulling the stunned target.")
					return
				report("Target stunned in place.")
			else:
				report("No latch. Face a stone ring or enemy.")
			hook_phase = "return"
			hook_from = hook_tip
		"reel":
			hook_hero.position = hook_hero.position.move_toward(hook_end,hook_speed(HOOK_REEL_SPEED,hook_hero.position)*dt)
			hook_hero.walk_t += dt*1.5
			if hook_hero.position.distance_squared_to(hook_end) < 0.01:
				hook_phase = ""
				report("Crossed with Latchline.")
		"pull":
			if hook_kind == "enemy" and not is_instance_valid(hook_enemy):
				hook_phase = "return"
				hook_from = hook_tip
				return
			var previous: Vector2 = hook_enemy.position if hook_kind == "enemy" else dummy
			var next := previous.move_toward(hook_pull_to,hook_speed(HOOK_REEL_SPEED,previous)*dt)
			if hook_kind == "enemy": hook_enemy.position = next
			else: dummy = next
			hook_tip = next
			# Let go if a rock or person holds the target back.
			var left := previous.distance_to(hook_pull_to)
			hook_stall = 0.0 if left < hook_best - 0.1 else hook_stall + dt
			hook_best = minf(hook_best,left)
			if hook_tip.distance_squared_to(hook_pull_to) < 0.01 or hook_stall > 0.15:
				hook_phase = "return"
				hook_from = hook_tip
		"return":
			hook_tip = hook_tip.move_toward(hook_hero.position,hook_speed(HOOK_CAST_SPEED,hook_tip)*dt)
			if hook_tip.distance_squared_to(hook_hero.position) < 0.01:
				hook_phase = ""

func activate() -> void:
	if cooldown > 0.0:
		return
	var hero: Node2D = arena.lead()
	var here: Vector2 = hero.position
	var dir: Vector2 = hero.facing.normalized()
	var plus := selected.y == 1
	cooldown = 0.22
	match selected.x:
		0:
			use_bomb(hero,dir,plus)
		1:
			start_hook(hero,dir,plus)
		2:
			start_run(hero,dir)
		3:
			lantern = not lantern
			report(("Follow the moth." if plus else "Find secrets in the light.") if lantern else "Lantern lowered.")
		_:
			report("Walk onto a tool stand to equip one.")
	queue_redraw()

func _draw() -> void:
	if has_fixtures: draw_fixtures()
	draw_effects()

func draw_fixtures() -> void:
	var near := closest(arena.lead().position)
	for i in NAMES.size():
		var x := stand(i,false).x
		draw_rect(Rect2(x-15,46,65,48), Color("#1d2831"))
		draw_rect(Rect2(x-15,46,65,48), Color("#536966"),false)
		draw_string(ThemeDB.fallback_font, Vector2(x-13,56),NAMES[i],HORIZONTAL_ALIGNMENT_LEFT,-1,7,COLORS[i])
		for v in 2:
			var p := stand(i,v == 1)
			var current := selected == Vector2i(i,v)
			var picked := near == Vector2i(i,v)
			draw_rect(Rect2(p-Vector2(9,9),Vector2(18,18)),Color("#405969") if current else Color("#2d4050"))
			draw_rect(Rect2(p-Vector2(9,9),Vector2(18,18)),COLORS[i] if current or picked else Color("#657f80"),false)
			draw_texture_rect(ICONS[i],Rect2(p-Vector2(32,32)/3.0,Vector2(64,64)/3.0),false)
			if v == 1: draw_string_outline(ThemeDB.fallback_font,p+Vector2(4,10),"+",HORIZONTAL_ALIGNMENT_LEFT,-1,11,3,Color("#1d1a2b"))
			if v == 1: draw_string(ThemeDB.fallback_font,p+Vector2(4,10),"+",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color.WHITE)
	if not wall_open:
		draw_rect(CRACK,Color("#654b4d"))
		draw_rect(CRACK,COLORS[0],false)
		draw_polyline(PackedVector2Array([Vector2(207,126),Vector2(214,121),Vector2(214,130),Vector2(223,124)]),COLORS[0],1)
	draw_rect(GAP,Color("#1a2431"))
	draw_rect(GAP,Color("#415469"),false)
	for i in ANCHORS.size():
		draw_arc(ANCHORS[i],5,0,TAU,14,COLORS[1] if i==0 else Color("#efc689"),2)
	draw_circle(dummy,5,Color("#fae0a5") if stun>0 else Color("#83b079"))
	draw_rect(FRAGILE,Color("#435f65"))
	draw_rect(FRAGILE,Color("#82bbc1"),false)
	for i in 5:
		draw_line(RAMP.position+Vector2(0,i*8),RAMP.position+Vector2(RAMP.size.x,i*8),Color("#ad8955"),1)

func draw_effects() -> void:
	if lantern:
		draw_circle(center(),radius(),Color(0.31,0.39,0.96,0.19))
		draw_arc(center(),radius(),0,TAU,56,Color(0.61,0.70,1,0.66),1)
		for i in range(13 if has_fixtures else 0):
			var p := TRAIL + Vector2(i*5,sin(i*0.34)*5)
			if reveal(p): draw_circle(p,1.4,Color("#a8adfa"))
		for i in (SECRETS.size() if has_fixtures else 0):
			var p: Vector2 = SECRETS[i]
			if not collected[i] and reveal(p):
				draw_colored_polygon(PackedVector2Array([p+Vector2(0,-4),p+Vector2(4,0),p+Vector2(0,4),p+Vector2(-4,0)]),SECRET_COLORS[i])
		if has_fixtures and selected.y == 1 and collected.has(false):
			var p: Vector2 = arena.lead().position.move_toward(TRAIL,44.0)+Vector2(sin(age*8)*3,-8+cos(age*10)*3)
			draw_circle(p-Vector2(2,0),2,Color("#fff6de"))
			draw_circle(p+Vector2(2,0),2,COLORS[3])
	if bomb_left > 0.0:
		var lift := 12.0 if bomb_carry else sin((1.0-throw_left/THROW_TIME)*PI)*16.0 if throw_left > 0.0 else 0.0
		var p := bomb_pos - Vector2(0,3.0+lift)
		draw_circle(bomb_pos,4.5,Color(0,0,0,0.27))
		draw_bomb(p)
		draw_arc(p,10,0,TAU * bomb_left/BOMB_FUSE,20,Color("#eeb586"),1)
	if running() and run_wind > 0.0:
		for i in 4:
			var puff := fmod(age*5.0 + i*0.25, 1.0)
			var at: Vector2 = arena.lead().position - run_dir*(4.0+puff*13.0) + run_dir.orthogonal()*((i-1.5)*3.0) - Vector2(0,puff*4.0)
			draw_circle(at,1.5+puff*2.0,Color(0.96,0.92,0.78,0.8*(1.0-puff)))
	elif running():
		for i in 3:
			var p: Vector2 = arena.lead().position - Vector2(0,arena.lead().z) - run_dir*(5+i*3)+run_dir.orthogonal()*((i-1)*3)
			draw_line(p,p-run_dir*(6+i),COLORS[2],1)
	if hooking() and is_instance_valid(hook_hero):
		var hand: Vector2 = hook_hero.position + Vector2(0,-7)
		var tip := hook_tip + Vector2(0,-7.0 - hook_lift())
		var direction := hand.direction_to(tip)
		draw_line(hand,tip,Color("#202633"),2)
		for i in range(7,int(hand.distance_to(tip)) - 5,14):
			Pictures.draw(self,"latchline-chain-link",tip - direction*i,0,Color.WHITE,direction.angle())
		if hook_shows():
			Pictures.draw(self,"latchline-clasp",tip,0 if hook_phase == "fire" else 1,Color.WHITE,direction.angle() + PI/2.0)
	if fx_time > 0:
		if fx_kind == 0: draw_arc(fx_target,24-fx_time*50,0,TAU,24,COLORS[0],2)


## How much higher than usual the end of the chain is.
func hook_lift() -> float:
	return 0.0


## Whether the clasp at its end is to be seen.
func hook_shows() -> bool:
	return true


func draw_bomb(at: Vector2) -> void:
	draw_texture_rect(ICONS[0],Rect2(at-Vector2(8,9),Vector2(16,16)),false,Color(2.0,1.1,0.9) if bomb_left < 0.6 and int(age*14)%2 == 0 else Color.WHITE)
