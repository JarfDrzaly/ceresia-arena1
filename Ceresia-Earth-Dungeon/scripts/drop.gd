extends Node2D
## Something a beaten enemy or a broken pot leaves behind: "gold", "health", "magic" or "bomb".
## The odds follow what the hero in front is short on. The numbers are in tuning.gd.

const T = preload("res://scripts/tuning.gd")
const Art = preload("res://scripts/art.gd")
const BOMB = preload("res://art/items/popstone-bomb.png")

var arena: Node2D
var kind := "gold"
var amount := 1
var t := 0.0
var dead := false


## The percent chance of each result for this hero right now. Counts the same
## slots the bars show.
static func weights(h: Node2D) -> Dictionary:
	var row: Dictionary = T.DROPS[health_band(h)]
	var gem: float = T.DROP_GEM if floorf(h.mp) / h.max_mp <= T.LOW_SHARE else 0.0
	return {
		"nothing": 100.0 - row["gold"] - row["health"] - gem,
		"gold": row["gold"],
		"health": row["health"],
		"magic": gem,
	}


static func health_band(h: Node2D) -> String:
	var share: float = float(h.hp) / h.max_hp
	if share <= T.CRITICAL_SHARE:
		return "critical"
	if share <= T.LOW_SHARE:
		return "low"
	return "moderate" if share < 1.0 else "full"


## Picks a result. `at` is a number from 0 up to 1.
static func pick(w: Dictionary, at: float) -> String:
	var total := 0.0
	for k in w:
		total += w[k]
	var left := at * total
	for k in w:
		if left < w[k]:
			return k
		left -= w[k]
	return "nothing"


func tick(dt: float) -> void:
	t += dt
	queue_redraw()
	if t >= T.DROP_LIFE:
		dead = true
	elif t >= T.DROP_POP and arena.lead().position.distance_to(position) < T.DROP_REACH:
		dead = arena.collect_drop(kind, amount)


func _draw() -> void:
	# Blinks for the last two seconds.
	if t > T.DROP_LIFE - 2.0 and fmod(t, 0.2) < 0.08:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 5.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	var pop := sin(clampf(t / T.DROP_POP, 0.0, 1.0) * PI) * 16.0
	var at := Vector2(0, -6.0 - pop - absf(sin(t * 3.0)) * 1.5)
	match kind:
		"gold":
			Art.coin(self, at, 1.0, cos(t * 4.0))
		"health":
			Art.heart(self, at, 1.7, Art.DARK)
			Art.heart(self, at, 1.25, Color("ff4d6d"))
		"magic":
			Art.gem(self, at, 1.8, Art.DARK)
			Art.gem(self, at, 1.35, Color("4d8dff"))
		"bomb":
			draw_texture_rect(BOMB, Rect2(at - Vector2(9, 11), Vector2(18, 18)), false)
