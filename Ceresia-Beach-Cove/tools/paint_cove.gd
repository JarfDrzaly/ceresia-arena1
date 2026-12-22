extends SceneTree
## Paints the cove's original placeholder art from the map. Nothing is traced or sampled.
##   godot --headless --path . -s res://tools/paint_cove.gd
## Then run  godot --headless --path . --import  so the game sees the new pictures.
##
## room.png   one composed picture: sand, sea bed, cliffs and still shadows
## front.png  the parts of the rock that stand in front of the ground behind them
## shape.png  distances the surf uses       shade.png  where the heroes are in shadow
## palm-*.png, boulder-*.png  the cutouts that are sorted against the heroes

const CoveMap = preload("res://scripts/cove_map.gd")
const K := 1.5            # painted pixels per world pixel, the same as the hero sprites
const OUT := "res://art/cove/"
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

const SAND := ["a87c5c", "c39668", "d9b27c", "e8c892", "f3dbab", "fae9c4"]
const SEA := ["123f6b", "185a86", "1f789d", "2f97ae", "4db6bb", "7dd0c6", "aee3cf"]
const ROCK := ["2c2438", "43344a", "5e485a", "7d6068", "9d7c78", "bd9c8c", "d9bea4"]
const GRASS := ["1d3b36", "28553e", "3a7345", "569247", "7eb04e", "a9cb62"]
const LEAF := ["153a35", "1d5540", "2b7546", "47964a", "78b850", "b3d765"]
const BARK := ["3a2633", "5c3d3c", "815845", "a67a54", "c79e6d", "e2c290"]
const SHADOW := Color("4a3c6e")

var map: RefCounted
var w := 0
var h := 0
var n_big := FastNoiseLite.new()
var n_mid := FastNoiseLite.new()
var n_fine := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()
var pal := {}


func _init() -> void:
	rng.seed = 20261221
	for set in [[n_big, 0.012, 3], [n_mid, 0.045, 8], [n_fine, 0.16, 21]]:
		set[0].noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		set[0].frequency = set[1]
		set[0].seed = set[2]
		set[0].fractal_octaves = 2
	for p in [["sand", SAND], ["sea", SEA], ["rock", ROCK], ["grass", GRASS], ["leaf", LEAF], ["bark", BARK]]:
		pal[p[0]] = p[1].map(func(c): return Color(c))
	map = CoveMap.new()
	map.load_map()
	for line in map.problems:
		push_warning(line)
	w = int(map.size().x * K)
	h = int(map.size().y * K)
	var crowns: Image = _crown_sheet()
	_save(crowns, "palm-crown.png")
	_save(_trunk(15.0), "palm-trunk-right.png")
	_save(_trunk(-15.0), "palm-trunk-left.png")
	_save(_boulder(4, false), "boulder-sand.png")
	_save(_boulder(9, true), "boulder-sea.png")
	_room(crowns)
	print("Painted the cove at %d by %d." % [w, h])
	quit()


func _save(img: Image, file: String) -> void:
	img.save_png(ProjectSettings.globalize_path(OUT + file))


## Picks a tone from a palette, with a light checker between neighbours.
func tone(name: String, v: float, x: int, y: int, soft := 0.55) -> Color:
	var list: Array = pal[name]
	var d: float = (BAYER[(y & 3) * 4 + (x & 3)] / 15.0 - 0.5) * soft
	return list[clampi(roundi(clampf(v, 0.0, 1.0) * (list.size() - 1) + d), 0, list.size() - 1)]


# --- The room ---

