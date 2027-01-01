# Ceresia Earth Dungeon — object sprite handoff
Original object art in the Ceresia 1995–2001-style JRPG direction. Eleven transparent PNG atlases, 35 frames. Every atlas is one row, equal fixed cells, no gutters; JSON records exact visible alpha bounds, native cell sizes, frame labels and anchors. The game uses 2/3 draw scale; native floor tile = 36×36 art pixels. Keep the existing collision, attack, timer, movement, and depth logic. Do not derive collision dimensions from visible art or cell dimensions.

| Sprite | State sequence / footprint | Existing script |
|---|---|---|
| earth-crystal.png | 4 shimmer frames; 36×54 nominal | earth_thing.gd |
| falling-leaf.png | whole, 2 yellowing warning, 3 falling, 2 regrowing; 72×72 whole | earth_level.gd _draw_leaf |
| leaf-raft.png | static curled-rim blue-green leaf, 72×72 | earth_level.gd _draw_mover |
| root-knot.png | whole, 4 withering; one 36×36 repeating tile | earth_level.gd _draw_knot |
| flower-bud.png | shut, 3 opening, open; rooted variant | earth_thing.gd draw_bud |
| flower-bud-pot.png | shut, 3 opening, open; same flower on carryable clay pot | bud_pot.gd |
| rose-thorn-bush.png | with rose, without rose | earth_thing.gd |
| tree-stump-large.png | whole, 72×36 | earth_level.gd _draw_stump |
| tree-stump-small.png | whole, 36×36 | earth_level.gd _draw_stump |
| root-arch.png | open, grown shut | earth_level.gd _draw_arch |
| rootbound-entrance.png | huge stump with roots and hollow doorway, 180×108 | earth_level.gd _draw_root_gate |

All runtime art has a transparent background and no labels, floor, drop shadows, warning shapes or damage FX. Use nearest-neighbor filtering. Grounded objects use the documented base-centered pivot; leaf and root knot use center anchors. Use original engine leaf shake/fall timing and sprite states rather than applying an additional shrink effect to already shrinking falling-leaf frames. Final falling frame shows tiny withered leaf; growing starts with sprout then half-open broad leaf; loop back to whole on restored collision only. Root knot withering frames shrink about tile center; use same one-tile root-knot repeated up and sideways where collision already exists; final frame is a shriveled remnant before disappearing. Flower openings hold endpoint according to its live open ratio; potted flower uses same anchor aligned to pot bottom and runtime hold/elevation. The open root arch contains a dark hollow doorway; grown-shut frame replaces it with root bars. Keep gameplay marker and locks separate; no symbols baked into either arch. Entrance sprite has static green crystal-shaped crest above the dark hollow, no title lettering. Small props are drawn separately; room floors/walls are not part of this pack.

Only art and layout provided; no gameplay or Godot scene files changed. Preview PNGs are review-only and not runtime textures.
