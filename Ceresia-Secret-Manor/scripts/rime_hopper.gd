extends "res://scripts/ice_foe.gd"
## Rime Hopper: a short hop toward the hero, a slide where it lands, then a pause.
## The pause is the time to hit it. It turns only while it is still.

const SHEET = preload("res://art/enemies/ice/small/rime-hopper.png")
const HP := 6
const DAMAGE := 1
const CROUCH := 0.35             # the warning before a hop
const HOP := 0.4
const HOP_SPEED := 85.0
const SLIDE := 0.55


func _init() -> void:
	hp = HP
	state = "rest"
	state_t = 0.8


func _act(hero: Node2D, dt: float) -> void:
	match state:
		"rest":
			z = 0.0
			if state_t <= 0.0 and sees(hero):
				dir = (hero.position - position).normalized()
				_enter("tell", CROUCH)
		"tell":
			if state_t <= 0.0:
				_enter("lunge", HOP)
				arena.sfx.play("jump")
		"lunge":
			z = sin(clampf(1.0 - state_t / HOP, 0.0, 1.0) * PI) * 12.0
			_go(dir * HOP_SPEED * dt)
			if state_t <= 0.0:
				z = 0.0
				_enter("slide", SLIDE)
		"slide":
			var share := clampf(state_t / SLIDE, 0.0, 1.0)
			if not _slide(dir * F.n("hopper_slide") * share * dt) and share > 0.1 or state_t <= 0.0:
				_enter("rest", F.n("hopper_rest"))
	touch(hero, DAMAGE)


func _draw() -> void:
	_shadow(9.0)
	var to: Vector2 = arena.lead().position - position
	var side := signf(to.x + 0.01)
	var tint := Color.WHITE
	var frame := Vector2i.ZERO
	match state:
		"rest":
			# Tired from its slide at first. Then it sits and watches.
			if state_t > 0.0:
				frame = Vector2i(int(life_t * 5.0) % 2, 2)
			elif absf(to.y) > absf(to.x) * 1.5:
				frame = Vector2i(2 if to.y > 0.0 else 3, 2)
			else:
				frame = Vector2i(int(life_t * 5.0) % 2, 0)
		"tell":
			side = signf(dir.x + 0.01)
			frame = Vector2i(2 if state_t > CROUCH / 2.0 else 3, 0)
			if frozen_t <= 0.0:
				tint = _warned()
		"lunge":
			side = signf(dir.x + 0.01)
			frame = Vector2i(clampi(int((1.0 - state_t / HOP) * 3.0), 0, 2), 1)
		"slide":
			side = signf(dir.x + 0.01)
			frame = Vector2i(3, 1)
	_picture(SHEET, Vector2i(64, 64), frame, Vector2(32, 60), F.n("hopper_size"), side, z - 2.0, tint)
	_frost()
