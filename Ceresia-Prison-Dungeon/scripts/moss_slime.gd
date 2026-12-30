extends "res://scripts/ice_foe.gd"
## Moss Slime: wobbles, pauses, then makes one short hop at the hero. The weakest enemy
## of the Earth Dungeon.

const HP := 3
const DAMAGE := 1
const HOP_TIME := 0.34
const SHEET = preload("res://art/enemies/earth/small/moss-slime.png")


func _init() -> void:
	hp = HP
	state = "rest"
	state_t = 0.8


func _act(hero: Node2D, dt: float) -> void:
	var to: Vector2 = hero.position - position
	match state:
		"rest":
			z = 0.0
			if state_t <= 0.0 and sees(hero):
				_enter("tell", F.n("moss_warn"))
		"tell":
			if state_t > 0.15:
				dir = to.normalized()
			if state_t <= 0.0:
				_enter("lunge", HOP_TIME)
				arena.sfx.play("jump")
		"lunge":
			z = sin(clampf(1.0 - state_t / HOP_TIME, 0.0, 1.0) * PI) * 9.0
			_go(dir * F.n("moss_hop") * dt)
			if state_t <= 0.0:
				_enter("rest", F.n("moss_wait"))
	touch(hero, DAMAGE)


func _draw() -> void:
	_shadow(10.0)
	var frame := Vector2i(int(life_t * 7.0) % 4, 0)
	var side := signf(arena.lead().position.x - position.x + 0.01)
	var tint := Color.WHITE
	match state:
		"tell":
			frame = Vector2i(0 if state_t > F.n("moss_warn") * 0.7 else 1, 1)
			tint = _warned()
		"lunge":
			frame = Vector2i(clampi(int((1.0 - state_t / HOP_TIME) * 3.0), 0, 2), 2)
			side = signf(dir.x + 0.01)
		"rest":
			# Settles after a hop, then wobbles again.
			if F.n("moss_wait") - state_t < 0.4:
				frame = Vector2i(1 - int((F.n("moss_wait") - state_t) * 5.0), 3)
	_picture(SHEET, Vector2i(64, 64), frame, Vector2(32, 56), Pictures.SCALE, side, z, tint)
	_frost()
