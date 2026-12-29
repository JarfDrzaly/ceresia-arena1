extends RefCounted
## ChatGPT's pictures of things and of a few enemies, from art/objects and art/enemies. A tile is 36 of
## their pixels and 24 of the game's. The JSON files beside them say where each one stands.

const SCALE := 2.0 / 3.0

## name: [sheet, cell, where it stands in the cell, frames in a row]
const ALL := {
	"sling-stone": [preload("res://art/objects/bandit-hideout/slinger-stone.png"), Vector2(24, 24), Vector2(12, 12), 5],
	"straw-dummy": [preload("res://art/objects/bandit-hideout/straw-dummy.png"), Vector2(64, 72), Vector2(32, 68), 4],
	"hay-pile": [preload("res://art/objects/bandit-hideout/hay-pile.png"), Vector2(64, 48), Vector2(32, 44), 5],
	"wooden-crate": [preload("res://art/objects/bandit-hideout/wooden-crate.png"), Vector2(48, 48), Vector2(24, 44), 1],
	"floor-plate": [preload("res://art/objects/bandit-hideout/floor-plate.png"), Vector2(48, 48), Vector2(24, 24), 2],
	"wooden-gate": [preload("res://art/objects/bandit-hideout/wooden-gate.png"), Vector2(64, 64), Vector2(32, 60), 2],
	"plank-door": [preload("res://art/objects/bandit-hideout/plank-door.png"), Vector2(64, 64), Vector2(32, 60), 2],
	"vault-door": [preload("res://art/objects/bandit-hideout/vault-door.png"), Vector2(72, 84), Vector2(36, 80), 1],
	"vault-key": [preload("res://art/objects/bandit-hideout/vault-key.png"), Vector2(32, 32), Vector2(16, 16), 1],
	"banner": [preload("res://art/objects/bandit-hideout/bandit-banner.png"), Vector2(64, 72), Vector2(32, 4), 5],
	"wooden-sign": [preload("res://art/objects/bandit-hideout/wooden-sign.png"), Vector2(48, 40), Vector2(24, 20), 1],
	"bunk-bed": [preload("res://art/objects/bandit-hideout/bunk-bed.png"), Vector2(96, 96), Vector2(48, 92), 1],
	"table": [preload("res://art/objects/bandit-hideout/table-with-cups.png"), Vector2(96, 72), Vector2(48, 68), 1],
	"rope-bridge": [preload("res://art/objects/bandit-hideout/broken-rope-bridge.png"), Vector2(128, 96), Vector2(64, 48), 1],
	"aurora-crystal": [preload("res://art/objects/crystals/aurora-crystal.png"), Vector2(64, 96), Vector2(32, 92), 4],
	"aurora-detail": [preload("res://art/objects/crystals/aurora-crystal-detail.png"), Vector2(64, 96), Vector2(32, 92), 4],
	"iron-cage": [preload("res://art/objects/bandit-hideout/iron-cage.png"), Vector2(96, 192), Vector2(48, 184), 5],
	"gold-heaps": [preload("res://art/objects/bandit-hideout/gold-heaps.png"), Vector2(64, 56), Vector2(32, 50), 4],
	"giant-heap": [preload("res://art/objects/bandit-hideout/giant-heap.png"), Vector2(232, 120), Vector2(116, 114), 1],
	"loose-coins": [preload("res://art/objects/bandit-hideout/loose-coins.png"), Vector2(36, 28), Vector2(18, 16), 1],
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
	"earth-crystal": [preload("res://art/objects/crystals/earth-crystal.png"), Vector2(64, 96), Vector2(32, 92), 4],
	"fire-crystal": [preload("res://art/objects/crystals/fire-crystal.png"), Vector2(64, 96), Vector2(32, 92), 4],
	"ice-crystal": [preload("res://art/objects/crystals/ice-crystal.png"), Vector2(64, 96), Vector2(32, 92), 4],
	"falling-leaf": [preload("res://art/objects/earth/falling-leaf.png"), Vector2(96, 96), Vector2(48, 48), 8],
	"leaf-raft": [preload("res://art/objects/earth/leaf-raft.png"), Vector2(96, 96), Vector2(48, 48), 1],
	"root-knot": [preload("res://art/objects/earth/root-knot.png"), Vector2(36, 36), Vector2(18, 18), 5],
	"flower-bud": [preload("res://art/objects/earth/flower-bud.png"), Vector2(64, 64), Vector2(32, 60), 5],
	"flower-bud-pot": [preload("res://art/objects/earth/flower-bud-pot.png"), Vector2(64, 64), Vector2(32, 60), 5],
	"rose-thorn-bush": [preload("res://art/objects/earth/rose-thorn-bush.png"), Vector2(64, 64), Vector2(32, 60), 2],
	"tree-stump-large": [preload("res://art/objects/earth/tree-stump-large.png"), Vector2(96, 64), Vector2(48, 60), 1],
	"tree-stump-small": [preload("res://art/objects/earth/tree-stump-small.png"), Vector2(48, 48), Vector2(24, 44), 1],
	"root-arch": [preload("res://art/objects/earth/root-arch.png"), Vector2(64, 72), Vector2(32, 68), 2],
	"rootbound-entrance": [preload("res://art/objects/earth/rootbound-entrance.png"), Vector2(216, 144), Vector2(108, 140), 1],
	"giant-tree": [preload("res://art/enemies/earth/giant-tree/giant-tree.png"), Vector2(384, 256), Vector2(192, 237), 2],
	"root-brown": [preload("res://art/enemies/earth/giant-tree/root-brown.png"), Vector2(64, 96), Vector2(32, 82), 4],
	"root-red": [preload("res://art/enemies/earth/giant-tree/root-red.png"), Vector2(64, 96), Vector2(32, 82), 4],
	"root-lash-brown": [preload("res://art/enemies/earth/giant-tree/root-lash-brown.png"), Vector2(180, 24), Vector2(2, 12), 1],
	"root-lash-red": [preload("res://art/enemies/earth/giant-tree/root-lash-red.png"), Vector2(180, 24), Vector2(2, 12), 1],
	"root-sweep": [preload("res://art/enemies/earth/giant-tree/root-sweep.png"), Vector2(345, 30), Vector2(2, 15), 1],
	"root-vine-knot": [preload("res://art/enemies/earth/giant-tree/root-vine-knot.png"), Vector2(40, 40), Vector2(20, 20), 3],
	"spore-cloud": [preload("res://art/enemies/earth/small/spore-cloud.png"), Vector2(128, 64), Vector2(64, 32), 4],
	"crow": [preload("res://art/enemies/fayrock/crow.png"), Vector2(96, 96), Vector2(48, 48), 4],
	"moving-platform": [preload("res://art/objects/fayrock/moving-platform.png"), Vector2(96, 96), Vector2(48, 40), 1],
	"steam-vent": [preload("res://art/objects/fayrock/steam-vent.png"), Vector2(160, 144), Vector2(80, 112), 4],
	"flower-pink-small": [preload("res://art/objects/fayrock/flower-pink-small.png"), Vector2(96, 96), Vector2(48, 40), 2],
	"flower-pink-medium": [preload("res://art/objects/fayrock/flower-pink-medium.png"), Vector2(112, 112), Vector2(56, 48), 2],
	"flower-yellow-small": [preload("res://art/objects/fayrock/flower-yellow-small.png"), Vector2(96, 96), Vector2(48, 40), 2],
	"flower-purple-big": [preload("res://art/objects/fayrock/flower-purple-big.png"), Vector2(144, 144), Vector2(72, 60), 1],
	"crown-piece": [preload("res://art/objects/fayrock/crown-piece.png"), Vector2(24, 24), Vector2(12, 12), 4],
	"clay-pot": [preload("res://art/objects/shared/clay-pot.png"), Vector2(40, 40), Vector2(20, 35), 5],
	"dry-bush": [preload("res://art/objects/shared/dry-bush.png"), Vector2(40, 40), Vector2(20, 35), 5],
	"bomb-pickup": [preload("res://art/objects/shared/bomb-pickup.png"), Vector2(24, 24), Vector2(12, 12), 1],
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