func _room(crowns: Image) -> void:
	var room := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var front := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var shape := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var shade := _shade(crowns)
	for x in w:
		var drawn := h
		for yb in range(h - 1, -1, -1):
			var at := Vector2(x + 0.5, yb + 0.5) / K
			var rock: float = map.read(map.solid, at)
			var rough := rock + (n_mid.get_noise_2d(x, yb) * 3.4 + n_fine.get_noise_2d(x, yb) * 1.6 if absf(rock) < 9.0 else 0.0)
			if rough >= 0.0:
				if yb < drawn:
					drawn = yb
					room.set_pixel(x, yb, _ground(x, yb, at, rough, shade.get_pixel(x, yb).r))
					shape.set_pixel(x, yb, _shape_at(at, rough, false))
				continue
			var high: float = map.read(map.tall, at) * K
			if high < 34.0:
				high *= 1.0 + 0.8 * n_mid.get_noise_2d(x * 0.8, 300.0)
			high *= 1.0 + 0.09 * n_mid.get_noise_2d(x * 1.3, 40.0) + 0.05 * n_fine.get_noise_2d(x, 90.0)
			var top := maxi(0, yb - int(high))
			for sy in range(mini(drawn - 1, yb), top - 1, -1):
				var up := float(yb - sy)
				var c := _rock_top(x, yb, high, rough, at) if up >= high - 1.5 else _rock_face(x, sy, up, high, at)
				room.set_pixel(x, sy, c)
				# Rock standing over open ground hides whoever is behind it.
				var behind := Vector2(x + 0.5, sy + 0.5) / K
				var clear: bool = map.read(map.solid, behind) > -1.0
				if clear and up > 9.0:
					front.set_pixel(x, sy, c)
				shape.set_pixel(x, sy, _shape_at(behind, 0.0, true))
			drawn = mini(drawn, top)
	_scatter(room)
	_save(room, "room.png")
	_save(front, "front.png")
	_save(shape, "shape.png")
	shade.resize(w / 6, h / 6, Image.INTERPOLATE_BILINEAR)
	_save(shade, "shade.png")


func _shape_at(at: Vector2, rock: float, hidden: bool) -> Color:
	var near := rock
	for p in map.props:
		if p["kind"] == "boulder":
			near = minf(near, ((at - p["at"]) * Vector2(1.0, 1.35)).length() - p["r"] - 1.0)
	return Color(clampf(map.read(map.sea, at) / 256.0 + 0.5, 0.0, 1.0), clampf(near / 64.0, 0.0, 1.0), 1.0 if hidden else 0.0, 1.0)


func _ground(x: int, y: int, at: Vector2, rock: float, dark: float) -> Color:
	var shore: float = map.read(map.sea, at)
	var big := n_big.get_noise_2d(x, y * 1.6)
	var mid := n_mid.get_noise_2d(x * 0.8, y * 2.0)
	var c: Color
	if shore > 0.0:
		var v := 0.70 + big * 0.24 + mid * 0.10
		# Wind ripples in the dry sand, faint and following the shore.
		var line := sin(shore * 0.62 + mid * 3.0 + big * 5.0)
		if shore > 26.0 and line > 0.86 and big > -0.12:
			v -= 0.13
		v -= 0.26 * (1.0 - smoothstep(9.0, 30.0, shore + mid * 5.0))      # damp near the water
		v -= 0.34 * (1.0 - smoothstep(0.0, 13.0, rock))                    # dark where rock meets sand
		c = tone("sand", v, x, y)
		if rock < 16.0 and shore > 34.0 and n_fine.get_noise_2d(x, y) > 0.05 + rock * 0.035:
			c = tone("grass", 0.48 + 0.4 * n_fine.get_noise_2d(x * 2.0, y * 0.7), x, y)
	else:
		var deep: float = map.read(map.deep, at)
		var v := 0.93 - 0.40 * smoothstep(0.0, 62.0, -shore) + mid * 0.05 + big * 0.06
		v -= 0.44 * smoothstep(16.0, -78.0, deep)
		v -= 0.12 * (1.0 - smoothstep(0.0, 12.0, rock))
		c = tone("sea", v, x, y, 0.9)
		if deep > 6.0 and n_mid.get_noise_2d(x * 1.4 + 300.0, y * 2.6) > 0.44:
			c = c.lerp(pal["sea"][2], 0.35)                                 # weed on the bottom
	if dark > 0.4:
		c = c.lerp(Color(c.r * SHADOW.r * 1.7, c.g * SHADOW.g * 1.9, c.b * SHADOW.b * 1.75), 0.72 if shore > 0.0 else 0.4)
	return c


