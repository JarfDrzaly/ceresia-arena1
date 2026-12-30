extends "res://scripts/windom_foe.gd"
## Lady Aurora, on the roof of her manor. She takes the eight colors of the crystals in the order
## of the dungeons. In each one she is guarded, and what those dungeons gave them opens her for a
## while. Each color is worth a tenth of her health. The last two tenths are all colors at once:
## two attacks in a row, then she catches her breath, and then everything lands.
##
## turn, guard, open, breath

const PUSH := 130.0
const OPENS := ["thorn", "arrow", "bomb", "line", "ram", "prowler", "volcano", "lantern"]
const HINTS := ["She is wound up in roots. Something that cuts from below might free her.",
	"A veil of ice. It needs a flame that flies and sticks.",
	"A crust of stone, as thick as a wall.",
	"Water all around her, and it pushes back. But there is a pole.",
	"A shield of light. A strike won't do, it takes a run-up.",
	"Lightning keeps every blow away. Cold might still it.",
	"She floats too high, behind her stones. Something has to call them down.",
	"The blow goes through. In the light, look at the floor below each of them."]
const WORDS := ["The knot falls apart!", "The veil melts!", "The crust breaks!", "Over the water, and she has nowhere to go!", "The shield is knocked aside!", "The lightning freezes!", "The stones fall, and she with them!", "That is the real one!"]
const EVERY := [1.7, 1.6, 1.6, 2.0, 1.9, 1.8, 1.5, 2.1]   # seconds between two attacks

var color_i := 0                 # 8 is the last stretch
var per := 9                     # health for each color
var marks: Array = []            # what is about to hit, and where
var next_t := 1.0
var goal := Vector2.ZERO
var floor_art: Node2D                # on the floor, under everyone's feet
var left_in_row := 0             # attacks before she catches her breath
var last_kind := -1
var hinted := {}
var told := {}
var lift := 0.0                  # how high she floats
var spin := 0.0
var fakes: Array = []
var night := 0.0
var pose_t := 0.0               # since her last attack began
var pose_wide := false
var still_t := 0.0              # since she last glided
var gone := -1                  # the guard that just broke, and since when
var gone_t := 9.0


func _init() -> void:
	super()
	ground = ""
	no_hook = true


func _ready() -> void:
	full = int(F.n("aurora_hp"))
	hp = full
	per = maxi(1, full / 10)
	floor_art = Node2D.new()
	floor_art.draw.connect(_draw_marks)
	arena.level.add_child(floor_art)
	home = position
	goal = home
	_enter("turn", 1.6)


func clear() -> void:
	drop_fakes()
	marks.clear()
	if is_instance_valid(floor_art):
		floor_art.queue_free()
	arena.set_roof(false, false)
	arena.set_night(0.0)


## For starting right before the end.
func to_last() -> void:
	color_i = 8
	hp = per * 2
	arena.level.rims_lit = 8


func tint() -> Color:
	if color_i < 8:
		return arena.level.CROWN_COLORS[color_i]
	return arena.level.CROWN_COLORS[int(life_t * 5.0) % 8]


func open() -> bool:
	return state in ["open", "breath"]


func under() -> bool:
	return false


func busy() -> bool:
	return false


## The health this color ends at.
func floor_hp() -> int:
	return full - per * (color_i + 1) if color_i < 8 else 0


# --- One tick ---

func tick(dt: float) -> void:
	flash_t = maxf(0.0, flash_t - dt)
	life_t += dt
	pose_t += dt
	still_t += dt
	gone_t += dt
	state_t -= dt
	knock = Vector2.ZERO
	frozen_t = 0.0
	queue_redraw()
	floor_art.queue_redraw()
	_tick_marks(dt)
	night = move_toward(night, 1.0 if color_i == 7 else 0.0, dt * 1.2)
	arena.set_night(night)
	lift = move_toward(lift, 26.0 if color_i == 6 and state == "guard" else 0.0, dt * 90.0)
	if ai_off:
		return
	var hero: Node2D = arena.lead()
	match state:
		"turn":
			position = position.move_toward(home, 190.0 * dt)
			if color_i == 3:
				_push_out(hero, dt)
			if state_t <= 0.0:
				_enter("guard", 0.0)
				next_t = 0.7
				left_in_row = 2
				if color_i == 7:
					_split()
		"guard":
			_guard(hero, dt)
		"open", "breath":
			if state_t <= 0.0:
				_shut()


