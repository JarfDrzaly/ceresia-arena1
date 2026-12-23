extends Node2D
## Something a hero can lift, carry, set down and throw: "pot", "stone" or "heavy".
## Pots break when thrown. Stones hold a plate down. Placeholder pictures.

const F = preload("res://scripts/foundry_tuning.gd")
const T = preload("res://scripts/tuning.gd")
const DARK := Color("1d1a2b")
const RADIUS := 7.0
const Sprites = preload("res://scripts/hero_sprites.gd")
const Carry = preload("res://scripts/carry_sprites.gd")
const HEAD := 36.0               # over the feet, if no carrying picture is showing
const HAND_SPEED := 320.0        # how fast it catches up with the hands

var arena: Node2D
var kind := "pot"
var home := Vector2.ZERO
var room: RefCounted = null      # going outside this room sends it home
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
var lowered := false             # set down by hand, so it follows the arms down


func heavy() -> bool:
	return kind == "heavy"


## Pots are too light to hold a plate down.
func weighs() -> bool:
	return kind != "pot"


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


## Leaves the hands toward `goal`. `real_throw` can hurt enemies and break a pot.
func let_go(start: Vector2, goal: Vector2, time: float, real_throw: bool, by_hand := false) -> void:
	lowered = by_hand
	state = "air"
	from = start
	to = goal
	air_t = 0.0
	air_time = maxf(time, 0.01)
	start_high = high
	thrown = real_throw
	struck = false


func go_home() -> void:
	arena.add_fx("puff", position + Vector2(0, -6))
	position = arena.free_spot(home, self)
	state = "rest"
	high = 0.0
	arena.add_fx("puff", position + Vector2(0, -6))


func tick(dt: float) -> void:
	bob += dt
	queue_redraw()
	if state != "air":
		return
	air_t += dt
	var k := clampf(air_t / air_time, 0.0, 1.0)
	position = from.lerp(to, k)
	high = start_high * (1.0 - (smoothstep(0.0, 1.0, k) if lowered else k * k))
	if thrown and not struck:
		for s in arena.slimes.duplicate():
			if s.position.distance_to(position) < RADIUS + T.SLIME_RADIUS + 2.0:
				struck = true
				s.take_hit(int(F.n("throw_" + kind)), from.direction_to(to) * 150.0)
				to = position
				break
	if k >= 1.0 or struck:
		_land()


func _land() -> void:
	high = 0.0
	if kind == "pot" and thrown:
		state = "gone"
		visible = false
		arena.add_fx("spark", position)
		arena.add_fx("puff", position, {"tint": Color("d08a5a")})
		arena.sfx.play("splat")
		return
	state = "rest"
	if arena.level.is_pit(position) or arena.level.is_deep(position) or arena.level.room_at(position) != room:
		arena.tool_display.report("It went back to where it was.")
		arena.sfx.play("splat")
		go_home()
		return
	position = arena.plate_near(position, self)
	position = arena.free_spot(position, self)
	arena.sfx.play("slam" if weighs() else "tick")
	if weighs() and thrown:
		arena.shake = maxf(arena.shake, 3.0 if heavy() else 1.5)


func _draw() -> void:
	if state == "gone":
		return
	if state != "held":
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
		draw_circle(Vector2.ZERO, 8.0, Color(0, 0, 0, 0.3))
		draw_set_transform(Vector2.ZERO)
	var at := Vector2(0, -high)
	match kind:
		"pot":
			draw_circle(at + Vector2(0, -6), 8.0, DARK)
			draw_circle(at + Vector2(0, -6), 7.0, Color("c0703f"))
			draw_rect(Rect2(at + Vector2(-5, -16), Vector2(10, 5)), DARK)
			draw_rect(Rect2(at + Vector2(-4, -15), Vector2(8, 3)), Color("e09a62"))
			draw_rect(Rect2(at + Vector2(-6, -7), Vector2(12, 2)), Color("f0c890"))
		"stone": _rock(at, 1.0, Color("9aa0b0"))
		"heavy":
			_rock(at, 1.3, Color("6d6480"))
			for x in [-5.0, 3.0]:
				draw_rect(Rect2(at + Vector2(x, -15), Vector2(2, 13)), Color("e0b33f"))
	if arena.lift_target == self:
		_prompt(Vector2(0, -27 + sin(bob * 5.0) * 1.5))


func _rock(at: Vector2, grow: float, tint: Color) -> void:
	var shape := [Vector2(-8, 0), Vector2(-9, -7), Vector2(-5, -13), Vector2(4, -14), Vector2(9, -8), Vector2(8, 0), Vector2(3, 2), Vector2(-4, 2)]
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for p in shape:
		var q: Vector2 = p * grow
		var mid := Vector2(0, -6) * grow
		outer.append(at + q)
		inner.append(at + mid + (q - mid) * 0.87)
	draw_colored_polygon(outer, DARK)
	draw_colored_polygon(inner, tint)
	draw_line(at + Vector2(-4, -10) * grow, at + Vector2(3, -11) * grow, tint.lightened(0.45), 1.5)


## The same X bubble as when talking. A heavy stone shows Angela is needed instead.
func _prompt(at: Vector2) -> void:
	var font := ThemeDB.fallback_font
	if not arena.can_lift(self):
		at.y -= 14.0
		draw_string_outline(font, at + Vector2(-40, 3), "Too heavy", HORIZONTAL_ALIGNMENT_CENTER, 80, 8, 3, DARK)
		draw_string(font, at + Vector2(-40, 3), "Too heavy", HORIZONTAL_ALIGNMENT_CENTER, 80, 8, Color("ffb3a5"))
		return
	draw_circle(at, 7.5, DARK)
	draw_circle(at, 6.0, Color("4c81dc"))
	var w := font.get_string_size("X", HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	draw_string(font, at + Vector2(-w / 2.0, 3.5), "X", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)
