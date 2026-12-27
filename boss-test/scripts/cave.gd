extends "res://scripts/arena.gd"
## The boss test: three cave rooms joined by doorways that fade out and in.
## Start leads up to Items, and Items leads right to the Dragon.
## Combat, spells and items all come from the Arena2.5 code this extends.

const CaveGround = preload("res://scripts/cave_ground.gd")
const CaveTools = preload("res://scripts/cave_tools.gd")
const Dragon = preload("res://scripts/dragon.gd")
const BossChecks = preload("res://scripts/boss_checks.gd")

const FADE := 0.35             # seconds to fade out, then the same to fade in
const DOOR_HALF := 18.0
## Each door sits in a wall ("side" points out of the room). Rocks are x, y, size.
const ROOMS := {
	"start": {"size": Vector2(480, 270), "rocks": [Vector3(120, 130, 14), Vector3(385, 170, 16), Vector3(95, 215, 11)], "rings": [],
		"doors": [{"to": "items", "side": Vector2.UP, "at": Vector2(240, 0)}]},
	"items": {"size": Vector2(480, 330), "rocks": [], "rings": [],
		"doors": [{"to": "start", "side": Vector2.DOWN, "at": Vector2(240, 330)}, {"to": "dragon", "side": Vector2.RIGHT, "at": Vector2(480, 215)}]},
	"dragon": {"size": Vector2(640, 400), "rocks": [Vector3(170, 130, 14), Vector3(470, 130, 14), Vector3(170, 310, 14), Vector3(470, 310, 14)],
		"rings": [Vector2(320, 45), Vector2(320, 365)],
		"doors": [{"to": "items", "side": Vector2.LEFT, "at": Vector2(0, 215)}]},
}

var room := "start"
var dragon: Node2D = null
var beaten := false
var fade := 0.0
var going := {}
var locks := ""
var ground: Node2D
var curtain: ColorRect


func _init() -> void:
	build = "Boss test 1"
	has_people = false
	can_add_slimes = false
	pickup_spots = [Vector2(170, 236), Vector2(240, 236), Vector2(310, 236)]


func _ready() -> void:
	super._ready()
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	curtain = ColorRect.new()
	curtain.color = Color(0.02, 0.03, 0.07, 0.0)
	curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(curtain)
	var args := OS.get_cmdline_user_args()
	if args.has("--boss-selftest") or args.has("--boss-shots"):
		var t := BossChecks.new()
		t.arena = self
		t.shots = args.has("--boss-shots")
		add_child(t)


func _make_ground() -> Node2D:
	ground = CaveGround.new()
	ground.arena = self
	return ground


func _make_tools() -> Node2D:
	return CaveTools.new()


## View / Backspace: everything back to the beginning, items included.
func reset() -> void:
	rank = 1
	lead_i = 0
	hitstop = 0.0
	defeat_t = 0.0
	beaten = false
	fade = 0.0
	if curtain:
		curtain.color.a = 0.0
	dialogue.close()
	tool_display.reset()
	heroes[0].restart(Vector2(240, 190))
	heroes[1].restart(Vector2(216, 190))
	for p in pickups:
		p.restart()
	enter("start", Vector2(240, 190), Vector2.UP)


## Both heroes down: back to the dragon's door with every item and upgrade kept.
func _after_defeat() -> void:
	for h in heroes:
		h.down_t = 0.0
		h.hurt_t = 0.0
		h.hp = h.max_hp
		h.mp = float(h.max_mp)
		h.safe_t = 1.5
	enter("dragon", Vector2(52, 215), Vector2.RIGHT)


func enter(to: String, at: Vector2, face: Vector2) -> void:
	room = to
	var info: Dictionary = ROOMS[to]
	area = info["size"]
	rocks = info["rocks"]
	for s in slimes:
		s.queue_free()
	slimes.clear()
	dragon = null
	for e in effects:
		e.queue_free()
	effects.clear()
	tool_display.enter_room(to, info["rings"])
	for p in pickups:
		p.visible = to == "items"
	for h in heroes:
		h.cancel()
		h.z = 0.0
		h.vz = 0.0
		h.facing = face
	lead().position = at
	partner().position = at - face * 4.0 + face.orthogonal() * 22.0
	if to == "dragon" and not beaten:
		dragon = Dragon.new()
		dragon.arena = self
		dragon.position = Vector2(400, 220)
		world.add_child(dragon)
		slimes.append(dragon)
	star_t = 0.0
	shake = 0.0
	cam_nudge = Vector2.ZERO
	cam.limit_right = int(area.x)
	cam.limit_bottom = int(area.y)
	cam.position = at
	cam.reset_smoothing()
	ground.queue_redraw()


