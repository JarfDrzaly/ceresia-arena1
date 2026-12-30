extends "res://scripts/water_foe.gd"
## Kelsira, the knight with the parry shield. She bashes in once the Shard-Changed Fish is
## beaten. Whatever comes at her from the front, blows, magic or chain, the shield turns away.
## She leaps to a platform in line with them, aims, and charges across the water on her shield.
## She always overshoots, swerves to a stop with her back turned, and looks around for them:
## that is when the Latchline catches her, drags her over and leaves her dazed. From half health she turns
## around and charges a second time before she loses her balance.
##
## bash, guard, (shove), aim, charge, swerve, open, reeled, stun, leap, beaten, gone

const DAMAGE := 2
const SHOVE_DAMAGE := 1
const FRONT := 80.0              # degrees to either side that the shield covers
const BAND := 15.0               # half as wide as what she charges through
const PAST := 4.4                # tiles beyond them where she comes to a stop
const LOCK := 0.25               # the line stops following this long before she goes
const LEAP := 0.5
const SWERVE := 0.55
const SHOVE_WARN := 0.45
const LEAP_HEIGHT := 46.0
const EDGE := 24.0               # how far from a platform's middle she steps

var origin := Vector2.ZERO       # the room's corner
var way := Vector2.RIGHT         # where the charge goes
var goal := Vector2.ZERO         # where it, or a leap, ends
var from := Vector2.ZERO
var high := 0.0                  # off the ground
var bit := false
var charges := 0                 # in a row
var leaps := 0
var waited := 0.0
var landed := false              # came down after bashing in, so she has something to say
var bend := 1.0
var shoved := -9.0               # when she last struck with the shield, by her own clock


func _init() -> void:
	no_hook = true               # the Latchline asks her itself, see water_tools.gd


func _ready() -> void:
	full = int(F.n("kelsira_hp"))
	hp = full
	dir = Vector2.DOWN
	_enter("guard", 1.4)


func busy() -> bool:
	return state in ["aim", "charge", "swerve", "shove"]


func half_gone() -> bool:
	return hp * 2 <= full


## Through the north wall, down onto this platform.
func bash_in(i: int) -> void:
	position = origin + Vector2(12.5, 0.6) * arena.level.tile
	from = position
	goal = arena.level.platform_mid(i)
	_enter("bash", 0.7)


## Nothing reaches her in the air, or while she comes and goes.
func away() -> bool:
	return state in ["bash", "leap", "beaten", "gone"]


## Whether something that flies this way gets past the shield.
func back_turned(flying: Vector2) -> bool:
	return state in ["stun", "reeled"] or absf(dir.angle_to(-flying)) >= deg_to_rad(FRONT)


