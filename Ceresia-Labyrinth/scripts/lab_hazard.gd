extends Node2D
## One attack on the floor: it shows where it will come, comes, and goes. All of the labyrinth's
## bosses share these. Everything is in the world's own pixels, and `at` is where it starts.
##
##   beam    from `at` to `to`        orbs    fly from `at` to `spots`, then lightning runs between them
##   meteor  lands on `at`            fire    fills `box`
##   claw    sweeps along `box`       shot    flies slowly from `at` along `way`
##   ring    grows from `at`          sweep   a low beam that turns around `at`
##   slam    a circle around `at`

const T = preload("res://scripts/tuning.gd")
const F = preload("res://scripts/foundry_tuning.gd")
const Pictures = preload("res://scripts/pictures.gd")
const RED := Color(1, 0.35, 0.3)
const VIOLET := Color("c070ff")
const PALE := Color("ffe9ff")
const LINE := 7.0                # half as wide as a line of lightning hurts
const RING_HALF := 9.0

var arena: Node2D
var kind := "beam"
var at := Vector2.ZERO
var to := Vector2.ZERO
var way := Vector2.RIGHT
var spots := []
var box := Rect2()
var warn := 1.0                  # shows this long before it hurts
var live := 0.4                  # hurts this long
var damage := 2
var wide := 11.0
var reach := 60.0
var speed := 100.0
var turn := 1.0                  # which way a sweep turns, and a claw goes
var fly := 0.6
var tint := VIOLET
var t := 0.0
var dead := false
var hit := false                 # each hurts only once
var quick := false


func begin() -> void:
	z_index = 0
	if kind in ["shot"]:
		warn = 0.0
	arena.sfx.play("ready" if kind != "orbs" else "swap")


func tick(dt: float) -> void:
	var before := t
	t += dt
	queue_redraw()
	var h: Node2D = arena.lead()
	if before < warn and t >= warn:
		_go_off()
	if t < warn:
		return
	var k := t - warn
	match kind:
		"beam":
			if _off_line(h.position, at, to) < wide:
				_hurt(h, h.position - Geometry2D.get_closest_point_to_segment(h.position, at, to))
		"orbs":
			for pair in _pairs():
				if _off_line(h.position, pair[0], pair[1]) < LINE:
					_hurt(h, h.position - Geometry2D.get_closest_point_to_segment(h.position, pair[0], pair[1]))
		"meteor":
			# Jumping doesn't help, only distance does.
			if k < 0.12 and h.position.distance_to(at) < reach:
				_hurt(h, at.direction_to(h.position) * 40.0, false)
		"slam":
			if k < 0.12 and h.position.distance_to(at) < reach:
				_hurt(h, at.direction_to(h.position) * 40.0)
		"fire":
			if box.has_point(h.position):
				_hurt(h, Vector2(signf(h.position.x - box.get_center().x), 0), false)
		"claw":
			if box.has_point(h.position) and absf(h.position.x - claw_x()) < 24.0:
				_hurt(h, Vector2(turn, 0))
		"shot":
			at += way * speed * dt
			if h.position.distance_to(at) < 9.0:
				_hurt(h, way)
				dead = dead or hit
			if arena.level.solid(at) or t > 6.0:
				dead = true
				arena.add_fx("puff", at, {"tint": VIOLET})
		"ring":
			reach += speed * dt
			if absf(h.position.distance_to(at) - reach) < RING_HALF:
				_hurt(h, at.direction_to(h.position))
			if reach > 330.0:
				dead = true
			return
		"sweep":
			if h.position.distance_to(at) < reach and _off_line(h.position, at, at + _ray() * reach) < 8.0:
				_hurt(h, _ray().orthogonal() * -turn)
	if kind != "shot" and k > live:
		dead = true


