extends "res://scripts/water_foe.gd"
## Shell Sentinel: shuffles along a bank behind its shell, which turns away every blow from
## the front. It draws back, then lunges, and can't bring the shell around for a while after.

const HP := 12
const DAMAGE := 3
const FRONT := 75.0              # degrees to either side
const LUNGE := 0.42
const LOCK := 0.2

var bit := false


func _init() -> void:
	hp = HP
	full = HP
	ground = "_/~w"
	state = "guard"
	state_t = 1.2


func busy() -> bool:
	return state in ["draw", "lunge"]


func open_to_hits() -> bool:
	return state in ["open", "lunge"] or frozen_t > 0.0


func _act(hero: Node2D, dt: float) -> void:
	var to: Vector2 = hero.position - position
	match state:
		"guard":
			dir = Vector2.from_angle(rotate_toward(dir.angle(), to.angle(), 3.2 * dt))
			make_room(dt)
			var same: bool = (arena.level.at(hero.position) == "." or arena.level.at(hero.position) == "△" and arena.level.at(position) == "△") and to.length() < 8.0 * arena.level.tile
			if same and to.length() > 46.0:
				_go(to.normalized() * F.n("sentinel_walk") * dt)
			if same and state_t <= 0.0 and to.length() < 78.0 and able(hero) and arena.may_attack(self):
				_enter("draw", F.n("sentinel_warn"))
				arena.sfx.play("knock")
		"draw":
			if state_t > LOCK:
				dir = Vector2.from_angle(rotate_toward(dir.angle(), to.angle(), 4.0 * dt))
			if state_t <= 0.0:
				bit = false
				_enter("lunge", LUNGE)
				arena.sfx.play("swing")
		"lunge":
			_go(dir * F.n("sentinel_lunge") * dt)
			if not bit and strike(hero, position, 18.0, DAMAGE, dir * 200.0):
				bit = true
			if state_t <= 0.0:
				_enter("open", F.n("sentinel_open"))
				arena.sfx.play("slam")
		"open":
			if state_t <= 0.0:
				_enter("guard", 0.9)


func take_hit(amount: int, push: Vector2, freeze := 0.0) -> void:
	if not open_to_hits() and push.length() > 1.0 and absf(dir.angle_to(-push)) < deg_to_rad(FRONT):
		flash_t = 0.06
		arena.sfx.play("deny")
		arena.add_fx("spark", position + dir * 12.0 + Vector2(0, -8))
		if arena.show_damage:
			arena.add_fx("popup", position + Vector2(0, -26), {"text": "0"})
		arena.shell_struck()
		return
	super.take_hit(amount, push * 0.3, freeze)


func fallen_look() -> Array:
	return ["shell-sentinel-red" if red else "shell-sentinel", [10, 11, 12], side, Vector2.ZERO, 0.0]


## Its shell is on its back. So it goes at them backwards until it lunges, and then it has
## turned around: the soft side is in front.
func _draw() -> void:
	if absf(dir.x) > 0.2:
		side = signf(dir.x)
	_shadow(15.0)
	var tint := Color.WHITE
	var at := Vector2.ZERO
	var way := -side
	var i := int(life_t * 5.0) % 4
	match state:
		"draw":
			draw_dashed_line(dir * 18.0, dir * F.n("sentinel_lunge") * LUNGE, Color(1, 0.35, 0.3, 0.85), 3.0, 7.0)
			tint = _warned()
			at = -dir * 4.0
			i = 4 + int(state_t < F.n("sentinel_warn") * 0.5)
		"lunge":
			way = side
			i = 6 + int(state_t < LUNGE * 0.6)
		"open":
			way = side
			i = 8 + int(life_t * 3.0) % 2
	if state in ["guard", "draw"] and absf(dir.y) > absf(dir.x) * 1.2:
		i = 14 if dir.y > 0.0 else 13
	show_art("shell-sentinel-red" if red else "shell-sentinel", i, at, way, tint)
	if state == "open":
		for n in 3:
			var a := life_t * 5.0 + n * TAU / 3.0
			draw_circle(Vector2(cos(a) * 12.0, -30.0 + sin(a) * 3.5), 2.2, Color("ffe27a"))
