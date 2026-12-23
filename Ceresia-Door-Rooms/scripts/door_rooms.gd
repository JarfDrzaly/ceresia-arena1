extends "res://scripts/foundry.gd"
## Four rooms whose doors open when something is done in them, and things to pick up.
## The map and what opens each door are in data/levels/door_rooms.txt.
## Lifting shares the attack button: see _hands().

const DoorLevel = preload("res://scripts/door_level.gd")
const DoorTools = preload("res://scripts/door_tools.gd")
const Prop = preload("res://scripts/door_prop.gd")
const Carry = preload("res://scripts/carry_sprites.gd")
const DoorChecks = preload("res://scripts/door_checks.gd")
const Party = preload("res://scripts/party.gd")

const DOOR_ROWS := [
	["Left stick", "WASD", "Move"],
	["X", "X / J", "Strike. Hold for the strong one"],
	["X", "X / J", "Pick up, when an X shows"],
	["X", "X / J", "Carrying: moving throws, still sets down"],
	["B", "K", "Cast"],
	["A", "Space", "Jump, also while carrying"],
	["Y", "L", "Change character"],
	["LT / RT", "F / R", "Next tool / use the tool"],
	["View", "F1", "Tuning sliders, and starting over"],
]
const LIFT_ANGLE := 60.0         # degrees either side of where the hero faces
const PLATE_SNAP := 16.0         # a stone this close to a plate settles on it
const PLATE_REACH := 11.0

var props: Array = []
var carried: Node2D = null
var lift_target: Node2D = null
var room: RefCounted = null      # the one the lead is in
var title_t := 0.0
var built := false

# What Tilly has sold. See party.gd.
var tiers := {"dani": 0, "angela": 0}
var bought := {"heart": 0, "magic": 0}


func _init() -> void:
	super()
	build = "Door Rooms 5"


func _ready() -> void:
	super._ready()
	built = true
	_start_rooms()
	_come_back()
	var args := OS.get_cmdline_user_args()
	if (args.has("--door-selftest") or args.has("--door-shots")) and not DoorChecks.running:
		var t := DoorChecks.new()
		t.arena = self
		t.shots = args.has("--door-shots")
		add_child(t)


func _make_level() -> Node2D:
	return DoorLevel.new()


func _make_tools() -> Node2D:
	return DoorTools.new()


func _things_to_find() -> Array:
	return []


func control_list(_rows: Array) -> Array:
	return DOOR_ROWS


func reset() -> void:
	super.reset()
	if built:
		Party.clear()
		tiers = {"dani": 0, "angela": 0}
		bought = {"heart": 0, "magic": 0}
		_start_rooms()


## After the tile size changes. There is no chest or lantern to move here.
func rebuild() -> void:
	level.load_map()
	_fit_to_level()
	cam.limit_right = int(area.x)
	cam.limit_bottom = int(area.y)
	reset()


## Everything back in its place and every door as it begins.
func _start_rooms() -> void:
	for p in props:
		p.queue_free()
	props.clear()
	carried = null
	lift_target = null
	room = null
	title_t = 0.0
	for r in level.rooms:
		r.start_over()
	for info in level.props:
		var p: Node2D = Prop.new()
		p.arena = self
		p.kind = info[0]
		p.home = info[1]
		p.position = info[1]
		p.room = level.room_at(info[1])
		world.add_child(p)
		props.append(p)
	_plates()
	for g in level.gates.values():
		level.set_gate(g, _should_open(g))
		g.slide = 1.0 if g.open else 0.0


# --- One tick ---

func _tick_world(dt: float) -> void:
	_hands()
	super._tick_world(dt)
	_carry_look(dt)
	_keep_hold(dt)
	for p in props:
		p.tick(dt)
	_plates()
	_rooms(dt)
	_gates()
	if lead().z <= 0.0 and level.at(lead().position) == "T":
		_visit_tilly()


# --- To the workshop and back ---

func _visit_tilly() -> void:
	Party.keep(self)
	Party.kept["rooms"] = level.rooms.map(func(r): return [r.cleared, r.stepped, r.chimed])
	Party.kept["props"] = props.map(func(p): return [p.position, p.state])
	Party.go(self, "res://door_workshop.tscn")


