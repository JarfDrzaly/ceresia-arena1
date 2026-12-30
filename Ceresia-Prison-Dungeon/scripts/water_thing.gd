extends Node2D
## What stands in the Water Dungeon: the three wheels, the faucet, the gate that the boss key
## lifts, the key itself, the two amulets and the crystal. ChatGPT's pictures of them are in
## art/objects/water, listed in pictures.gd.

const Pickup = preload("res://scripts/pickup.gd")
const Pictures = preload("res://scripts/pictures.gd")
const BALL := 28.0               # how high the ball of a pole is
const DARK := Color("1d1a2b")

var arena: Node2D
var kind := "wheel"              # faucet, gate, key, heart, magic or crystal
var room := ""
var clock := 0.0
var turn := 0.0
var pole := []                   # for a pole: [its character, its spot]
var snap_t := 0.0                # just caught by the Latchline
var held := false                # until the Latchline lets go
var spin_t := 0.0                # turning right now


func tick(dt: float) -> void:
	visible = arena.screen != null and arena.screen.id == room
	clock += dt
	snap_t = maxf(0.0, snap_t - dt)
	held = held and arena.tool_display.hooking()
	if spin_t > 0.0:
		spin_t -= dt
		turn += dt * 7.0
	if visible:
		queue_redraw()


func _draw() -> void:
	var l: Node2D = arena.level
	match kind:
		"pole":
			_pole(l.pole_free(pole, room))
		"wheel":
			_shade(12.0)
			draw_rect(Rect2(-5, -14, 10, 15), DARK)
			draw_rect(Rect2(-3.5, -13, 7, 13), Color("55677d"))
			var done: bool = l.water >= l.WHEELS[room]
			Pictures.draw(self, "drain-wheel", Vector2(0, -19), 1 + int(turn * 1.6) % 4 if spin_t > 0.0 else 0, Color(0.62, 0.66, 0.75) if done else Color.WHITE, 0.0, Vector2.ONE * 1.15)
			_prompt(Vector2(0, -42))
		"faucet":
			# A pipe out of the wall. The key is its missing handle.
			var runs: bool = l.water == 4
			Pictures.draw(self, "faucet", Vector2(0, -26), 2 + int(clock * 8.0) % 4 if runs else 1 if l.has_faucet_key and l.faucet_free() else 0)
			_prompt(Vector2(0, -44))
		"gate":
			for i in 3:
				Pictures.draw(self, "iron-grate", Vector2(0, (i - 1) * 24.0), 1 if l.has_faucet_key else 0)
			if not l.has_faucet_key:
				draw_circle(Vector2.ZERO, 6.0, DARK)
				draw_circle(Vector2.ZERO, 4.5, Color("ffd35c"))
		"key":
			if l.lock_done and not l.has_faucet_key:
				var lift := Vector2(0, -12 + sin(clock * 3.0) * 2.0)
				_shade(6.0)
				draw_circle(lift, 15.0 + sin(clock * 4.0), Color(1, 0.95, 0.6, 0.3))
				draw_handle(self, lift, 1.5)
		"heart", "magic":
			if not l.amulets_taken.has(room):
				var lift := Vector2(0, -16 + sin(clock * 3.0) * 2.0)
				_shade(6.0)
				Pictures.draw(self, kind + "-amulet", lift)
		"crystal":
			if l.kelsira_beaten and not l.water_crystal_taken:
				_shade(13.0)
				Pictures.draw(self, "water-crystal", Vector2(0, -6 + sin(clock * 2.5) * 2.0), int(clock * 6.0) % 4, Color.WHITE, 0.0, Vector2.ONE * 2.0)


## An X on a button, over what can be turned now.
func _prompt(up: Vector2) -> void:
	if arena.near_thing != self:
		return
	up.y += sin(clock * 5.0) * 1.5
	draw_circle(up, 7.0, DARK)
	draw_circle(up, 5.8, Color("3f6fd0"))
	var font := ThemeDB.fallback_font
	var w := font.get_string_size("X", HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	draw_string(font, up + Vector2(-w / 2.0, 3.5), "X", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)


## A short iron pole with a brass ball on top. The chain snaps around the ball. Under water
## only its shape shows.
func _pole(free: bool) -> void:
	var l: Node2D = arena.level
	if room == l.BASIN and l.kelsira_beaten and not l.water_crystal_taken and l.platform_at(l.cell_of(pole[1])) == 4:
		return   # the crystal lies there
	if not free:
		Pictures.draw(self, "latchline-pole", Vector2(0, 4), 0, Color(0.55, 0.75, 1.0, 0.4))
		draw_arc(Vector2(0, -8), 9.0 + sin(clock * 3.0), 0.2, PI - 0.2, 14, Color(1, 1, 1, 0.3), 1.5)
		return
	_shade(9.0)
	var i := 0
	if snap_t > 0.0 or held:
		i = 1 if snap_t > 0.52 else 2 if snap_t > 0.44 else 3   # the clasp closes around the ball
	Pictures.draw(self, "latchline-pole", Vector2(sin(snap_t * 70.0) * snap_t * 5.0, 0), i)
	if snap_t > 0.0:
		draw_arc(Vector2(0, -BALL), 10.0 + (0.35 - minf(snap_t, 0.35)) * 40.0, 0, TAU, 24, Color(1, 0.95, 0.6, minf(1.0, snap_t * 3.0)), 2.0)


func _shade(size: float) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, size, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)


## The boss key: a brass handle, the one the faucet lacks.
static func draw_handle(c: CanvasItem, at: Vector2, size: float) -> void:
	Pictures.draw(c, "faucet-handle", at, 0, Color.WHITE, 0.0, Vector2.ONE * size)
