# Fayrock road NPC sprites

Transparent 64×64 cells, no gutters, no baked shadows or labels. Ground anchor is (32, 60) from each top-left corner. The pinned Earth Dungeon build uses this same anchor and 2/3 visual scale for Mallow. Keep collision and the game's separate shadow rendering as-is.

- **Pyra and Rime standing:** `pyra-idle.png`, `rime-idle.png`; each 256×128. Eight cells read left-to-right, top-to-bottom: S, SE, E, NE, N, NW, W, SW. Each has its own layout. The three westward three-quarter/profile facings mirror the corresponding eastward view.
- **Pyra and Rime arguing:** `pyra-argue.png`, `rime-argue.png`; each 256×64. One three-quarter right visual facing, four poses (tense, hand to chest, point, retract). Suggested holds 135 / 130 / 210 / 135 ms. The facing can be flipped when opposite staging is needed.
- **Mallow walking:** `mallow-walk.png`, 256×512. Rows S, SE, E, NE, N, NW, W, SW; four poses per row. Suggested holds 135 / 105 / 135 / 105 ms. N is a full back view. Three westward facings mirror their eastward counterparts. Keep the existing `mallow-idle.png` as the idle input. The approved silver hair, ears, moustache, olive cloak and tail carry through; walk height alternates by one pixel around the size of the same idle direction.

All files are art only. No dialogue, map, encounter, or Godot project files were changed. Import with nearest-neighbor sampling. Previews show the art before in-game playtesting.

Source design reference: approved Pyra/Rime portraits, and Ceresia Earth Dungeon's Mallow idle at `9d65f684ece6a4a83b60d88bd465cd00c6a23a84` on `claude/project-thread-s6ofzb`.