## Coming out of the workshop, the rooms are as they were left.
func _come_back() -> void:
	if Party.kept.is_empty():
		return
	Party.give(self)
	for i in level.rooms.size():
		level.rooms[i].cleared = Party.kept["rooms"][i][0]
		level.rooms[i].stepped = Party.kept["rooms"][i][1]
		level.rooms[i].chimed = Party.kept["rooms"][i][2]
	for p in level.plates:
		p.down = p.kind == "step" and level.room_at(p.at).stepped
	for i in props.size():
		props[i].position = Party.kept["props"][i][0]
		props[i].state = Party.kept["props"][i][1]
		props[i].visible = props[i].state != "gone"
	lead().position = level.workshop + Vector2(0, level.tile * 1.5)
	lead().facing = Vector2.DOWN
	safe_spot = lead().position
	_rejoin()
	partner().modulate.a = 1.0
	cam.position = lead().position
	cam.reset_smoothing()
	_plates()
	for g in level.gates.values():
		level.set_gate(g, _should_open(g))
		g.slide = 1.0 if g.open else 0.0


func weapon_bonus(who: String, _kind: String) -> int:
	return tiers[who]


func _setup_input() -> void:
	Party.clear_input()
	super._setup_input()


# --- Picking up, setting down and throwing ---

## Runs before the heroes act, so a press used here never becomes a strike or starts a charge.
## Jump is not touched, so it stays instant.
func _hands() -> void:
	var h := lead()
	lift_target = null
	if h.hurt_t > 0.0 or h.fall_t > 0.0 or h.down_t > 0.0:
		return
	if carried:
		if h.spell_buffer > 0.0:
			h.spell_buffer = 0.0
			sfx.play("deny")
			tool_display.report("Hands full. X puts it down.")
		if h.attack_buffer > 0.0:
			h.attack_buffer = 0.0
			_use_carried(h)
		return
	lift_target = _find_lift(h)
	if lift_target and h.attack_buffer > 0.0:
		h.attack_buffer = 0.0
		if can_lift(lift_target):
			_lift(h, lift_target)
		else:
			sfx.play("deny")
			tool_display.report("Too heavy for %s. Angela could lift it." % h.who.capitalize())


## The closest thing in front of the lead, unless an enemy is near enough to strike.
func _find_lift(h: Node2D) -> Node2D:
	if h.z > 0.0 or h.action != "" or h.charging or h.spell_charging or h.swimming or tool_display.running() or tool_display.hooking():
		return null
	var best: Node2D = null
	var best_d := F.n("lift_reach")
	for p in props:
		var to: Vector2 = p.position - h.position
		if p.state == "rest" and to.length() <= best_d and absf(h.facing.angle_to(to)) <= deg_to_rad(LIFT_ANGLE):
			best = p
			best_d = to.length()
	if best:
		var swing: Dictionary = T.WEAPONS[h.who]["swing"]
		for s in slimes:
			var to: Vector2 = s.position - h.position
			if to.length() <= h._reach_to(swing, to) * 1.15:
				return null
	return best


func can_lift(p: Node2D) -> bool:
	return not p.heavy() or lead().who == "angela" or F.n("heavy_angela") < 0.5


func _lift(h: Node2D, p: Node2D) -> void:
	carried = p
	lift_target = null
	h.heavy_ready = false
	h.carry = "lift"
	h.carry_t = 0.0
	p.hold(h)
	sfx.play("swap")


## Moving or in the air throws it. Standing still sets it down.
func _use_carried(h: Node2D) -> void:
	var moving := Input.get_vector("move_left", "move_right", "move_up", "move_down", 0.3) != Vector2.ZERO
	var p := carried
	if moving or h.z > 0.0:
		carried = null
		p.let_go(Vector2(p.position.x, h.position.y), _throw_goal(h.position, h.facing, p), F.n("throw_time"), true)
		# It leaves the hands at once, so the picture starts at the release.
		h.carry = "throw"
		h.carry_t = Carry.starts("throw", 2)
		sfx.play("swing")
		return
	var spot := _put_spot(h, [0.0, PI / 4.0, -PI / 4.0], p)
	if spot == Vector2.INF:
		sfx.play("deny")
		tool_display.report("No room to put it down here.")
		return
	carried = null
	p.let_go(Vector2(p.position.x, h.position.y), spot, Carry.starts("set_down", 3), false, true)
	h.carry = "set_down"
	h.carry_t = 0.0


## As far as it flies before a wall, a shut door or something else in the way.
func _throw_goal(start: Vector2, dir: Vector2, p: Node2D) -> Vector2:
	var goal := start
	var d := 0.0
	while d < F.n("throw_distance"):
		d += 4.0
		var q := start + dir * d
		if level.push_out(q, p.RADIUS).distance_to(q) > 1.0 or _prop_at(q, p):
			break
		goal = q
	return goal


