# Giant Tree / Earth Dungeon 2.3

Art only for the approved Giant Tree, 1995–2001 JRPG direction. All native sheets are RGBA, equal cells without gutters, pivot in cell coordinates (pixels), no shadow or warning/damage overlays. Game scale is 2/3; tile 36 drawn = 24 game pixels. See `giant-tree-layout.json` for frame indices, cell rectangles, true visible alpha bounds and pivots.

- `giant-tree.png`: 384×256 cells; 7 poses (watching 2, angry 2, hurt 1, asleep/at peace 2). One front-facing stationary boss, footprint 360×205–206. Align base to `_draw_trunk()` origin using the pivot; root attacks remain separate. At 2/3 scale visible width 240 game pixels.
- `root-brown.png`, `root-red.png`: 64×96 cells; 14 stages per color (crack 2, emergence 3, swaying 4, aim 2, sink 3). Both colors have identical silhouettes and pivot (32,82). The red root is vulnerable, not all roots. Use the game state/timing, not one frame per processing tick; standing/swaying frames while fully raised.
- `root-lash-brown.png`, `root-lash-red.png`: single 180×24 image per color; east facing, base pivot (2,12), turn in game, use existing reach.
- `root-sweep.png`: 345×30 image; east-facing, base pivot (2,15), use the original sweeping attack angle/reach.
- `root-vine-knot.png`: 40×40 cells; tight, loosening, nearly removed. Draw at the existing vine knot anchor on the red root, and omit once removed.

Use `giant_tree.gd` for the trunk and sweeping root; `tree_root.gd` for each attacking root and the vine snare. Keep the current telegraph/damage flash and collision/timing. Optional hurt frame uses existing hit flash or a visual-only short timer; do not change the boss behavior. No gameplay implementation here. Preview files are review-only.
