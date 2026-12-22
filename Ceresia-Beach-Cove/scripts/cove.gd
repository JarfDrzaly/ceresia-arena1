extends "res://scripts/foundry.gd"
## The Beach Cove: a painted room to test whether the heroes look like they stand in it.
## Moving, fighting, swimming and the display all come from the Trial Foundry this extends.

const CoveLevel = preload("res://scripts/cove_level.gd")
const CoveProp = preload("res://scripts/cove_prop.gd")
const CoveChecks = preload("res://scripts/cove_checks.gd")
const FRONT := preload("res://art/cove/front.png")

const SHADE_TINT := Color(0.62, 0.58, 0.80)   # how a hero looks in full shadow

var props: Array = []


func _init() -> void:
	build = "Beach Cove 2"
	has_people = false
	auto_slimes = false
	pickup_kinds = []
	var args := OS.get_cmdline_user_args()
	F.keep = not (args.has("--cove-selftest") or args.has("--cove-shots"))
	F.load_saved()
	level = CoveLevel.new()
	level.load_map()


func _ready() -> void:
	super._ready()
	# The room is painted to its edges, so the camera never looks past them.
	cam.limit_left = 0
	cam.limit_top = 0
	for info in level.map.props:
		var p: Node2D = CoveProp.new()
		p.arena = self
		p.kind = info["kind"]
		p.position = info["at"]
		p.in_sea = level.map.read(level.map.sea, info["at"]) < 0.0
		world.add_child(p)
		props.append(p)
	# Headlands and the reef stand in front of anyone behind them.
	var front: Sprite2D = CoveLevel._sheet(FRONT)
	front.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(front)
	move_child(front, world.get_index() + 1)
	var args := OS.get_cmdline_user_args()
	if args.has("--cove-selftest") or args.has("--cove-shots"):
		var t := CoveChecks.new()
		t.arena = self
		t.shots = args.has("--cove-shots")
		add_child(t)


func level_pickups() -> Array:
	return []


func control_list(rows: Array) -> Array:
	return super.control_list(rows)


func wade(h: Node2D) -> float:
	return 0.0 if h.z > 0.0 or h.swimming else level.wade(h.position)


func _tick_world(dt: float) -> void:
	super._tick_world(dt)
	for p in props:
		p.tick(dt)
	for h in heroes:
		var want: Color = Color.WHITE.lerp(SHADE_TINT, level.shade(h.position) * F.n("shade"))
		want.a = h.modulate.a
		h.modulate = h.modulate.lerp(want, minf(1.0, dt * 14.0))
		h.modulate.a = want.a


func _splash(h: Node2D, dt: float) -> void:
	splash_t -= dt
	if splash_t > 0.0 or h.vel.length() < 20.0 or level.under_wash(h.position) <= 0.0:
		return
	splash_t = 0.12 if tool_display.running() else 0.28
	add_fx("ripple", h.position, {"size": 9.0})


func _unhandled_key_input(event: InputEvent) -> void:
	super._unhandled_key_input(event)
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F2:
		level.toggle_shapes()
