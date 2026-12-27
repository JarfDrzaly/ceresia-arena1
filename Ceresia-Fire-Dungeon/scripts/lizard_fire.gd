extends Node2D
## What the Fire Lizard leaves: a glob, which makes its landing spot glow before it flies
## there, or a patch that burns on the floor for a while.

const T = preload("res://scripts/tuning.gd")
const F = preload("res://scripts/foundry_tuning.gd")
const DARK := Color("1d1a2b")
const FLIGHT := 0.45
const SPLASH := 18.0
const GLOB_DAMAGE := 2
const PATCH := 10.0
const PATCH_LASTS := 2.5
const PATCH_DAMAGE := 1

var arena: Node2D
var kind := "glob"
var from := Vector2.ZERO
var to := Vector2.ZERO
var wait := 0.0
var t := 0.0
var dead := false
var stop := 1.0                  # how much of the way it gets, less if a rock is in between


func _ready() -> void:
	if kind == "patch":
		return
	for i in range(1, 60):
		var p := from.lerp(to, i / 60.0)
		if arena.level.look_at_cell(arena.level.cell_of(p)) == "#":
			stop = i / 60.0
			return


func tick(dt: float) -> void:
	queue_redraw()
	if wait > 0.0:
		wait -= dt
		return
	t += dt
	if kind == "patch":
		dead = t > PATCH_LASTS
		_scorch(PATCH, PATCH_DAMAGE)
		return
	if t < FLIGHT * stop:
		return
	dead = true
	arena.add_fx("spark", from.lerp(to, stop) + Vector2(0, -8))
	arena.sfx.play("fire")
	if stop >= 1.0:
		arena.add_fx("puff", to, {"tint": Color(1, 0.6, 0.25)})
		_scorch(SPLASH, GLOB_DAMAGE)


func _scorch(reach: float, damage: int) -> void:
	var h: Node2D = arena.lead()
	if h.z < T.DODGE_HEIGHT and h.fall_t <= 0.0 and h.down_t <= 0.0 and h.position.distance_to(to) < reach:
		h.hurt(damage, to.direction_to(h.position) * 60.0)


func _draw() -> void:
	if kind == "patch":
		var left := clampf((PATCH_LASTS - t) / 0.5, 0.0, 1.0)
		for i in 3:
			var x := (i - 1) * 6.0
			var high := (13.0 + 4.0 * sin(t * 17.0 + i * 2.0)) * left
			draw_colored_polygon(PackedVector2Array([Vector2(x - 5, 4), Vector2(x + 5, 4), Vector2(x, 4 - high - 1.0)]), Color("e8431c"))
			draw_colored_polygon(PackedVector2Array([Vector2(x - 3, 4), Vector2(x + 3, 4), Vector2(x, 4 - high * 0.6 - 0.5)]), Color("ffd057"))
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.7))
	draw_circle(Vector2.ZERO, SPLASH, Color(1, 0.45, 0.15, 0.3 + 0.15 * sin(wait * 25.0)))
	draw_arc(Vector2.ZERO, SPLASH, 0, TAU, 28, Color(1, 0.8, 0.3, 0.95), 2.0)
	draw_set_transform(Vector2.ZERO)
	if wait <= 0.0:
		var p := t / FLIGHT
		var at := from.lerp(to, p) - to + Vector2(0, -10.0 - sin(p * PI) * 26.0)
		draw_circle(at, 8.0, DARK)
		draw_circle(at, 6.5, Color("ff7a2c"))
		draw_circle(at, 3.5, Color("fff0b0"))
