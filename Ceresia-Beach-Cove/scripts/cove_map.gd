extends RefCounted
## The shape of the cove, read from data/levels/beach_cove.txt.
## The painter (tools/paint_cove.gd) and the game both use this file, so the picture,
## the waterline and the collision are the same curves and cannot drift apart.
##
##   #  cliff     r  low rock at sea     .  sand     S  start
##   ,  shallow   w  deep water          P  palm     B  boulder on sand    b  boulder in the shallows

const PATH := "res://data/levels/beach_cove.txt"
const TILE := 24.0
const STEP := 6.0                    # the curves are measured every 6 pixels
const CLIFF_HEIGHT := 46.0
const REEF_HEIGHT := 13.0
const PALM_RADIUS := 5.0
const BOULDER_RADIUS := 13.0
const PALM_TALL := 92.0
const SUN := Vector2(0.5, 0.1)       # how far a shadow reaches for each pixel of height
const SURF_PERIOD := 5.2

var rows := PackedStringArray()
var grid := Vector2i.ZERO
var start := Vector2.ZERO
var props: Array[Dictionary] = []    # {kind, at, r}
var problems := PackedStringArray()

var gw := 0
var gh := 0
var solid := PackedFloat32Array()    # distance to the nearest cliff or reef, negative inside
var sea := PackedFloat32Array()      # distance to the waterline, negative in the water
var deep := PackedFloat32Array()     # distance to deep water, negative inside
var tall := PackedFloat32Array()     # how high the rock stands


func load_map() -> void:
	parse(FileAccess.get_file_as_string(PATH))


func parse(text: String) -> void:
	rows = PackedStringArray()
	props.clear()
	problems = PackedStringArray()
	for line in text.split("\n"):
		line = line.strip_edges(false, true)
		if line != "" and not line.begins_with("ROW"):
			rows.append(line)
	grid = Vector2i(rows[0].length(), rows.size())
	var starts := 0
	for y in grid.y:
		if rows[y].length() != grid.x:
			problems.append("Map row %d is %d wide, not %d." % [y + 1, rows[y].length(), grid.x])
			rows[y] = rows[y].rpad(grid.x, "#").left(grid.x)
		for x in grid.x:
			var at := (Vector2(x, y) + Vector2(0.5, 0.5)) * TILE
			match rows[y][x]:
				"S":
					start = at
					starts += 1
				"P": props.append({"kind": "palm", "at": at, "r": PALM_RADIUS})
				"B", "b": props.append({"kind": "boulder", "at": at, "r": BOULDER_RADIUS})
				"#", "r", ".", ",", "w": pass
				_: problems.append("Unknown letter '%s' in map row %d. Treated as sand." % [rows[y][x], y + 1])
	if starts != 1:
		problems.append("The map has %d of 'S', it needs exactly one." % starts)
	_measure()


func size() -> Vector2:
	return Vector2(grid) * TILE


func _rock(c: String) -> bool:
	return c == "#" or c == "r"


## What lies under a rock tile, so the waterline runs on beneath the cliffs.
func _under(x: int, y: int) -> String:
	for yy in range(y, -1, -1):
		for d in grid.x:
			for xx in [x - d, x + d]:
				if xx >= 0 and xx < grid.x and not _rock(rows[yy][xx]):
					return rows[yy][xx]
	return "."


func _measure() -> void:
	gw = int(grid.x * TILE / STEP)
	gh = int(grid.y * TILE / STEP)
	var per := int(TILE / STEP)
	var a := PackedFloat32Array()
	var b := PackedFloat32Array()
	var c := PackedFloat32Array()
	var high := PackedFloat32Array()
	for layer in [a, b, c, high]:
		layer.resize(gw * gh)
	for ty in grid.y:
		for tx in grid.x:
			var here := rows[ty][tx]
			var under := _under(tx, ty) if _rock(here) else here
			var v := [1.0 if _rock(here) else 0.0, 1.0 if ",wb".contains(under) else 0.0, 1.0 if under == "w" else 0.0]
			var h := CLIFF_HEIGHT if here == "#" else REEF_HEIGHT if here == "r" else 0.0
			for y in range(ty * per, (ty + 1) * per):
				for x in range(tx * per, (tx + 1) * per):
					var i := y * gw + x
					a[i] = v[0]
					b[i] = v[1]
					c[i] = v[2]
					high[i] = h
	a = _blur(a)
	high = _blur(high)
	tall = PackedFloat32Array()
	tall.resize(gw * gh)
	for i in gw * gh:
		tall[i] = high[i] / maxf(a[i], 0.001)
	solid = _distance(a)
	sea = _distance(_blur(b))
	deep = _distance(_blur(c))


