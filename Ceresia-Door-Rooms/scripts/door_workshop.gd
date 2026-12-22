extends "res://scripts/tilly_room.gd"
## Tilly's workshop at the end of the door rooms. The shop is her own build's, unchanged.
## Gold, health and upgrades come in with the heroes and leave with them.

const Party = preload("res://scripts/party.gd")
const DOOR_X := 280.0

var ready_done := false
var mat: Node2D


func _init() -> void:
	super()
	build = "Door Rooms 1"
	hero_home = Vector2(DOOR_X, 285)


func _ready() -> void:
	mat = Node2D.new()
	mat.draw.connect(_draw_door)
	super._ready()
	add_child(mat)
	move_child(mat, 1)           # over the floor, under everyone
	# They arrive with all four tools, so her tool stands stay empty.
	tool_display.owned = [true, true, true, true]
	tool_display.hold_item(2)
	Party.give(self)
	lead().position = hero_home
	lead().facing = Vector2.UP
	partner().position = hero_home + Vector2(-20, 6)
	partner().facing = Vector2.UP
	cam.position = lead().position
	cam.reset_smoothing()
	ready_done = true


## Starting over here starts the whole test over.
func reset() -> void:
	if ready_done:
		Party.clear()
		Party.go(self, "res://door_rooms.tscn")
		return
	super.reset()


func _after_defeat() -> void:
	for h in heroes:
		h.down_t = 0.0
		h.hp = h.max_hp
		h.safe_t = 1.5
		h.cancel()


func _tick_world(dt: float) -> void:
	super._tick_world(dt)
	var h := lead()
	if absf(h.position.x - DOOR_X) < 14.0 and h.position.y >= area.y - WALL - h.RADIUS - 2.0:
		Party.keep(self)
		Party.go(self, "res://door_rooms.tscn")


func control_list(rows: Array) -> Array:
	var list: Array = super.control_list(rows).duplicate()
	list[-1] = ["-", "Bksp", "Start the whole test over"]
	return list


## View does nothing here, so it can't throw away the whole run by accident.
func _setup_input() -> void:
	Party.clear_input()
	super._setup_input()
	InputMap.erase_action("restart")
	_bind("restart", [KEY_BACKSPACE], [])


func _draw_door() -> void:
	var y := area.y - WALL
	mat.draw_rect(Rect2(DOOR_X - 15, y - 2, 30, WALL + 2), Color("1d1a2b"))
	mat.draw_rect(Rect2(DOOR_X - 13, y, 26, WALL), Color("6b5a80"))
	mat.draw_rect(Rect2(DOOR_X - 13, y - 16, 26, 14), Color("b5523f"))
	mat.draw_rect(Rect2(DOOR_X - 11, y - 14, 22, 10), Color("e0b33f"), false, 1.0)