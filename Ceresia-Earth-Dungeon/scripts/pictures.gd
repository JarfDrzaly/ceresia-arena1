extends RefCounted
## ChatGPT's pictures of the things in the two dungeons, from art/objects. A tile is 36 of
## their pixels and 24 of the game's. The JSON files beside them say where each one stands.

const SCALE := 2.0 / 3.0

## name: [sheet, cell, where it stands in the cell, frames in a row]
const ALL := {
	"ice-crystal": [preload("res://art/objects/ice/ice-crystal.png"), Vector2(64, 64), Vector2(32, 60), 4],
	"heart-amulet": [preload("res://art/objects/ice/heart-amulet.png"), Vector2(32, 32), Vector2(16, 16), 1],
	"magic-amulet": [preload("res://art/objects/ice/magic-amulet.png"), Vector2(32, 32), Vector2(16, 16), 1],
	"sliding-ice-block": [preload("res://art/objects/ice/sliding-ice-block.png"), Vector2(48, 48), Vector2(24, 44), 1],
	"ice-floe": [preload("res://art/objects/ice/ice-floe.png"), Vector2(96, 72), Vector2(48, 36), 1],
	"low-brazier": [preload("res://art/objects/ice/low-brazier.png"), Vector2(64, 64), Vector2(32, 60), 5],
	"flame-arrow": [preload("res://art/objects/ice/flame-arrow.png"), Vector2(48, 32), Vector2(24, 16), 2],
	"flame-arrow-stand": [preload("res://art/objects/ice/flame-arrow-stand.png"), Vector2(64, 64), Vector2(32, 60), 1],
	"entrance-ice-wall": [preload("res://art/objects/ice/entrance-ice-wall.png"), Vector2(96, 64), Vector2(48, 60), 5],
	"clear-ice-block": [preload("res://art/objects/ice/clear-ice-block.png"), Vector2(48, 48), Vector2(24, 44), 5],
	"ice-bridge": [preload("res://art/objects/ice/ice-bridge.png"), Vector2(48, 48), Vector2(24, 44), 5],
	"icicle": [preload("res://art/objects/ice/icicle.png"), Vector2(48, 32), Vector2(24, 16), 4],
	"ice-door": [preload("res://art/objects/ice/ice-door.png"), Vector2(64, 64), Vector2(32, 60), 2],
	"ice-boss-door": [preload("res://art/objects/ice/ice-boss-door.png"), Vector2(96, 96), Vector2(48, 92), 1],
	"fire-crystal": [preload("res://art/objects/fire/fire-crystal.png"), Vector2(64, 72), Vector2(32, 66), 4],
	"floor-flames": [preload("res://art/objects/fire/floor-flames.png"), Vector2(48, 48), Vector2(24, 42), 4],
	"fire-vent": [preload("res://art/objects/fire/fire-vent.png"), Vector2(64, 96), Vector2(32, 90), 4],
	"newt-ember": [preload("res://art/objects/fire/newt-ember.png"), Vector2(24, 24), Vector2(12, 12), 2],
	"lizard-fire-glob": [preload("res://art/objects/fire/lizard-fire-glob.png"), Vector2(40, 40), Vector2(20, 20), 2],
	"cooled-rock-raft": [preload("res://art/objects/fire/cooled-rock-raft.png"), Vector2(72, 54), Vector2(36, 27), 1],
	"slag-slab": [preload("res://art/objects/fire/slag-slab.png"), Vector2(72, 36), Vector2(36, 18), 1],
	"round-stone": [preload("res://art/objects/fire/round-stone.png"), Vector2(36, 36), Vector2(18, 18), 1],
	"cracked-wall": [preload("res://art/objects/fire/cracked-wall.png"), Vector2(36, 36), Vector2(18, 18), 2],
	"fuse-powder-dish": [preload("res://art/objects/fire/fuse-powder-dish.png"), Vector2(36, 36), Vector2(18, 18), 1],
	"fuse-straight": [preload("res://art/objects/fire/fuse-straight.png"), Vector2(36, 36), Vector2(18, 18), 1],
	"fuse-corner": [preload("res://art/objects/fire/fuse-corner.png"), Vector2(36, 36), Vector2(18, 18), 1],
	"fuse-spark": [preload("res://art/objects/fire/fuse-spark.png"), Vector2(24, 24), Vector2(12, 12), 3],
	"tall-brazier": [preload("res://art/objects/fire/tall-brazier.png"), Vector2(48, 96), Vector2(24, 90), 4],
	"dungeon-door": [preload("res://art/objects/fire/dungeon-door.png"), Vector2(64, 72), Vector2(32, 66), 2],
	"boss-door": [preload("res://art/objects/fire/boss-door.png"), Vector2(80, 96), Vector2(40, 90), 1],
	"bomb-stand": [preload("res://art/objects/fire/bomb-stand.png"), Vector2(48, 72), Vector2(24, 66), 2],
	"placed-bomb": [preload("res://art/objects/fire/placed-bomb.png"), Vector2(40, 48), Vector2(20, 42), 3],
	"bomb-blast": [preload("res://art/objects/fire/bomb-blast.png"), Vector2(96, 96), Vector2(48, 48), 4],
	"entrance-flame-wall": [preload("res://art/objects/fire/entrance-flame-wall.png"), Vector2(96, 96), Vector2(48, 90), 4],
	"lava-mouth": [preload("res://art/objects/fire/lava-mouth.png"), Vector2(48, 48), Vector2(24, 24), 2],
	"lava-ball": [preload("res://art/objects/fire/lava-ball.png"), Vector2(36, 36), Vector2(18, 18), 2],
	"moth-spark-puff": [preload("res://art/objects/fire/moth-spark-puff.png"), Vector2(48, 48), Vector2(24, 24), 4],
	"pillar-standing": [preload("res://art/objects/fire/pillar-standing.png"), Vector2(48, 96), Vector2(24, 90), 2],
	"pillar-fallen-horizontal": [preload("res://art/objects/fire/pillar-fallen-horizontal.png"), Vector2(216, 36), Vector2(108, 18), 1],
	"pillar-fallen-vertical": [preload("res://art/objects/fire/pillar-fallen-vertical.png"), Vector2(36, 216), Vector2(18, 108), 1],
	"great-frost-shell": [preload("res://art/enemies/ice/great-frost-shell/great-frost-shell.png"), Vector2(128, 128), Vector2(64, 116), 4],
	"nunes": [preload("res://art/enemies/ice/nunes/nunes-actions.png"), Vector2(96, 96), Vector2(48, 78), 4],
}


## Draws one picture with the point it stands on at `at`.
static func draw(c: CanvasItem, what: String, at: Vector2, frame := 0, tint := Color.WHITE, turn := 0.0, size := Vector2.ONE) -> void:
	var it: Array = ALL[what]
	var cell: Vector2 = it[1]
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	c.draw_set_transform(at, turn, size * SCALE)
	c.draw_texture_rect_region(it[0], Rect2(-it[2], cell), Rect2(Vector2(frame % it[3], floori(frame / float(it[3]))) * cell, cell), tint)
	c.draw_set_transform(Vector2.ZERO)


## Only this piece of the first frame, drawn into `to`.
static func piece(c: CanvasItem, what: String, from: Rect2, to: Rect2, tint := Color.WHITE) -> void:
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	c.draw_texture_rect_region(ALL[what][0], to, from, tint)
