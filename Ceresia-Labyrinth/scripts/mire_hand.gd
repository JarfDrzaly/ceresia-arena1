extends "res://scripts/dark_foe.gd"
## Mire Hand: hides in the pools. It comes up at the edge closest to the hero, marks a round
## spot, slaps it, and stays up for a while. Only then can it be hurt. The cobalt one slaps twice.

const SLAP := 25.0
const FAR := 64.0

var at_mark := Vector2.ZERO
var slaps := 0


func _ready() -> void:
	full = 12 if red else 10
	hp = full
	no_hook = true
	_enter("under", 1.0)


func busy() -> bool:
	return state in ["rise", "raise", "slap"]


func under() -> bool:
	return state in ["under", "rise"]


func _go(_step: Vector2) -> void:
	pass


func tick(dt: float) -> void:
	knock = Vector2.ZERO
	super.tick(dt)


func _act(hero: Node2D, _dt: float) -> void:
	match state:
		"under":
			if state_t <= 0.0 and able(hero):
				var spot := _edge(hero.position)
				if spot.distance_to(hero.position) < FAR + 20.0:
					position = spot
					_enter("rise", 0.55)
					arena.sfx.play("splash")
					arena.add_fx("ripple", spot, {"size": 20.0})
				else:
					state_t = 0.2
		"rise":
			if state_t <= 0.0:
				slaps = 0
				_raise(hero)
		"raise":
			if state_t > 0.3:
				at_mark = _mark(hero)
			if state_t <= 0.0:
				_enter("slap", 0.25)
				arena.sfx.play("slam")
				arena.shake = maxf(arena.shake, 3.0)
				arena.add_fx("slam", at_mark, {"size": SLAP * 0.8})
				bite(hero, at_mark, SLAP, 4 if red else 3, position.direction_to(hero.position) * 170.0)
		"slap":
			if state_t <= 0.0:
				slaps += 1
				if red and slaps < 2:
					_raise(hero)
				else:
					_enter("up", F.n("hand_up"))
		"up":
			if state_t <= 0.0:
				_enter("under", 1.3)
				arena.add_fx("ripple", position, {"size": 20.0})
				arena.sfx.play("splash")


func _raise(hero: Node2D) -> void:
	_enter("raise", F.n("hand_warn") * (1.0 if slaps == 0 else 0.7))
	at_mark = _mark(hero)
	arena.sfx.play("ready")


func _mark(hero: Node2D) -> Vector2:
	return position + (hero.position - position).limit_length(FAR)


## The middle of the pool tile closest to there.
func _edge(p: Vector2) -> Vector2:
	var l: Node2D = arena.level
	var best := position
	for cell in l._cells_in(arena.screen):
		if l.look_at_cell(cell) == "마" and l.middle(cell).distance_to(p) < best.distance_to(p):
			best = l.middle(cell)
	return best


func take_hit(amount: int, push: Vector2, freeze := 0.0) -> void:
	if under():
		return
	super.take_hit(amount, push * 0.0, freeze)


func _draw() -> void:
	if state == "raise":
		ring(at_mark - position, SLAP, clampf(1.0 - state_t / F.n("hand_warn"), 0.0, 1.0))
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1, 0.45))
	draw_arc(Vector2.ZERO, 17.0 + sin(life_t * 4.0) * 1.5, 0, TAU, 24, Color(0.7, 0.8, 0.9, 0.35), 1.5)
	draw_set_transform(Vector2.ZERO)
	var f := int(life_t * 5.0) % 3
	match state:
		"rise": f = 4 + part(1.0 - state_t / 0.55, 3)
		"raise": f = 6
		"slap": f = 8 + part(1.0 - state_t / 0.25, 2)
		"up": f = 12 + int(life_t * 3.0) % 2
	if state == "under" and state_t > 0.9:
		f = 16 + part((1.3 - state_t) / 0.4, 3)
	show_art(_art(), f, Vector2(0, 5), side, _warned() if state == "raise" else Color(1.5, 1.5, 1.5))


func _art() -> String:
	return "cobalt-mire-hand" if red else "mire-hand"


func fallen_look() -> Array:
	return [_art(), [20, 21, 22], side, Vector2(0, 5), 0.0]
