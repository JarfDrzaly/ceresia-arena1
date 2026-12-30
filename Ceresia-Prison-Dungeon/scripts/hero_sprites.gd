extends RefCounted
## Dani's and Angela's approved sprites: which picture to show, and how to draw it.
## Display only. Timing, reach and hits stay in tuning.gd and hero.gd.

const T = preload("res://scripts/tuning.gd")
const Carry = preload("res://scripts/carry_sprites.gd")

const SHEETS := {
	"dani": {
		"idle": preload("res://art/characters/dani-idle-south.png"),
		"walk": preload("res://art/characters/dani-walk.png"),
		"action": preload("res://art/characters/actions/Dani-animation.png"),
	},
	"angela": {
		"idle": preload("res://art/characters/angela-idle-south.png"),
		"walk": preload("res://art/characters/angela-walk.png"),
		"action": preload("res://art/characters/actions/Angela-animation.png"),
	},
}
const ICE_WALK := {
	"dani": preload("res://art/characters/actions/ice-bomb/dani/dani-ice-walk.png"),
	"angela": preload("res://art/characters/actions/ice-bomb/angela/angela-ice-walk.png"),
}
const ICE_SIZE := {"dani": 0.8, "angela": 0.94}   # these were drawn larger than the walk
const PLANT := {
	"dani": preload("res://art/characters/actions/ice-bomb/dani/dani-bomb-place.png"),
	"angela": preload("res://art/characters/actions/ice-bomb/angela/angela-bomb-place.png"),
}
const PLANT_TIME := 0.28         # setting down a bomb: lower, plant, recover
const PORTRAITS := {
	"dani": {"calm": preload("res://art/portraits/D.png"), "hurt": preload("res://art/portraits/D_surprised.png"), "low": preload("res://art/portraits/D_worried.png")},
	"angela": {"calm": preload("res://art/portraits/A.png"), "hurt": preload("res://art/portraits/A_surprised.png"), "low": preload("res://art/portraits/A_worried.png")},
}
const FALLS := {
	"dani": preload("res://art/characters/actions/pit-drop/Dani-animation-pit-drop.png"),
	"angela": preload("res://art/characters/actions/pit-drop/Angela-animation-pit-drop.png"),
}
const FALL_ENDS := [0.08, 0.18, 0.26, 0.34, 0.42, 0.49, 0.58, 0.66]   # when each pit-drop picture ends
const FACE := Rect2(13, 2, 46, 46)            # the head, cut from a 64 by 64 portrait
const WALK_CELL := 64.0
const WALK_PIVOT := Vector2(32, 60)           # where the feet touch the ground
const ACTION_CELL := 96.0
const ACTION_PIVOT := Vector2(48, 78)
const FOUND_ITEM := Vector2(0, -71)           # above the raised hands, from the feet
# First row of each action. Eight facings follow, except "found", which only faces south.
# The sheet also holds a generic fall (row 33), which the art handoff reserves for later.
const ROWS := {"jump": 0, "strike": 8, "hurt": 16, "swim": 24, "found": 32}
const SWIM_FRAME := 0.133
const WAIST := 22.0          # sprite pixels hidden under the water
const WET := {   # eight rows of strikes, eight of being hurt
	"dani": preload("res://art/characters/actions/swimming/dani-swim-actions.png"),
	"angela": preload("res://art/characters/actions/swimming/angela-swim-actions.png"),
}
const FOUND_FRAMES := [0.1, 0.23, 0.59, 0.8]  # when each item-found picture ends


## The sheet's order is S, SE, E, NE, N, NW, W, SW.
static func facing_row(facing: Vector2) -> int:
	return posmod(2 - roundi(facing.angle() / (PI / 4.0)), 8)


