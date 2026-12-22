extends Node2D
## An upgrade on a pedestal: "heart", "magic" or "shard". Comes back until it is maxed out.

const T = preload("res://scripts/tuning.gd")
const Art = preload("res://scripts/art.gd")

const LANTERN := preload("res://art/items/mothlight-lantern.png")
const TOOLS := {
	"tool0": preload("res://art/items/popstone-bomb.png"), "tool1": preload("res://art/items/latchline.png"),
	"tool2": preload("res://art/items/springheels.png"), "tool3": LANTERN,
}

var arena: Node2D
var kind := "heart"
var wait_t := 0.0
var bob := 0.0


func restart() -> void:
	wait_t = 0.0


func tick(dt: float) -> void:
	bob += dt
	queue_redraw()
	if wait_t > 0.0:
		if not arena.upgrade_maxed(kind):
			wait_t -= dt
		return
	if arena.lead().position.distance_to(position) < 15.0 and arena.take_upgrade(kind):
		wait_t = T.PICKUP_RESPAWN


func _draw() -> void:
	draw_rect(Rect2(-10, -5, 20, 10), Color("3c3f55"))
	draw_rect(Rect2(-9, -4, 18, 5), Color("b9bfd1"))
	draw_rect(Rect2(-9, 1, 18, 3), Color("7f86a0"))
	if wait_t > 0.0:
		return
	var at := Vector2(0, -15 + sin(bob * 3.0) * 2.0)
	draw_circle(at, 11.0 + sin(bob * 4.0), Color(1, 1, 0.8, 0.22))
	draw_prize(self, kind, at, bob)


## The amulet or shard by itself, also shown over a hero who just found it.
static func draw_prize(c: CanvasItem, what: String, at: Vector2, spin: float) -> void:
	if TOOLS.has(what):
		c.draw_texture_rect(TOOLS[what], Rect2(at - Vector2(32, 32) / 3.0, Vector2(64, 64) / 3.0), false)
		return
	match what:
		"mothlight":
			c.draw_texture_rect(LANTERN, Rect2(at - Vector2(32, 32) / 3.0, Vector2(64, 64) / 3.0), false)
			var font := ThemeDB.fallback_font
			c.draw_string_outline(font, at + Vector2(4, 9), "+1", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, 3, Color("1d1a2b"))
			c.draw_string(font, at + Vector2(4, 9), "+1", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("ffe97a"))
		"heart":
			Art.heart(c, at, 2.4, Color("1d1a2b"))
			Art.heart(c, at, 1.8, Color("ff4d6d"))
		"magic":
			Art.gem(c, at, 2.4, Color("1d1a2b"))
			Art.gem(c, at, 1.9, Color("4d8dff"))
		"shard":
			var glow := Color.from_hsv(fmod(spin * 0.25, 1.0), 0.35, 1.0)
			for p in [Vector2(-5, 2), Vector2(5, 2), Vector2(0, -1)]:
				Art.gem(c, at + p, 2.2 if p.x == 0.0 else 1.4, Color("1d1a2b"))
				Art.gem(c, at + p, 1.8 if p.x == 0.0 else 1.0, glow)
