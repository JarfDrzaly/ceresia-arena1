extends "res://scripts/barkback_beetle.gd"
## The Barkback Beetle's stronger kin in the maze. The red one hits harder. The cobalt one turns
## around after a charge that met no stone, and charges a second time.

const SHEET_RED = preload("res://art/enemies/nature/golems/barkback-beetle-red.png")
const SHEET_COBALT = preload("res://art/enemies/nature/golems/barkback-beetle-cobalt.png")
const FACINGS_RED = preload("res://art/enemies/nature/golems/barkback-beetle-facings-red.png")
const FACINGS_COBALT = preload("res://art/enemies/nature/golems/barkback-beetle-facings-cobalt.png")

var home := Vector2.ZERO
var red := true                  # else cobalt
var again := false               # the second charge is still to come


func _init() -> void:
	super()


func set_up(is_red: bool) -> void:
	red = is_red
	hp = 10 if red else 12


func busy() -> bool:
	return state in ["tell", "charge"]


func _act(hero: Node2D, dt: float) -> void:
	if state == "rest" and state_t <= 0.0:
		var in_line := true
		for i in range(1, 12):
			in_line = in_line and not arena.level.solid(position.lerp(hero.position, i / 12.0))
		if not in_line or not arena.may_attack(self):
			_turn(hero.position - position, 1.0, dt)
			state_t = 0.15
			return
		again = not red
	var was := state
	super._act(hero, dt)
	if was == "charge" and state == "daze" and again:
		again = false
		_enter("tell", 0.7)
		dir = position.direction_to(hero.position)
		arena.sfx.play("knock")


func _charge(hero: Node2D, dt: float) -> void:
	if not arena.high and hero.z < T.DODGE_HEIGHT and hero.fall_t <= 0.0 and position.distance_to(hero.position) < REACH:
		hero.hurt(3 if red else 4, dir * 230.0)
	var free := _slide(dir * F.n("beetle_speed") * dt)
	if free and state_t > 0.0:
		return
	var side := dir.orthogonal() * T.SLIME_RADIUS
	var stone := false
	for off in [Vector2.ZERO, side, -side]:
		stone = stone or not free and arena.level.is_pillar(position + dir * NOSE + off)
	_enter("stun" if stone else "daze", F.n("beetle_stun") if stone else DAZE)
	if free:
		return
	arena.sfx.play("slam" if stone else "knock")
	arena.add_fx("puff", position + dir * NOSE, {"tint": Color(0.8, 0.68, 0.5)})
	arena.shake = maxf(arena.shake, 4.0 if stone else 1.5)


func _picture(sheet: Texture2D, cell: Vector2i, frame: Vector2i, pivot: Vector2, size: float, side := 1.0, lift := 0.0, tint := Color.WHITE, turn := 0.0) -> void:
	var facing := sheet == FACINGS
	var mine: Texture2D = (FACINGS_RED if red else FACINGS_COBALT) if facing else (SHEET_RED if red else SHEET_COBALT)
	super._picture(mine, cell, frame, pivot, size, side, lift, tint, turn)
