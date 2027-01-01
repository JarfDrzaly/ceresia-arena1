extends Node2D
## What stands or hangs in the hideout: the straw dummy, bunks, the table, the gate, the
## key, the amulets, the banners, the gold, empty cages, and the Aurora Crystal on its heap.

const Pickup = preload("res://scripts/pickup.gd")
const Pictures = preload("res://scripts/pictures.gd")
const TOP := -58.0              # the crystal's foot, just inside the top of the giant heap
const WOBBLE := 0.5
const SWAY := [0, 1, 2, 1, 0, 3, 4, 3]

var arena: Node2D
var kind := "dummy"              # bunk, table, gate, key, heart, magic, banner, draft, heap, coins, hoard or cage
var room := ""
var clock := 0.0
var wobble := 0.0


func tick(dt: float) -> void:
	visible = arena.screen != null and arena.screen.id == room
	clock += dt
	wobble = maxf(0.0, wobble - dt)
	if visible:
		queue_redraw()


func _draw() -> void:
	var l: Node2D = arena.level
	match kind:
		"dummy":
			_shade(9.0)
			Pictures.draw(self, "straw-dummy", Vector2.ZERO, 0 if wobble <= 0.0 else 1 + int((WOBBLE - wobble) / WOBBLE * 6.0) % 3)
		"bunk": Pictures.draw(self, "bunk-bed", Vector2.ZERO)
		"table": Pictures.draw(self, "table", Vector2.ZERO)
		"gate": Pictures.draw(self, "wooden-gate", Vector2.ZERO, 1 if l.gate_up else 0)
		# The one that hides a way sways in the draft. The others hang still.
		"draft": Pictures.draw(self, "banner", Vector2(0, -30), SWAY[int(clock * 5.0) % SWAY.size()])
		"heap":
			var n := int(absf(position.x * 3.0 + position.y * 5.0) / 24.0)
			Pictures.draw(self, "gold-heaps", Vector2.ZERO, [1, 0, 3, 1, 2, 0, 1][n % 7])
			_twinkle(n)
		"coins":
			if not l.coins_taken.has(position):
				_shade(9.0)
				Pictures.draw(self, "loose-coins", Vector2.ZERO)
				_twinkle(int(position.x))
		"banner": Pictures.draw(self, "banner", Vector2(0, -26))
		"key":
			if l.key_out:
				var lift := Vector2(0, -10 + sin(clock * 3.0) * 2.0)
				_shade(6.0)
				draw_circle(lift, 13.0 + sin(clock * 4.0), Color(1, 0.95, 0.6, 0.3))
				Pictures.draw(self, "vault-key", lift)
		"heart", "magic":
			if not l.amulets_taken.has(room):
				var lift := Vector2(0, -16 + sin(clock * 3.0) * 2.0)
				draw_circle(lift, 15.0 + sin(clock * 4.0), Color(1, 1, 0.8, 0.3))
				Pickup.draw_prize(self, kind, lift, clock)
		"cage":
			_shade(21.0)
			Pictures.draw(self, "iron-cage", Vector2.ZERO)
		"hoard":
			var top := Vector2(0, TOP + sin(clock * 2.0) * 1.0)
			if not l.aurora_taken:
				for r in [34.0, 25.0, 17.0]:
					draw_circle(top + Vector2(0, -20), r + sin(clock * 3.0) * 1.5, Color(0.85, 0.95, 1, 0.14))
				Pictures.draw(self, "aurora-detail", top + Vector2(0, 3), int(clock * 6.0) % 4)
			Pictures.draw(self, "giant-heap", Vector2.ZERO)
			for i in 5:
				_twinkle(i * 7 + 3, Vector2(i * 24 - 48, -10 - 9 * (2 - absi(i - 2))))


## Now and then a coin catches the light.
func _twinkle(n: int, from := Vector2.ZERO) -> void:
	var beat := fmod(clock + n * 0.73, 3.1)
	if beat < 0.35:
		var at := from + Vector2(-6 + n % 13, -6 - n % 7)
		var long := 4.0 * sin(beat / 0.35 * PI)
		draw_line(at - Vector2(long, 0), at + Vector2(long, 0), Color(1, 1, 0.9), 1.0)
		draw_line(at - Vector2(0, long), at + Vector2(0, long), Color(1, 1, 0.9), 1.0)


func _shade(size: float) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, size, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