func _rock_top(x: int, yb: int, high: float, rough: float, at: Vector2) -> Color:
	var mid := n_mid.get_noise_2d(x, yb * 1.7)
	var fine := n_fine.get_noise_2d(x, yb)
	if high < 34.0:
		var crag := n_mid.get_noise_2d(floorf((x + mid * 14.0) / 13.0) * 37.0, floorf((yb + fine * 5.0) / 8.0) * 53.0)
		var split := absf(n_mid.get_noise_2d(x * 1.1 + 500.0, yb * 1.9)) < 0.05
		return tone("rock", 0.56 + crag * 0.55 + fine * 0.22 - (0.35 if split else 0.0) - (0.35 if rough > -1.6 else 0.0), x, yb)
	if rough > -1.7:
		return pal["grass"][0]
	var v := 0.50 + 0.30 * n_big.get_noise_2d(x * 1.6, yb * 2.0) + mid * 0.24
	# Tufts: short bright strokes with a dark foot.
	var tuft := n_fine.get_noise_2d(x * 2.2, yb * 0.8)
	v += 0.20 if tuft > 0.34 else -0.16 if tuft < -0.36 else 0.0
	v -= 0.22 * (1.0 - smoothstep(0.0, 9.0, -rough))
	return tone("grass", v, x, yb)


func _rock_face(x: int, sy: int, up: float, high: float, at: Vector2) -> Color:
	var part := up / high
	var wet: bool = map.read(map.sea, at) < 4.0
	if high >= 34.0:
		# Grass hangs over the lip.
		var hang := 5.0 + 5.0 * n_fine.get_noise_2d(x * 1.5, 7.0) + 4.0 * n_mid.get_noise_2d(x * 2.0, 70.0)
		if high - up < hang:
			return tone("grass", 0.62 - 0.40 * (high - up) / maxf(hang, 1.0) + 0.2 * n_fine.get_noise_2d(x * 2.0, sy), x, sy)
		if high - up < hang + 3.0:
			return pal["rock"][1]
	# Blocky columns with broken shelves across them.
	var warp := n_mid.get_noise_2d(x * 0.7, sy * 0.7) * 9.0
	var column := n_mid.get_noise_2d((x + warp) * 1.5, floorf((up + warp) / 17.0) * 31.0)
	var shelf := fposmod(up + warp * 0.8 + column * 8.0, 17.0)
	var v := 0.50 + column * 0.42 + n_fine.get_noise_2d(x * 1.2, sy * 0.7) * 0.15
	v += 0.22 if shelf > 14.2 else -0.26 if shelf < 2.0 else 0.0
	if absf(n_mid.get_noise_2d((x + warp) * 1.7, up * 0.35 + 200.0)) < 0.035:
		v -= 0.32
	v += 0.16 * part - 0.12
	v -= 0.25 * (1.0 - smoothstep(0.0, 9.0, up))
	if wet and up < 13.0:
		v -= 0.20
	return tone("rock", v, x, sy)


# --- Still shadows ---

func _shade(crowns: Image) -> Image:
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color.BLACK)
	for y in h:
		for x in w:
			var at := Vector2(x + 0.5, y + 0.5) / K
			var rock: float = map.read(map.solid, at)
			if rock > 0.0 and rock < 30.0:
				for up in [6.0, 14.0, 22.0, 30.0, 38.0, 46.0]:
					var from: Vector2 = at - CoveMap.SUN * up
					if map.read(map.solid, from) < 0.0 and map.read(map.tall, from) >= up:
						img.set_pixel(x, y, Color.WHITE)
						break
	for p in map.props:
		if p["kind"] == "palm":
			var bend: float = CoveMap.bend_of(p["at"])
			var top: Vector2 = p["at"] + CoveMap.SUN * CoveMap.PALM_TALL + Vector2(bend, 0.0)
			for i in 240:
				var t := i / 239.0
				var q: Vector2 = p["at"] + CoveMap.SUN * CoveMap.PALM_TALL * t + Vector2(bend * t * t, 0.0)
				_dot(img, q * K, 3.4 - 1.4 * t, Color.WHITE)
			# The crown's own outline, squashed onto the ground.
			for cy in CROWN.y:
				for cx in CROWN.x:
					if crowns.get_pixel(cx, cy).a > 0.5:
						var q := Vector2(cx - CROWN_AT.x, (cy - CROWN_AT.y) * 0.62) + top * K
						_dot(img, q, 0.8, Color.WHITE)
		else:
			for i in 1500:
				var a := rng.randf() * TAU
				var q: Vector2 = p["at"] + Vector2(9.0, 0.5) + Vector2(cos(a) * 18.0, sin(a) * 9.0) * sqrt(rng.randf())
				_dot(img, q * K, 1.2, Color.WHITE)
	return img


func _dot(img: Image, at: Vector2, r: float, c: Color) -> void:
	for y in range(floori(at.y - r), ceili(at.y + r) + 1):
		for x in range(floori(at.x - r), ceili(at.x + r) + 1):
			if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height() and Vector2(x + 0.5, y + 0.5).distance_to(at) <= maxf(r, 0.71):
				img.set_pixel(x, y, c)