func _guard(hero: Node2D, dt: float) -> void:
	if color_i in [1, 4, 5, 6, 8]:
		if position.distance_to(goal) < 4.0:
			goal = _spot()
		still_t = 0.0
		position = position.move_toward(goal, (62.0 if color_i == 6 else 38.0) * dt)
	if color_i == 3:
		_catch_up(hero, dt)
	elif color_i == 5:
		spin += dt * 2.6
		for i in 3:
			strike(hero, position + Vector2.from_angle(spin + i * TAU / 3.0) * 46.0, 13.0, damage(), position.direction_to(hero.position) * PUSH)
	elif color_i == 7:
		spin += dt * 0.5
		_place_fakes()
	next_t -= dt
	if next_t > 0.0 or not able(hero):
		return
	if color_i < 8:
		next_t = EVERY[color_i]
		_attack(color_i, hero)
		return
	if left_in_row <= 0:
		if marks.is_empty():
			_enter("breath", F.n("aurora_breath"))
			arena.sfx.play("gust")
			if not told.has("breath"):
				told["breath"] = true
				arena.tool_display.report("She is out of breath. Strike!")
		return
	left_in_row -= 1
	next_t = 1.0
	var kind := randi() % 8
	if kind == last_kind:
		kind = (kind + 3) % 8
	last_kind = kind
	_attack(kind, hero)


func damage() -> int:
	return int(F.n("aurora_damage"))


## Somewhere on the roof, not right on top of them.
func _spot() -> Vector2:
	var mid: Vector2 = arena.roof_middle()
	var best := mid
	for i in 12:
		var at := mid + Vector2(randf_range(-150, 150), randf_range(-58, 58))
		if at.distance_to(arena.lead().position) > 80.0:
			return at
		if at.distance_to(arena.lead().position) > best.distance_to(arena.lead().position):
			best = at
	return best


func _shut() -> void:
	left_in_row = 2
	home = arena.roof_middle() if color_i in [3, 7] else _spot()
	goal = home
	arena.sfx.play("swap")
	_roof()
	_enter("turn", 0.9)


func _roof() -> void:
	arena.set_roof(color_i == 1, color_i == 3)


# --- What opens her ---

func _open() -> void:
	_enter("open", F.n("aurora_open"))
	gone = color_i
	gone_t = 0.0
	marks.clear()
	drop_fakes()
	arena.set_roof(color_i == 1, false)
	arena.sfx.play("crack")
	arena.shake = maxf(arena.shake, 3.0)
	for i in 6:
		arena.add_fx("puff", position + Vector2.from_angle(i * TAU / 6.0) * 16.0 + Vector2(0, -14), {"tint": tint()})
	if not told.has(color_i):
		told[color_i] = true
		arena.tool_display.report(WORDS[color_i])


func can(by: String) -> bool:
	return state == "guard" and color_i < 8 and OPENS[color_i] == by


func blasted(at: Vector2) -> void:
	if can("bomb") and at.distance_to(position) < 56.0:
		_open()


func ram_reach() -> float:
	return 18.0


func rammed(_way: Vector2) -> bool:
	if can("ram"):
		_open()
	elif not open():
		_turn_away(Vector2.ZERO)
	return true


func lit() -> bool:
	return arena.level.lit_at(position)


func take_hit(amount: int, push: Vector2, _freeze := 0.0) -> void:
	if not open():
		var by: String = arena.hit_by
		if by != "" and can(by) or can("lantern") and lit() and by == "":
			_open()
			if by != "":
				return   # the spell only opens her
		else:
			_turn_away(push)
			return
	flash_t = 0.1
	var dealt := mini(amount, hp - floor_hp())
	hp -= dealt
	arena.sfx.play("hit")
	arena.hitstop = maxf(arena.hitstop, 0.03)
	if arena.show_damage:
		arena.add_fx("popup", position + Vector2(0, -74), {"text": str(dealt)})
	if hp > floor_hp():
		return
	if color_i >= 8:
		arena.slime_beaten(self)
		return
	arena.color_down(color_i, position)
	color_i += 1
	marks.clear()
	drop_fakes()
	home = arena.roof_middle() if color_i in [3, 7] else _spot()
	goal = home
	_roof()
	if color_i == 8:
		arena.tool_display.report("All eight lamps burn, and all the colors are hers at once.")
	_enter("turn", 1.6)


