# Prison room props — January 2 sprite pack

Original pixel art. Native **24×24 world tile**, nearest filtering, no baked floor shadow, binary RGBA; no collision or gameplay changes. Each PNG is accompanied by its own filename-matching `-layout.json`. The index lists all sprite dimensions and anchors.

- **Floor**: four quiet variants with byte-identical perimeter pixels. Select a variant deterministically per map cell; don't animate them.
- **Wall**: top-only, front-face-only, combined front (top 11 pixels/cap, lower face), and left/right inner/outer combined corners. Render one per occupied tile.
- **Secret door**: starts as the exact combined prison wall except a faint crack; intermediate exposes half the walkway, final has transparent opening. Place over the actual open floor as state changes; the art does not change collision.
- **Pressure plate**: tile-sized `up` and `down` states.
- **Cell door**: 48×72 sheet cells, bottom-centre anchor (24,72); one 24px-wide opening and a tall narrow grille. The open state is transparent below the raised iron bars. Physical collision still belongs to the 24×24 doorway tile.
- **Lever**: two positions, constant base. Idle-left and active-right are art suggestions; state is authoritative in the existing game.
- **Laundry sheet, laundry basket, mess table/bench, evidence shelf/chest, weapon rack, Latchline stand**: independent freestanding pieces; anchor at bottom-centre, not bounding-box centre. Place as foreground/sortable objects, not baked terrain. Larger furniture takes more than a single tile visually. The Latchline stand is an empty pedestal; put the existing tool pickup on it independently.
- **Paper Maze**: repeating 24px parchment panel, using the existing wall occupancy.
- **Pit edges**: overlays on pit cells, with transparent remaining space for the existing abyss. Names identify the adjacent solid-ground direction: `north` = ground above pit, `south` = ground below pit, etc. Includes four two-edge corner states. Compose two or more strips only when geometry requires it.

All frame locations are cell-local, row and column zero-indexed. The bounding box is exclusive of right/bottom edges. All props are art only; runtime collisions, key logic, and the approved map layout are untouched.