## Shells, pebbles and starfish. Painted flat, so nothing here blocks the way.
func _scatter(room: Image) -> void:
	var placed := 0
	while placed < 90:
		var at := Vector2(rng.randf() * map.size().x, rng.randf() * map.size().y)
		var shore: float = map.read(map.sea, at)
		if shore < 3.0 or map.read(map.solid, at) < 9.0:
			continue
		placed += 1
		var p := Vector2i(at * K)
		var pick := rng.randf()
		if pick < 0.5:
			var c: Color = pal["rock"][rng.randi_range(3, 5)]
			_dot(room, Vector2(p) + Vector2(1.0, 1.0), 1.6, pal["sand"][0])
			_dot(room, Vector2(p), 1.4, c)
			room.set_pixelv(p + Vector2i(-1, -1), pal["rock"][6])
		elif pick < 0.75:
			_dot(room, Vector2(p) + Vector2(1.0, 1.5), 2.2, pal["sand"][0])
			_dot(room, Vector2(p), 2.1, Color("f6e3dc"))
			for i in 3:
				room.set_pixelv(p + Vector2i(i - 1, 0), Color("d98f94"))
			room.set_pixelv(p + Vector2i(0, 1), Color("d98f94"))
		elif pick > 0.93:
			for i in 5:
				var way := Vector2.from_angle(-PI / 2.0 + i * TAU / 5.0)
				for d in 5:
					_dot(room, Vector2(p) + way * d + Vector2(0.7, 1.2), 0.8, pal["sand"][0])
			for i in 5:
				var way := Vector2.from_angle(-PI / 2.0 + i * TAU / 5.0)
				for d in 5:
					_dot(room, Vector2(p) + way * d, 1.2 - d * 0.12, Color("e2694c") if d > 1 else Color("f59a63"))


# --- Palms ---

const CROWN := Vector2i(156, 128)
const CROWN_AT := Vector2(78, 58)      # where it sits on the trunk
const CROWN_FRAMES := 8
const TRUNK := Vector2i(64, 156)
const TRUNK_AT := Vector2(32, 148)     # where it meets the sand


func _crown_sheet() -> Image:
	var sheet := Image.create_empty(CROWN.x * CROWN_FRAMES, CROWN.y, false, Image.FORMAT_RGBA8)
	for i in CROWN_FRAMES:
		sheet.blit_rect(_crown(i * TAU / CROWN_FRAMES), Rect2i(Vector2i.ZERO, CROWN), Vector2i(i * CROWN.x, 0))
	return sheet


func _crown(breeze: float) -> Image:
	var img := Image.create_empty(CROWN.x, CROWN.y, false, Image.FORMAT_RGBA8)
	var fronds := []
	for i in 13:
		var a := i * TAU / 13.0 + 0.23 * sin(i * 2.3)
		fronds.append([sin(a), a, i])
	fronds.sort()
	for f in fronds:
		_frond(img, f[1], f[2], breeze)
		if f[2] == 3:
			for q in [Vector2(-5, 5), Vector2(4, 7), Vector2(-1, 9)]:
				_dot(img, CROWN_AT + q, 4.0, pal["bark"][0])
				_dot(img, CROWN_AT + q, 3.1, pal["bark"][2])
				_dot(img, CROWN_AT + q + Vector2(-1, -1), 1.0, pal["bark"][4])
	return _outline(img, Color("10292c"))