func _turn_away(push: Vector2) -> void:
	if state == "turn":
		return
	flash_t = 0.05
	arena.sfx.play("deny")
	arena.add_fx("spark", position - push.normalized() * 14.0 + Vector2(0, -16))
	if arena.show_damage:
		arena.add_fx("popup", position + Vector2(0, -74), {"text": "0"})
	if color_i < 8 and not hinted.has(color_i):
		hinted[color_i] = true
		arena.tool_display.report(HINTS[color_i])


# --- The ring of water ---

func _push_out(hero: Node2D, dt: float) -> void:
	var to: Vector2 = hero.position - arena.roof_middle()
	if to.length() < 4.4 * arena.level.tile and not arena.tool_display.hooking():
		hero.position = arena.collide(hero.position + (to.normalized() if to.length() > 1.0 else Vector2.DOWN) * 230.0 * dt, hero.RADIUS)


func _catch_up(hero: Node2D, dt: float) -> void:
	if arena.tool_display.hooking():
		return
	if hero.position.distance_to(position) < 64.0 and hero.z <= 0.0 and not hero.swimming:
		_open()
	elif hero.swimming:
		_push_out(hero, dt)


# --- Three of her ---

func _split() -> void:
	drop_fakes()
	spin = randf() * TAU
	for i in 2:
		var f := Fake.new()
		f.arena = arena
		f.her = self
		arena.world.add_child(f)
		arena.slimes.append(f)
		fakes.append(f)
	_place_fakes()


func _place_fakes() -> void:
	var mid: Vector2 = arena.roof_middle()
	position = position.move_toward(mid + Vector2.from_angle(spin) * Vector2(128, 58), 4.0)
	for i in fakes.size():
		if is_instance_valid(fakes[i]):
			fakes[i].position = mid + Vector2.from_angle(spin + (fakes[i].number + 1) * TAU / 3.0) * Vector2(128, 58) if fakes[i].number >= 0 else fakes[i].position
			if fakes[i].number < 0:
				fakes[i].number = i


func drop_fakes() -> void:
	for f in fakes:
		if is_instance_valid(f):
			arena.add_fx("puff", f.position + Vector2(0, -14), {"tint": Color(0.4, 0.45, 0.8)})
			arena.slimes.erase(f)
			f.queue_free()
	fakes.clear()


func fake_struck(f: Node2D) -> void:
	fakes.erase(f)
	arena.slimes.erase(f)
	arena.add_fx("puff", f.position + Vector2(0, -14), {"tint": Color(0.4, 0.45, 0.8)})
	arena.sfx.play("gust")
	_circle(f.position, 32.0, 0.55, 7)
	arena.tool_display.report("Only a shadow. The real one has a reflection.")
	f.queue_free()


# --- Attacks ---