## Rounds the corners of the tiles into curves.
func _blur(from: PackedFloat32Array) -> PackedFloat32Array:
	var now := from.duplicate()
	for turn in 3:
		for way in [Vector2i(1, 0), Vector2i(0, 1)]:
			var out := PackedFloat32Array()
			out.resize(gw * gh)
			for y in gh:
				for x in gw:
					var sum := 0.0
					for k in range(-2, 3):
						sum += now[clampi(y + way.y * k, 0, gh - 1) * gw + clampi(x + way.x * k, 0, gw - 1)]
					out[y * gw + x] = sum / 5.0
			now = out
	return now


## Signed distance in pixels to where the blurred shape crosses one half.
func _distance(f: PackedFloat32Array) -> PackedFloat32Array:
	var d := PackedFloat32Array()
	d.resize(gw * gh)
	for y in gh:
		for x in gw:
			var i := y * gw + x
			var v := 0.5 - f[i]
			var l := 0.5 - f[y * gw + maxi(x - 1, 0)]
			var r := 0.5 - f[y * gw + mini(x + 1, gw - 1)]
			var u := 0.5 - f[maxi(y - 1, 0) * gw + x]
			var n := 0.5 - f[mini(y + 1, gh - 1) * gw + x]
			d[i] = 9999.0
			if v * l <= 0.0 or v * r <= 0.0 or v * u <= 0.0 or v * n <= 0.0:
				var slope := Vector2(r - l, n - u).length() / (2.0 * STEP)
				d[i] = minf(absf(v) / maxf(slope, 0.001), STEP * 1.5)
	for back in [false, true]:
		for yy in gh:
			for xx in gw:
				var x: int = gw - 1 - xx if back else xx
				var y: int = gh - 1 - yy if back else yy
				var s: int = 1 if back else -1
				var i: int = y * gw + x
				for o in [Vector2i(s, 0), Vector2i(0, s), Vector2i(s, s), Vector2i(-s, s)]:
					var nx: int = x + o.x
					var ny: int = y + o.y
					if nx >= 0 and ny >= 0 and nx < gw and ny < gh:
						d[i] = minf(d[i], d[ny * gw + nx] + (STEP if o.x == 0 or o.y == 0 else STEP * 1.4142))
	for i in gw * gh:
		if f[i] > 0.5:
			d[i] = -d[i]
	return d


func read(layer: PackedFloat32Array, p: Vector2) -> float:
	var x := clampf(p.x / STEP - 0.5, 0.0, gw - 1.001)
	var y := clampf(p.y / STEP - 0.5, 0.0, gh - 1.001)
	var i := int(y) * gw + int(x)
	var fx := x - int(x)
	return lerpf(lerpf(layer[i], layer[i + 1], fx), lerpf(layer[i + gw], layer[i + gw + 1], fx), y - int(y))


func slope(layer: PackedFloat32Array, p: Vector2) -> Vector2:
	var e := 3.0
	return Vector2(read(layer, p + Vector2(e, 0)) - read(layer, p - Vector2(e, 0)), read(layer, p + Vector2(0, e)) - read(layer, p - Vector2(0, e))).normalized()


## Which way a palm leans: right in even columns of the map, left in odd ones.
static func bend_of(at: Vector2) -> float:
	return 15.0 if int(at.x / TILE) % 2 == 0 else -15.0


## How far up the sand the wash reaches at this moment. art/cove/surf.gdshader has the same sum.
static func wash(x: float, clock: float, reach: float) -> float:
	var turn := TAU * clock / SURF_PERIOD
	return reach * (0.5 + 0.5 * sin(turn + sin(x * 0.011) * 1.1)) + 1.6 * sin(x * 0.07 + turn * 0.5) + 1.1 * sin(x * 0.19)
