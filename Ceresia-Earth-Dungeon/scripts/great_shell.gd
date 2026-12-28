extends "res://scripts/ice_foe.gd"
## The Great Frost Shell. It lines up with the hero, shakes, then charges along a row or a
## column and shoves whoever is in the way toward the water. A rock flips it onto its back:
## then its belly is open, until it starts to rock and rolls over again. With no rock in
## the way it digs in at the edge of the ice. Nothing hurts it while its spikes are up.
##
## sleep, then over and over: line, tell, charge, dig (or flipped and roll).

const ARROW_SIGHT := 900.0
const SHEET = preload("res://art/enemies/ice/great-frost-shell/great-frost-shell.png")
const DAMAGE := 1
const WIDE := 20.0               # half of it, for rocks and the edge
const TOUCHES := 31.0
const BODY := 27.0               # nobody walks closer than this
const RUN_UP := 2.0              # tiles it has to charge before a rock can flip it
const LINE_SPEED := 70.0
const LINE_LONGEST := 1.4
const ROCKING := 0.9             # the last part on its back, as a warning
const ROLL := 0.5
const LONGEST := 4.0

var full := 20
var from := Vector2.ZERO         # where this charge began
var hit_one := false


func _ready() -> void:
	full = int(F.n("great_hp"))
	hp = full
	dir = Vector2.LEFT
	_enter("sleep", 0.0)


func awake() -> bool:
	return state != "sleep"


func half_gone() -> bool:
	return hp * 2 <= full


func tick(dt: float) -> void:
	flash_t = maxf(0.0, flash_t - dt)
	life_t += dt
	queue_redraw()
	if ai_off:
		return
	state_t -= dt
	_act(arena.lead(), dt)


func _act(hero: Node2D, dt: float) -> void:
	match state:
		"sleep":
			# Wakes once someone stands on its ice.
			if arena.level.at(hero.position) == "=" and hero.z <= 0.0:
				arena.sfx.play("knock")
				arena.tool_display.report("The Great Frost Shell wakes up.")
				_enter("line", LINE_LONGEST)
		"line":
			_aim(hero)
			var off := (hero.position - position) * dir.orthogonal().abs()
			if hero.down_t > 0.0:
				state_t = 0.3
			elif off.length() > 3.0 and state_t > 0.0:
				_glide(off.limit_length(LINE_SPEED * dt))
			else:
				_enter("tell", F.n("great_warn") * (0.75 if half_gone() else 1.0))
				arena.sfx.play("knock")
		"tell":
			if state_t <= 0.0:
				from = position
				hit_one = false
				_enter("charge", LONGEST)
				arena.sfx.play("swing")
		"charge":
			_charge(hero, dt)
		"dig":
			if state_t <= 0.0:
				_enter("line", LINE_LONGEST)
		"flipped":
			if state_t <= 0.0:
				_enter("roll", ROLL)
				arena.sfx.play("swap")
		"roll":
			if state_t <= 0.0:
				arena.shake = maxf(arena.shake, 2.0)
				_enter("line", LINE_LONGEST)
	if state != "charge":
		_keep_off(hero)


func _aim(hero: Node2D) -> void:
	var to: Vector2 = hero.position - position
	dir = Vector2(signf(to.x), 0) if absf(to.x) > absf(to.y) else Vector2(0, signf(to.y))


func _charge(hero: Node2D, dt: float) -> void:
	position += dir * F.n("great_speed") * dt
	if not hit_one and hero.z < T.DODGE_HEIGHT and hero.fall_t <= 0.0 and hero.position.distance_to(position) < TOUCHES:
		_shove(hero)
	var front := position + dir * WIDE
	var side := dir.orthogonal() * WIDE * 0.7
	if arena.level.solid(front) or arena.level.solid(front + side) or arena.level.solid(front - side):
		position -= dir * F.n("great_speed") * dt
		if position.distance_to(from) < RUN_UP * arena.level.tile:
			_dig()
			return
		arena.shake = maxf(arena.shake, 6.0)
		arena.sfx.play("slam")
		arena.add_fx("puff", front, {"tint": Color(0.85, 0.97, 1)})
		arena.tool_display.report("It flips over! Strike the belly.")
		_enter("flipped", F.n("great_open"))
	elif arena.level.at(front) != "=" or state_t <= 0.0:
		_dig()


