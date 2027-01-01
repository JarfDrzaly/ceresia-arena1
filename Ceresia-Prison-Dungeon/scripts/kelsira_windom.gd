extends "res://scripts/kelsira.gd"
## Kelsira after the ram has fallen: one short round on foot, with nobody to help her. She
## leaps in line with them and throws her shield along the row or column. Until it comes
## back her hands are empty, and then blows land and the Latchline catches her.
## From half health she throws twice before she leaps again.
##
## rise, guard, (shove), aim, empty, catch, reeled, stun, leap, beaten

const THROW_REACH := 16.0

var shield_out := false
var shield_t := 0.0
var shield_at := Vector2.ZERO
var shield_from := Vector2.ZERO
var shield_to := Vector2.ZERO
var shield_hit := false
var throws := 0


func _ready() -> void:
	full = int(F.n("duel_hp"))
	hp = full
	dir = Vector2.DOWN
	way = Vector2.DOWN
	_enter("rise", 1.0)


## The arena here is as wide as its map says.
func _inside(p: Vector2) -> Vector2:
	var box: Rect2 = arena.level.screen_box(arena.screen)
	return p.clamp(box.position + Vector2(1.1, 1.1) * arena.level.tile, box.end - Vector2(1.1, 1.1) * arena.level.tile)


## The platforms are bigger here, and she follows them right to the edge.
func edge() -> float:
	return arena.level.HALF - 8.0


func ready_to_talk() -> bool:
	return state == "guard"


func busy() -> bool:
	return state in ["aim", "shove"]


func away() -> bool:
	return state in ["rise", "leap", "beaten"]


func back_turned(flying: Vector2) -> bool:
	return state in ["stun", "reeled", "empty"] or absf(dir.angle_to(-flying)) >= deg_to_rad(FRONT)


func tick(dt: float) -> void:
	super.tick(dt)
	if shield_out and not ai_off:
		_fly(dt)


## Out along the strip, a moment at its end, and back to her wherever she is.
func _fly(dt: float) -> void:
	shield_t += dt
	var hero: Node2D = arena.lead()
	var out := shield_from.distance_to(shield_to) / F.n("duel_speed")
	var home_at := position + Vector2(0, -4)
	if shield_t < out:
		shield_at = shield_from.lerp(shield_to, shield_t / out)
	elif shield_t < out + F.n("duel_hang"):
		shield_at = shield_to
		shield_hit = false       # it can hit once more on its way back
	else:
		shield_at = shield_at.move_toward(home_at, F.n("duel_speed") * dt)
	if not shield_hit and strike(hero, shield_at, THROW_REACH, DAMAGE, way * 150.0):
		shield_hit = true
	if shield_t > out + F.n("duel_hang") and shield_at.distance_to(home_at) < 6.0:
		shield_out = false
		arena.sfx.play("knock")
		if state == "empty":
			_enter("catch", 0.3)


func _act(hero: Node2D, dt: float) -> void:
	var to: Vector2 = hero.position - position
	match state:
		"rise":
			if state_t <= 0.0:
				_enter("guard", 1.0)
		"guard":
			waited += dt
			if to.length() > 1.0:
				dir = Vector2.from_angle(rotate_toward(dir.angle(), to.angle(), F.n("kelsira_turn") * dt))
			if not able(hero) or shield_out:
				return
			if to.length() < 40.0 and state_t <= F.n("duel_guard") * 0.4 and not back_turned(-to.normalized()):
				_enter("shove", SHOVE_WARN)
				arena.sfx.play("knock")
				return
			_line_up(hero, dt)
			if state_t <= 0.0:
				if _in_line(hero) and _platform_by(position) != _platform_by(hero.position):
					_windup(hero)
				elif waited > F.n("duel_guard") + 0.35:
					_leap_to_line(hero)
		"aim":
			if state_t > LOCK:
				_track(hero)
			dir = way
			if state_t <= 0.0:
				throws += 1
				shield_out = true
				shield_t = 0.0
				shield_from = position + Vector2(0, -4)
				shield_to = goal
				shield_at = shield_from
				shield_hit = false
				_enter("empty", 20.0)
				arena.sfx.play("swing")
				arena.sfx.play("gust")
		"empty":
			if to.length() > 1.0:
				dir = Vector2.from_angle(rotate_toward(dir.angle(), to.angle(), 2.0 * dt))
		"catch":
			if state_t <= 0.0:
				if half_gone() and throws % 2 == 1 and able(hero) and _in_line(hero) and _platform_by(position) != _platform_by(hero.position):
					_windup(hero)
				else:
					_leap_to_line(hero)
		"stun":
			if state_t <= 0.0 and not shield_out:
				_leap_to_line(hero)
		"beaten":
			shield_out = false
			if state_t <= 0.0:
				arena.kelsira_yields()
		_:
			super._act(hero, dt)
			if state == "guard" and waited == 0.0:
				_enter("guard", F.n("duel_guard"))


func _windup(hero: Node2D) -> void:
	_enter("aim", F.n("duel_warn"))
	_track(hero)
	arena.sfx.play("ready")


# --- Pictures ---

func _draw() -> void:
	if state in ["aim", "empty", "catch"]:
		if state == "aim":
			var k := clampf(1.0 - state_t / F.n("duel_warn"), 0.0, 1.0)
			draw_set_transform(Vector2.ZERO, way.angle())
			draw_rect(Rect2(0, -BAND, position.distance_to(goal), BAND * 2.0), Color(1, 0.3, 0.25, 0.12 + 0.28 * k))
			draw_rect(Rect2(0, -BAND, position.distance_to(goal), BAND * 2.0), Color(1, 0.4, 0.35, 0.9), false, 2.0)
			draw_set_transform(Vector2.ZERO)
		_shadow(18.0)
		var east := absf(dir.x) >= absf(dir.y)
		var sheet := "kelsira-throw-e" if east else "kelsira-throw-s" if dir.y > 0.0 else "kelsira-throw-n"
		var f := 0
		match state:
			"aim": f = int(state_t < F.n("duel_warn") * 0.5)
			"empty": f = 4 + int(shield_t / 0.12) if shield_t < 0.24 else 8 + int(life_t * 3.0) % 4
			"catch": f = 12 + int(state_t < 0.15)
		show_art(sheet, f, Vector2.ZERO, -1.0 if east and dir.x < 0.0 else 1.0, _warned() if state == "aim" else Color.WHITE)
		if state == "empty":
			var font := ThemeDB.fallback_font
			var at := Vector2(-4, -76 + sin(life_t * 6.0) * 2.0)
			draw_string_outline(font, at, "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 6, DARK)
			draw_string(font, at, "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("ffe27a"))
	elif state == "rise":
		_shadow(18.0)
		show_art("kelsira-s", 37 if state_t > 0.4 else 36)
	else:
		super._draw()
	if shield_out:
		Pictures.draw(self, "kelsira-shield-flight", shield_at - position + Vector2(0, -8), int(life_t * 16.0) % 4)
		draw_set_transform(shield_at - position, 0.0, Vector2(1, 0.45))
		draw_circle(Vector2.ZERO, 9.0, Color(0, 0, 0, 0.3))
		draw_set_transform(Vector2.ZERO)