func _prop_at(q: Vector2, but: Node2D) -> bool:
	return props.any(func(o): return o != but and o.state == "rest" and o.position.distance_to(q) < o.RADIUS * 2.0)


func _clear_for(q: Vector2, p: Node2D) -> bool:
	return level.is_safe(q) and level.room_at(q) == p.room and level.push_out(q, p.RADIUS).distance_to(q) < 1.0 and not _prop_at(q, p)


func _put_spot(h: Node2D, turns: Array, p: Node2D) -> Vector2:
	if p.weighs():
		# Standing on the plate or right by it, the stone goes on the plate.
		for q in [h.position, h.position + h.facing * 17.0]:
			var on := plate_near(q, p)
			if on != q and _clear_for(on, p):
				return on
	for turn in turns:
		var q: Vector2 = h.position + h.facing.rotated(turn) * 17.0
		if _clear_for(q, p):
			return q
	return Vector2.INF


## The middle of a weight plate if one is close, otherwise the same spot.
func plate_near(q: Vector2, p: Node2D) -> Vector2:
	if p.weighs():
		for plate in level.plates:
			if plate.kind == "weigh" and plate.at.distance_to(q) <= PLATE_SNAP and not _prop_at(plate.at, p):
				return plate.at
	return q


## The nearest place this fits, so two things never share a spot.
func free_spot(q: Vector2, p: Node2D) -> Vector2:
	for ring in 10:
		for i in 8:
			var at := q + Vector2.from_angle(i * TAU / 8.0) * ring * 6.0
			if _clear_for(at, p):
				return at
	return p.home


## Moves the carrying pictures along. They give way to jumping, walking off and striking,
## and nothing in the game waits for them.
func _carry_look(dt: float) -> void:
	partner().carry = ""
	var h := lead()
	h.carry_t += dt
	if carried:
		if h.carry != "lift" or h.z > 0.0 or h.carry_t >= Carry.length("lift"):
			h.carry = "hold"
		elif h.moving:
			# Lifting on the move skips the crouch, so the feet don't slide.
			h.carry_t = maxf(h.carry_t, Carry.starts("lift", 2))
		return
	if h.carry == "":
		return
	var over: bool = h.carry == "hold" or h.carry == "lift" or h.carry_t >= Carry.length(h.carry)
	var walked_off: bool = h.moving and (h.carry == "set_down" or h.carry_t >= Carry.starts("throw", 3))
	if over or walked_off or h.z > 0.0 or h.action != "" or h.hurt_t > 0.0:
		h.carry = ""


## Being hit knocks it out of the hands, and it may not leave its room.
func _keep_hold(dt: float) -> void:
	if not carried:
		return
	var h := lead()
	if h.hurt_t > 0.0 or h.down_t > 0.0 or h.swimming:
		_drop(h.position, h)
		return
	carried.follow(h, dt)
	if h.fall_t <= 0.0 and level.room_at(h.position) != carried.room:
		tool_display.report("It went back to where it was.")
		_send_home()


func _drop(at: Vector2, h: Node2D) -> void:
	h.carry = ""
	var p := carried
	carried = null
	var spot := _put_spot(h, [0.0, PI / 4.0, -PI / 4.0, PI / 2.0, -PI / 2.0, PI], p) if h.z <= 0.0 else Vector2.INF
	p.let_go(at, spot if spot != Vector2.INF else at, 0.2, false)


func _send_home() -> void:
	lead().carry = ""
	var p := carried
	carried = null
	p.go_home()
	sfx.play("splat")


func swap_hero() -> void:
	var old := lead()
	var at := old.position
	var was_carrying := carried != null
	super.swap_hero()
	if was_carrying and carried and lead() != old:
		_drop(at, lead())


func start_fall(h: Node2D) -> void:
	super.start_fall(h)
	if carried and h == lead():
		_send_home()


func speed_scale(h: Node2D) -> float:
	return super.speed_scale(h) * (F.n("carry_speed") if carried and h == lead() else 1.0)


## Pots and stones are solid to everyone.
func _around_props(p: Vector2, r: float) -> Vector2:
	for o in props:
		if o.state == "rest":
			var away: Vector2 = p - o.position
			if away.length() < o.RADIUS + r:
				p = o.position + (away.normalized() if away.length() > 0.01 else -lead().facing) * (o.RADIUS + r)
	return p


