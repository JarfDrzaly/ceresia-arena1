extends "res://scripts/nature_foe.gd"
## Pebble Golem: lies there as a rock and stands up as someone comes close. It walks up and
## punches. The cobalt one curls up again and rolls at them, first thing as it wakes.

const WAKES := 2.7               # tiles
const REACH := 17.0
const AHEAD := 18.0

var look_dir := Vector2.DOWN
var roll_dir := Vector2.RIGHT
var rolls := 0.0                 # until the next roll
var hit_once := false


func _ready() -> void:
	full = 10 if red else 6
	hp = full
	_enter("sleep", 0.0)


func busy() -> bool:
	return state in ["raise", "punch", "curl", "roll"]


## Arrows don't fly at a rock.
func under() -> bool:
	return state == "sleep"


func wake() -> void:
	if state != "sleep":
		return
	_enter("wake", 0.6)
	arena.sfx.play("crack")
	arena.add_fx("puff", position, {"tint": Color(0.86, 0.66, 0.46)})


func _act(hero: Node2D, dt: float) -> void:
	var to: Vector2 = hero.position - position
	rolls -= dt
	match state:
		"sleep":
			if sees_lead(WAKES):
				wake()
				arena.golem_woke(self)
		"wake":
			if state_t <= 0.0:
				rolls = 0.0
				_enter("walk", 0.3)
		"walk":
			if not able(hero) or to.length() > 11.0 * arena.level.tile:
				return
			look_dir = to.normalized()
			if to.length() > 24.0:
				walk_to(hero.position, F.n("pebble_walk"), dt)
			make_room(dt)
			if state_t > 0.0 or arena.high != high or not arena.may_attack(self):
				return
			if red and rolls <= 0.0 and to.length() < 150.0 and clear_line(hero.position):
				roll_dir = to.normalized()
				_enter("curl", F.n("roll_warn"))
				arena.sfx.play("ready")
			elif to.length() < 34.0:
				_enter("raise", F.n("pebble_warn"))
		"raise":
			if state_t <= 0.0:
				_enter("punch", 0.18)
				arena.sfx.play("swing")
				strike(hero, position + look_dir * AHEAD, REACH, 4 if red else 2, look_dir * 170.0)
		"punch":
			if state_t <= 0.0:
				_enter("rest", F.n("pebble_rest"))
		"curl":
			if state_t > 0.25:
				roll_dir = to.normalized()
			if state_t <= 0.0:
				hit_once = false
				_enter("roll", 0.8)
				arena.sfx.play("gust")
		"roll":
			var free := _slide(roll_dir * F.n("roll_speed") * dt)
			if not hit_once and strike(hero, position, 19.0, 4, roll_dir * 210.0):
				hit_once = true
			if state_t <= 0.0 or not free:
				if not free:
					arena.sfx.play("knock")
					arena.shake = maxf(arena.shake, 2.0)
				rolls = 4.0
				look_dir = roll_dir
				_enter("rest", F.n("pebble_rest") + 0.5)
		"rest":
			if state_t <= 0.0:
				_enter("walk", 0.4)


func take_hit(amount: int, push: Vector2, freeze := 0.0) -> void:
	var slept := state == "sleep"
	if slept:
		wake()
		arena.golem_woke(self)
	super.take_hit(amount, push * (0.4 if red else 0.8), freeze)


func fall_apart() -> void:
	arena.leave("pebble-golem-%s%s" % [facing_of(look_dir)[0], "-cobalt" if red else ""], position, 14, 16, {"stays": 1.2, "side": facing_of(look_dir)[1]})


func _draw() -> void:
	var way := facing_of(roll_dir if state in ["curl", "roll"] else look_dir)
	var sheet: String = "pebble-golem-%s%s" % [way[0], "-cobalt" if red else ""]
	_shadow(11.0)
	if state == "curl":
		lane(Vector2.ZERO, roll_dir * F.n("roll_speed") * 0.8, 12.0, 1.0 - state_t / F.n("roll_warn"))
	elif state == "raise":
		ring(look_dir * AHEAD, REACH - 3.0, 1.0 - state_t / F.n("pebble_warn"))
	if state in ["curl", "roll"]:
		var shake := Vector2(sin(life_t * 50.0), 0) if state == "curl" else Vector2.ZERO
		sprite("pebble-golem-cobalt-roll", shake, int(life_t * (16.0 if state == "roll" else 6.0)) % 4, way[1])
		return
	var frame := 0
	match state:
		"wake": frame = 1 + mini(2, int((0.6 - state_t) / 0.2))
		"walk": frame = 4 + int(life_t * 8.0) % 4
		"raise": frame = 8 + int(life_t * 8.0) % 2
		"punch": frame = 10 + int(state_t < 0.1)
		"rest": frame = 12 + int(life_t * 3.0) % 2
	sprite(sheet, Vector2.ZERO, frame, way[1], _warned() if state == "raise" else Color.WHITE)
