extends "res://scripts/foundry_level.gd"
## The painted cove. One composed picture under everything and the moving water on top of it.
## What is sand, shallow, deep or solid comes from the same curves the picture was painted from.

const CoveMap = preload("res://scripts/cove_map.gd")
const ROOM := preload("res://art/cove/room.png")
const SHAPE := preload("res://art/cove/shape.png")
const SHADE := preload("res://art/cove/shade.png")
const SURF := preload("res://art/cove/surf.gdshader")

var map: RefCounted
var water: Sprite2D
var shade_map: Image
var show_shapes := false        # F2: draws the collision over the painting


func _init() -> void:
	super._init()
	path = CoveMap.PATH
	map = CoveMap.new()
	shade_map = SHADE.get_image()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var room := _sheet(ROOM)
	add_child(room)
	move_child(room, 0)
	water = _sheet(SHAPE)
	var paint := ShaderMaterial.new()
	paint.shader = SURF
	paint.set_shader_parameter("shape", SHAPE)
	water.material = paint
	add_child(water)
	move_child(water, 1)


## A picture that covers the whole room, 1.5 painted pixels to one world pixel.
static func _sheet(tex: Texture2D) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.scale = Vector2.ONE / 1.5
	return s


func load_map() -> void:
	map.load_map()
	tile = CoveMap.TILE
	rows = map.rows
	grid = map.grid
	start = map.start
	problems = map.problems
	for line in problems:
		push_warning(line)
	water.material.set_shader_parameter("room", size())


# --- Asking about the ground ---

func at(p: Vector2) -> String:
	if map.read(map.solid, p) < 0.0:
		return "#"
	if map.read(map.sea, p) > 0.0:
		return "."
	return "w" if map.read(map.deep, p) < 0.0 else ","


func solid(p: Vector2) -> bool:
	if map.read(map.solid, p) < 0.0:
		return true
	for prop in map.props:
		if p.distance_to(prop["at"]) < prop["r"]:
			return true
	return false


func is_safe(p: Vector2) -> bool:
	return not solid(p) and not is_deep(p)


## Slides a circle along the painted curves. Enemies also stay out of deep water.
func push_out(p: Vector2, r: float, extra := "") -> Vector2:
	for turn in 3:
		p = _leave(map.solid, p, r)
		if extra.contains("w"):
			p = _leave(map.deep, p, r)
		for prop in map.props:
			var away: Vector2 = p - prop["at"]
			var gap: float = prop["r"] + r
			if away.length() < gap:
				p = prop["at"] + (away.normalized() if away.length() > 0.01 else Vector2.DOWN) * gap
	return p.clamp(Vector2(r, r), size() - Vector2(r, r))


func _leave(layer: PackedFloat32Array, p: Vector2, r: float) -> Vector2:
	var gap: float = map.read(layer, p)
	return p + map.slope(layer, p) * (r - gap) if gap < r else p


## Where the water's edge is right now. Above 0 means p is under water, and by how far in.
func under_wash(p: Vector2) -> float:
	return CoveMap.wash(p.x, age, F.n("surf_reach")) - map.read(map.sea, p)


## How many sprite pixels of a standing hero the water hides.
func wade(p: Vector2) -> float:
	var into := under_wash(p)
	if into <= 0.0:
		return 0.0
	return floorf(clampf(1.5 + maxf(-map.read(map.sea, p), 0.0) * 0.20, 0.0, F.n("wade_depth")))


## 1 in full shadow, 0 in the sun. Looks at a small patch so the edge is soft.
func shade(p: Vector2) -> float:
	var sum := 0.0
	for o in [Vector2.ZERO, Vector2(-5, 0), Vector2(5, 0), Vector2(0, -3), Vector2(0, 3)]:
		var q := Vector2i((p + o) / 4.0)
		if q.x >= 0 and q.y >= 0 and q.x < shade_map.get_width() and q.y < shade_map.get_height():
			sum += shade_map.get_pixelv(q).r
	return sum / 5.0


func step(dt: float) -> void:
	age += dt
	water.material.set_shader_parameter("clock", age)
	water.material.set_shader_parameter("reach", F.n("surf_reach"))
	if show_shapes:
		moving.queue_redraw()


# --- Drawing: the picture does it all, except the F2 check ---

func _draw() -> void:
	pass


func _draw_walls() -> void:
	pass


func toggle_shapes() -> void:
	show_shapes = not show_shapes
	moving.queue_redraw()


func _draw_moving() -> void:
	if not show_shapes:
		return
	var s := 4.0
	for y in int(size().y / s):
		for x in int(size().x / s):
			var p := Vector2(x + 0.5, y + 0.5) * s
			var tint := Color(0, 0, 0, 0)
			match at(p):
				"#": tint = Color(1, 0.1, 0.2, 0.45)
				",": tint = Color(0.2, 1, 1, 0.30)
				"w": tint = Color(0.1, 0.2, 1, 0.45)
			if solid(p):
				tint = Color(1, 0.1, 0.2, 0.55)
			if tint.a > 0.0:
				moving.draw_rect(Rect2(p - Vector2(s, s) / 2.0, Vector2(s, s)), tint)