func collide(p: Vector2, r: float) -> Vector2:
	return level.push_out(_around_props(level.push_out(p, r), r), r)


func collide_enemy(p: Vector2, r: float) -> Vector2:
	var out: String = Level.PIT + Level.DEEP + DoorLevel.OPEN + "T"
	return level.push_out(_around_props(level.push_out(p, r, out), r), r, out)


# --- What opens the doors ---

## The partner and enemies never press a plate, only the lead and stones do.
func _plates() -> void:
	var h := lead()
	for plate in level.plates:
		plate.hidden = props.any(func(p): return p.kind == "pot" and p.state == "rest" and p.position.distance_to(plate.at) < 6.0)
		var on: bool = h.z <= 0.0 and h.fall_t <= 0.0 and not plate.hidden and h.position.distance_to(plate.at) <= PLATE_REACH
		var was: bool = plate.down
		if plate.kind == "step":
			plate.down = plate.down and level.room_at(plate.at).stepped or on
		else:
			plate.down = on or props.any(func(p): return p.weighs() and p.state == "rest" and p.position.distance_to(plate.at) < 6.0)
		var r: RefCounted = level.room_at(plate.at)
		if plate.kind == "step":
			r.stepped = plate.down
		else:
			r.weighed = plate.down
		if plate.down != was:
			sfx.play("tick")


func _rooms(dt: float) -> void:
	title_t -= dt
	var h := lead()
	var now: RefCounted = level.room_at(h.position)
	if now and now != room:
		title_t = 2.5
	if now:
		room = now
	if now and now.rules.has("foes") and not now.cleared and not now.fighting and h.fall_t <= 0.0:
		# Only counts once the hero is well inside, with the partner through the door too.
		if level.gate_gap(level.gates[now.way_in], h.position) > level.tile * 1.5:
			_start_fight(now)
	for r in level.rooms:
		if r.fighting:
			r.foes = r.foes.filter(func(s): return is_instance_valid(s) and slimes.has(s))
			if r.foes.is_empty():
				r.fighting = false
				r.cleared = true


func _start_fight(r: RefCounted) -> void:
	r.fighting = true
	for spot in level.foe_spots:
		if level.room_at(spot) == r:
			r.foes.append(spawn_slime(spot))
			add_fx("puff", spot, {"tint": Color(0.6, 0.9, 1)})


func _should_open(g: RefCounted) -> bool:
	for r in level.rooms:
		if r.fighting and (r.way_in == g.id or r.way_out == g.id):
			return false
	for r in level.rooms:
		if r.way_out == g.id:
			return r.solved()
	return true


func _gates() -> void:
	# The jingle plays once for each room, when what the player did there opens its door.
	var jingle := false
	for r in level.rooms:
		if not r.chimed and not r.fighting and r.solved():
			r.chimed = true
			jingle = true
	if jingle:
		sfx.play("solved")
	for g in level.gates.values():
		var want := _should_open(g)
		if want == g.open:
			continue
		# Never shuts on someone standing in it.
		if not want and level.gate_gap(g, lead().position) < lead().RADIUS + 1.0:
			continue
		level.set_gate(g, want)
		if not (want and jingle):
			sfx.play("upgrade" if want else "slam")
		shake = maxf(shake, 2.0)


## Both heroes down in a fight: the room starts over, and they get up outside its door.
func _after_defeat() -> void:
	for r in level.rooms:
		if not r.fighting:
			continue
		for s in r.foes:
			if is_instance_valid(s) and slimes.has(s):
				slimes.erase(s)
				s.queue_free()
		r.foes = []
		r.fighting = false
		var door: Vector2 = level.gate_middle(level.gates[r.way_in])
		var box := Rect2(Vector2(r.area.position) * level.tile, Vector2(r.area.size) * level.tile)
		var out := (door - door.clamp(box.position, box.end)).normalized()
		safe_spot = level.middle(level.cell_of(door + out * level.tile * 2.0))
		for p in props:
			if p.room == r and p.state != "gone":
				p.position = p.home
				p.state = "rest"
				p.high = 0.0
	carried = null
	_gates()
	super._after_defeat()


# --- Display ---

func hud_extra(h: Control) -> void:
	tool_display.draw_slot(h, Vector2(77, 55))
	if title_t > 0.0 and room and defeat_t <= 0.0:
		h._label(Vector2(112, 38), room.title, 12, HORIZONTAL_ALIGNMENT_CENTER, 296)
