extends Node2D
## A stone a hero can lift, carry, set down and throw, from Door Rooms. On the plate it
## opens the door. In the slag it hardens into a slab to step on.

const F = preload("res://scripts/foundry_tuning.gd")
const T = preload("res://scripts/tuning.gd")
const Sprites = preload("res://scripts/hero_sprites.gd")
const Carry = preload("res://scripts/carry_sprites.gd")
const DARK := Color("1d1a2b")
const RADIUS := 7.0
const HEAD := 36.0               # over the feet, if no carrying picture is showing
const HAND_SPEED := 320.0        # how fast it catches up with the hands

var arena: Node2D
var home := Vector2.ZERO
var state := "rest"              # rest, held, air or gone
var from := Vector2.ZERO
var to := Vector2.ZERO
var air_t := 0.0
var air_time := 0.35
var high := 0.0                  # height over the ground right now
var start_high := 0.0
var thrown := false              # false when it was only dropped or set down
var struck := false
var bob := 0.0
var in_hand := Vector2.ZERO      # from the hero's feet to its bottom
var lifted_from := Vector2.ZERO


func hold(h: Node2D) -> void:
	state = "held"
	lifted_from = position
	in_hand = position - h.position
	follow(h, 0.0)


## Goes where the hands are in the picture showing now.
func follow(h: Node2D, dt: float) -> void:
	var p := Sprites.pose(h)
	var want := Vector2(0, -HEAD)
	if Carry.ROWS.has(p[0]):
		want = Carry.grip(h.who, p)
		if want == Vector2.INF:
			want = lifted_from - h.position
	in_hand = in_hand.move_toward(want, HAND_SPEED * dt)
	# Over the head it is in front. Held low while facing away, the hero hides part of it.
	var layer := -0.5 if h.facing.y < -0.1 and in_hand.y > -24.0 else 0.5
	position = h.position + Vector2(in_hand.x, layer)
	high = h.z - in_hand.y + layer


## Leaves the hands toward `goal`. Only a real throw can hurt enemies.
func let_go(start: Vector2, goal: Vector2, time: float, real_throw: bool) -> void:
	state = "air"
	from = start
	to = goal
	air_t = 0.0
	air_time = maxf(time, 0.01)
	start_high = high
	thrown = real_throw
	struck = false


func go_home() -> void:
	if state != "gone":
		arena.add_fx("puff", position + Vector2(0, -6))
	state = "rest"
	visible = true
	high = 0.0
	position = arena.free_spot(home, self)
	arena.add_fx("puff", position + Vector2(0, -6))


func tick(dt: float) -> void:
	bob += dt
	queue_redraw()
	if state != "air":
		return
	air_t += dt
	var k := clampf(air_t / air_time, 0.0, 1.0)
	position = from.lerp(to, k)
	high = start_high * (1.0 - (k * k if thrown else smoothstep(0.0, 1.0, k)))
	if thrown and not struck:
		for s in arena.slimes.duplicate():
			if s.position.distance_to(position) < RADIUS + T.SLIME_RADIUS + 2.0:
				struck = true
				s.take_hit(int(F.n("throw_stone")), from.direction_to(to) * 150.0)
				to = position
				break
	if k >= 1.0 or struck:
		_land()


func _land() -> void:
	high = 0.0
	if arena.level.is_pit(position):
		state = "gone"
		visible = false
		arena.stone_in_slag(position)
		return
	state = "rest"
	position = arena.free_spot(arena.plate_near(position), self)
	arena.sfx.play("slam")
	if thrown:
		arena.shake = maxf(arena.shake, 1.5)


func _draw() -> void:
	if state != "held":
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
		draw_circle(Vector2.ZERO, 8.0, Color(0, 0, 0, 0.3))
		draw_set_transform(Vector2.ZERO)
	var at := Vector2(0, -high)
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for p in [Vector2(-8, 0), Vector2(-9, -7), Vector2(-5, -13), Vector2(4, -14), Vector2(9, -8), Vector2(8, 0), Vector2(3, 2), Vector2(-4, 2)]:
		outer.append(at + p)
		inner.append(at + Vector2(0, -6) + (p - Vector2(0, -6)) * 0.87)
	draw_colored_polygon(outer, DARK)
	draw_colored_polygon(inner, Color("9aa0b0"))
	draw_line(at + Vector2(-4, -10), at + Vector2(3, -11), Color("d6d9e2"), 1.5)
	if arena.lift_target == self:
		var up := Vector2(0, -27 + sin(bob * 5.0) * 1.5)
		var font := ThemeDB.fallback_font
		draw_circle(up, 7.5, DARK)
		draw_circle(up, 6.0, Color("4c81dc"))
		var w := font.get_string_size("X", HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		draw_string(font, up + Vector2(-w / 2.0, 3.5), "X", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)