func _go_off() -> void:
	match kind:
		"beam":
			arena.sfx.play("fire")
			arena.shake = maxf(arena.shake, 3.0)
		"orbs": arena.sfx.play("crack")
		"meteor":
			arena.sfx.play("slam")
			arena.sfx.play("fire")
			arena.shake = maxf(arena.shake, 9.0)
			arena.add_fx("slam", at, {"size": reach})
			arena.add_fx("blast", at, {"size": reach * 0.8})
		"slam":
			arena.sfx.play("slam")
			arena.shake = maxf(arena.shake, 5.0)
			arena.add_fx("slam", at, {"size": reach})
		"fire":
			arena.sfx.play("fire")
			arena.sfx.play("gust")
			arena.shake = maxf(arena.shake, 6.0)
		"claw":
			arena.sfx.play("swing")
			arena.shake = maxf(arena.shake, 5.0)
		"ring", "sweep": arena.sfx.play("fire")


func _hurt(h: Node2D, push: Vector2, can_jump := true) -> void:
	if hit or h.fall_t > 0.0 or h.down_t > 0.0 or h.safe_t > 0.0 or arena.defeat_t > 0.0 or arena.lead_busy():
		return
	if can_jump and h.z >= T.DODGE_HEIGHT:
		return
	hit = true
	h.hurt(damage, push.normalized() * (170.0 if push.length() > 0.01 else 0.0))


