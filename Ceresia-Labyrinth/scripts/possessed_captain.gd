extends "res://scripts/clubber.gd"
## Possessed Captain: one of the hideout's clubbers, with Stolzar's shadow in him. He hits
## harder, and from farther away he marks a strip and charges with the club held low.

const DASH := 235.0
const DASH_TIME := 0.5
const DASH_WARN := 0.7

var red := false
var full := 14
var dash_t := 1.6
var bit := false


func set_up(on: bool) -> void:
	red = on
	full = 18 if on else 14
	hp = full


func busy() -> bool:
	return super.busy() or state in ["lower", "dash"]


func _act(hero: Node2D, dt: float) -> void:
	dash_t -= dt
	var to: Vector2 = hero.position - position
	match state:
		"come":
			if to.length() > SIGHT * 1.7 * arena.level.tile or hero.fall_t > 0.0:
				return
			if dash_t <= 0.0 and to.length() > 70.0 and to.length() < 135.0 and hero.down_t <= 0.0 and clear_line(hero.position) and arena.may_attack(self):
				dir = to.normalized()
				_enter("lower", DASH_WARN)
				arena.sfx.play("ready")
				return
			super._act(hero, dt)
		"lower":
			if state_t > LOCK:
				dir = turn_to(hero).normalized()
			if state_t <= 0.0:
				bit = false
				_enter("dash", DASH_TIME)
				arena.sfx.play("gust")
		"dash":
			var stuck := not _slide(dir * DASH * dt)
			if not bit and strike(hero, position + dir * 8.0, 20.0, 4 if red else 3, dir * 210.0):
				bit = true
			if state_t <= 0.0 or stuck:
				dash_t = 3.2
				_enter("rest", F.n("club_rest"))
		"swing":
			if state_t < SWING - 0.08 and state_t > 0.06 and (to.length() < 10.0 or absf(dir.angle_to(to)) < deg_to_rad(WIDE)):
				strike(hero, position, F.n("club_reach"), 4 if red else 3, to.normalized() * 190.0)
			super._act(hero, dt)
		_:
			super._act(hero, dt)


func _draw() -> void:
	var glow := Color("5f9bff") if red else Color("b45cff")
	for i in 3:
		var up := fposmod(life_t * 0.9 + i / 3.0, 1.0)
		draw_circle(Vector2(sin(i * 2.1 + life_t) * 12.0, -8.0 - up * 34.0), 7.0 * (1.0 - up) + 1.0, Color(glow, 0.32 * (1.0 - up)))
	if state in ["lower", "dash"]:
		if state == "lower":
			draw_set_transform(Vector2.ZERO, dir.angle())
			var k := 1.0 - state_t / DASH_WARN
			draw_rect(Rect2(0, -13, DASH * DASH_TIME, 26), Color(1, 0.3, 0.25, 0.12 + 0.28 * k))
			draw_rect(Rect2(0, -13, DASH * DASH_TIME, 26), Color(1, 0.4, 0.35, 0.9), false, 2.0)
			draw_set_transform(Vector2.ZERO)
		_shadow(12.0)
		var i := 6 if state == "lower" else 2 + int(life_t * 14.0) % 4
		show_cell(SHEET, 96, i if side > 0.0 else i + 16, Vector2(48, 78), F.n("bandit_size"), 1.0, 0.0, tinted(state == "lower"))
		_frost()
		return
	super._draw()


func show_cell(sheet: Texture2D, size: int, index: int, pivot: Vector2, scale_by: float, flip := 1.0, lift := 0.0, tint := Color.WHITE) -> void:
	super.show_cell(sheet, size, index, pivot, scale_by * 1.12, flip, lift, tint * (Color(0.62, 0.8, 1.35) if red else Color(0.95, 0.72, 1.2)))