func _physics_process(dt: float) -> void:
	if fade > 0.0:
		var before := fade
		fade = maxf(0.0, fade - dt)
		if before > FADE and fade <= FADE:
			_arrive()
		curtain.color.a = clampf(1.0 - absf(fade - FADE) / FADE, 0.0, 1.0) if fade > 0.0 else 0.0
		hud.queue_redraw()
		return
	if not paused and defeat_t <= 0.0 and Input.is_action_just_pressed("swap_item"):
		tool_display.cycle()
	super._physics_process(dt)


func _arrive() -> void:
	var from := room
	for d in ROOMS[going["to"]]["doors"]:
		if d["to"] == from:
			enter(going["to"], d["at"] - d["side"] * 52.0, -d["side"])
			return


func locked(door: Dictionary) -> bool:
	if room == "items" and door["to"] == "dragon":
		return not tool_display.has_all()
	return room == "dragon" and not beaten


func _tick_world(dt: float) -> void:
	super._tick_world(dt)
	var now := str(ROOMS[room]["doors"].map(locked))
	if now != locks:
		locks = now
		ground.queue_redraw()
	_check_doors()


func _check_doors() -> void:
	var h := lead()
	if defeat_t > 0.0 or h.down_t > 0.0 or tool_display.hooking():
		return
	for d in ROOMS[room]["doors"]:
		var off: Vector2 = h.position - d["at"]
		var side: Vector2 = d["side"]
		if off.dot(-side) > WALL + 14.0 or absf(off.cross(side)) > DOOR_HALF - 2.0:
			continue
		if locked(d):
			tool_display.report("Find all four items to open this door." if room == "items" else "The door is shut until the dragon is beaten.")
			return
		going = d
		fade = FADE * 2.0
		tool_display.enter_room(room, ROOMS[room]["rings"])
		h.cancel()
		sfx.play("swap")
		return


## The dragon is solid while it stands on the ground.
func collide(p: Vector2, r: float) -> Vector2:
	p = super.collide(p, r)
	if is_instance_valid(dragon) and dragon.hp > 0 and dragon.z < T.DODGE_HEIGHT:
		var away: Vector2 = p - dragon.position
		var gap: float = dragon.radius + r
		if away.length() < gap:
			p = dragon.position + (away.normalized() if away.length() > 0.01 else Vector2.DOWN) * gap
			p = super.collide(p, r)
	return p


func slime_beaten(s: Node2D) -> void:
	slimes.erase(s)
	beaten = true
	dragon = null
	for e in effects:
		if e.get("is_shot"):
			e.dead = true
	for i in 5:
		add_fx("slam", s.position + Vector2(randf_range(-30, 30), randf_range(-60, 10)), {"size": 20.0, "delay": i * 0.12})
	add_fx("upgrade", s.position)
	s.queue_free()
	shake = 5.0
	sfx.play("splat")
	sfx.play("upgrade")


func hud_extra(h: Control) -> void:
	tool_display.draw_slot(h, Vector2(88, 56))
	if is_instance_valid(dragon):
		h._label(Vector2(180, 15), "Dragon", 10, HORIZONTAL_ALIGNMENT_CENTER, 196)
		h._bar(Rect2(188, 20, 180, 6), float(dragon.hp) / Dragon.MAX_HP, Color("c36bff"))
	elif room == "dragon" and beaten:
		h._label(Vector2(0, 60), "Dragon beaten!", 18, HORIZONTAL_ALIGNMENT_CENTER, 480)
		h._label(Vector2(0, 76), "View / Backspace plays the test again", 8, HORIZONTAL_ALIGNMENT_CENTER, 480)
