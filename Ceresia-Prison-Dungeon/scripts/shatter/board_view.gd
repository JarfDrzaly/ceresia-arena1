extends Node2D
## Draws one tilting board. Placeholder art, all made of simple shapes.

const F = preload("res://scripts/shatter/tilt_tuning.gd")
const Art = preload("res://scripts/art.gd")

const EYE := 300.0               # smaller makes the tilt look stronger
const RIM := 7.0
const DARK := Color("1d1a2b")

var board: RefCounted
var trim := Color("e8c766")
var orb_tint := Color("ff8a3c")
var marks: Array = []            # spots on each orb, so you can see it roll
var last: Array = []
var sparks: Array = []           # [where, seconds left]
var broken := -1.0               # seconds since the board shattered, or -1


func show_board(b: RefCounted) -> void:
	board = b
	broken = -1.0
	sparks.clear()
	marks.clear()
	last = b.pos.duplicate()
	for i in b.pos.size():
		marks.append([Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, -1)])
	queue_redraw()


func shatter() -> void:
	broken = 0.0


func step(dt: float) -> void:
	if board == null:
		return
	for i in board.pos.size():
		var d: Vector2 = board.pos[i] - last[i]
		last[i] = board.pos[i]
		if d.length() > 0.001:
			var turn := Basis(Vector3(-d.y, d.x, 0).normalized(), d.length() / F.n("orb_size"))
			marks[i] = marks[i].map(func(m): return turn * m)
	for s in sparks:
		s[1] -= dt
	sparks = sparks.filter(func(s): return s[1] > 0.0)
	if broken >= 0.0:
		broken += dt
	queue_redraw()


## Where a spot on the board lands on screen. `up` is its height above the ice.
func at(p: Vector2, up := 0.0) -> Vector2:
	var lean: Vector2 = board.tilt * deg_to_rad(20.0) * F.n("lean")
	var z := -(p.x * sin(lean.x) + p.y * sin(lean.y))
	var flat := Vector2(p.x * cos(lean.x), p.y * cos(lean.y))
	return flat * EYE / (EYE - z) + lean * up + Vector2(0, -up * 0.45)


func grow_at(p: Vector2) -> float:
	var lean: Vector2 = board.tilt * deg_to_rad(20.0) * F.n("lean")
	return EYE / (EYE + p.x * sin(lean.x) + p.y * sin(lean.y))


func _disc(p: Vector2, r: float, tint: Color, up := 0.0) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		pts.append(at(p + Vector2.from_angle(i * TAU / 20.0) * r, up))
	draw_colored_polygon(pts, tint)


func _square(half: float, tint: Color, up := 0.0) -> void:
	draw_colored_polygon(PackedVector2Array([at(Vector2(-half, -half), up), at(Vector2(half, -half), up), at(Vector2(half, half), up), at(Vector2(-half, half), up)]), tint)


