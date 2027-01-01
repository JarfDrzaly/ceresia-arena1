extends Node2D
## Rose's Thorn in its bush, the Earth Dungeon's two amulets and its crystal, and the two
## buds that grow in the Stones.

const Pickup = preload("res://scripts/pickup.gd")
const Pictures = preload("res://scripts/pictures.gd")
const CRYSTAL := 1.5             # pixel for pixel, or so small a thing would be hard to see

var arena: Node2D
var kind := "thorn"              # or magic, heart, crystal, bud
var room := ""                   # for an amulet
var clock := 0.0
var open := 0.0                  # a bud: 0 shut, 1 wide open
var open_for := 0.0


func tick(dt: float) -> void:
	clock += dt
	open_for = maxf(0.0, open_for - dt)
	open = move_toward(open, 1.0 if arena.level.buds_done or open_for > 0.0 else 0.0, dt * 4.0)
	queue_redraw()


func _draw() -> void:
	if kind == "bud":
		Pictures.draw(self, "flower-bud", Vector2(0, 5), roundi(open * 4.0))
		return
	if kind == "crystal":
		if arena.level.tree_beaten and not arena.level.earth_crystal_taken:
			var y := -16.0 + sin(clock * 3.0) * 2.0
			draw_circle(Vector2(0, y), 18.0 + sin(clock * 4.0) * 1.5, Color(0.55, 1, 0.55, 0.28))
			Pictures.draw(self, "earth-crystal", Vector2(0, y + 11.0), int(clock * 6.0) % 4, Color.WHITE, 0.0, Vector2.ONE * CRYSTAL)
		return
	if kind != "thorn":
		if not arena.level.amulets_taken.has(room) and (room != arena.level.HEARTWOOD or arena.level.heart_out):
			var lift := Vector2(0, -16 + sin(clock * 3.0) * 2.0)
			draw_circle(lift, 15.0 + sin(clock * 4.0), Color(1, 1, 0.8, 0.3))
			Pickup.draw_prize(self, kind, lift, clock)
		return
	if not arena.level.thorn_taken:
		draw_circle(Vector2(0, -12), 21.0 + sin(clock * 4.0) * 1.5, Color(1, 0.55, 0.65, 0.25))
	Pictures.draw(self, "rose-thorn-bush", Vector2(0, 7), 1 if arena.level.thorn_taken else 0)
