extends Node2D
## Rose's Thorn in its bush, the Earth Dungeon's two amulets and its crystal, and the two
## buds that grow in the Stones.

const Pickup = preload("res://scripts/pickup.gd")
const Art = preload("res://scripts/art.gd")
const DARK := Color("1d1a2b")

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
		for x in [-6.0, 6.0]:
			draw_colored_polygon(PackedVector2Array([Vector2(0, 2), Vector2(x * 0.7, -4), Vector2(x * 1.9, -2)]), Color("3f7d38"))
		draw_bud(self, Vector2(0, 2), open, clock)
		return
	if kind == "crystal":
		if arena.level.tree_beaten and not arena.level.earth_crystal_taken:
			var up := Vector2(0, -20 + sin(clock * 3.0) * 2.0)
			draw_circle(up, 21.0 + sin(clock * 4.0) * 1.5, Color(0.7, 1, 0.7, 0.3))
			Art.gem(self, up, 4.0, DARK)
			Art.gem(self, up, 3.3, Color("5ed06a"))
		return
	if kind != "thorn":
		if not arena.level.amulets_taken.has(room) and (room != arena.level.HEARTWOOD or arena.level.heart_out):
			var lift := Vector2(0, -16 + sin(clock * 3.0) * 2.0)
			draw_circle(lift, 15.0 + sin(clock * 4.0), Color(1, 1, 0.8, 0.3))
			Pickup.draw_prize(self, kind, lift, clock)
		return
	# A ring of low thorns, and the rose over it until it is taken.
	for i in 8:
		var base := Vector2.from_angle(i * TAU / 8.0) * Vector2(15, 9) + Vector2(0, 3)
		draw_colored_polygon(PackedVector2Array([base + Vector2(-4, 1), base + Vector2(0, -9), base + Vector2(4, 1)]), Color("24572a"))
		draw_line(base, base + Vector2(0, -7), Color("6cc25a"), 1.5)
	if arena.level.thorn_taken:
		return
	var at := Vector2(0, -17 + sin(clock * 2.5) * 2.0)
	draw_circle(at, 18.0 + sin(clock * 4.0) * 1.5, Color(1, 0.55, 0.65, 0.25))
	draw_line(at + Vector2(0, 4), at + Vector2(0, 17), Color("3f7d38"), 2.5)
	draw_circle(at, 8.5, DARK)
	for i in 5:
		draw_circle(at + Vector2.from_angle(i * TAU / 5.0 - PI / 2.0) * 3.6, 3.8, Color("e0406a"))
	draw_circle(at, 3.0, Color("ff8fa8"))
	draw_arc(at, 1.8, 0.0, PI * 1.4, 10, Color("9c2348"), 1.0)


## A closed green bud on a stem. Open, it is a yellow flower.
static func draw_bud(c: CanvasItem, foot: Vector2, wide: float, time: float) -> void:
	var at := foot + Vector2(sin(time * 2.0) * 1.0, -15)
	c.draw_line(foot, at, Color("3f7d38"), 3.0)
	if wide > 0.02:
		for part in [[DARK, 1.5], [Color("ffd24a"), 0.0]]:
			for i in 7:
				c.draw_circle(at + Vector2.from_angle(i * TAU / 7.0 + time * 0.3) * 8.0 * wide, 2.0 + 3.0 * wide + part[1], part[0])
		c.draw_circle(at, 4.5, Color("c9702a"))
	if wide < 0.98:
		var w := 6.5 * (1.0 - wide)
		for part in [[DARK, 1.5], [Color("7dbb4e"), 0.0]]:
			var g: float = part[1]
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, 7 + g), at + Vector2(-w - g, 1), at + Vector2(-w * 0.6 - g, -6), at + Vector2(0, -12 - g), at + Vector2(w * 0.6 + g, -6), at + Vector2(w + g, 1)]), part[0])
		c.draw_line(at + Vector2(0, 5), at + Vector2(0, -9), Color("ffd24a"), 1.5)
