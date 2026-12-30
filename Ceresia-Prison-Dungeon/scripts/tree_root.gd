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
const LASH := 117.0              # how long the picture of a striking root is
const KNOT_AT := Vector2(0, -17)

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
	knot = 0 if thorn else maxi(0, knot - maxi(1, damage))   # the hammer takes two
	arena.shake = maxf(arena.shake, 2.0)
	arena.sfx.play("crack" if knot <= 0 else "knock")
	arena.knot_struck(knot <= 0)


func _draw() -> void:
	var which := "red" if red else "brown"
	if state == "crack":
		var shake := Vector2(sin(life_t * 50.0) * 1.5, 0)
		Pictures.draw(self, "root-" + which, shake, 0 if state_t > RISE * 0.5 else 1)
		return
	if state == "aim":
		var sure := state_t <= LOCK
		draw_dashed_line(dir * 12.0, dir * F.n("tree_lash_reach"), Color(1, 0.3, 0.25, 0.95 if sure else 0.55), 4.0 if sure else 2.5, 8.0)
	_shadow(9.0)
	var tint := Color.WHITE
	if red and state != "sink":
		tint = tint.lightened(0.0) * (1.08 + 0.14 * sin(life_t * 7.0))
		tint.a = 1.0
	if flash_t > 0.0 and red and knot <= 0:
		tint = Color(5, 5, 5)
	if state == "strike" and out() > 12.0:
		# Flat along the ground, out of the hole it stands in.
		var size := Vector2(out() / LASH, 1.0)
		Pictures.draw(self, "root-lash-" + which, Vector2(0, 2), 0, Color(0, 0, 0, 0.35), dir.angle(), size)
		Pictures.draw(self, "root-lash-" + which, Vector2(0, -5), 0, tint, dir.angle(), size)
		Pictures.draw(self, "root-" + which, Vector2.ZERO, 2, tint)
	else:
		var frame := 5 + int(life_t * 5.0) % 4
		var side := 1.0
		if state == "sink":
			frame = 11 + clampi(int((1.0 - state_t / 0.35) * 3.0), 0, 2)
		elif state == "up" and state_t > -0.21:
			frame = 2 + clampi(int(-state_t / 0.07), 0, 2)
		elif state in ["aim", "strike"]:
			# Leans back, away from where it will strike.
			frame = 9 if state == "aim" and state_t > LOCK else 10
			side = signf(dir.x + 0.01)
		Pictures.draw(self, "root-" + which, Vector2(sin(life_t * 60.0) if state == "aim" else 0.0, 0), frame, tint, bend * 0.18, Vector2(side, 1))
	if knot > 0 and state != "sink" and not (state == "up" and state_t > -0.14):
		Pictures.draw(self, "root-vine-knot", KNOT_AT if state != "strike" else Vector2(0, -8), KNOT - knot, Color.WHITE, 0.0, Vector2.ONE * 1.5)
