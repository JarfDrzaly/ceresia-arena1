extends "res://scripts/ice_foe.gd"
## Frost Shell: shuts, shakes, then slides in a straight line until something stops it.
## Nothing hurts it while the shell is shut. It opens for a while after each slide.

const HP := 10
const DAMAGE := 2
const LONGEST := 2.5             # seconds of sliding


func _init() -> void:
	hp = HP
	state = "rest"
	state_t = 1.2


func shut() -> bool:
	return state != "rest"


func _act(hero: Node2D, dt: float) -> void:
	match state:
		"rest":
			if state_t <= 0.0 and sees(hero):
				_enter("tell", F.n("shell_warn"))
				arena.sfx.play("knock")
		"tell":
			var to: Vector2 = hero.position - position
			# Along a row or a column, so its line can be read. It stops turning near the end.
			if state_t > 0.3:
				dir = Vector2(signf(to.x), 0) if absf(to.x) > absf(to.y) else Vector2(0, signf(to.y))
			if state_t <= 0.0:
				_enter("slide", LONGEST)
				arena.sfx.play("swing")
		"slide":
			if not _slide(dir * F.n("shell_speed") * dt) or state_t <= 0.0:
				_enter("rest", F.n("shell_open"))
				arena.sfx.play("knock")
			else:
				touch(hero, DAMAGE)


func take_hit(damage: int, push: Vector2, freeze := 0.0) -> void:
	if not shut():
		super.take_hit(damage, push * 0.6, freeze)
		return
	flash_t = 0.06
	arena.sfx.play("deny")
	arena.add_fx("spark", position + Vector2(0, -10))
	if arena.show_damage:
		arena.add_fx("popup", position + Vector2(0, -24), {"text": "0"})


func _draw() -> void:
	_shadow(12.0)
	var closed := shut() and frozen_t <= 0.0
	var shell := Color("5fb4dc")
	var shake := Vector2.ZERO
	if state == "tell" and frozen_t <= 0.0:
		shake.x = sin(life_t * 55.0) * 1.2
		shell = shell.lerp(Color("ff6b5e"), 0.35 + 0.35 * sin(life_t * 26.0))
		draw_dashed_line(dir * 14.0, dir * 60.0, Color(1, 0.85, 0.4, 0.8), 2.0, 5.0)
	if flash_t > 0.0:
		shell = Color.WHITE
	var look := signf(arena.lead().position.x - position.x + 0.01)
	if state == "slide":
		draw_line(-dir * 12.0 + Vector2(0, -3), -dir * 26.0 + Vector2(0, -3), Color(1, 1, 1, 0.7), 3.0)
	draw_set_transform(shake, 0.0, Vector2(look, 1))
	var lift := 0.0 if closed else -6.0
	if not closed:
		# Soft and pink inside, with its head out.
		draw_rect(Rect2(-9, -9, 18, 8), DARK)
		draw_rect(Rect2(-8, -8, 16, 6), Color("f0a8b8"))
		draw_circle(Vector2(10, -7), 5.5, DARK)
		draw_circle(Vector2(10, -7), 4.3, Color("f7c6d0"))
		draw_circle(Vector2(11.5, -8), 1.2, DARK)
	_dome(1.5, DARK, lift)
	_dome(0.0, shell, lift)
	for x in [-7.0, 0.0, 7.0]:
		draw_colored_polygon(PackedVector2Array([Vector2(x - 3, -12 + lift + absf(x) * 0.5), Vector2(x, -22 + lift + absf(x) * 0.7), Vector2(x + 3, -12 + lift + absf(x) * 0.5)]), Color("e6fcff"))
	draw_line(Vector2(-10, -4 + lift), Vector2(10, -4 + lift), shell.darkened(0.35), 2.0)
	draw_set_transform(Vector2.ZERO)
	_frost()


func _dome(grow: float, tint: Color, lift: float) -> void:
	var pts := PackedVector2Array()
	for i in 15:
		var a := PI + i * PI / 14.0
		pts.append(Vector2(cos(a) * (12.0 + grow), sin(a) * (15.0 + grow) - 1.0 + lift))
	pts.append(Vector2(12.0 + grow, 1.0 + grow + lift))
	pts.append(Vector2(-12.0 - grow, 1.0 + grow + lift))
	draw_colored_polygon(pts, tint)
