extends "res://scripts/tool_display.gd"
## The four Arena2.5 tools in the Trial Foundry. All are carried from the start and
## LT / F switches between them, as in the boss test. None of them work while swimming.

const F = preload("res://scripts/foundry_tuning.gd")
const BOMB_REFILL := 3.0       # seconds for a used bomb to come back, as in the boss test
const SHORT := ["Bombs", "Latchline", "Springheels", "Lantern"]

var plus := [1, 1, 1, 0]
var refill := 0.0


func _init() -> void:
	has_fixtures = false
	anchors = []


func closest(_p: Vector2, _radius: float = 19.0) -> Vector2i:
	return Vector2i(-1, 0)


func reset() -> void:
	super.reset()
	hook_enemy = null
	run_wind = 0.0
	refill = 0.0
	var up := int(F.n("tools_plus"))
	plus = [up, up, up, 0]     # the lantern's upgrade is in the nook
	hold_item(2)
	bombs = capacity()


func capacity() -> int:
	return 5 if plus[0] == 1 else 3


func refill_time() -> float:
	return BOMB_REFILL


func hold_item(i: int) -> void:
	bomb_carry = false
	lantern = false
	cooldown = 0.0
	selected = Vector2i(i, plus[i])


func cycle() -> void:
	if running() or hooking():
		return
	hold_item(posmod(selected.x + 1, NAMES.size()))
	report(NAMES[selected.x] + (" +" if selected.y == 1 else ""))
	arena.sfx.play("tick")


func upgrade(i: int) -> void:
	plus[i] = 1
	hold_item(i)
	report("Mothlight Lantern +! Its light reaches farther.")


func activate() -> void:
	if arena.lead().swimming:
		arena.sfx.play("deny")
		report("Tools don't work in the water.")
		return
	super.activate()


## A jump calls back the chain and cuts the Springheels wind-up short.
## A dash that is already moving goes on through the jump.
func let_go_for_jump(hero: Node2D) -> void:
	if hooking():
		hook_phase = ""
		hook_enemy = null
	if running() and run_wind > 0.0:
		stop_run(hero)


## Going under puts out the lantern and drops a carried bomb.
func enter_water() -> void:
	lantern = false
	if bomb_carry:
		_sink()


func _sink() -> void:
	bomb_left = 0.0
	bomb_carry = false
	report("The bomb sank.")


func tick(dt: float) -> void:
	super.tick(dt)
	if bomb_left > 0.0 and not bomb_carry and throw_left <= 0.0:
		var under: RefCounted = arena.level.deck_at(bomb_pos)
		if under:
			bomb_pos = under.carry(bomb_pos)
		elif arena.level.is_pit(bomb_pos) or arena.level.is_deep(bomb_pos):
			_sink()
	if bombs < capacity() and bomb_left <= 0.0:
		refill += dt
		if refill >= refill_time():
			refill = 0.0
			bombs += 1


## On ice a run keeps its speed when it ends. Over deep water it becomes a glide.
func stop_run(hero: Node2D) -> void:
	var v := run_dir * run_speed if run_wind <= 0.0 else Vector2.ZERO
	super.stop_run(hero)
	if arena.level.at(hero.position) == "=":
		hero.vel = v
	elif arena.level.is_deep(hero.position):
		hero.vel = v.limit_length(F.n("swim_top"))


func hook_clear(from: Vector2, dir: Vector2, reach: float) -> float:
	var d := 0.0
	while d < reach:
		if arena.level.solid(from + dir * (d + 2.0)):
			return d
		d += 2.0
	return reach


func status() -> String:
	if notice_t > 0.0:
		return notice
	if arena.lead().swimming:
		return "Hold a direction and tap A / Space to swim."
	return super.status()


## The held tool, beside the health bars.
func draw_slot(h: Control, at: Vector2) -> void:
	h._panel(Rect2(at - Vector2(12, 12), Vector2(24, 24)), COLORS[selected.x])
	h.draw_texture_rect(ICONS[selected.x], Rect2(at - Vector2(32, 32) / 3.0, Vector2(64, 64) / 3.0), false)
	if selected.y == 1:
		h._label(at + Vector2(5, 10), "+", 11)
	h._label(at + Vector2(16, -2), SHORT[selected.x], 8)
	if selected.x == 0:
		for i in capacity():
			h.draw_circle(at + Vector2(19 + i * 6, 6), 2.0, COLORS[0] if i < bombs else Color("474a66"))
	if arena.lead().swimming:
		h.draw_rect(Rect2(at - Vector2(12, 12), Vector2(24, 24)), Color(0, 0, 0, 0.55))
