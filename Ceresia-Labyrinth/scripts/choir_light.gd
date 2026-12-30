extends Node2D
## The shield of light that the Choir Pair shares in the Choir Loft. Nothing gets through it.
## It goes out when all three sun plates glow at once, and comes back after a while.

const WIDE := 60.0
const DARK := Color("1d1a2b")

var arena: Node2D
var on := true
var wide := WIDE                 # it grows back slowly, and pushes out whoever is inside
var out_t := 0.0
var flash_t := 0.0
var clock := 0.0
var full := 1
var members: Array = []
var told := false
var hp: int:                     # for the bar: both of them together
	get: return members.reduce(func(sum, s): return sum + maxi(0, s.hp), 0)


func add(s: Node2D) -> void:
	s.pair = self
	s.hp = int(F.n("pair_hp"))
	s.full = s.hp
	members.append(s)
	full = hp


const F = preload("res://scripts/foundry_tuning.gd")


func tick(dt: float) -> void:
	clock += dt
	flash_t = maxf(0.0, flash_t - dt)
	if on:
		wide = move_toward(wide, WIDE, 110.0 * dt)
	else:
		out_t -= dt
		if out_t <= 0.0:
			on = true
			wide = 4.0
			arena.level.dim_plates()
			arena.sfx.play("swap")
			_take_places()
	queue_redraw()


func go_out() -> void:
	on = false
	out_t = F.n("pair_bare")
	arena.sfx.play("crack")
	arena.shake = maxf(arena.shake, 3.0)
	arena.tool_display.report("Their light goes out! Ram them!")


func struck() -> void:
	if flash_t > 0.0:
		return
	flash_t = 0.15
	arena.sfx.play("deny")
	if not told:
		told = true
		arena.tool_display.report("The light holds. The three sun plates feed it.")


func lost(s: Node2D) -> void:
	members.erase(s)
	_take_places()


## One in front, in the way of the run, and one behind.
func _take_places() -> void:
	for i in members.size():
		members[i].home = position + Vector2(-24.0 + 42.0 * i, 0.0 if i == 0 else -20.0)


func _draw() -> void:
	if not on:
		# A ring on the floor that closes shows how long it stays out.
		var left := clampf(out_t / F.n("pair_bare"), 0.0, 1.0)
		if out_t > 1.0 or int(clock * 10.0) % 2 == 0:
			draw_arc(Vector2.ZERO, WIDE, -PI / 2.0, -PI / 2.0 + TAU * left, 60, Color(1, 0.85, 0.35, 0.6), 2.0)
		return
	var k := 1.0 + sin(clock * 3.0) * 0.015
	var tint := Color.WHITE if flash_t > 0.0 else Color(1, 0.93, 0.5)
	draw_circle(Vector2.ZERO, wide * k, Color(tint, 0.24))
	draw_arc(Vector2.ZERO, wide * k, 0, TAU, 60, Color(1, 0.95, 0.6, 0.95), 3.0)
	for i in 3:
		var a := clock * 0.8 + i * TAU / 3.0
		draw_arc(Vector2.ZERO, wide * k - 6.0, a, a + 0.6, 10, Color(1, 1, 1, 0.8), 2.0)
