extends "res://scripts/hide_foe.gd"
## Bandit Lookout: walks a short patrol. Spotting a hero it comes closer, backs up as a
## warning, then steps in for a jab. Right after the jab it stands still.
## Its eye patch is on one side, so it has its own pictures for left and right.

const EAST = preload("res://art/enemies/bandit-hideout/lookout/bandit-lookout-e.png")
const WEST = preload("res://art/enemies/bandit-hideout/lookout/bandit-lookout-w.png")
const HP := 4
const DAMAGE := 1
const WALK := 30.0
const COME := 52.0
const PATROL := 40.0             # pixels to either side
const RANGE := 50.0              # how close it comes before it backs up
const BACK := 26.0
const JAB := 0.24                # seconds
const POINT := 15.0              # how far in front of it the stick hits


func _init() -> void:
	hp = HP
	state = "patrol"
	state_t = 0.8


func busy() -> bool:
	return state in ["tell", "lunge"]


func beaten_look() -> Array:
	return [EAST if side > 0.0 else WEST, 96, Vector2(48, 78), [20, 21, 22], F.n("bandit_size"), 1.0, 0.0]


func _act(hero: Node2D, dt: float) -> void:
	match state:
		"patrol":
			if state_t <= 0.0:
				_go(Vector2(side * WALK * dt, 0))
				if (position.x - home.x) * side > PATROL:
					side = -side
					state_t = 0.7
			if sees(hero):
				_enter("come", 0.3)
				arena.sfx.play("tick")
		"come":
			var to := turn_to(hero)
			make_room(dt)
			if to.length() > RANGE * 0.8:
				walk_to(hero.position, COME, dt)
			if not sees(hero):
				_enter("patrol", 0.5)
			elif to.length() < RANGE and state_t <= 0.0 and arena.may_attack(self) and clear_line(hero.position):
				dir = to.normalized()
				_enter("tell", F.n("lookout_warn"))
				arena.sfx.play("knock")
		"tell":
			if state_t > 0.12:
				dir = turn_to(hero).normalized()
			_go(-dir * BACK * dt)
			if state_t <= 0.0:
				_enter("lunge", JAB)
				arena.sfx.play("swing")
		"lunge":
			_go(dir * F.n("lookout_jab") * dt)
			strike(hero, position + dir * POINT, 13.0, DAMAGE, dir * 150.0)
			if state_t <= 0.0:
				_enter("rest", F.n("lookout_rest"))
		"rest":
			if state_t <= 0.0:
				_enter("come", 0.2)


func _draw() -> void:
	_shadow(8.0)
	var i := 0
	match state:
		"patrol", "come":
			i = 4 + int(life_t * 7.0) % 4 if state == "come" or state_t <= 0.0 else int(life_t * 4.0) % 2
		"tell": i = 8 + (0 if state_t > F.n("lookout_warn") / 2.0 else 1)
		"lunge": i = 12 + (0 if state_t > JAB * 0.75 else 1)
		"rest": i = 13 if state_t > F.n("lookout_rest") - 0.15 else 16 + int(life_t * 5.0) % 2
	show_cell(EAST if side > 0.0 else WEST, 96, i, Vector2(48, 78), F.n("bandit_size"), 1.0, 0.0, tinted(state == "tell"))
	_frost()
