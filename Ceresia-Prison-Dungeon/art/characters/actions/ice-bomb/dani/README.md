# Dani: ice walk and Popstone Bomb placement

Art only for Earth Dungeon 2.3. 96×96 cells, pivot (48,78), draw scale 2/3, nearest filtering.
- `dani-ice-walk.png`: 384×768, 32 distinct frames, S, SE, E, NE, N, NW, W, SW. The new poses alternate short crouched skating steps with balancing arms and trailing cape and hair. Westward directions mirror the eastward pose families. No ice effects or shadows baked. Bottom y=78 exclusive, planted ground anchor; frame timings are visual recommendations only.
- `dani-bomb-place.png`: 288×288, three cardinal rows S/E/N, each lowering, planting and recovering. Reuses approved prop-free carry lowering/crouching/recover poses. Optional prop bottom anchors use the same cell coordinates. Mirror E for W; select nearest cardinal for diagonal poses. The real placed bomb and fuse should be governed by existing input and gameplay state, never by the frame.

See the JSON sidecars for exact native bounds, cells, durations and anchors. Keep existing collision, timing, R/RT, movement, fuse, inventory, and damage; this pack does not modify code.