func _draw() -> void:
	if board == null:
		return
	if broken >= 0.0:
		_draw_pieces()
		return
	var h: float = board.HALF
	draw_circle(Vector2(0, 14) + board.tilt * 6.0, h * 1.02, Color(0, 0, 0, 0.22))
	_square(h + RIM + 1.5, DARK, -16.0)
	_square(h + RIM, trim.darkened(0.5), -14.0)
	_square(h + RIM, trim.darkened(0.3), -6.0)
	_square(h + RIM + 1.5, DARK)
	_square(h + RIM, trim)
	_square(h + 1.0, DARK)
	_square(h, Color("bfe6f5"))
	_square(h - 5.0, Color("d3f0fa"))
	for x in [-60.0, -18.0, 30.0]:
		draw_line(at(Vector2(x, 70)), at(Vector2(x + 34, 24)), Color(1, 1, 1, 0.55), 2.0)
		draw_line(at(Vector2(x + 8, -30)), at(Vector2(x + 26, -58)), Color(1, 1, 1, 0.4), 1.0)

	var hole: float = F.n("hole_size")
	for i in board.holes.size():
		var p: Vector2 = board.holes[i]
		if board.filled[i] < 0:
			_disc(p, hole + 2.5, Color("6ba9cf"))
			_disc(p, hole, Color("16203f"))
			_disc(p + Vector2(0, 2), hole * 0.7, Color("0b1128"))
		else:
			_disc(p, hole + 2.5, Color("fff3b8"))
			_disc(p, hole, orb_tint.darkened(0.15))
			_disc(p, hole * 0.72, orb_tint.lightened(0.35))
			Art.star(self, at(p), hole * 0.6, -PI / 2.0, Color.WHITE)

	# Far things first, so near ones overlap them.
	var list: Array = []
	for p in board.pillars:
		list.append([p.y, "pillar", p])
	for i in board.pos.size():
		if board.home[i] < 0:
			list.append([board.pos[i].y, "orb", i])
	list.sort_custom(func(a, b): return a[0] < b[0])
	for e in list:
		if e[1] == "pillar":
			_pillar(e[2])
		else:
			_orb(e[2])

	for s in sparks:
		var k: float = 1.0 - s[1] / 0.45
		for i in 8:
			var a := i * TAU / 8.0
			Art.gem(self, at(s[0] + Vector2.from_angle(a) * (6.0 + 22.0 * k), 6.0), 1.1 * (1.0 - k), Color.WHITE)


func _pillar(p: Vector2) -> void:
	var r: float = board.PILLAR
	_disc(p + Vector2(1.5, 2.5), r + 1.0, Color(0.1, 0.2, 0.4, 0.3))
	for i in 7:
		_disc(p, r + (1.0 if i == 0 else 0.0), DARK if i == 0 else Color("4f86c6"), i * 2.0)
	_disc(p, r, Color("7db8ea"), 14.0)
	_disc(p + Vector2(-1.5, -1.5), r * 0.55, Color("e2f6ff"), 14.0)


func _orb(i: int) -> void:
	var p: Vector2 = board.pos[i]
	var k := grow_at(p)
	var r: float = F.n("orb_size") * k
	_disc(p + Vector2(2, 3), F.n("orb_size"), Color(0.1, 0.2, 0.4, 0.35))
	var c := at(p, F.n("orb_size") * 0.6)
	draw_circle(c, r + 1.2, DARK)
	draw_circle(c, r, orb_tint)
	for m in marks[i]:
		if m.z > 0.15:
			draw_circle(c + Vector2(m.x, m.y) * r * 0.72, r * 0.24 * m.z, orb_tint.lightened(0.65))
	draw_arc(c, r * 0.82, 0.2, PI * 0.7, 10, orb_tint.darkened(0.3), 1.5)
	draw_circle(c + Vector2(-0.35, -0.4) * r, r * 0.2, Color.WHITE)


## The finished board bursts into ice.
func _draw_pieces() -> void:
	var cells := 7
	var size: float = board.HALF * 2.0 / cells
	var fade := clampf(1.3 - broken, 0.0, 1.0)
	for x in cells:
		for y in cells:
			var from: Vector2 = Vector2(x + 0.5, y + 0.5) * size - Vector2.ONE * board.HALF
			var spread := 1.0 + fmod(x * 3.7 + y * 5.3, 1.0)
			var to: Vector2 = from * (1.0 + broken * spread) + Vector2(0, 90.0 * broken * broken)
			var turn := broken * (4.0 * spread) * (1.0 if (x + y) % 2 == 0 else -1.0)
			var tint := Color("d3f0fa") if (x + y) % 2 == 0 else Color("8fcdec")
			tint.a = fade
			var pts := PackedVector2Array()
			for a in [0.3, 2.2, 4.4]:
				pts.append(to + Vector2.from_angle(a + turn) * size * 0.75)
			draw_colored_polygon(pts, tint)
	if broken < 0.25:
		draw_circle(Vector2.ZERO, 40.0 + broken * 400.0, Color(1, 1, 1, 0.8 - broken * 3.2))
