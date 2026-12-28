extends "res://scripts/ice_foe.gd"
## One of the Giant Tree's roots, standing up out of the ground for a few seconds. Before
## it dives again it strikes at the hero, along a line it shows first. Only the red one feels anything, and what it feels, the tree does. From half health a knot covers
## it: Rose's Thorn opens that at once, other strikes take three.

const RISE := 0.7                # the ground cracks before it comes up
const RADIUS := 7.0
const KNOT := 3
const DAMAGE := 1
const LOCK := 0.3                # the line stops following the hero this long before the strike
const STRIKE := 0.3              # out and back
const THICK := 7.0

var tree: Node2D
var red := false
var knot := 0
var below := false
var going := false
var bend := 0.0
var hit := false                 # this strike already hit someone


func _init() -> void:
	hp = 1
	state = "crack"
	state_t = RISE


func up() -> bool:
	return state in ["up", "aim", "strike"]


## Aims for the set time and `wait` longer, so that they don't all strike at once.
func strike(wait: float) -> void:
	hit = false
	_enter("aim", F.n("tree_lash") + wait)


## How far out along its line it is right now.
func out() -> float:
	return sin(clampf(1.0 - state_t / STRIKE, 0.0, 1.0) * PI) * F.n("tree_lash_reach") if state == "strike" else 0.0


func _lash(hero: Node2D) -> void:
	if hit or hero.z >= T.DODGE_HEIGHT or hero.down_t > 0.0:
		return
	var to: Vector2 = hero.position - position
	var along := to.dot(dir)
	if along >= -4.0 and along <= out() + 4.0 and absf(to.cross(dir)) <= THICK:
		hit = true
		hero.hurt(DAMAGE, dir * 170.0)


func leave() -> void:
	going = true
	_enter("sink", 0.35)


func tick(dt: float) -> void:
	flash_t = maxf(0.0, flash_t - dt)
	bend = move_toward(bend, 0.0, dt * 4.0)
	life_t += dt
	state_t -= dt
	queue_redraw()
	match state:
		"crack":
			if state_t <= 0.0:
				_enter("up", 0.0)
				arena.add_fx("puff", position, {"tint": Color(0.7, 0.58, 0.42)})
		"aim":
			if state_t > LOCK:
				dir = position.direction_to(arena.lead().position)
			if state_t <= 0.0:
				_enter("strike", STRIKE)
				arena.sfx.play("swing")
		"strike":
			_lash(arena.lead())
			if state_t <= 0.0:
				_enter("up", -1.0)


func from_below() -> void:
	below = true


func take_hit(damage: int, push: Vector2, _freeze := 0.0) -> void:
	var thorn := below
	below = false
	if not up() or tree.hp <= 0:
		return
	bend = signf(push.x) if absf(push.x) > 1.0 else 1.0
	flash_t = 0.1
	if red and knot <= 0:
		tree.wound(damage, position)
		return
	arena.add_fx("spark", position + Vector2(0, -14))
	if not red:
		arena.sfx.play("deny")
		arena.root_struck()
		return
	knot = 0 if thorn else knot - 1
	arena.shake = maxf(arena.shake, 2.0)
	arena.sfx.play("crack" if knot <= 0 else "knock")
	arena.knot_struck(knot <= 0)


func _draw() -> void:
	# Cracked earth around its foot, first of all as a warning.
	for i in 6:
		var a := i * TAU / 6.0 + 0.4
		var out := Vector2(cos(a), sin(a) * 0.55)
		draw_line(out * 4.0, out * (14.0 + i % 2 * 5.0), Color("2a1c12"), 2.0)
	if state == "crack":
		var jump := Vector2(sin(life_t * 50.0), 0.0) * 1.5
		draw_set_transform(jump, 0.0, Vector2(1, 0.5))
		draw_circle(Vector2.ZERO, 7.0, Color("8a6a48"))
		draw_set_transform(Vector2.ZERO)
		return
	var tall := clampf(state_t / 0.35, 0.0, 1.0) if state == "sink" else clampf(-state_t / 0.15, 0.0, 1.0) if state == "up" else 1.0
	if state == "aim":
		var sure := state_t <= LOCK
		draw_dashed_line(dir * 12.0, dir * F.n("tree_lash_reach"), Color(1, 0.3, 0.25, 0.95 if sure else 0.55), 4.0 if sure else 2.5, 8.0)
	var tint := Color("d6403c") if red else Color("7a5433")
	if red:
		tint = tint.lightened(0.08 + 0.1 * sin(life_t * 7.0))
	if flash_t > 0.0 and red and knot <= 0:
		tint = Color.WHITE
	_shadow(9.0)
	var pts := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		var p := Vector2(sin(life_t * 2.5 + t * 3.0) * 4.0 * t + bend * 9.0 * t * t, -38.0 * t * tall)
		if state == "aim":
			# Leaning back, trembling.
			p += -dir * 14.0 * t * t + Vector2(sin(life_t * 60.0) * 1.5 * t, 0)
		elif state == "strike":
			# Flat along the ground, with a hump at its foot.
			p = p.lerp(dir * out() * t + Vector2(0, -5.0 - sin(t * PI) * 7.0), minf(1.0, out() / 30.0))
		pts.append(p)
	for part in [[DARK, 3.0], [tint, 0.0]]:
		for i in 8:
			draw_line(pts[i], pts[i + 1], part[0], 11.0 - i * 0.9 + part[1])
			draw_circle(pts[i], (11.0 - i * 0.9 + part[1]) / 2.0, part[0])
	if not red:
		draw_line(pts[2] + Vector2(-2, 0), pts[4] + Vector2(-1, 0), tint.lightened(0.15), 1.5)
	for i in ceili(knot * 1.4):
		var mid := pts[2 + i].lerp(pts[3 + i], 0.5)
		for part in [[DARK, 6.5], [Color("6f9a4c"), 4.0]]:
			draw_line(mid + Vector2(-9, 3 - i % 2 * 6), mid + Vector2(9, -3 + i % 2 * 6), part[0], part[1])
