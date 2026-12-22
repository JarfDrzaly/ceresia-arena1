extends Control
## The little box that asks whether Dani or Angela receives an amulet. Used when one is
## found, and when Tilly sells one. The room stops while it is open and calls step().

const T = preload("res://scripts/tuning.gd")
const Art = preload("res://scripts/art.gd")
const Look = preload("res://scripts/tilly_art.gd")

# In the shop this covers the text box, so it has the same width.
const BOX := Rect2(26, 184, 428, 82)
const CARD := Vector2(202, 38)
const WAIT := 0.3                # presses are ignored this long, so a strike can't choose

var arena: Node2D
var active := false
var kind := "heart"
var heading := ""
var can_leave := false
var choice := 0                  # 0 is Dani, 1 is Angela
var age := 0.0
var stick_free := false
var done: Callable               # called with "dani" or "angela"
var doodles := Control.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	doodles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	doodles.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	doodles.draw.connect(_draw_doodles)
	add_child(doodles)


func open(what: String, title: String, leave: bool, on_done: Callable) -> void:
	kind = what
	heading = title
	can_leave = leave
	done = on_done
	age = 0.0
	stick_free = false
	choice = arena.heroes.find(arena.lead())
	if full(choice):
		choice = 1 - choice
	active = true
	visible = true
	_redraw()


func close() -> void:
	active = false
	visible = false


func slots(i: int) -> int:
	return arena.heroes[i].max_hp if kind == "heart" else arena.heroes[i].max_mp


func full(i: int) -> bool:
	return slots(i) >= (T.MAX_HP if kind == "heart" else T.MAX_MP)


func step(dt: float) -> void:
	age += dt
	_redraw()
	var x := Input.get_axis("move_left", "move_right")
	if absf(x) < 0.5:
		stick_free = true
	elif stick_free:
		stick_free = false
		var to := 1 if x > 0.0 else 0
		if to != choice:
			choice = to
			arena.sfx.play("tick")
	if age < WAIT:
		return
	if Input.is_action_just_pressed("shop_ok"):
		if full(choice):
			arena.sfx.play("deny")
			return
		close()
		done.call(arena.heroes[choice].who)
	elif can_leave and Input.is_action_just_pressed("shop_back"):
		arena.sfx.play("tick")
		close()


func _redraw() -> void:
	queue_redraw()
	doodles.queue_redraw()


func card(i: int) -> Rect2:
	return Rect2(BOX.position + Vector2(8 + i * (CARD.x + 8), 38), CARD)


func _draw() -> void:
	Look.frame(self, BOX, false)
	Look.amulet(self, kind, BOX.position + Vector2(22, 19), 0.85)
	_text(BOX.position + Vector2(42, 16), heading, 12)
	_text(BOX.position + Vector2(42, 30), "Who should have it?", 10, Color("d9cdf2"))
	for i in 2:
		var r := card(i)
		Look.frame(self, r, i == choice)
		_text(r.position + Vector2(40, 16), arena.heroes[i].who.capitalize(), 12)
		var top := Color("f5281e") if kind == "heart" else Color("1f4df0")
		var low := Color("ffc233") if kind == "heart" else Color("35c8ff")
		Art.slant_bar(self, r.position + Vector2(41, 24), slots(i), slots(i), Vector2(7, 7), top, low)
		if full(i):
			_text(r.position + Vector2(168, 16), "Full", 10, Color("ff9a8a"))
		elif i == choice:
			# The slot this amulet would add
			var at := r.position + Vector2(41 + slots(i) * 7, 24)
			var glow := 0.5 + 0.5 * sin(age * 6.0)
			Art.slant_bar(self, at, 1, 1, Vector2(7, 7), top.lerp(Color.WHITE, glow), low.lerp(Color.WHITE, glow))


func _draw_doodles() -> void:
	for i in 2:
		Look.doodle(doodles, arena.heroes[i].who, card(i).position + Vector2(20, 19), 16.0)


func _text(at: Vector2, text: String, px: int, tint := Color("fff4e0")) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 3, Look.DARK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)