func _attack(kind: int, hero: Node2D) -> void:
	var to: Vector2 = position.direction_to(hero.position) if hero.position.distance_to(position) > 2.0 else Vector2.DOWN
	arena.sfx.play("ready")
	pose_t = 0.0
	pose_wide = kind in [2, 4, 5]
	match kind:
		0:
			for turn in [0.0, 0.5, -0.5]:
				_strip(position, position + to.rotated(turn) * 300.0, 9.0, 0.8, 0, true)
		1:
			var ahead: Vector2 = hero.position + hero.vel.limit_length(140.0) * 0.55
			for at in [hero.position, ahead, ahead + Vector2(randf_range(-60, 60), randf_range(-60, 60))]:
				_circle(at, 18.0, 0.85, 1)
		2:
			for i in 4:
				_circle(hero.position + (Vector2.ZERO if i == 0 else Vector2.from_angle(randf() * TAU) * randf_range(36, 80)), 21.0, 0.85 + 0.1 * i, 2)
		3:
			marks.append({"kind": "wave", "at": position, "r": 20.0, "t": 0.0, "warn": 0.4, "live": 3.0, "wide": 8.0, "color": 3, "low": true, "hit": false})
		4:
			var box: Rect2 = arena.level.screen_box(arena.screen)
			var flat := randi() % 2 == 0
			for i in [-2, -1, 0, 1, 2]:
				var off: float = i * 62.0
				if flat:
					_strip(Vector2(box.position.x, hero.position.y + off), Vector2(box.end.x, hero.position.y + off), 12.0, 0.95, 4)
				else:
					_strip(Vector2(hero.position.x + off, box.position.y), Vector2(hero.position.x + off, box.end.y), 12.0, 0.95, 4)
		5:
			var corner: Vector2 = arena.level.screen_box(arena.screen).position + Vector2(12, 0)
			var here := Vector2i(((hero.position - corner) / 72.0).floor())
			for y in 4:
				for x in 7:
					if (x + y) % 2 == (here.x + here.y) % 2:
						marks.append({"kind": "square", "at": corner + Vector2(x, y) * 72.0 + Vector2(36, 36), "r": 34.0, "t": 0.0, "warn": 0.95, "live": 0.2, "color": 5, "low": false, "hit": false})
		6:
			_circle(hero.position, 27.0, 0.75, 6)
			_circle(hero.position + hero.vel.limit_length(140.0) * 0.7 + Vector2(randf_range(-30, 30), randf_range(-30, 30)), 27.0, 1.05, 6)
		7:
			_strip(position, hero.position + to * 70.0, 13.0, 0.9, 7)
			for f in fakes:
				if is_instance_valid(f):
					_strip(f.position, hero.position + f.position.direction_to(hero.position) * 70.0, 13.0, 0.9 + 0.3 * (fakes.find(f) + 1), 7)


func _circle(at: Vector2, r: float, warn: float, tone: int) -> void:
	marks.append({"kind": "circle", "at": at, "r": r, "t": 0.0, "warn": warn, "live": 0.16, "after": 0.28, "color": tone, "low": false, "hit": false})


func _strip(from: Vector2, to: Vector2, wide: float, warn: float, tone: int, low := false) -> void:
	marks.append({"kind": "strip", "at": from, "to": to, "wide": wide, "t": 0.0, "warn": warn, "live": 0.22, "color": tone, "low": low, "hit": false})


func _tick_marks(dt: float) -> void:
	var hero: Node2D = arena.lead()
	var struck := false
	for m in marks.duplicate():
		var before: float = m["t"]
		m["t"] += dt
		if before < m["warn"] and m["t"] >= m["warn"] and not struck:
			struck = true
			arena.sfx.play({0: "crack", 1: "ice", 2: "fire", 3: "splash", 4: "upgrade", 5: "slam", 6: "slam", 7: "gust"}[m["color"]])
			if m["color"] in [5, 6]:
				arena.shake = maxf(arena.shake, 2.5)
		if m["t"] < m["warn"]:
			continue
		if m["kind"] == "wave":
			m["r"] += 105.0 * dt
		if m["t"] > m["warn"] + m["live"] + m.get("after", 0.0) or m["kind"] == "wave" and m["r"] > 270.0:
			marks.erase(m)
			continue
		if m["t"] > m["warn"] + m["live"] and m["kind"] != "wave":
			continue   # only the picture is left
		if m["hit"] or hero.fall_t > 0.0 or hero.down_t > 0.0 or hero.safe_t > 0.0 or m["low"] and hero.z >= T.DODGE_HEIGHT:
			continue
		if in_mark(m, hero.position):
			m["hit"] = true
			hero.hurt(damage(), Vector2.ZERO)


func in_mark(m: Dictionary, p: Vector2) -> bool:
	var to: Vector2 = p - m["at"]
	match m["kind"]:
		"circle": return to.length() < m["r"] + 3.0
		"wave": return absf(to.length() - m["r"]) < m["wide"]
		"square": return maxf(absf(to.x), absf(to.y)) < m["r"]
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, m["at"], m["to"])) < m["wide"] + 3.0


