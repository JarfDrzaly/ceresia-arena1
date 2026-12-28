extends "res://scripts/ice_foe.gd"
## Sporecap: a mushroom that shuffles about and bothers nobody. Struck, it shakes its cap
## and puffs a cloud of spores around itself. Its picture is a placeholder.

const HP := 5
const DAMAGE := 1
const WALK := 16.0
const PUFF := 0.6                # how long the cloud hangs there
const PAUSE := 1.0


func _init() -> void:
	hp = HP
	state = "rest"
	state_t = 1.0


func _act(hero: Node2D, dt: float) -> void:
	match state:
		"rest":
			if state_t <= 0.0:
				dir = Vector2.from_angle(randf() * TAU)
				_enter("walk", randf_range(1.0, 2.2))
		"walk":
			if not _slide(dir * WALK * dt):
				dir = dir.rotated(PI * 0.7)
			if state_t <= 0.0:
				_enter("rest", PAUSE)
		"swell":
			if state_t <= 0.0:
				_enter("puff", PUFF)
				arena.sfx.play("splat")
		"puff":
			# Spores fill the air, so jumping doesn't help. Stepping back does.
			if hero.fall_t <= 0.0 and hero.down_t <= 0.0 and position.distance_to(hero.position) < F.n("spore_size"):
				hero.hurt(DAMAGE, position.direction_to(hero.position) * 120.0)
			if state_t <= 0.0:
				_enter("rest", PAUSE)


func take_hit(damage: int, push: Vector2, freeze := 0.0) -> void:
	super.take_hit(damage, push * 0.5, freeze)
	if hp > 0 and not state in ["swell", "puff"]:
		_enter("swell", F.n("spore_warn"))


func _draw() -> void:
	if state == "swell" and frozen_t <= 0.0:
		draw_arc(Vector2.ZERO, F.n("spore_size"), 0.0, TAU, 40, Color(1, 0.35, 0.3, 0.75), 2.0)
	_shadow(9.0)
	var wide := 1.0 + sin(life_t * (9.0 if state == "walk" else 3.0)) * 0.05
	var shiver := 0.0
	var cap := Color("c98a3a")
	if state == "swell" and frozen_t <= 0.0:
		wide = 1.0 + 0.35 * (1.0 - state_t / F.n("spore_warn"))
		shiver = sin(life_t * 60.0) * 1.5
		cap = cap.lerp(Color("ff6b5e"), 0.4 + 0.4 * sin(life_t * 30.0))
	if frozen_t > 0.0:
		cap = Color("c9f2ff")
	if flash_t > 0.0:
		cap = Color.WHITE
	for part in [[1.5, DARK], [0.0, Color("efe0bd")]]:
		draw_rect(Rect2(-4.5 - part[0], -8, 9 + part[0] * 2.0, 8 + part[0]), part[1])
	for x in [-2.0, 2.0]:
		draw_circle(Vector2(x, -4), 1.1, DARK)
	draw_set_transform(Vector2(shiver, -8), 0.0, Vector2(wide, wide))
	for part in [[1.5, DARK], [0.0, cap]]:
		var pts := PackedVector2Array()
		for i in 13:
			var a := PI + i * PI / 12.0
			pts.append(Vector2(cos(a) * (12.0 + part[0]), sin(a) * (12.0 + part[0]) + part[0]))
		draw_colored_polygon(pts, part[1])
	for c in [Vector2(-6, -4), Vector2(1, -8), Vector2(6, -3)]:
		draw_circle(c, 1.9, Color("fff0c4"))
	draw_set_transform(Vector2.ZERO)
	if state == "puff":
		var k := 1.0 - state_t / PUFF
		for i in 14:
			var out := Vector2.from_angle(i * 2.4) * F.n("spore_size") * (0.35 + 0.6 * k) * (0.6 + 0.4 * (i % 3) / 2.0)
			draw_circle(out + Vector2(0, -6), 8.0 - 3.0 * k, Color(0.93, 0.8, 0.42, 0.6 * (1.0 - k * 0.8)))
	_frost()