func _act(hero: Node2D, dt: float) -> void:
	var to: Vector2 = hero.position - position
	match state:
		"bash", "leap":
			var long := 0.7 if state == "bash" else LEAP
			var k := clampf(1.0 - state_t / long, 0.0, 1.0)
			position = from.lerp(goal, k)
			high = sin(k * PI) * LEAP_HEIGHT
			if state == "leap" and to.length() > 1.0:
				dir = to.normalized()
			if state_t <= 0.0:
				high = 0.0
				arena.sfx.play("slam")
				arena.shake = maxf(arena.shake, 6.0 if state == "bash" else 2.0)
				landed = state == "bash"
				waited = 0.0
				_enter("guard", F.n("kelsira_guard"))
		"guard":
			waited += dt
			if to.length() > 1.0:
				dir = Vector2.from_angle(rotate_toward(dir.angle(), to.angle(), F.n("kelsira_turn") * dt))
			if not able(hero):
				return
			if to.length() < 40.0 and not back_turned(-to.normalized()):
				_enter("shove", SHOVE_WARN)
				arena.sfx.play("knock")
				return
			_line_up(hero, dt)
			if state_t <= 0.0:
				if _in_line(hero):
					charges = 1
					_aim(hero, F.n("kelsira_warn"))
				elif waited > F.n("kelsira_guard") + 0.35:
					_leap_to_line(hero)
		"shove":
			if state_t <= 0.0:
				arena.sfx.play("swing")
				shoved = life_t
				strike(hero, position + dir * 18.0, 26.0, SHOVE_DAMAGE, dir * 260.0)
				_enter("guard", 0.5)
		"aim":
			if state_t > LOCK:
				_track(hero)
			dir = way
			if state_t <= 0.0:
				bit = false
				_enter("charge", 3.0)
				arena.sfx.play("gust")
				arena.sfx.play("swing")
		"charge":
			position = position.move_toward(goal, F.n("kelsira_speed") * dt)
			if fmod(life_t, 0.1) < dt:
				arena.add_fx("ripple", position, {"size": 15.0})
			if not bit and strike(hero, position, 21.0, DAMAGE, way * 220.0):
				bit = true
			if position.distance_to(goal) < 34.0 or state_t <= 0.0:
				from = position
				bend = 1.0 if charges % 2 == 1 else -1.0
				_enter("swerve", SWERVE)
				arena.sfx.play("splash")
		"swerve":
			# She slides to a stop level with them, in a bow.
			var level_with := goal + way.orthogonal() * (hero.position - goal).dot(way.orthogonal())
			var k := clampf(1.0 - state_t / SWERVE, 0.0, 1.0)
			position = _inside(from.lerp(level_with, k) + way.orthogonal() * sin(k * PI) * 26.0 * bend)
			dir = way
			if fmod(life_t, 0.08) < dt:
				arena.add_fx("ripple", position, {"size": 20.0})
			if state_t <= 0.0:
				if half_gone() and charges < 2 and able(hero):
					charges += 1
					_aim(hero, F.n("kelsira_warn") * 0.8)
				else:
					_enter("open", F.n("kelsira_open"))
		"open":
			# Where did they go? She looks left and right, never behind her.
			dir = way.rotated(sin((F.n("kelsira_open") - state_t) * 5.0) * 0.9)
			if state_t <= 0.0:
				_leap_to_line(hero)
		"reeled":
			position = position.move_toward(goal, 520.0 * dt)
			if position.distance_to(goal) < 1.0:
				arena.sfx.play("slam")
				arena.shake = maxf(arena.shake, 3.0)
				_enter("stun", F.n("kelsira_stun"))
		"stun":
			if state_t <= 0.0:
				_leap_to_line(hero)
		"beaten":
			if state_t <= 0.0:
				from = position
				goal = origin + Vector2(12.5, -1.5) * arena.level.tile
				_enter("gone", 0.8)
				arena.sfx.play("jump")
		"gone":
			var k := clampf(1.0 - state_t / 0.8, 0.0, 1.0)
			position = from.lerp(goal, k)
			high = sin(k * PI * 0.6) * LEAP_HEIGHT * 1.6
			if state_t <= 0.0:
				arena.kelsira_left()


func _inside(p: Vector2) -> Vector2:
	return p.clamp(origin + Vector2(1.7, 1.8) * arena.level.tile, origin + Vector2(23.3, 13.4) * arena.level.tile)


## The nearest platform to this spot.
func _platform_by(p: Vector2) -> int:
	var i: int = arena.level.platform_at(arena.level.cell_of(p))
	if i >= 0:
		return i
	var best := 0
	for k in 9:
		if arena.level.platform_mid(k).distance_to(p) < arena.level.platform_mid(best).distance_to(p):
			best = k
	return best


func _in_line(hero: Node2D) -> bool:
	var to: Vector2 = hero.position - position
	if hero.swimming or _platform_by(position) == _platform_by(hero.position):
		return true
	var a := _platform_by(position)
	var b := _platform_by(hero.position)
	if a / 3 == b / 3 and absf(to.y) < 10.0:
		return true
	# Above or below them only with room to overshoot.
	var past := hero.position + Vector2(0, signf(to.y) * PAST * arena.level.tile)
	return a % 3 == b % 3 and absf(to.x) < 10.0 and _inside(past).distance_to(hero.position) > 60.0


func edge() -> float:
	return EDGE