# --- Pictures. She, her guards and what she throws are ChatGPT's, the marks on the floor are not ---

func _draw_marks() -> void:
	for m in marks:
		var c: Color = arena.level.CROWN_COLORS[m["color"]].lightened(0.15 if m["color"] == 7 else 0.0)
		var k := clampf(m["t"] / m["warn"], 0.0, 1.0)
		var now: bool = m["t"] >= m["warn"]
		var fill := Color(c.lightened(0.5), 0.85) if now else Color(1, 0.3, 0.25, 0.12 + 0.22 * k)
		var edge := Color.WHITE if now else c.lerp(Color(1, 0.35, 0.3), 0.35)
		var at: Vector2 = m["at"]
		match m["kind"]:
			"circle":
				var over: bool = m["t"] > m["warn"] + m["live"]
				if not over:
					floor_art.draw_circle(at, m["r"], fill)
					floor_art.draw_arc(at, m["r"], 0, TAU, 32, edge, 2.0)
				if not now:
					floor_art.draw_circle(at, m["r"] * k, Color(c, 0.25))
					_falling(m, at, k)
				else:
					_landed(m, at, (m["t"] - m["warn"]) / (m["live"] + m["after"]))
			"square":
				var box := Rect2(at - Vector2.ONE * m["r"], Vector2.ONE * m["r"] * 2.0)
				floor_art.draw_rect(box, fill)
				floor_art.draw_rect(box, edge, false, 2.0)
				if now:
					floor_art.draw_polyline(PackedVector2Array([at + Vector2(8, -30), at + Vector2(-6, -4), at + Vector2(7, 0), at + Vector2(-8, 30)]), c, 4.0)
			"wave":
				floor_art.draw_arc(at, m["r"], 0, TAU, 72, Color(c, 0.9 if now else 0.4), m["wide"] * 1.6)
				floor_art.draw_arc(at, m["r"] + 3.0, 0, TAU, 72, Color(1, 1, 1, 0.85 if now else 0.3), 2.5)
				if now and m["t"] - m["warn"] < 0.45:
					Pictures.draw(floor_art, "aur-blue-floor-wave", at, int((m["t"] - m["warn"]) / 0.12))
			"strip":
				var to: Vector2 = m["to"]
				floor_art.draw_set_transform(at, at.angle_to_point(to))
				var long := at.distance_to(to)
				floor_art.draw_rect(Rect2(0, -m["wide"], long, m["wide"] * 2.0), fill)
				floor_art.draw_rect(Rect2(0, -m["wide"], long, m["wide"] * 2.0), edge, false, 1.5)
				if now and m["color"] in [4, 7]:
					_beam(m, long)
				if m["color"] == 0:
					var far := long * (1.0 if now else 0.0)
					var x := 6.0
					while x < far:
						floor_art.draw_colored_polygon(PackedVector2Array([Vector2(x - 6, 7), Vector2(x + 2, -11), Vector2(x + 6, 7)]), Color("6b5230") if int(x) % 4 < 2 else Color("5f8a3c"))
						x += 13.0
				floor_art.draw_set_transform(Vector2.ZERO)


## What comes down there, from high above.
func _falling(m: Dictionary, at: Vector2, k: float) -> void:
	var up := at + Vector2(0, -150.0 * (1.0 - k * k))
	var tint := Color(1, 1, 1, minf(1.0, k * 2.0))
	if m["color"] == 1:
		Pictures.draw(floor_art, "aur-cyan-falling-icicle", up + Vector2(0, -20), 0, tint)
	elif m["color"] == 2:
		Pictures.draw(floor_art, "aur-red-ember-landing", up, 0, tint)
	elif m["color"] == 6:
		Pictures.draw(floor_art, "aur-tan-floating-stone", up + Vector2(0, -14), 2 + int(life_t * 10.0) % 2, tint, 0.0, Vector2.ONE * 1.6)