func _frond(img: Image, a: float, i: int, breeze: float) -> void:
	var near := sin(a)          # 1 toward the viewer, -1 away
	var long := 56.0 + 7.0 * sin(i * 4.1)
	var way := Vector2(cos(a), near * 0.60)
	var last := CROWN_AT
	for s in range(1, 61):
		var t := s / 60.0
		var sway := Vector2(sin(breeze + i * 0.7) * 3.4, cos(breeze + i * 0.9) * 1.8) * t * t
		var p := CROWN_AT + way * long * t + Vector2(0, -34.0 * t * (1.0 - t) - 9.0 * t + (30.0 - 6.0 * absf(near)) * t * t) + sway
		var along := (p - last).normalized() if p != last else way
		last = p
		var side := along.orthogonal()
		var leaf_long := 17.0 * pow(sin(PI * (0.10 + 0.86 * t)), 0.75)
		var lit := 0.46 + 0.20 * near + 0.12 * t
		if s % 2 == 0:
			for flip in [-1.0, 1.0]:
				var leaf: Vector2 = (along * 0.75 + side * flip * 0.72 + Vector2(0, 0.42)).normalized()
				# Leaflets toward the sun, up and to the left, are lighter.
				var glow: float = lit + 0.20 * clampf(-leaf.x * 0.7 - leaf.y * 0.7 + 0.2, -0.6, 1.0) + (0.06 if s % 4 == 0 else -0.05)
				for d in int(leaf_long):
					var u := d / leaf_long
					var q := p + leaf * d + Vector2(0, 3.0 * u * u)
					_put(img, q, pal["leaf"][clampi(roundi((glow + 0.16 * u) * 5.0), 0, 5)])
					if u < 0.6:
						_put(img, q + Vector2(0, 1), pal["leaf"][clampi(roundi((glow - 0.12) * 5.0), 0, 5)])
		_put(img, p, pal["leaf"][5 if near > -0.3 else 3])


func _put(img: Image, at: Vector2, c: Color) -> void:
	var p := Vector2i(at.floor())
	if p.x > 0 and p.y > 0 and p.x < img.get_width() - 1 and p.y < img.get_height() - 1:
		img.set_pixelv(p, c)


func _trunk(bend: float) -> Image:
	var img := Image.create_empty(TRUNK.x, TRUNK.y, false, Image.FORMAT_RGBA8)
	var tall := int(CoveMap.PALM_TALL * K)
	for up in range(-3, tall + 1):
		var t := maxf(up, 0.0) / tall
		var mid := TRUNK_AT.x + bend * K * t * t
		var half := lerpf(5.4, 3.3, t) + 3.4 * pow(1.0 - t, 14.0)
		var ring := fposmod(up + 0.0, 7.0)
		half += 0.8 if ring > 5.0 else 0.0
		for x in range(floori(mid - half), ceili(mid + half) + 1):
			var u := (x + 0.5 - mid) / half
			if absf(u) > 1.0 or (up < 0 and absf(u) > 1.0 + up * 0.22):
				continue
			var y := int(TRUNK_AT.y) - up + roundi(u * u * -2.0)
			var v := 0.62 - 0.42 * u + (0.16 if ring > 5.0 else -0.26 if ring < 1.0 else 0.0) - (0.30 if t > 0.9 else 0.0)
			if y >= 0 and y < TRUNK.y:
				img.set_pixel(x, y, tone("bark", v, x, y, 0.4))
	return _outline(img, Color("291a29"))


func _boulder(seed_at: int, wet: bool) -> Image:
	var img := Image.create_empty(66, 58, false, Image.FORMAT_RGBA8)
	var foot := Vector2(33, 42)
	for y in 58:
		for x in 66:
			var p := Vector2(x + 0.5, y + 0.5) - foot
			var a := p.angle()
			var r := 1.0 + 0.10 * sin(a * 3.0 + seed_at) + 0.06 * sin(a * 7.0 + seed_at * 2.0)
			var q := Vector2(p.x / 24.0, (p.y + 1.0) / (32.0 if p.y < -1.0 else 11.0)) / r
			if q.length() > 1.0:
				continue
			# Flat facets instead of a smooth ball.
			var facet := n_mid.get_noise_2d(floorf((x + y * 0.4) / 9.0) * 40.0 + seed_at * 50.0, floorf((y - x * 0.3) / 10.0) * 40.0)
			var v := 0.56 - 0.26 * q.x - 0.40 * q.y + facet * 0.26 + n_fine.get_noise_2d(x + seed_at * 30.0, y) * 0.16
			if wet and p.y > -4.0:
				v -= 0.24
			img.set_pixel(x, y, tone("rock", v, x, y))
			if not wet and q.y < -0.42 + 0.25 * n_mid.get_noise_2d(x * 2.0, y * 2.0 + seed_at * 9.0):
				img.set_pixel(x, y, tone("grass", 0.55 - 0.3 * q.x + n_fine.get_noise_2d(x * 2.0, y) * 0.3, x, y))
	return _outline(img, Color("241c30"))


func _outline(img: Image, c: Color) -> Image:
	var out := img.duplicate()
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.0:
				continue
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + o
				if q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height() and img.get_pixelv(q).a > 0.0:
					out.set_pixel(x, y, c)
					break
	return out