## Sidesteps on her platform until she is level with them.
func _line_up(hero: Node2D, dt: float) -> void:
	if hero.swimming:
		return
	var a := _platform_by(position)
	var b := _platform_by(hero.position)
	if a == b:
		return
	var mid: Vector2 = arena.level.platform_mid(a)
	var spot := position
	if a / 3 == b / 3:
		spot.y = clampf(hero.position.y, mid.y - edge(), mid.y + edge())
	elif a % 3 == b % 3:
		spot.x = clampf(hero.position.x, mid.x - edge(), mid.x + edge())
	position = position.move_toward(spot, 70.0 * dt)


## Beside them in their row, and every third time above or below them, wherever she has room
## to overshoot.
func _leap_to_line(hero: Node2D) -> void:
	leaps += 1
	var i := _platform_by(hero.position)
	var here := _platform_by(position)
	var row := i / 3
	var col := i % 3
	var beside := []
	for c in [col - 1, col + 1]:
		if c >= 0 and c < 3:
			beside.append(row * 3 + c)
	if leaps % 3 == 0 and row == 1:
		beside = [i - 3, i + 3]
	# Not where she stands already, if there is a choice.
	if beside.size() > 1:
		beside.erase(here)
	var to: int = beside[leaps % beside.size()]
	var mid: Vector2 = arena.level.platform_mid(to)
	from = position
	goal = mid
	if to / 3 == row:
		goal.y = clampf(hero.position.y, mid.y - edge(), mid.y + edge())
	else:
		goal.x = clampf(hero.position.x, mid.x - edge(), mid.x + edge())
	_enter("leap", LEAP)
	arena.sfx.play("jump")


func _aim(hero: Node2D, long: float) -> void:
	_enter("aim", long)
	_track(hero)
	arena.sfx.play("ready")


## Along their row or column. Whoever swims, or shares her platform, she comes at directly.
func _track(hero: Node2D) -> void:
	var to: Vector2 = hero.position - position
	if to.length() < 1.0:
		to = dir
	if hero.swimming or _platform_by(position) == _platform_by(hero.position):
		way = Vector2.from_angle(snappedf(to.angle(), PI / 4.0))
	else:
		way = Vector2(signf(to.x), 0) if absf(to.x) > absf(to.y) else Vector2(0, signf(to.y))
	goal = _inside(position + way * (maxf(to.dot(way), 0.0) + PAST * arena.level.tile))


func take_hit(amount: int, push: Vector2, _freeze := 0.0) -> void:
	if away() or hp <= 0:
		return
	if push.length() > 1.0 and not back_turned(push.normalized()):
		flash_t = 0.06
		arena.sfx.play("deny")
		arena.add_fx("spark", position + dir * 18.0 + Vector2(0, -20))
		if arena.show_damage:
			arena.add_fx("popup", position + Vector2(0, -62), {"text": "0"})
		arena.shield_struck()
		return
	hp = maxi(0, hp - amount)
	flash_t = 0.12
	arena.damage_log.append(amount)
	arena.hitstop = 0.05 if amount < 4 else 0.1
	arena.shake = maxf(arena.shake, 1.0 + amount * 0.6)
	arena.sfx.play("hit")
	arena.add_fx("spark", position + Vector2(0, -22))
	if arena.show_damage:
		arena.add_fx("popup", position + Vector2(0, -62), {"text": str(amount)})
	if hp <= 0:
		_enter("beaten", 1.1)
		arena.kelsira_beaten()
	elif state == "guard" and push.length() > 1.0:
		dir = -push.normalized()   # one blow from behind, and she whirls around


## The Latchline arrives, flying this way. True if it got her.
func caught(flying: Vector2, hero: Node2D) -> bool:
	if away() or busy() or state in ["stun", "reeled"] or not back_turned(flying):
		return false
	goal = hero.position + flying * 29.0
	if arena.level.at(goal) != ".":
		# No floor there: onto their platform, on the side she comes from.
		var i := _platform_by(hero.position)
		var mid: Vector2 = arena.level.platform_mid(i)
		goal = goal.clamp(mid - Vector2.ONE * (edge() + 6.0), mid + Vector2.ONE * (edge() + 6.0))
	charges = 0
	_enter("reeled", 1.0)
	arena.sfx.play("hurt")
	arena.shake = maxf(arena.shake, 4.0)
	return true


