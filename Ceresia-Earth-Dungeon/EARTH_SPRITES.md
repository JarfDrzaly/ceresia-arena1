# Earth Dungeon: where the sprites go

Everything in the Earth Dungeon is drawn in code for now, except the Rose's Thorn picture. This page lists what each script draws, so the shapes can be swapped for sprites. Sizes, frame counts and file names are suggestions.

## How pictures work in this build

- The game shows sprites at two thirds of their drawn size. One floor tile is 36 x 36 pixels drawn, 24 x 24 in the game.
- **Enemies:** `scripts/cinder_newt.gd` is a short example. It loads its sheet at the top, and `_draw()` picks a frame from `state` and calls `_picture(...)`. The slime, the Sporecap, the beetle and the roots are built on the same `ice_foe.gd`, so they can do the same. The Giant Tree isn't, so it needs its own drawing call.
- **Objects:** add the sheet to the list in `scripts/pictures.gd`, then draw it with its `draw()` function.
- Put new files in `art/enemies/earth/` and `art/objects/earth/`.
- Change only the drawing. The hit areas, timing and movement are tuned and played by Jared.
- Shadows, warning lines, damage flashes and frost are drawn by the game. Leave them out of the sheets, and keep those lines in the code.

## Enemies

| Sprite | Script | States to show |
|---|---|---|
| Moss Slime | `scripts/moss_slime.gd` | rest, tell (squashed as a warning), lunge (hop) |
| Sporecap | `scripts/sporecap.gd` | walk, swell (warning), puff, rest |
| Barkback Beetle | `scripts/barkback_beetle.gd` | rest, tell (warning), charge, stun (hit a stump), daze (hit a wall) |
| Giant Tree | `scripts/giant_tree.gd`, `_draw_trunk()` | warn and sweep, strike, roots and rest (face calm, the opening), beaten (asleep) |
| The big sweeping root | `scripts/giant_tree.gd`, `_draw_arm()` | one long root that turns around the tree. Its length is the reach that hurts |
| The four roots, brown and red | `scripts/tree_root.gd` | crack (ground breaking), up, aim (leaning back), strike (flat along the ground), sink |
| The knot on the red root | `scripts/tree_root.gd`, end of `_draw()` | three steps, then gone |

## Objects

| Sprite | Where it is drawn |
|---|---|
| Earth crystal, Rose's Thorn bush, flower bud | `scripts/earth_thing.gd` |
| Bud in a pot | `scripts/bud_pot.gd` |
| Falling leaf | `scripts/earth_level.gd`, `_draw_leaf()` |
| Leaf raft | `scripts/earth_level.gd`, `_draw_mover()` |
| Root knots that block a way | `scripts/earth_level.gd`, `_draw_knot()` |
| Tree stumps | `scripts/earth_level.gd`, `_draw_stump()` |
| Root arches over the doors, open and shut | `scripts/earth_level.gd`, `_draw_arch()` |
| The dungeon's entrance in the grove | `scripts/earth_level.gd`, `_draw_root_gate()` |

## To check a sprite in the game

Start the build, press View / F1, go to the last two pages and set "Start at": 33 Moss Slimes, 34 the hall, 37 the beetles, 39 Sporecaps and buds, 40 leaves and raft, 41 the Giant Tree. Then press Menu / Enter.

`Play Earth Dungeon.bat` prepares new pictures only once, and remembers it with a marker name inside the file. After adding sprites, change that marker name, or open the project once in Godot.