func _landed(m: Dictionary, at: Vector2, k: float) -> void:
	if m["color"] == 1:
		Pictures.draw(floor_art, "aur-cyan-icicle-shatter", at + Vector2(0, 5), mini(2, int(k * 3.0)))
	elif m["color"] == 2:
		Pictures.draw(floor_art, "aur-red-ember-landing", at + Vector2(0, 5), 1 + int(k > 0.5))
	elif m["color"] == 6:
		Pictures.draw(floor_art, "aur-tan-floating-stone", at + Vector2(0, -8), 3, Color(1, 1, 1, 1.0 - k), 0.0, Vector2.ONE * 1.6)


## A sunbeam, or a dark ribbon. The picture runs down, so it is turned to run along the strip.
func _beam(m: Dictionary, long: float) -> void:
	var what := "aur-yellow-sunbeam" if m["color"] == 4 else "aur-northern-light-ribbon"
	var info: Array = Pictures.ALL[what]
	var cell: Vector2 = info[1]
	var wide: float = m["wide"] * 2.0
	var tint := Color(1, 1, 1, 0.9) if m["color"] == 4 else Color(tint_of(7).lightened(0.35), 0.95)
	var from := int(life_t * 16.0) % int(info[3])
	floor_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var at: Vector2 = m["at"]
	var turn := at.angle_to_point(m["to"])
	floor_art.draw_set_transform(at, turn - PI / 2.0)
	var y := 0.0
	while y < long:
		var h := minf(24.0, long - y)
		floor_art.draw_texture_rect_region(info[0], Rect2(-wide / 2.0, y, wide, h), Rect2(from * cell.x, 0, cell.x, cell.y * h / 24.0), tint)
		y += 24.0
	floor_art.draw_set_transform(at, turn)


func tint_of(i: int) -> Color:
	return arena.level.CROWN_COLORS[i]


## Which of her sheets, and which way it is turned: she looks at whoever leads.
static func view(to: Vector2) -> Array:
	if absf(to.x) > absf(to.y) * 1.1:
		return ["east", signf(to.x)]
	return ["south" if to.y > -4.0 else "north", 1.0]


## The lady herself: one of the 33 pictures on a sheet, with her hair and hem in `glow`.
static func figure(c: CanvasItem, way: Array, frame: int, at: Vector2, tint: Color, glow: Color, size := Vector2.ONE) -> void:
	size.x *= way[1]
	Pictures.draw(c, "aurora-" + way[0], at, frame, tint, 0.0, size)
	if glow.a > 0.0:
		Pictures.draw(c, "aurora-%s-tint" % way[0], at, frame, Color(glow, glow.a * tint.a), 0.0, size)


func frame_now() -> int:
	match state:
		"turn": return 17 + int(life_t * 11.0) % 6
		"open", "breath": return 26 if flash_t > 0.0 else 23 + int(life_t * 3.0) % 3
	if pose_t < 0.36:
		return 8 + mini(2, int(pose_t / 0.12))
	if pose_t < 0.95:
		return (14 if pose_wide else 11) + mini(2, int((pose_t - 0.36) / 0.14))
	return (4 if still_t < 0.1 else 0) + int(life_t * 6.0) % 4


func _hair() -> Color:
	return Color(tint().lightened(0.12), 0.8)


func _draw() -> void:
	var way := view(arena.lead().position - position)
	var frame := frame_now()
	var up := Vector2(0, -lift + (2.0 if open() else sin(life_t * 2.4) * 2.0 - 2.0))
	var there := color_i != 7 or lit()
	figure(self, way, frame, Vector2(0, 5) - up * 0.7, Color(0.7, 0.8, 1.2, 0.2 if color_i != 7 else 0.6 if there else 0.0), Color(_hair(), 0.5), Vector2(1, -0.72))
	_shadow(14.0)
	draw_circle(up + Vector2(0, -34), 36.0, Color(tint(), 0.08 if open() else 0.15))
	var guard: bool = color_i < 7 and (state == "guard" or state == "turn" and state_t < 0.5)
	if guard:
		_draw_guard(up, true)
	var clear := 1.0 if there or state != "guard" else 0.55
	var shade := Color(4, 4, 4) if flash_t > 0.0 else Color.WHITE
	figure(self, way, frame, up, Color(shade, clear), Color(0, 0, 0, 0) if flash_t > 0.0 else _hair())
	if guard:
		_draw_guard(up, false)
	elif gone_t < 0.6:
		_draw_broken(up)
	if open():
		for n in 3:
			var a := life_t * 5.0 + n * TAU / 3.0
			draw_circle(Vector2(cos(a) * 15.0, -80.0 + sin(a) * 4.0), 2.6, Color("ffe27a"))


