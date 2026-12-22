extends Node2D
## A palm or a boulder: a painted cutout standing on the ground.
## Its position is where it touches the ground, and the world sorts by that. A hero
## higher up the screen is drawn first and goes behind it, one lower down goes in front.

const CoveMap = preload("res://scripts/cove_map.gd")
const F = preload("res://scripts/foundry_tuning.gd")
const LEAVES := preload("res://art/cove/leaves.gdshader")
const CROWN := preload("res://art/cove/palm-crown.png")
const TRUNKS := [preload("res://art/cove/palm-trunk-left.png"), preload("res://art/cove/palm-trunk-right.png")]
const BOULDERS := [preload("res://art/cove/boulder-sand.png"), preload("res://art/cove/boulder-sea.png")]
const CROWN_CELL := Vector2(156, 128)
const CROWN_AT := Vector2(78, 58)
const TRUNK_AT := Vector2(32, 148)
const BOULDER_AT := Vector2(33, 42)
const SWAY := [0, 1, 2, 3, 4, 5, 6, 7]
const SWAY_TIME := 0.42                # seconds for each picture of the breeze

var arena: Node2D
var kind := "palm"
var in_sea := false
var frame := -1
var crown: Node2D
var spots := PackedVector3Array()      # who is behind the leaves, for leaves.gdshader


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if kind != "palm":
		return
	spots.resize(8)
	crown = Node2D.new()
	crown.scale = Vector2.ONE / 1.5
	crown.material = ShaderMaterial.new()
	crown.material.shader = LEAVES
	crown.draw.connect(_draw_crown)
	add_child(crown)


## Where the crown picture's corner sits, in painted pixels from the trunk's foot.
func _corner() -> Vector2:
	return (Vector2(CoveMap.bend_of(position), -CoveMap.PALM_TALL) * 1.5 - CROWN_AT).round()


## The leaves thin out around a hero or an enemy behind them, and close again after.
func _see_through(dt: float) -> void:
	var bodies: Array = arena.heroes + arena.slimes
	for i in spots.size():
		var want := 0.0
		if i < bodies.size():
			var b: Node2D = bodies[i]
			var tall := 20.0 if i < arena.heroes.size() else 8.0
			var at := (b.position + Vector2(0, -tall - b.z) - position) * 1.5 - _corner()
			if b.position.y < position.y and Rect2(Vector2.ZERO, CROWN_CELL).grow(20.0).has_point(at):
				want = 1.0
			spots[i].x = at.x
			spots[i].y = at.y
		spots[i].z = move_toward(spots[i].z, want, dt * 7.0)
	var m: ShaderMaterial = crown.material
	m.set_shader_parameter("spots", spots)
	m.set_shader_parameter("solid", F.n("leaf_solid"))
	m.set_shader_parameter("dither", F.n("leaf_dither") > 0.5)


func tick(dt: float) -> void:
	if kind != "palm":
		return
	_see_through(dt)
	var now: int = SWAY[int(arena.level.age / SWAY_TIME + position.x * 0.03) % SWAY.size()]
	if now != frame:
		frame = now
		crown.material.set_shader_parameter("frame_x", frame * CROWN_CELL.x)
		crown.queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / 1.5)
	if kind == "boulder":
		draw_texture(BOULDERS[1 if in_sea else 0], -BOULDER_AT)
		return
	var bend := CoveMap.bend_of(position)
	draw_texture(TRUNKS[1 if bend > 0.0 else 0], -TRUNK_AT)


func _draw_crown() -> void:
	crown.draw_texture_rect_region(CROWN, Rect2(_corner(), CROWN_CELL), Rect2(Vector2(maxi(frame, 0) * CROWN_CELL.x, 0), CROWN_CELL))
