extends "res://scripts/hide_foe.gd"
## Mound Mole: a mound of earth that follows the hero, stops, shakes, and the mole pops up
## with a swipe all around. It is dazed for a while before it digs in again. Nothing hurts
## it under the floor, except Angela's slam, which knocks it out of the ground.

const SHEET = preload("res://art/enemies/bandit-hideout/critters/mound-mole.png")
const HP := 6
const DAMAGE := 1
const LONGEST := 4.0             # of following before it comes up anyway
const EMERGE := 0.14
const SWIPE := 0.22
const DIG := 0.35


func _init() -> void:
	hp = HP
	state = "mound"
	state_t = LONGEST


func busy() -> bool:
	return state in ["tell", "emerge", "swipe"]


func under() -> bool:
	return state in ["mound", "tell"]


func beaten_look() -> Array:
	return [SHEET, 64, Vector2(32, 56), [24, 25, 26], F.n("critter_size"), side, 0.0]


func _act(hero: Node2D, dt: float) -> void:
	match state:
		"mound":
			var to := turn_to(hero)
			if hero.down_t <= 0.0 and hero.fall_t <= 0.0:
				walk_to(arena.level.next_step(position, hero.position), F.n("mole_speed"), dt)
			if (to.length() < 12.0 or state_t <= 0.0 and to.length() < 60.0) and arena.may_attack(self):
				_enter("tell", F.n("mole_warn"))
				arena.sfx.play("knock")
		"tell":
			if state_t <= 0.0:
				turn_to(hero)
				_enter("emerge", EMERGE)
				arena.sfx.play("slam")
				arena.add_fx("puff", position + Vector2(0, -4), {"tint": Color(0.72, 0.55, 0.38)})
		"emerge", "swipe":
			strike(hero, position, F.n("mole_reach"), DAMAGE, position.direction_to(hero.position) * 150.0)
			if state_t <= 0.0:
				_enter("swipe" if state == "emerge" else "dazed", SWIPE if state == "emerge" else F.n("mole_up"))
		"dazed":
			if state_t <= 0.0:
				_enter("dig", DIG)
				arena.sfx.play("knock")
		"dig":
			if state_t <= 0.0:
				_enter("mound", LONGEST)


func take_hit(damage: int, push: Vector2, freeze := 0.0) -> void:
	if not under():
		super.take_hit(damage, push * 0.4, freeze)
		return
	if damage >= 4:
		_enter("dazed", F.n("mole_up"))
		arena.add_fx("puff", position + Vector2(0, -4), {"tint": Color(0.72, 0.55, 0.38)})
		super.take_hit(damage, push * 0.4, freeze)
		return
	arena.sfx.play("knock")
	arena.add_fx("puff", position + Vector2(0, -4), {"tint": Color(0.72, 0.55, 0.38)})
	arena.mound_struck()


func _draw() -> void:
	if state == "tell" and frozen_t <= 0.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_circle(Vector2.ZERO, F.n("mole_reach"), Color(1, 0.35, 0.3, 0.1 + 0.2 * (1.0 - state_t / F.n("mole_warn"))))
	if not under():
		_shadow(11.0)
	var i := 0
	match state:
		"mound": i = int(life_t * 8.0) % 4
		"tell": i = 4 + int(life_t * 14.0) % 2
		"emerge": i = 8 + (0 if state_t > EMERGE / 2.0 else 1)
		"swipe": i = 12 + (0 if state_t > SWIPE / 2.0 else 1)
		"dazed": i = 16 + int(life_t * 4.0) % 2
		"dig": i = 20 + clampi(int((1.0 - state_t / DIG) * 3.0), 0, 2)
	show_cell(SHEET, 64, i, Vector2(32, 56), F.n("critter_size"), side, 0.0, tinted(state == "tell"))
	if state == "dazed":
		for k in 3:
			var a := life_t * 5.0 + k * TAU / 3.0
			var star := Vector2(cos(a) * 11.0, -30.0 + sin(a) * 3.0)
			draw_circle(star, 2.6, DARK)
			draw_circle(star, 1.7, Color("ffe27a"))
	_frost()
