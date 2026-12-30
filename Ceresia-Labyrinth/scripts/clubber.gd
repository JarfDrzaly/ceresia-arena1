extends "res://scripts/hide_foe.gd"
## Bandit Clubber: walks up slowly, raises the club, then swings it wide. While the club
## lies on the ground afterwards it can't do anything. It has its own pictures for left and right.

const SHEET = preload("res://art/enemies/bandit-hideout/clubber/bandit-clubber.png")
const HP := 7
const DAMAGE := 2
const LOCK := 0.25               # stops turning this long before the swing
const SWING := 0.33
const WIDE := 100.0              # degrees to either side
const WAKE := 0.7                # to get up

var asleep := false


func _init() -> void:
	hp = HP
	state = "come"
	state_t = 0.6


func busy() -> bool:
	return state in ["raise", "swing"]


func nap(time: float) -> void:
	asleep = true
	_enter("sleep", time)


func beaten_look() -> Array:
	return [SHEET, 96, Vector2(48, 78), [13, 14, 15] if side > 0.0 else [29, 30, 31], F.n("bandit_size"), 1.0, 0.0]


func _act(hero: Node2D, dt: float) -> void:
	match state:
		"sleep":
			if state_t <= 0.0:
				asleep = false
				_enter("wake", WAKE)
				arena.sfx.play("knock")
		"wake":
			turn_to(hero)
			if state_t <= 0.0:
				_enter("come", 0.2)
		"come":
			var to := turn_to(hero)
			make_room(dt)
			if to.length() > F.n("club_reach") * 0.7:
				walk_to(arena.level.next_step(position, hero.position), F.n("club_walk"), dt)
			elif state_t <= 0.0 and hero.down_t <= 0.0 and hero.fall_t <= 0.0 and arena.may_attack(self):
				dir = to.normalized()
				_enter("raise", F.n("club_warn"))
				arena.sfx.play("tick")
		"raise":
			if state_t > LOCK:
				dir = turn_to(hero).normalized()
			if state_t <= 0.0:
				_enter("swing", SWING)
				arena.sfx.play("swing")
		"swing":
			var to: Vector2 = hero.position - position
			if state_t < SWING - 0.08 and state_t > 0.06 and (to.length() < 10.0 or absf(dir.angle_to(to)) < deg_to_rad(WIDE)):
				strike(hero, position, F.n("club_reach"), DAMAGE, to.normalized() * 190.0)
			if state_t <= 0.0:
				_enter("rest", F.n("club_rest"))
				arena.sfx.play("slam")
				arena.shake = maxf(arena.shake, 2.5)
		"rest":
			if state_t <= 0.0:
				_enter("come", 0.4)


## Too heavy to be stopped by a normal strike. Angela's slam does it.
func take_hit(damage: int, push: Vector2, freeze := 0.0) -> void:
	super.take_hit(damage, push * 0.35, freeze)
	if hp <= 0:
		return
	if state == "sleep":
		state_t = 0.0
	elif damage >= 4 and state == "raise":
		_enter("rest", F.n("club_rest"))


func _draw() -> void:
	if state == "raise" and frozen_t <= 0.0:
		# The part of the floor the club will cross.
		var fan := PackedVector2Array([Vector2.ZERO])
		for k in 17:
			fan.append(Vector2.from_angle(dir.angle() + deg_to_rad(lerpf(-WIDE, WIDE, k / 16.0))) * F.n("club_reach"))
		draw_colored_polygon(fan, Color(1, 0.35, 0.3, 0.12 + 0.2 * (1.0 - state_t / F.n("club_warn"))))
	_shadow(12.0)
	var i := 0
	match state:
		"wake": i = int(life_t * 5.0) % 2
		"come": i = 2 + int(life_t * 6.0) % 4
		"raise": i = 6 if state_t > F.n("club_warn") * 0.6 else 7
		"swing": i = 8 if state_t > SWING - 0.08 else 9 if state_t > 0.1 else 10
		"rest": i = 11 + int(life_t * 3.0) % 2
	i = 32 if state == "sleep" else i if side > 0.0 else i + 16
	show_cell(SHEET, 96, i, Vector2(48, 78), F.n("bandit_size"), 1.0, 0.0, tinted(state == "raise"))
	if state == "sleep":
		var font := ThemeDB.fallback_font
		for k in 2:
			var up := fposmod(life_t * 0.6 + k * 0.5, 1.0)
			draw_string(font, Vector2(10 + up * 8.0, -44 - up * 14.0), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 9 + int(up * 4.0), Color(1, 1, 1, 1.0 - up))
	_frost()
