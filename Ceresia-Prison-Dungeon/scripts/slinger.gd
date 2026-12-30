extends "res://scripts/hide_foe.gd"
## Bandit Slinger: backs away, stops to aim, then slings a stone. Bunks, pillars and the
## cage stop the stone. A strong hit while it aims makes it lose the shot.

const SHEET = preload("res://art/enemies/bandit-hideout/slinger/bandit-slinger.png")
const HP := 5
const NEAR := 100.0              # it wants to be at least this far away
const FAR := 190.0
const AWAY := 58.0
const COME := 40.0
const LOCK := 0.25               # the line stops following this long before the shot
const THROW := 0.28
const LONGEST := 1.6             # of backing away before it aims anyway

var threw := false


func _init() -> void:
	hp = HP
	state = "move"
	state_t = LONGEST


func busy() -> bool:
	return state in ["tell", "throw"]


func beaten_look() -> Array:
	return [SHEET, 96, Vector2(48, 78), [20, 21, 22], F.n("bandit_size"), side, 0.0]


func _act(hero: Node2D, dt: float) -> void:
	match state:
		"move":
			var to := turn_to(hero)
			make_room(dt)
			var open := clear_line(hero.position)
			if to.length() < NEAR:
				var back := -to.normalized()
				if not _slide(back * AWAY * dt):
					# Against a wall, so along it, to the side with more room.
					var along := back.orthogonal()
					var mid: Vector2 = arena.level.screen_box(arena.screen).get_center()
					_slide((along if along.dot(mid - position) > 0.0 else -along) * AWAY * dt)
			elif to.length() > FAR or not open:
				walk_to(arena.level.next_step(position, hero.position), COME, dt)
			if hero.down_t <= 0.0 and open and (state_t <= 0.0 or state_t < LONGEST - 0.5 and to.length() >= NEAR) and arena.may_attack(self):
				dir = to.normalized()
				_enter("tell", F.n("sling_warn"))
				arena.sfx.play("tick")
		"tell":
			if state_t > LOCK:
				dir = turn_to(hero).normalized()
			if state_t <= 0.0:
				threw = true
				arena.sling_stone(position + dir * 10.0, dir)
				arena.sfx.play("swing")
				_enter("throw", THROW)
		"throw":
			if state_t <= 0.0:
				_enter("rest", F.n("sling_rest"))
		"rest":
			if state_t <= 0.0:
				_enter("move", LONGEST)


func _draw() -> void:
	if state == "tell" and frozen_t <= 0.0:
		draw_dashed_line(dir * 14.0 + Vector2(0, -8), dir * 130.0 + Vector2(0, -8), Color(1, 0.35, 0.3, 0.6 if state_t > LOCK else 1.0), 2.0, 6.0)
	_shadow(8.0)
	var i := 0
	match state:
		"move": i = 8 + int(life_t * 8.0) % 4
		"tell": i = 12 + int(life_t * 9.0) % 3
		"throw": i = 16 if state_t > THROW / 2.0 else 17
		"rest": i = int(life_t * 4.0) % 2
	show_cell(SHEET, 96, i, Vector2(48, 78), F.n("bandit_size"), side, 0.0, tinted(state == "tell"))
	_frost()