## What keeps her from harm. Some of it goes around behind her.
func _draw_guard(up: Vector2, behind: bool) -> void:
	if color_i == 6:
		for i in 5:
			var a := life_t * 1.9 + i * TAU / 5.0
			if (sin(a) < 0.0) == behind:
				Pictures.draw(self, "aur-tan-floating-stone", up + Vector2(cos(a) * 40.0, -34.0 + sin(a) * 13.0), int(life_t * 4.0 + i) % 2)
		return
	if behind:
		return
	match color_i:
		0: Pictures.draw(self, "aur-green-root-knot", up + Vector2(0, -30), 0, Color(1, 1, 1, 0.92), 0.0, Vector2(0.9, 1.05))
		1: Pictures.draw(self, "aur-cyan-ice-veil", Vector2(0, 4), 0)
		2: Pictures.draw(self, "aur-red-stone-crust", Vector2(0, 4), int(sin(life_t * 5.0) > 0.0))
		4: Pictures.draw(self, "aur-yellow-light-shield", up, int(life_t * 6.0) % 2)
		5:
			Pictures.draw(self, "aur-purple-circling-spark", up, int(life_t * 12.0) % 3)
			for i in 3:
				var at := Vector2.from_angle(spin + i * TAU / 3.0) * 46.0
				draw_circle(at + Vector2(0, -6), 11.0, Color(tint(), 0.4))
				draw_circle(at + Vector2(0, -6), 5.5, Color("f0e2ff"))
				draw_line(at + Vector2(-9, -2 + sin(life_t * 40.0) * 5.0), at + Vector2(9, -10), Color("d9b8ff"), 1.5)


func _draw_broken(up: Vector2) -> void:
	var k := gone_t / 0.6
	match gone:
		0: Pictures.draw(self, "aur-green-root-knot", up + Vector2(0, -30), 1 + mini(2, int(k * 3.0)), Color(1, 1, 1, 1.0 - k * 0.6), 0.0, Vector2(0.9, 1.05))
		1: Pictures.draw(self, "aur-cyan-ice-veil", Vector2(0, 4), 1 + mini(3, int(k * 4.0)))
		2: Pictures.draw(self, "aur-red-stone-crust", Vector2(0, 4), 2 + mini(2, int(k * 3.0)))
		4: Pictures.draw(self, "aur-yellow-light-shield", up, 2 + mini(2, int(k * 3.0)))
		5: Pictures.draw(self, "aur-purple-circling-spark", up, 3, Color(1, 1, 1, 1.0 - k * k))
		6:
			for i in 5:
				Pictures.draw(self, "aur-tan-floating-stone", Vector2(-40 + i * 20, -40.0 + 40.0 * minf(1.0, k * 2.0)), 2 + i % 2, Color(1, 1, 1, 1.0 - k))


## One of the two that aren't her. It looks the same, but the floor doesn't show it.
class Fake extends "res://scripts/windom_foe.gd":
	var her: Node2D
	var number := -1

	func _init() -> void:
		super()
		no_hook = true
		hp = 1

	func tick(dt: float) -> void:
		life_t += dt
		queue_redraw()

	func take_hit(_amount: int, _push: Vector2, _freeze := 0.0) -> void:
		if arena.level.lit_at(position):
			her.fake_struck(self)
		else:
			her._turn_away(Vector2.ZERO)

	func _draw() -> void:
		var on: bool = arena.level.lit_at(position)
		_shadow(14.0)
		var up := Vector2(0, sin(life_t * 2.4) * 2.0 - 2.0)
		draw_circle(up + Vector2(0, -34), 36.0, Color(her.tint(), 0.15))
		her.figure(self, her.view(arena.lead().position - position), int(life_t * 6.0) % 4 if her.pose_t > 0.95 else her.frame_now(), up, Color(1, 1, 1, 1.0 if on else 0.55), her._hair())