# --- Her pictures: ten rows, one for each thing she does ---

func _draw() -> void:
	if state == "aim":
		var long := position.distance_to(goal)
		var k := clampf(1.0 - state_t / F.n("kelsira_warn"), 0.0, 1.0)
		draw_set_transform(Vector2.ZERO, way.angle())
		draw_rect(Rect2(0, -BAND, long, BAND * 2.0), Color(1, 0.3, 0.25, 0.12 + 0.28 * k))
		draw_rect(Rect2(0, -BAND, long, BAND * 2.0), Color(1, 0.4, 0.35, 0.9), false, 2.0)
		draw_set_transform(Vector2.ZERO)
	var wet: bool = arena.level.at(position) == "w" and high <= 0.0
	if wet:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
		draw_arc(Vector2.ZERO, 26.0 + sin(life_t * 7.0) * 2.0, 0, TAU, 28, Color(1, 1, 1, 0.7), 2.5)
		draw_set_transform(Vector2.ZERO)
	else:
		_shadow(18.0)
	if state in ["charge", "swerve"] and way.y >= 0.0:
		_spray()
	# While she turns to look for them, the picture does the turning.
	var facing := way if state in ["aim", "charge", "swerve", "open"] else dir
	var east := absf(facing.x) >= absf(facing.y)
	var sheet := "kelsira-e" if east else "kelsira-s" if facing.y > 0.0 else "kelsira-n"
	var tint := _warned() if state in ["aim", "shove"] else Color.WHITE
	tint.a = clampf(state_t / 0.3, 0.0, 1.0) if state == "gone" else 1.0
	show_art(sheet, _frame(), Vector2(0, -high), -1.0 if east and facing.x < 0.0 else 1.0, tint)
	if state in ["charge", "swerve"] and way.y < 0.0:
		_spray()
	draw_set_transform(Vector2(0, -high))
	if state == "stun":
		for i in 3:
			var a := life_t * 5.0 + i * TAU / 3.0
			draw_circle(Vector2(cos(a) * 15.0, -60.0 + sin(a) * 4.5), 2.8, Color("ffe27a"))
	elif state == "open":
		var font := ThemeDB.fallback_font
		var at := Vector2(-6, -76 + sin(life_t * 6.0) * 2.0)
		draw_string_outline(font, at, "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 6, DARK)
		draw_string(font, at, "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("ffe27a"))
		# Here the chain goes: a mark on her back.
		draw_arc(-way * 8.0 + Vector2(0, -30), 11.0 + sin(life_t * 9.0) * 2.0, 0, TAU, 20, Color("ffe27a"), 2.0)
	draw_set_transform(Vector2.ZERO)


## Four pictures to a row, and not every row is full.
func _frame() -> int:
	match state:
		"bash", "leap":
			var k := 1.0 - state_t / (0.7 if state == "bash" else LEAP)
			return 32 + (0 if k < 0.12 else 1 if k < 0.9 else 2)
		"gone": return 33
		"guard":
			if life_t - shoved < 0.24:
				return 5 + int((life_t - shoved) / 0.12)
			return int(life_t * 2.5) % 2
		"shove": return 4
		"aim": return 8 + int(state_t < F.n("kelsira_warn") * 0.6)
		"charge": return 12 + int(life_t * 14.0) % 4
		"swerve": return 16 + clampi(int((1.0 - state_t / SWERVE) * 3.0), 0, 2)
		"open": return 20 + int((F.n("kelsira_open") - state_t) * 3.2) % 4
		"reeled": return 24 + int(life_t * 10.0) % 2
		"stun": return 28 + int(life_t * 3.0) % 2
		"beaten": return 36 + int(state_t < 0.8)
	return 0


## What her shield throws up behind her.
func _spray() -> void:
	for i in 6:
		var back := -way * (12.0 + i * 7.0) + way.orthogonal() * sin(life_t * 20.0 + i * 2.0) * (4.0 + i)
		draw_circle(back, 5.0 - i * 0.6, Color(1, 1, 1, 0.75 - i * 0.1))
