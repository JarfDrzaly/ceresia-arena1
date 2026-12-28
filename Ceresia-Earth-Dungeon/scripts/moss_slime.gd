extends "res://scripts/ice_foe.gd"
## Moss Slime: wobbles, pauses, then makes one short hop at the hero. The weakest enemy
## of the Earth Dungeon. Its picture is a placeholder.

const HP := 3
const DAMAGE := 1
const HOP_TIME := 0.34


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
	var wide := 1.0 + sin(life_t * 4.0) * 0.07
	var tint := Color("6f9a4c")
	if state == "tell" and frozen_t <= 0.0:
		wide = 1.35
		tint = tint.lerp(Color("ff6b5e"), 0.4 + 0.4 * sin(life_t * 30.0))
	elif state == "lunge":
		wide = 0.85
	if frozen_t > 0.0:
		tint = Color("c9f2ff")
	if flash_t > 0.0:
		tint = Color.WHITE
	draw_set_transform(Vector2(0, -z), 0.0, Vector2(wide, 1.0 / wide))
	_blob(1.5, Color("22351d"))
	_blob(0.0, tint)
	# A cap of moss with one sprout.
	for c in [Vector2(-6, -11), Vector2(0, -14), Vector2(6, -11)]:
		draw_circle(c, 4.0, Color("3f6b34") if flash_t <= 0.0 else Color.WHITE)
	draw_line(Vector2(1, -17), Vector2(3, -23), Color("3f6b34"), 1.5)
	draw_circle(Vector2(5, -23), 2.2, Color("a6d873"))
	var look := clampf((arena.lead().position.x - position.x) / 40.0, -1.5, 1.5)
	for x in [-3.5, 3.5]:
		draw_circle(Vector2(x + look, -6), 2.0, Color("fff6d8"))
		draw_circle(Vector2(x + look * 1.4, -5.7), 1.1, DARK)
	draw_set_transform(Vector2.ZERO)
	_frost()