## What this hero should look like now: [clip, row, column].
static func pose(h: Node2D) -> Array:
	var row := facing_row(h.facing)
	if h.found_t > 0.0:
		var t: float = T.FOUND_TIME - h.found_t
		for i in 4:
			if t < FOUND_FRAMES[i]:
				return ["found", 0, i]
		return ["found", 0, 3]
	if h.down_t > 0.0:
		return ["hurt", 0, 2]
	if h.hurt_t > 0.0:
		return ["hurt", row, clampi(int((1.0 - h.hurt_t / 0.22) * 4.0), 0, 3)]
	if h.action == "swing" or h.action == "heavy":
		var w: Dictionary = T.WEAPONS[h.who][h.action]
		var t: float = h.action_t
		if t < w["startup"]:
			return ["strike", row, 0 if t < w["startup"] - 0.1 else 1]
		return ["strike", row, 2 if t < w["startup"] + w["active"] + w["recover"] * 0.3 else 3]
	if h.swimming:
		return ["swim", row, posmod(int(h.swim_t / SWIM_FRAME), 4)]
	var carrying := Carry.pose(h, row)
	if not carrying.is_empty():
		return carrying
	if h.z > 0.0:
		var rise: float = h.vz / T.JUMP_VELOCITY
		return ["jump", row, 0 if rise > 0.75 else 1 if rise > 0.0 else 2 if rise > -0.7 else 3]
	if h.plant_t > 0.0:
		return ["plant", row, 0 if h.plant_t > PLANT_TIME - 0.05 else 1 if h.plant_t > 0.1 else 2]
	if h.arena.on_ice(h):
		# Standing on ice they keep their balance: the two pictures with the feet together.
		return ["ice", row, posmod(int(h.walk_t * T.WALK_FRAMES), 4) if h.moving else 1 + 2 * (int(Time.get_ticks_msec() / 700.0) % 2)]
	if h.moving:
		return ["walk", row, posmod(int(h.walk_t * T.WALK_FRAMES), 4)]
	if row == 0:
		return ["idle", 0, 0]
	return ["walk", row, 1 if row == 4 else 3]


## Draws the hero with feet on `at`, in the canvas item's current transform.
static func draw(c: CanvasItem, who: String, p: Array, at := Vector2.ZERO, sunk := 0.0) -> void:
	if Carry.ROWS.has(p[0]):
		Carry.draw(c, who, p, at)
		return
	if p[0] == "ice":
		_cell(c, ICE_WALK[who], Vector2i(p[2], p[1]), at, 1.0, ICE_SIZE[who])
		return
	if p[0] == "plant":
		# Drawn toward the camera, to the right and away. The left is the right turned over.
		var side: int = [0, 1, 1, 1, 2, 1, 1, 1][p[1]]
		_cell(c, PLANT[who], Vector2i(p[2], side), at, -1.0 if p[1] > 4 else 1.0)
		return
	var small: bool = p[0] == "walk" or p[0] == "idle"
	var tex: Texture2D = SHEETS[who][p[0] if small else "action"]
	var cell := WALK_CELL if small else ACTION_CELL
	var pivot := WALK_PIVOT if small else ACTION_PIVOT
	var row: int = p[1] if small else ROWS[p[0]] + p[1]
	var tall := pivot.y - sunk if sunk > 0.0 else cell
	var to := Rect2(at + (Vector2(0, sunk) - pivot) * T.HERO_SCALE, Vector2(cell, tall) * T.HERO_SCALE)
	c.draw_texture_rect_region(tex, to, Rect2(p[2] * cell, row * cell, cell, tall))


static func _cell(c: CanvasItem, tex: Texture2D, frame: Vector2i, at: Vector2, side: float, big := 1.0) -> void:
	var from := Vector2(frame) * ACTION_CELL
	var box := Rect2(at - ACTION_PIVOT * T.HERO_SCALE * big, Vector2.ONE * ACTION_CELL * T.HERO_SCALE * big)
	if side < 0.0:
		# A negative width turns the picture over inside the same box.
		box.size.x = -box.size.x
	c.draw_texture_rect_region(tex, box, Rect2(from, Vector2.ONE * ACTION_CELL))


## The pit drop. Its pictures already shrink and turn, around the middle of the cell.
static func draw_fall(c: CanvasItem, who: String, progress: float) -> void:
	for i in FALL_ENDS.size():
		if progress < FALL_ENDS[i] / FALL_ENDS[-1]:
			var half := Vector2(48, 48) * T.HERO_SCALE
			c.draw_texture_rect_region(FALLS[who], Rect2(-half, half * 2.0), Rect2(i * 96, 0, 96, 96))
			return


## Striking or being hurt in the water.
static func draw_wet(c: CanvasItem, who: String, p: Array, at: Vector2) -> void:
	_cell(c, WET[who], Vector2i(p[2], p[1] + (8 if p[0] == "hurt" else 0)), at, 1.0)


static func face(c: CanvasItem, who: String, mood: String, box: Rect2) -> void:
	c.draw_texture_rect_region(PORTRAITS[who][mood], box, FACE)
