extends "res://scripts/ice_foe.gd"
## Sporecap: a mushroom that shuffles about and bothers nobody. Struck, it shakes its cap
## and puffs a cloud of spores around itself.

const HP := 5
const DAMAGE := 1
const WALK := 16.0
const PUFF := 0.6                # how long the cloud hangs there
const PAUSE := 1.0
const SHEET = preload("res://art/enemies/earth/small/sporecap.png")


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
	if state in ["swell", "puff"] and frozen_t <= 0.0:
		draw_arc(Vector2.ZERO, F.n("spore_size"), 0.0, TAU, 40, Color(1, 0.35, 0.3, 0.75), 2.0)
	_shadow(9.0)
	var frame := Vector2i(int(life_t * 2.5) % 2, 3)
	var tint := Color.WHITE
	match state:
		"walk":
			frame = Vector2i(int(life_t * 8.0) % 4, 0)
		"swell":
			frame = Vector2i(clampi(int((1.0 - state_t / F.n("spore_warn")) * 3.0), 0, 2), 1)
			tint = _warned()
		"puff":
			frame = Vector2i(0 if state_t > PUFF * 0.5 else 1, 2)
	_picture(SHEET, Vector2i(64, 64), frame, Vector2(32, 56), Pictures.SCALE, signf(dir.x + 0.01), 0.0, tint)
	if state == "puff":
		# Three clouds, one behind the other, fill the whole circle that hurts.
		var part := 1.0 - state_t / PUFF
		var wide: float = F.n("spore_size") / 36.0
		for row in [[-19.0, 0.8], [0.0, 1.0], [17.0, 0.8]]:
			Pictures.draw(self, "spore-cloud", Vector2(0, row[0] * wide), clampi(int(part * 4.0), 0, 3), Color(1, 1, 1, 0.85), 0.0, Vector2.ONE * wide * row[1])
	_frost()
