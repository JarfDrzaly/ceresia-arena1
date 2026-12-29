extends "res://scripts/ice_foe.gd"
## Frost Shell: shuts, shakes, then slides in a straight line until something stops it.
## Nothing hurts it while the shell is shut. It opens for a while after each slide.

const SHEET = preload("res://art/enemies/ice/small/frost-shell.png")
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
	var way: Vector2 = dir if shut() else arena.lead().position - position
	var side := signf(way.x + 0.01)
	var tint := Color.WHITE
	var shake := 0.0
	var beat := int(life_t * 12.0) % 2
	var frame := Vector2i.ZERO
	if state == "tell" and frozen_t <= 0.0:
		shake = sin(life_t * 55.0) * 1.2
		tint = _warned()
		draw_dashed_line(dir * 14.0, dir * 60.0, Color(1, 0.85, 0.4, 0.8), 2.0, 5.0)
		frame = Vector2i(1 + beat, 0)
	elif state == "slide" and frozen_t <= 0.0:
		draw_line(-dir * 14.0 + Vector2(0, -3), -dir * 28.0 + Vector2(0, -3), Color(1, 1, 1, 0.7), 3.0)
		frame = Vector2i(3, 0) if beat == 0 else Vector2i(0, 1)
	elif not closed:
		frame = Vector2i(1, 1) if state_t > F.n("shell_open") - 0.2 else Vector2i(2 + int(life_t * 4.0) % 2, 1)
	if absf(way.y) > absf(way.x) * (1.0 if shut() else 1.5):
		# Toward the camera or away from it there is one picture shut and one open.
		frame = Vector2i((0 if way.y > 0.0 else 2) + (0 if closed else 1), 2)
	_picture(SHEET, Vector2i(64, 64), frame, Vector2(32 - shake, 60), F.n("shell_size"), side, -2.0, tint)
	_frost()