static func _off_line(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


func claw_x() -> float:
	var k := clampf((t - warn) / live, 0.0, 1.0)
	return lerpf(box.position.x, box.end.x, k if turn > 0.0 else 1.0 - k)


## A sweep turns once around while it burns.
func _ray() -> Vector2:
	return way.rotated(turn * TAU * maxf(0.0, t - warn) / live)


func orb_at(i: int) -> Vector2:
	return at.lerp(spots[i], 1.0 - pow(1.0 - clampf(t / fly, 0.0, 1.0), 2.0))


func _pairs() -> Array:
	var out := []
	for i in spots.size():
		out.append([orb_at(i), orb_at((i + 1) % spots.size())])
	return out


# --- Pictures ---

func _draw() -> void:
	var k := clampf(t / maxf(warn, 0.01), 0.0, 1.0)
	var on := t >= warn
	var age: float = t
	match kind:
		"beam":
			if not on:
				_lane(at, to, wide * (0.35 + 0.65 * k), k)
			else:
				_ray_of_light(at, to, wide * (1.0 - 0.5 * (t - warn) / live))
		"orbs": _draw_orbs(on)
		"meteor", "slam":
			if not on:
				_round(at, reach, k)
				if kind == "meteor":
					var up := at + Vector2(70, -330) * (1.0 - k * k)
					for i in 4:
						draw_circle(up + Vector2(9, -26) * i, 20.0 - i * 4.0, Color(1, 0.5 + i * 0.12, 0.3, 0.55 - i * 0.12))
					draw_circle(up, 22.0, Color("1b1230"))
					draw_circle(up, 19.0, Color("6a3a8c"))
					draw_circle(up + Vector2(-6, -6), 8.0, Color("ffb060"))
			else:
				var gone := clampf((t - warn) / live, 0.0, 1.0)
				draw_circle(at, reach * (0.7 + 0.3 * gone), Color(1, 0.65, 0.4, 0.5 * (1.0 - gone)))
				draw_arc(at, reach, 0, TAU, 60, Color(1, 0.9, 0.7, 1.0 - gone), 4.0)
		"fire":
			if not on:
				draw_rect(box, Color(1, 0.3 + 0.2 * sin(age * 12.0), 0.2, 0.1 + 0.3 * k))
				draw_rect(box.grow(-1.0), Color(RED, 0.9), false, 2.0)
				draw_rect(Rect2(box.position, Vector2(box.size.x, box.size.y * k)), Color(1, 0.5, 0.2, 0.14))
			else:
				var gone := clampf((t - warn) / live, 0.0, 1.0)
				draw_rect(box, Color(0.75, 0.35, 1, 0.55 * (1.0 - gone * 0.6)))
				for i in 74:
					var spot := box.position + Vector2(fposmod(i * 47.3, box.size.x), fposmod(i * 29.7 + 7.0, box.size.y))
					var tall := (19.0 + 10.0 * sin(age * 17.0 + i)) * (1.0 - gone * 0.7)
					draw_colored_polygon(PackedVector2Array([spot + Vector2(-9, 4), spot + Vector2(-7, -tall * 0.5), spot + Vector2(sin(age * 9.0 + i) * 4.0, -tall * 1.6), spot + Vector2(7, -tall * 0.4), spot + Vector2(9, 4)]), Color(0.7, 0.3, 1, 0.8))
					draw_colored_polygon(PackedVector2Array([spot + Vector2(-5, 4), spot + Vector2(sin(age * 9.0 + i) * 2.0, -tall * 0.8), spot + Vector2(5, 4)]), Color(1, 0.85, 1, 0.9))
		"claw":
			if not on:
				draw_rect(box, Color(RED, 0.08 + 0.24 * k))
				draw_rect(box.grow(-1.0), Color(RED, 0.9), false, 2.0)
				for i in 6:
					var x := box.get_center().x + (i - 2.5) * 40.0 + fmod(age * 60.0, 40.0) * turn
					var y := box.get_center().y
					draw_polyline(PackedVector2Array([Vector2(x - 6 * turn, y - 9), Vector2(x + 6 * turn, y), Vector2(x - 6 * turn, y + 9)]), Color(1, 0.7, 0.6, 0.8), 2.5)
			else:
				_draw_claw(Vector2(claw_x(), box.get_center().y))
		"shot":
			draw_circle(at + Vector2(0, 2), 6.0, Color(0, 0, 0, 0.3))
			Pictures.draw(self, "shock-orb", at + Vector2(0, -6), int(age * 8.0) % 4, Color(0.7, 0.9, 1.4))
		"ring":
			if not on:
				draw_arc(at, 16.0 + 30.0 * (1.0 - k), 0, TAU, 40, Color(RED, 0.85), 2.0)
			else:
				for i in 3:
					draw_arc(at, maxf(1.0, reach - i * 3.0), 0, TAU, 60, Color(tint, 0.95 - i * 0.28), 3.5)
				draw_arc(at, reach + 1.5, 0, TAU, 60, Color(1, 0.88, 1, 0.75), 1.2)
		"sweep":
			if not on:
				_lane(at, at + way * reach, 8.0 * k, k)
				var arc_from := way.angle()
				draw_arc(at, 34.0, arc_from, arc_from + turn * 1.6, 20, Color(RED, 0.9), 2.5)
				var tip := at + Vector2.from_angle(arc_from + turn * 1.6) * 34.0
				var on_way := Vector2.from_angle(arc_from + turn * 1.6).orthogonal() * -turn
				draw_colored_polygon(PackedVector2Array([tip + on_way * 9.0, tip + on_way.orthogonal() * 6.0, tip - on_way.orthogonal() * 6.0]), RED)
			else:
				_ray_of_light(at + _ray() * 10.0, at + _ray() * reach, 7.0)


func _lane(a: Vector2, b: Vector2, half: float, k: float) -> void:
	draw_set_transform(a, a.angle_to_point(b))
	var long := a.distance_to(b)
	draw_rect(Rect2(0, -half, long, half * 2.0), Color(RED, 0.14 + 0.28 * k))
	draw_rect(Rect2(0, -half, long, half * 2.0), Color(RED, 0.85), false, 1.5)
	draw_set_transform(Vector2.ZERO)


func _ray_of_light(a: Vector2, b: Vector2, half: float) -> void:
	draw_line(a, b, Color(tint, 0.45), half * 2.4)
	draw_line(a, b, tint.lightened(0.3), half * 1.5)
	draw_line(a, b, Color.WHITE, half * 0.7)
	draw_circle(a, half * 1.2, tint.lightened(0.4))


func _round(mid: Vector2, wide_of: float, k: float) -> void:
	draw_circle(mid, wide_of, Color(RED, 0.1 + 0.16 * k))
	draw_circle(mid, wide_of * k, Color(RED, 0.16))
	draw_arc(mid, wide_of, 0, TAU, 60, Color(RED, 0.95), 2.5)


func _draw_orbs(on: bool) -> void:
	if t > fly:
		for pair in _pairs():
			var long: float = pair[0].distance_to(pair[1])
			var count := maxi(1, roundi(long / 24.0))
			for i in count:
				var mid: Vector2 = pair[0].lerp(pair[1], (i + 0.5) / count)
				var f := 2 + int(t * 14.0 + i) % 3 if on else int(t * 6.0 + i) % 2
				draw_set_transform(mid, pair[0].angle_to_point(pair[1]), Vector2(long / count / 24.0, 1))
				Pictures.draw(self, "shock-line", Vector2.ZERO, f, Color.WHITE if on else Color(1, 1, 1, 0.75))
			draw_set_transform(Vector2.ZERO)
	for i in spots.size():
		var spot := orb_at(i)
		draw_circle(spot + Vector2(0, 3), 7.0, Color(0, 0, 0, 0.35))
		var ends := t > warn + live - 0.25
		Pictures.draw(self, "shock-orb", spot + Vector2(0, -3), 4 + clampi(int((t - warn - live + 0.25) / 0.09), 0, 2) if ends else int(t * 8.0 + i) % 4, Color.WHITE, 0.0, Vector2.ONE * 1.25)


func _draw_claw(mid: Vector2) -> void:
	for i in 3:
		var y := (i - 1) * box.size.y * 0.3
		var tip := mid + Vector2(16 * turn, y)
		var trail := tip - Vector2(130 * turn, 0)
		draw_colored_polygon(PackedVector2Array([tip, tip.lerp(trail, 0.3) + Vector2(0, -8), trail, tip.lerp(trail, 0.3) + Vector2(0, 8)]), Color(0.85, 0.6, 1, 0.45))
	# The arm reaches over the broken edge.
	var arm := Vector2(mid.x - 34.0 * turn, box.position.y - 200.0)
	var top: float = arena.level.screen_box(arena.screen).position.y - 4.0
	arm.y = top
	draw_line(arm, mid + Vector2(-16 * turn, -8), Color("0d0e1e"), 39.0)
	draw_line(arm, mid + Vector2(-16 * turn, -8), Color("22328f"), 34.0)
	draw_line(arm + Vector2(-5, 0), mid + Vector2(-16 * turn - 5, -8), Color("3a51c4"), 14.0)
	for i in 5:
		var ring := arm.lerp(mid + Vector2(-16 * turn, -8), (i + 0.5) / 5.0)
		draw_line(ring + Vector2(-16, 4), ring + Vector2(16, -2), Color("e8b04a"), 2.5)
	draw_circle(mid + Vector2(-12 * turn, 0), 31.0, Color("0d0e1e"))
	draw_circle(mid + Vector2(-12 * turn, 0), 28.0, Color("2b3fa8"))
	draw_circle(mid + Vector2(-14 * turn, -5), 20.0, Color("4a63d8"))
	for i in 3:
		var y := (i - 1) * 23.0
		var knob := Vector2(10, y)
		draw_colored_polygon(_mirror(PackedVector2Array([knob + Vector2(0, -9), knob + Vector2(20, -6), knob + Vector2(38, 7), knob + Vector2(17, 5), knob + Vector2(0, 10)]), mid), Color("0d0e1e"))
		draw_colored_polygon(_mirror(PackedVector2Array([knob + Vector2(0, -6), knob + Vector2(19, -4), knob + Vector2(33, 5), knob + Vector2(17, 2), knob + Vector2(0, 7)]), mid), Color("f0c063"))
		draw_circle(mid + Vector2(8 * turn, y), 11.0, Color("0d0e1e"))
		draw_circle(mid + Vector2(8 * turn, y), 9.0, Color("3a51c4"))


func _mirror(pts: PackedVector2Array, mid: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(mid + Vector2(p.x * turn, p.y))
	return out
