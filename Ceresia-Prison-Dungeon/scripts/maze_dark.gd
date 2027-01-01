extends Node2D
## The dark in the Rising Maze. Only what is in line of sight from the lead shows, everything
## behind a wall is black, and it turns black again when they leave.

const FADE := 9.0                # how fast a cell clears, per second
const BLACK := Color("0b0706")

var arena: Node2D
var eyes := Vector2.INF          # looks from here instead of from the lead, in a scene
var seen := {}
var clear := {}                  # cell: 0 black to 1 in the open
var last_from := Vector2.INF
var last_open := false


func _ready() -> void:
	z_index = 20


## Everything it knew is gone, after coming in from another room.
func forget() -> void:
	clear.clear()
	last_from = Vector2.INF


func from() -> Vector2:
	return eyes if eyes != Vector2.INF else arena.lead().position


func tick(dt: float) -> void:
	var l: Node2D = arena.level
	visible = l.shown != null and l.shown.id == l.MAZE and F_on()
	if not visible:
		return
	var here := from()
	if here.distance_to(last_from) > 5.0 or last_open != l.seal_open:
		var first := last_from == Vector2.INF
		last_from = here
		last_open = l.seal_open
		seen = l.seen_from(here)
		if first:
			for cell in seen:
				clear[cell] = 1.0
	for cell in seen:
		if not clear.has(cell):
			clear[cell] = 0.0
	for cell in clear.keys():
		clear[cell] = move_toward(clear[cell], 1.0 if seen.has(cell) else 0.0, dt * FADE)
		if clear[cell] <= 0.0 and not seen.has(cell):
			clear.erase(cell)
	queue_redraw()


func F_on() -> bool:
	return arena.F.n("maze_dark") > 0.0


func shows(p: Vector2) -> bool:
	return not visible or seen.has(arena.level.cell_of(p))


func _draw() -> void:
	var l: Node2D = arena.level
	var view: Rect2 = arena.screen_rect().grow(90.0)
	var low: Vector2i = l.cell_of(view.position)
	var high: Vector2i = l.cell_of(view.end)
	for y in range(low.y, high.y + 1):
		var start := low.x
		# Whole black runs in one go.
		for x in range(low.x, high.x + 2):
			var open: float = clear.get(Vector2i(x, y), 0.0) if x <= high.x else 2.0
			if open <= 0.0:
				continue
			if x > start:
				draw_rect(Rect2(Vector2(start, y) * l.tile, Vector2((x - start) * l.tile, l.tile)), BLACK)
			if open < 1.0:
				draw_rect(Rect2(Vector2(x, y) * l.tile, Vector2(l.tile, l.tile)), Color(BLACK, 1.0 - open))
			start = x + 1
