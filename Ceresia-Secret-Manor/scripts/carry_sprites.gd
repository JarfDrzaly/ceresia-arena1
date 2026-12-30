extends RefCounted
## The carrying pictures (art/characters/actions/carry): which one to show, and where the
## hands are in it. Display only. Lifting, throwing and jumping never wait for these.
## Total times are sliders on the "Doors and carrying" page. How each time is split between
## the four pictures comes from carry-layout.json, and so do the hand positions.

const T = preload("res://scripts/tuning.gd")
const F = preload("res://scripts/foundry_tuning.gd")
const LAYOUT := "res://art/characters/actions/carry/carry-layout.json"
const SHEETS := {
	"dani": preload("res://art/characters/actions/carry/Dani-carry.png"),
	"angela": preload("res://art/characters/actions/carry/Angela-carry.png"),
}
const ROWS := {"lift": 0, "carry_idle": 8, "carry_walk": 16, "carry_jump": 24, "set_down": 32, "throw": 40}
const CELL := 96.0
const PIVOT := Vector2(48, 78)

# Sideways nudges in sprite pixels, by facing: S, SE, E, NE, N, NW, W, SW.
# STEP lines each stepping picture up with the standing one, so the body doesn't sway.
const STEP := {
	"dani": [[-1, 2], [1, 1], [5, 6], [7, 8], [-3, -1], [-7, -8], [-5, -6], [-1, -1]],
	"angela": [[1, 1], [4, 4], [10, 9], [10, 11], [0, -2], [-10, -11], [-10, -9], [-4, -4]],
}
# CENTER puts the overhead pictures over the hero's own spot.
const CENTER := {
	"dani": [0, 0, 0, 0, 0, 0, 0, 0],
	"angela": [-1, -2, -2, -2, 3, 2, 2, 2],
}

static var layout := {}


static func _rows(who: String) -> Array:
	if layout.is_empty():
		layout = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	return layout["characters"][who.capitalize()]["rows"]


## The whole length of a one-time action, in seconds.
static func length(clip: String) -> float:
	return F.n({"lift": "lift_time", "set_down": "put_time", "throw": "release_time"}[clip])


## When picture `column` of this action starts, in seconds.
static func starts(clip: String, column: int) -> float:
	var sum := 0.0
	var before := 0.0
	var frames: Array = _rows("dani")[ROWS[clip]]["frames"]
	for i in 4:
		if i < column:
			before += frames[i]["duration_ms"]
		sum += frames[i]["duration_ms"]
	return length(clip) * before / sum


static func column(clip: String, t: float) -> int:
	for i in [3, 2, 1]:
		if t >= starts(clip, i):
			return i
	return 0


## [clip, facing, column], or empty when nothing about carrying shows.
static func pose(h: Node2D, facing: int) -> Array:
	if h.carry == "":
		return []
	if h.carry != "hold":
		return [h.carry, facing, column(h.carry, h.carry_t)]
	if h.z > 0.0:
		var rise: float = h.vz / T.JUMP_VELOCITY
		return ["carry_jump", facing, 0 if rise > 0.75 else 1 if rise > 0.0 else 2 if rise > -0.7 else 3]
	if h.moving:
		return ["carry_walk", facing, posmod(int(h.walk_t * F.n("carry_steps")), 4)]
	return ["carry_idle", facing, 0]


static func nudge(who: String, p: Array) -> float:
	var clip: String = p[0]
	var step: Array = STEP[who][p[1]]
	if clip == "carry_walk" and p[2] % 2 == 0:
		return step[p[2] / 2] + CENTER[who][p[1]]
	if clip == "carry_jump" and (p[2] == 1 or p[2] == 2):
		return step[0] + CENTER[who][p[1]]
	if clip.begins_with("carry") or p[2] == (3 if clip == "lift" else 0):
		return CENTER[who][p[1]]
	return 0.0


static func draw(c: CanvasItem, who: String, p: Array, at: Vector2) -> void:
	var to := Rect2(at + (Vector2(nudge(who, p), 0) - PIVOT) * T.HERO_SCALE, Vector2(CELL, CELL) * T.HERO_SCALE)
	c.draw_texture_rect_region(SHEETS[who], to, Rect2(p[2] * CELL, (ROWS[p[0]] + p[1]) * CELL, CELL, CELL))


## Where the bottom of the held thing sits, from the hero's feet. INF while the hands are empty.
static func grip(who: String, p: Array) -> Vector2:
	var a: Variant = _rows(who)[ROWS[p[0]] + p[1]]["frames"][p[2]]["prop_anchor_xy"]
	if a == null:
		return Vector2.INF
	return (Vector2(a[0] + nudge(who, p), a[1]) - PIVOT) * T.HERO_SCALE