func _dig() -> void:
	arena.sfx.play("ice")
	arena.add_fx("puff", position + dir * WIDE, {"tint": Color(0.85, 0.97, 1)})
	_enter("dig", F.n("great_wait") * (0.5 if half_gone() else 1.0))


## Mostly the way it is going, and a little to the side the hero is on.
func _shove(hero: Node2D) -> void:
	if hero.safe_t > 0.0 or hero.down_t > 0.0:
		return
	hit_one = true
	var aside: Vector2 = (hero.position - position) * dir.orthogonal().abs()
	var way := (dir + aside / TOUCHES * 0.8).normalized()
	# hurt() lets go after 0.22 s.
	hero.hurt(DAMAGE, way * F.n("great_push") * arena.level.tile / 0.22)


## Its middle stays far enough from the edge.
func _glide(step: Vector2) -> void:
	var to := position + step
	var ahead := to + step.normalized() * WIDE
	if arena.level.at(ahead) == "=":
		position = to


func _keep_off(hero: Node2D) -> void:
	var away: Vector2 = hero.position - position
	if hero.z > 0.0 or hero.fall_t > 0.0 or away.length() >= BODY:
		return
	hero.position = arena.collide(position + (away.normalized() if away.length() > 0.01 else Vector2.DOWN) * BODY, hero.RADIUS)


func take_hit(damage: int, _push: Vector2, _freeze := 0.0) -> void:
	if state == "flipped":
		super.take_hit(damage, Vector2.ZERO)
		return
	flash_t = 0.06
	arena.sfx.play("deny")
	arena.add_fx("spark", position + Vector2(0, -24))
	if arena.show_damage:
		arena.add_fx("popup", position + Vector2(0, -50), {"text": "0"})


# --- Its picture ---

func _draw() -> void:
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, 27.0, Color(0, 0.1, 0.25, 0.35))
	draw_set_transform(Vector2.ZERO)
	var tint := Color.WHITE
	var shake := 0.0
	var lift := 0.0
	var frame := Vector2i.ZERO
	match state:
		"sleep":
			frame = Vector2i(int(life_t * 1.5) % 2, 0)
		"line":
			frame = Vector2i(int(life_t * 9.0) % 4, 1)
		"tell":
			shake = sin(life_t * 55.0) * 2.0
			tint = _warned()
			frame = Vector2i(int(life_t * 12.0) % 2, 2)
			draw_dashed_line(dir * 32.0, dir * 150.0, Color(1, 0.35, 0.3, 0.9), 4.0, 9.0)
		"charge":
			frame = Vector2i(int(life_t * 12.0) % 2, 3)
			lift = absf(sin(life_t * 19.0)) * 2.0
			for x in [-10.0, 0.0, 10.0]:
				var at: Vector2 = -dir * 28.0 + dir.orthogonal() * x + Vector2(0, -8)
				draw_line(at, at - dir * (22.0 - absf(x)), Color(1, 1, 1, 0.75), 3.0)
		"dig":
			frame = Vector2i(0, 4)
		"flipped":
			frame = Vector2i(int(life_t * 9.0) % 4, 5) if state_t >= ROCKING else Vector2i(int(life_t * 6.0) % 2, 6)
		"roll":
			frame = Vector2i(clampi(int((1.0 - state_t / ROLL) * 3.0), 0, 2), 7)
	if dir.x == 0.0 and state in ["line", "tell", "charge", "dig"]:
		# Toward the camera or away from it there is one picture.
		frame = Vector2i(1 if dir.y > 0.0 else 2, 9)
	var look := dir.x if dir.x != 0.0 else signf(arena.lead().position.x - position.x + 0.01)
	_picture(SHEET, Vector2i(128, 128), frame, Vector2(64 - shake, 116), F.n("great_size"), look, lift - 8.0, tint)
	if state == "flipped":
		for i in 3:
			var a := life_t * 5.0 + i * TAU / 3.0
			draw_circle(Vector2(cos(a) * 20.0, -44.0 + sin(a) * 5.0), 3.0, DARK)
			draw_circle(Vector2(cos(a) * 20.0, -44.0 + sin(a) * 5.0), 2.0, Color("ffe27a"))
