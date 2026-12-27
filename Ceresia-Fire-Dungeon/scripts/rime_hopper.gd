extends "res://scripts/ice_foe.gd"
## Rime Hopper: a short hop toward the hero, a slide where it lands, then a pause.
## The pause is the time to hit it. It turns only while it is still.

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
	var body := Color("8fd6ea")
	var belly := Color("f2fdff")
	if state == "tell" and frozen_t <= 0.0:
		body = body.lerp(Color("ff6b5e"), 0.5 + 0.5 * sin(life_t * 30.0))
	if flash_t > 0.0:
		body = Color.WHITE
	elif frozen_t > 0.0:
		body = Color("c9f2ff")
	var wide := 1.2 if state in ["tell", "slide"] else 0.9 if state == "lunge" else 1.0 + sin(life_t * 4.0) * 0.03
	var look := signf(arena.lead().position.x - position.x + 0.01)
	draw_set_transform(Vector2(0, -z), 0.0, Vector2(wide * look, 1.0 / wide))
	# Long back legs, a round body and two frosty horns.
	for grow in [1.5, 0.0]:
		var leg := DARK if grow > 0.0 else body.darkened(0.25)
		draw_circle(Vector2(-6, -4), 5.0 + grow, leg)
		draw_rect(Rect2(-9, -2, 13, 3).grow(grow * 0.7), leg)
		draw_circle(Vector2(0, -9), 7.5 + grow, DARK if grow > 0.0 else body)
	draw_circle(Vector2(2, -7), 4.5, belly)
	for x in [-3.0, 4.0]:
		draw_colored_polygon(PackedVector2Array([Vector2(x - 2.5, -15), Vector2(x - 1, -24), Vector2(x + 2.5, -14.5)]), DARK)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 1.3, -15), Vector2(x - 0.7, -21.5), Vector2(x + 1.5, -15)]), Color("2ce8f4"))
	draw_circle(Vector2(4, -11), 1.9, Color.WHITE)
	draw_circle(Vector2(4.6, -11), 1.0, DARK)
	draw_set_transform(Vector2.ZERO)
	_frost()
